import SwiftUI
import UniformTypeIdentifiers
import UIKit
import LocalAuthentication
import UserNotifications
import Charts

struct EntryDraft: Identifiable {
    var id = UUID()
    var entry: Entry?
}
struct EntryEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var note = ""
    @State private var category: Category = .food
    @State private var kind: EntryKind = .expense
    @State private var date = Date()
    @State private var wallet: UUID?
    @State private var calculator = false
    @FocusState private var focus: Bool
    let draft: EntryDraft
    var value: Decimal? { Money.parse(amount, locale: store.locale) }
    var body: some View { NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 18) {
        Picker(store.t("type"), selection: $kind) { Text(store.t("expense")).tag(EntryKind.expense); Text(store.t("income")).tag(EntryKind.income) }.pickerStyle(.segmented)
        VStack(spacing: 6) { Text(store.ledger.settings.currency).font(.caption.weight(.semibold)).foregroundStyle(.secondary); TextField("0", text: $amount).keyboardType(.decimalPad).font(.system(size: 54, weight: .bold, design: .rounded)).multilineTextAlignment(.center).minimumScaleFactor(0.5).focused($focus).accessibilityLabel(store.t("amount")) }.padding(.vertical, 12)
        if kind == .expense { Text(store.t("categories")).font(.headline); LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) { ForEach(Category.allCases) { c in Button { category = c; UISelectionFeedbackGenerator().selectionChanged() } label: { VStack(spacing: 6) { Image(systemName: c.symbol).font(.title3); Text(store.t(c.rawValue)).font(.caption.weight(.medium)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, minHeight: 64).foregroundStyle(category == c ? Palette.accent : .primary).background(category == c ? Palette.accent.opacity(0.15) : Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 13)).overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(category == c ? Palette.accent : .clear, lineWidth: 1.5) } }.buttonStyle(.plain).accessibilityAddTraits(category == c ? .isSelected : []) } } }
        HStack { Button { calculator = true } label: { Label(store.l("Calculator", "Hesap makinesi"), systemImage: "plus.forwardslash.minus") }; Spacer() }
        if !store.ledger.options.wallets.isEmpty { Picker(store.l("Wallet", "Cüzdan"), selection: $wallet) { Text(store.l("Unassigned", "Atanmamış")).tag(UUID?.none); ForEach(store.ledger.options.wallets) { w in Text(w.name).tag(Optional(w.id)) } } }
        TextField(store.t("note"), text: $note).padding(12).background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12)).onChange(of: note) { _, new in if new.count > 500 { note = String(new.prefix(500)) } }
        DatePicker(store.t("date"), selection: $date, in: ...Date(), displayedComponents: .date)
        Button { save() } label: { Label(store.t("save"), systemImage: "checkmark").frame(maxWidth: .infinity).padding(7) }.buttonStyle(.borderedProminent).controlSize(.large).disabled(value.map { !Money.valid($0) } ?? true)
        if let entry = draft.entry { Button(role: .destructive) { store.remove(entry); if store.deleted?.id == entry.id { dismiss() } } label: { Text(store.t("delete")).frame(maxWidth: .infinity) }.padding(.top, 6) }
    }.padding(20) }.scrollDismissesKeyboard(.interactively).navigationTitle(store.t(draft.entry == nil ? "newEntry" : "editEntry")).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("cancel")) { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button(store.t("save")) { save() }.disabled(value.map { !Money.valid($0) } ?? true).fontWeight(.semibold) }; ToolbarItemGroup(placement: .keyboard) { Spacer(); Button(store.t("done")) { focus = false } } }.sheet(isPresented: $calculator) { CalculatorPanel(amount: $amount) }.onAppear { if let e = draft.entry { amount = NSDecimalNumber(decimal: e.amount).stringValue.replacingOccurrences(of: ".", with: store.locale.decimalSeparator ?? "."); note = e.note; category = e.category; kind = e.kind; date = e.date; wallet = e.walletID } else { focus = true } } } }
    func save() { guard let value, Money.valid(value) else { return }; if store.upsert(Entry(id: draft.entry?.id ?? UUID(), amount: value, category: kind == .income ? .other : category, note: note.trimmingCharacters(in: .whitespacesAndNewlines), date: date, kind: kind, walletID: wallet, planID: draft.entry?.planID)) { UINotificationFeedbackGenerator().notificationOccurred(.success); dismiss() } }
}
struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws { guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }; self.data = data }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var budget = ""
    @State private var importing = false
    @State private var exporting = false
    @State private var document = ExportDocument()
    @State private var exportType: UTType = .json
    @State private var pending: Ledger?
    @State private var confirmRestore = false
    @State private var confirmErase = false
    @State private var confirmCurrency = false
    @State private var pendingCurrency = ""
    @FocusState private var focus: Bool
    let langs = [("system","system"),("en","English"),("tr","Türkçe"),("de","Deutsch"),("fr","Français"),("es","Español"),("it","Italiano"),("pt","Português"),("ru","Русский"),("zh-Hans","简体中文"),("ja","日本語"),("ko","한국어"),("ar","العربية")]
    var body: some View { Form {
        Section(store.t("budget")) {
            HStack { Text(store.t("monthlyBudget")); Spacer(); TextField("0", text: $budget).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($focus).frame(minWidth: 70).accessibilityLabel(store.t("monthlyBudget")); Text(store.ledger.settings.currency).foregroundStyle(.secondary) }
            Button(store.t("saveBudget")) { if let v = Money.parse(budget, locale: store.locale) { store.settings { $0.budget = v }; focus = false } }.disabled(Money.parse(budget, locale: store.locale) == nil)
            Picker(store.t("cycleDay"), selection: Binding(get: { store.ledger.settings.cycleDay }, set: { v in store.settings { $0.cycleDay = v } })) { ForEach(1...31, id: \.self) { Text($0.formatted(.number.locale(store.locale))).tag($0) } }
            Picker(store.t("currency"), selection: Binding(get: { store.ledger.settings.currency }, set: { v in pendingCurrency = v; confirmCurrency = true })) { ForEach(Locale.commonISOCurrencyCodes.sorted(), id: \.self) { Text($0).tag($0) } }
        }
        Section(store.t("appearance")) { Picker(store.t("theme"), selection: Binding(get: { store.ledger.settings.theme }, set: { v in store.settings { $0.theme = v } })) { ForEach(["system","light","dark"], id: \.self) { Text(store.t($0)).tag($0) } }; Picker(store.t("language"), selection: Binding(get: { store.ledger.settings.language }, set: { v in store.settings { $0.language = v }; refreshBudget() })) { ForEach(langs, id: \.0) { lang in Text(lang.0 == "system" ? store.t("system") : lang.1).tag(lang.0) } } }
        Section { Button { export(.json) } label: { Label(store.t("exportJSON"), systemImage: "square.and.arrow.up") }; Button { export(.commaSeparatedText) } label: { Label(store.t("exportCSV"), systemImage: "tablecells") }; Button { importing = true } label: { Label(store.t("import"), systemImage: "square.and.arrow.down") } } header: { Text(store.t("data")) } footer: { Text(store.t("transferDetail")) }
        Section(store.t("privacy")) { Label(store.t("privateNote"), systemImage: "lock.shield"); Button(role: .destructive) { confirmErase = true } label: { Label(store.t("erase"), systemImage: "trash") } }
        Section(store.l("Personalization", "Kişiselleştirme")) {
            Picker(store.l("Accent color", "Vurgu rengi"), selection: Binding(get: { store.ledger.options.accent }, set: { v in store.changeExtras { $0.accent = v } })) {
                ForEach(["green","blue","purple","orange","pink"], id: \.self) { c in Text(store.l(c.capitalized, ["green":"Yeşil","blue":"Mavi","purple":"Mor","orange":"Turuncu","pink":"Pembe"][c] ?? c)).tag(c) }
            }
            Toggle(store.l("Recent transactions", "Son işlemler"), isOn: Binding(get: { store.ledger.options.showRecent }, set: { v in store.changeExtras { $0.showRecent = v } }))
            Toggle(store.l("Privacy note", "Gizlilik notu"), isOn: Binding(get: { store.ledger.options.showPrivacy }, set: { v in store.changeExtras { $0.showPrivacy = v } }))
        }
        NavigationLink { SecuritySettings() } label: { Label(store.l("App lock & notifications", "Uygulama kilidi ve bildirimler"), systemImage: "lock.shield") }
        Section(store.l("Support", "Destek")) {
            Link(destination: URL(string: "https://github.com/2xytalha/Loglet/issues/new")!) { Label(store.l("Feedback and bugs", "Geri bildirim ve hatalar"), systemImage: "bubble.left.and.bubble.right") }
        }
        Section(store.t("about")) { NavigationLink { LogletDeveloper() } label: { HStack { Label(store.l("Developer", "Geliştirici"), systemImage: "person.crop.circle"); Spacer(); Text("Talha Ateş").foregroundStyle(.secondary) } }; HStack { Text("Loglet"); Spacer(); Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0").foregroundStyle(.secondary) }; Text("No ads. No subscriptions. Just code.").font(.footnote).foregroundStyle(.secondary) }
    }.navigationTitle(store.t("settings")).onAppear { refreshBudget() }.fileExporter(isPresented: $exporting, document: document, contentType: exportType, defaultFilename: "Loglet-\(String(Date().ISO8601Format().prefix(10)))") { if case .failure = $0 { store.error = true } }.fileImporter(isPresented: $importing, allowedContentTypes: [.json, .commaSeparatedText]) { result in
        do { let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }; let data = try Data(contentsOf: url); if url.pathExtension.lowercased() == "csv" { store.merge(try Transfer.decodeCSV(data)) } else { pending = try Transfer.decodeJSON(data); confirmRestore = true } } catch { store.error = true }
    }.alert(store.t("restore"), isPresented: $confirmRestore) { Button(store.t("cancel"), role: .cancel) { pending = nil }; Button(store.t("restore"), role: .destructive) { if var pending { pending.settings.onboarded = true; if store.save(pending) { store.deleted = nil; refreshBudget() } }; pending = nil } } message: { Text(store.t("restoreDetail")) }
    .alert(store.t("erase"), isPresented: $confirmErase) { Button(store.t("cancel"), role: .cancel) {}; Button(store.t("erase"), role: .destructive) { var next = Ledger(); next.settings = store.ledger.settings; if store.save(next) { store.deleted = nil } } } message: { Text(store.t("eraseDetail")) }
    .alert(store.t("currency"), isPresented: $confirmCurrency) { Button(store.t("cancel"), role: .cancel) {}; Button(store.t("continue")) { store.settings { $0.currency = pendingCurrency } } } message: { Text(store.t("currencyDetail")) }
    }
    func refreshBudget() { budget = NSDecimalNumber(decimal: store.ledger.settings.budget).stringValue.replacingOccurrences(of: ".", with: store.locale.decimalSeparator ?? ".") }
    func export(_ type: UTType) { do { exportType = type; document = ExportDocument(data: type == .json ? try Transfer.json(store.ledger) : Transfer.csv(store.ledger.entries)); exporting = true } catch { store.error = true } }
}
