import SwiftUI
import UniformTypeIdentifiers
import UIKit
import LocalAuthentication
import UserNotifications
import Charts
import PhotosUI
import Vision
import QuickLook

struct EntryDraft: Identifiable {
    var id = UUID()
    var entry: Entry?
    var isCopy = false
}
struct EntryEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var amount = ""
    @State private var note = ""
    @State private var location = ""
    @State private var category: Category = .food
    @State private var kind: EntryKind = .expense
    @State private var date = Date()
    @State private var wallet: UUID?
    @State private var calculator = false
    @State private var customID: UUID?
    @State private var tags = ""
    @State private var receipt: ReceiptFile?
    @State private var photo: PhotosPickerItem?
    @State private var attach = false
    @State private var scanText = ""
    @State private var scanAmount = ""
    @State private var scanDate: Date?
    @State private var split = false
    @State private var splitAmount = ""
    @State private var splitCategory: Category = .other
    @State private var refund = false
    @State private var refundAmount = ""
    @State private var favoritePicker = false
    @State private var copied: Entry?
    @State private var previewURL: URL?
    @State private var actionError = false
    @FocusState private var focus: Bool
    let draft: EntryDraft
    var onSaved: () -> Void = {}
    var value: Decimal? { Money.parse(amount, locale: store.locale) }
    var body: some View { NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 18) {
        Picker(store.t("type"), selection: $kind) { Text(store.t("expense")).tag(EntryKind.expense); Text(store.t("income")).tag(EntryKind.income) }.pickerStyle(.segmented)
        VStack(spacing: 6) { Text(store.ledger.settings.currency).font(.caption.weight(.semibold)).foregroundStyle(.secondary); TextField("0", text: $amount).keyboardType(.decimalPad).font(.system(size: 54, weight: .bold, design: .rounded)).multilineTextAlignment(.center).minimumScaleFactor(0.5).focused($focus).accessibilityLabel(store.t("amount")) }.padding(.vertical, 12)
        if kind == .expense { Text(store.t("categories")).font(.headline); LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) { ForEach(Category.allCases) { c in Button { category = c; customID = nil; store.selectionFeedback() } label: { VStack(spacing: 6) { Image(systemName: c.symbol).font(.title3); Text(store.t(c.rawValue)).font(.caption.weight(.medium)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, minHeight: 64).foregroundStyle(category == c && customID == nil ? store.accent : .primary).background(category == c && customID == nil ? store.accent.opacity(0.15) : Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 13)).overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(category == c && customID == nil ? store.accent : .clear, lineWidth: 1.5) } }.buttonStyle(MotionPressStyle()).animation(reduceMotion ? nil : LogletMotion.settle,value:category == c && customID == nil).accessibilityAddTraits(category == c && customID == nil ? .isSelected : []) } } }
        if kind == .expense && !(store.ledger.options.customCategories ?? []).isEmpty {
            Picker(store.l("Custom category","Özel kategori"), selection:$customID) {
                Text(store.l("None","Yok")).tag(UUID?.none)
                ForEach(store.ledger.options.customCategories ?? []) { c in Label(c.name,systemImage:c.symbol).tag(Optional(c.id)) }
            }.onChange(of:customID) { _,v in if v != nil { category = .other } }
        }
        HStack { Button { calculator = true } label: { Label(store.l("Calculator", "Hesap makinesi"), systemImage: "plus.forwardslash.minus") }; Spacer() }
        if !store.ledger.options.wallets.isEmpty { Picker(store.l("Wallet", "Cüzdan"), selection: $wallet) { Text(store.l("Unassigned", "Atanmamış")).tag(UUID?.none); ForEach(store.ledger.options.wallets) { w in Text(w.name).tag(Optional(w.id)) } } }
        TextField(store.t("note"), text: $note).padding(12).background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12)).onChange(of: note) { _, new in if new.count > 500 { note = String(new.prefix(500)) } }
        HStack(spacing:12) {
            MenuIcon(symbol:"mappin.and.ellipse",color:.teal)
            TextField(store.l("Place or store (optional)","Konum veya mağaza (isteğe bağlı)"),text:$location)
                .onChange(of:location) { _,value in if value.count > 120 { location = String(value.prefix(120)) } }
        }.padding(12).background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:12))
        TextField(store.l("Tags (comma separated)","Etiketler (virgülle ayır)"),text:$tags)
        DatePicker(store.t("date"), selection: $date, in: ...Date(), displayedComponents: .date)
        DisclosureGroup(store.l("Receipt & scan","Fiş ve tarama")) {
            PhotosPicker(selection:$photo,matching:.images) { Label(store.l("Choose photo","Fotoğraf seç"),systemImage:"photo") }
            Button { attach = true } label: { Label(store.l("Attach PDF or image","PDF veya görsel ekle"),systemImage:"paperclip") }
            if let receipt {
                Text(receipt.name).font(.caption)
                if let img = UIImage(data:receipt.data) { Image(uiImage:img).resizable().scaledToFit().frame(maxHeight:160); Button(store.l("Scan receipt","Fişi tara")) { scan(receipt.data) } }
                Button(store.l("Preview file","Dosyayı önizle")) { previewURL = try? ReceiptPreview.write(receipt) }
                Button(store.t("delete"),role:.destructive) { self.receipt = nil; scanText = ""; scanAmount = ""; scanDate = nil }
            }
            if !scanText.isEmpty { Text(scanText).font(.caption).textSelection(.enabled); if !scanAmount.isEmpty { Button(store.l("Use detected amount","Algılanan tutarı kullan") + ": " + scanAmount) { amount = scanAmount } }; if let scanDate { Button(store.l("Use detected date","Algılanan tarihi kullan") + ": " + store.date(scanDate)) { date = min(scanDate,Date()) } } }
        }
        if draft.entry == nil && kind == .expense {
            Toggle(store.l("Split expense","Harcamayı böl"),isOn:$split)
            if split { TextField(store.l("Second category amount","İkinci kategori tutarı"),text:$splitAmount).keyboardType(.decimalPad); Picker(store.l("Second category","İkinci kategori"),selection:$splitCategory) { ForEach(Category.allCases) { Text(store.t($0.rawValue)).tag($0) } } }
        }
        Button { favoritePicker = true } label: { Label(store.l("Use favorite","Favori kullan"),systemImage:"star") }
        if let entry = draft.entry, !draft.isCopy {
            Button { store.changeExtras { ex in var fav = ex.favorites ?? []; var copy = entry; copy.receipt = nil; fav.append(FavoriteEntry(entry:copy)); ex.favorites = fav } } label: { Label(store.l("Save as favorite","Favorilere ekle"),systemImage:"star") }
            Button { copied = entry; date = Date(); refund = false } label: { Label(store.l("Duplicate transaction","İşlemi kopyala"),systemImage:"plus.square.on.square") }
            if copied != nil { Text(store.l("Saving creates a new transaction.","Kaydetmek yeni işlem oluşturur.")).font(.caption) }
            if store.ledger.refundable(entry.id) > 0 && copied == nil {
                Toggle(store.l("Record refund","İade kaydet"),isOn:$refund)
                if refund { TextField(store.l("Refund amount","İade tutarı"),text:$refundAmount).keyboardType(.decimalPad); Button(store.l("Save refund","İadeyi kaydet")) { saveRefund(entry) } }
            }
        }
        Button { save() } label: { Label(store.t("save"), systemImage: "checkmark").frame(maxWidth: .infinity).padding(7) }.modifier(NativeActionStyle()).controlSize(.large).disabled(!validEntry)
        if let entry = draft.entry, !draft.isCopy { Button(role: .destructive) { store.remove(entry); if store.deleted?.id == entry.id { dismiss() } } label: { Text(store.t("delete")).frame(maxWidth: .infinity) }.padding(.top, 6) }
    }.padding(20) }.scrollDismissesKeyboard(.interactively).navigationTitle(store.t(draft.entry == nil || draft.isCopy ? "newEntry" : "editEntry")).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("cancel")) { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button(store.t("save")) { save() }.disabled(!validEntry).fontWeight(.semibold) }; ToolbarItemGroup(placement: .keyboard) { Spacer(); Button(store.t("done")) { focus = false } } }.sheet(isPresented: $calculator) { CalculatorPanel(amount: $amount) }
        .sheet(isPresented:$favoritePicker) { FavoritesView { item in load(item); copied = item; date = Date(); favoritePicker = false } }
        .fileImporter(isPresented:$attach,allowedContentTypes:[.pdf,.image]) { result in
            do { let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }; let data = try Data(contentsOf:url); guard data.count <= 2_000_000 else { actionError = true; return }; receipt = ReceiptFile(name:url.lastPathComponent,data:data) } catch { actionError = true }
        }
        .onChange(of:photo) { _, item in Task { @MainActor in if let item, let data = try? await item.loadTransferable(type:Data.self), let image = UIImage(data:data), let jpg = ReceiptPreview.compress(image) { receipt = ReceiptFile(name:"Receipt.jpg",data:jpg) } else { actionError = true } } }
        .quickLookPreview($previewURL)
        .alert(store.l("Unable to complete action","İşlem tamamlanamadı"),isPresented:$actionError) { Button(store.t("ok")) {} } message: { Text(store.l("Check the amount or file size (2 MB maximum).","Tutarı veya dosya boyutunu kontrol et (en fazla 2 MB).")) }.onAppear { if let e = draft.entry { if draft.isCopy { copied = e }; amount = NSDecimalNumber(decimal: e.amount).stringValue.replacingOccurrences(of: ".", with: store.locale.decimalSeparator ?? "."); note = e.note; location = e.location ?? ""; category = e.category; kind = e.kind; date = draft.isCopy ? Date() : e.date; wallet = e.walletID; customID = e.customCategoryID; tags = (e.tags ?? []).joined(separator:", "); receipt = draft.isCopy ? nil : e.receipt } else { focus = true } } } }
    var validEntry: Bool {
        guard let v = value, Money.valid(v) else { return false }
        if copied == nil, let originalID = draft.entry?.refundOf, let old = draft.entry { if kind != .income || v > store.ledger.refundable(originalID) + old.amount { return false } }
        if split && kind == .expense && draft.entry == nil { guard let part = Money.parse(splitAmount,locale:store.locale), part > 0, part < v else { return false } }
        return true
    }
    func load(_ entry: Entry) {
        amount = NSDecimalNumber(decimal:entry.amount).stringValue.replacingOccurrences(of:".",with:store.locale.decimalSeparator ?? ".")
        note = entry.note; location = entry.location ?? ""; category = entry.category; kind = entry.kind; wallet = entry.walletID; customID = entry.customCategoryID; tags = (entry.tags ?? []).joined(separator:", "); receipt = nil
    }
    func saveRefund(_ original: Entry) {
        guard let amount = Money.parse(refundAmount,locale:store.locale), Money.valid(amount), amount <= store.ledger.refundable(original.id) else { actionError = true; return }
        var r = Entry(amount:amount,category:original.category,note:store.l("Refund","İade") + " · " + String(original.note.prefix(450)),kind:.income,walletID:original.walletID)
        r.refundOf = original.id; r.customCategoryID = original.customCategoryID; r.location = original.location
        if store.upsert(r) { store.successFeedback(); onSaved(); dismiss() }
    }
    func scan(_ data: Data) {
        guard let img = UIImage(data:data)?.cgImage else { actionError = true; return }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        do {
            try VNImageRequestHandler(cgImage:img,options:[:]).perform([request])
            let lines = (request.results ?? []).compactMap {$0.topCandidates(1).first?.string}
            scanText = lines.joined(separator:"\n")
            let preferred = lines.filter { let line = $0.lowercased(); return line.contains("total") || line.contains("toplam") }
            let source = preferred.isEmpty ? lines : preferred
            let regex = try NSRegularExpression(pattern:#"\d+[.,]\d{2}\b"#)
            let candidates = source.flatMap { line in regex.matches(in:line,range:NSRange(line.startIndex...,in:line)).compactMap { Range($0.range,in:line).map { String(line[$0]) } } }
            scanAmount = candidates.last?.replacingOccurrences(of:",",with:".").replacingOccurrences(of:".",with:store.locale.decimalSeparator ?? ".") ?? ""
            let detector = try NSDataDetector(types:NSTextCheckingResult.CheckingType.date.rawValue)
            scanDate = detector.firstMatch(in:scanText,range:NSRange(scanText.startIndex...,in:scanText))?.date
        } catch { actionError = true }
    }
    func save() {
        guard validEntry, let value else { return }
        let old = draft.entry
        var entry = Entry(id: copied != nil ? UUID() : old?.id ?? UUID(), amount:value,category:kind == .income ? .other : category,note:note.trimmingCharacters(in:.whitespacesAndNewlines),date:date,kind:kind,walletID:wallet,planID:copied == nil ? old?.planID : nil)
        entry.customCategoryID = kind == .expense ? customID : nil
        entry.tags = Array(Set(tags.split(separator:",").map {String($0.trimmingCharacters(in:.whitespacesAndNewlines).prefix(50))}.filter {!$0.isEmpty})).sorted().prefix(20).map {$0}
        let place = String(location.trimmingCharacters(in:.whitespacesAndNewlines).prefix(120)); entry.location = place.isEmpty ? nil : place
        entry.receipt = receipt; entry.refundOf = copied == nil ? old?.refundOf : nil
        if split && kind == .expense && old == nil, let part = Money.parse(splitAmount,locale:store.locale) {
            var next = store.ledger; entry.amount = value-part
            var second = Entry(amount:part,category:splitCategory,note:entry.note,date:date,kind:kind,walletID:wallet); second.tags = entry.tags; second.location = entry.location
            next.entries += [entry,second]; if store.save(next) { store.successFeedback(); onSaved(); dismiss() }
        } else if store.upsert(entry) { store.successFeedback(); onSaved(); dismiss() }
    }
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
    @State private var exporting = false
    @State private var document = ExportDocument()
    @State private var exportType: UTType = .json
    @State private var confirmErase = false
    @State private var confirmCurrency = false
    @State private var pendingCurrency = ""
    @FocusState private var focus: Bool
    let langs = [("system","system"),("en","English"),("tr","Türkçe"),("de","Deutsch"),("fr","Français"),("es","Español"),("it","Italiano"),("pt","Português"),("ru","Русский"),("zh-Hans","简体中文"),("ja","日本語"),("ko","한국어"),("ar","العربية")]
    var body: some View { Form {
        Section(store.t("budget")) {
            HStack { Text(store.t("monthlyBudget")); Spacer(); TextField("0", text: $budget).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($focus).frame(minWidth: 70).accessibilityLabel(store.t("monthlyBudget")); Text(store.ledger.settings.currency).foregroundStyle(.secondary) }
            Button { if let v = Money.parse(budget, locale: store.locale) { store.settings { $0.budget = v }; focus = false } } label: { MenuTile(title:store.t("saveBudget"),symbol:"checkmark",color:store.accent) }.disabled(Money.parse(budget, locale: store.locale) == nil)
            Picker(store.t("cycleDay"), selection: Binding(get: { store.ledger.settings.cycleDay }, set: { v in store.settings { $0.cycleDay = v } })) { ForEach(1...31, id: \.self) { Text($0.formatted(.number.locale(store.locale))).tag($0) } }
            Picker(store.t("currency"), selection: Binding(get: { store.ledger.settings.currency }, set: { v in pendingCurrency = v; confirmCurrency = true })) { ForEach(Locale.commonISOCurrencyCodes.sorted(), id: \.self) { Text($0).tag($0) } }
        }
        Section(store.t("appearance")) { Picker(selection: Binding(get: { store.ledger.settings.theme }, set: { v in store.settings { $0.theme = v } })) { ForEach(["system","light","dark"], id: \.self) { Text(store.t($0)).tag($0) } } label: { MenuTile(title:store.t("theme"),symbol:"circle.lefthalf.filled",color:.indigo) }; Picker(selection: Binding(get: { store.ledger.settings.language }, set: { v in store.settings { $0.language = v }; refreshBudget() })) { ForEach(langs, id: \.0) { lang in Text(lang.0 == "system" ? store.t("system") : lang.1).tag(lang.0) } } label: { MenuTile(title:store.t("language"),symbol:"globe",color:.blue) } }

        
        Section(store.l("Personalization", "Kişiselleştirme")) {
            ColorPalettePicker(title:store.l("Accent color","Vurgu rengi"),keys:["green","blue","purple","orange","pink","ocean","midnight","sunset","lavender"],selection:Binding(get:{store.ledger.options.accent},set:{v in store.changeExtras {$0.accent = v}}),isTheme:true)
            Toggle(isOn:Binding(get:{store.haptics},set:{v in store.changeExtras {$0.haptics = v}; store.selectionFeedback()})) { MenuTile(title:store.l("Haptic feedback","Dokunsal geri bildirim"),symbol:"waveform",color:.purple) }
            Toggle(isOn:Binding(get:{store.ledger.options.showRecent},set:{v in store.changeExtras {$0.showRecent = v}})) { MenuTile(title:store.l("Recent transactions","Son işlemler"),symbol:"clock",color:.blue) }
            Toggle(isOn:Binding(get:{store.ledger.options.showPrivacy},set:{v in store.changeExtras {$0.showPrivacy = v}})) { MenuTile(title:store.l("Privacy note","Gizlilik notu"),symbol:"lock.shield",color:.teal) }
        }
        Section(store.t("privacy")) { NavigationLink { SecuritySettings() } label: { MenuTile(title:store.l("App lock & notifications","Uygulama kilidi ve bildirimler"),symbol:"lock.shield",color:.blue) }; NavigationLink { BackupReminderView() } label: { MenuTile(title:store.l("Backup reminder","Yedekleme hatırlatıcısı"),symbol:"bell.badge",color:.orange) } }
        Section(store.l("Tools","Araçlar")) {
            NavigationLink { CustomCategoriesView() } label: { MenuTile(title:store.l("Custom categories","Özel kategoriler"),symbol:"tag",color:.orange) }
            NavigationLink { FavoritesView(select:nil) } label: { MenuTile(title:store.l("Favorites","Favoriler"),symbol:"star",color:.yellow) }
            NavigationLink { TrashView() } label: { MenuTile(title:store.l("Recently deleted","Son silinenler"),symbol:"trash",color:.red) }
        }
        Section { Button { export(.json) } label: { MenuTile(title:store.t("exportJSON"),symbol:"square.and.arrow.up",color:.blue) }; Button { export(.commaSeparatedText) } label: { MenuTile(title:store.t("exportCSV"),symbol:"tablecells",color:.green) }; NavigationLink { BackupImportView() } label: { MenuTile(title:store.t("import"),symbol:"square.and.arrow.down",color:.purple) }; NavigationLink { SnapshotsView() } label: { MenuTile(title:store.l("Local backups","Yerel yedekler"),symbol:"externaldrive",color:.blue) }; Button(role:.destructive) { confirmErase = true } label: { MenuTile(title:store.t("erase"),symbol:"trash",color:.red,destructive:true) } } header: { Text(store.t("data")) } footer: { Text(store.t("transferDetail")) }
        Section(store.l("Support", "Destek")) {
            NavigationLink { LogletHelp() } label: { MenuTile(title:store.l("Help and guide","Yardım ve rehber"),symbol:"questionmark.circle",color:.teal) }
            Link(destination: URL(string: "https://github.com/2xytalha/Loglet/issues/new")!) { MenuTile(title:store.l("Feedback and bugs","Geri bildirim ve hatalar"),symbol:"bubble.left.and.bubble.right",color:.teal) }
        }
        Section(store.t("about")) { NavigationLink { UpdatesView() } label: { MenuTile(title:store.l("Check for updates","Güncelleme kontrolü"),symbol:"arrow.triangle.2.circlepath",color:.blue) }; NavigationLink { VersionHistory() } label: { MenuTile(title:store.l("Version history","Sürüm geçmişi"),symbol:"clock.arrow.circlepath",color:.purple) }; NavigationLink { LogletDeveloper() } label: { HStack { MenuTile(title:store.l("Developer","Geliştirici"),symbol:"person.crop.circle",color:.indigo); Text("Talha Ateş").font(.subheadline).foregroundStyle(.secondary) } }; HStack { MenuTile(title:"Loglet",symbol:"info.circle",color:.gray); Text(Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "1.0").font(.subheadline).foregroundStyle(.secondary) }; Text(store.l("No ads. No subscriptions. Just code.","Reklam yok. Abonelik yok. Sadece kod.")).font(.footnote).foregroundStyle(.secondary) }
    }.navigationTitle(store.t("settings")).onAppear { refreshBudget() }.fileExporter(isPresented: $exporting, document: document, contentType: exportType, defaultFilename: "Loglet-\(String(Date().ISO8601Format().prefix(10))).\(exportType == .json ? "json" : "csv")") { if case .failure = $0 { store.error = true } }
    .alert(store.t("erase"), isPresented: $confirmErase) { Button(store.t("cancel"), role: .cancel) {}; Button(store.t("erase"), role: .destructive) { var next = Ledger(); next.settings = store.ledger.settings; if store.save(next) { store.deleted = nil; LocalSnapshots.clear() } } } message: { Text(store.t("eraseDetail")) }
    .alert(store.t("currency"), isPresented: $confirmCurrency) { Button(store.t("cancel"), role: .cancel) {}; Button(store.t("continue")) { store.settings { $0.currency = pendingCurrency } } } message: { Text(store.t("currencyDetail")) }
    }
    func refreshBudget() { budget = NSDecimalNumber(decimal: store.ledger.settings.budget).stringValue.replacingOccurrences(of: ".", with: store.locale.decimalSeparator ?? ".") }
    func export(_ type: UTType) { do { exportType = type; document = ExportDocument(data: type == .json ? try Transfer.json(store.ledger) : Transfer.csv(store.ledger.entries)); exporting = true } catch { store.error = true } }
}


// The file picker has no competing alert. A successfully decoded backup stays in
// this dedicated preview until the user explicitly applies it.
struct BackupImportView: View {
    @EnvironmentObject var store: Store
    @State private var picking = false
    @State private var loading = false
    @State private var pending: ImportedBackup?
    @State private var filename = ""
    @State private var failure = false
    @State private var completed = false

    var body: some View {
        List {
            Section {
                Button { picking = true } label: { MenuTile(title:store.t("import"),symbol:"doc.badge.plus",color:.blue) }.disabled(loading)
                Text(store.t("transferDetail")).font(.footnote).foregroundStyle(.secondary)
                if loading { ProgressView().frame(maxWidth:.infinity) }
                if failure { Label(store.t("errorDetail"),systemImage:"exclamationmark.triangle").foregroundStyle(.red).font(.subheadline) }
                if completed { Label(store.t("done"),systemImage:"checkmark.circle.fill").foregroundStyle(.green) }
            }
            if let pending {
                Section {
                    MenuTile(title:filename,symbol:"doc.text",color:.blue)
                    switch pending {
                    case .ledger(let ledger):
                        LabeledContent(store.l("Transactions","İşlemler"),value:String(ledger.entries.count))
                        LabeledContent(store.t("monthlyBudget"),value:ledger.settings.budget.formatted(.currency(code:ledger.settings.currency).locale(store.locale)))
                        Text(store.t("restoreDetail")).font(.footnote).foregroundStyle(.secondary)
                        Button { apply(pending) } label: { MenuTile(title:store.t("restore"),symbol:"arrow.counterclockwise",color:.orange) }.buttonStyle(.plain)
                    case .transactions(let entries):
                        let ids = Set(store.ledger.entries.map(\.id))
                        LabeledContent(store.l("Transactions","İşlemler"),value:String(entries.filter {!ids.contains($0.id)}.count))
                        Text(store.t("transferDetail")).font(.footnote).foregroundStyle(.secondary)
                        Button { apply(pending) } label: { MenuTile(title:store.t("import"),symbol:"square.and.arrow.down",color:.blue) }.buttonStyle(.plain)
                    }
                    Button(store.t("cancel"),role:.cancel) { self.pending = nil }
                }
            }
        }.navigationTitle(store.t("restore"))
        .sheet(isPresented:$picking) {
            BackupDocumentPicker(onPick: { url in
                picking = false
                load(url)
            }, onCancel: { picking = false })
            .ignoresSafeArea()
        }
    }
    func load(_ url: URL) {
        pending = nil; failure = false; completed = false; loading = true
        filename = url.lastPathComponent
        Task { @MainActor in
            defer { loading = false }
            do {
                let data = try await Task.detached(priority:.userInitiated) { try BackupFileReader.read(url) }.value
                pending = try Transfer.decodeBackup(data)
            } catch { failure = true }
        }
    }
    func apply(_ backup: ImportedBackup) {
        let success: Bool
        switch backup {
        case .ledger(let ledger): success = store.restore(ledger)
        case .transactions(let entries): success = store.merge(entries)
        }
        if success { pending = nil; completed = true; failure = false; store.successFeedback() }
        else { failure = true }
    }
}
enum BackupFileReader {
    static func read(_ url: URL) throws -> Data {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        var coordinatorError: NSError?
        var output: Result<Data,Error>?
        NSFileCoordinator().coordinate(readingItemAt:url,options:[],error:&coordinatorError) { coordinatedURL in
            output = Result { try Data(contentsOf:coordinatedURL) }
        }
        if let coordinatorError { throw coordinatorError }
        guard let output else { throw CocoaError(.fileReadUnknown) }
        return try output.get()
    }
}


// UIKit import-as-copy accepts generic file-provider items, including backups
// whose providers do not advertise a JSON/CSV uniform type identifier.
struct BackupDocumentPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void
    let onCancel: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(parent:self) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes:[.item],asCopy:true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {
        context.coordinator.parent = self
    }
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: BackupDocumentPicker
        init(parent: BackupDocumentPicker) { self.parent = parent }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { parent.onCancel(); return }
            parent.onPick(url)
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { parent.onCancel() }
    }
}
