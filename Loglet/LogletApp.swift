import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import Charts
import UIKit
import LocalAuthentication
import UserNotifications

@Model final class SavedLedger {
    var payload: Data
    init(payload: Data) { self.payload = payload }
}
@MainActor final class Store: ObservableObject {
    @Published private(set) var ledger = Ledger()
    @Published var error = false
    @Published var deleted: Entry?
    private let context: ModelContext
    private var record: SavedLedger?
    init(context: ModelContext) {
        self.context = context
        do { let records = try context.fetch(FetchDescriptor<SavedLedger>()); record = records.first; if let record { ledger = try Transfer.decodeJSON(record.payload) } } catch { self.error = true; self.readOnly = true }
    }
    private var readOnly = false
    @discardableResult func save(_ new: Ledger) -> Bool {
        guard !readOnly else { error = true; return false }
        do { let validated = try new.validated(); let data = try Transfer.json(validated); if let record { record.payload = data } else { let item = SavedLedger(payload: data); context.insert(item); record = item }; try context.save(); ledger = validated; LocalSnapshots.writeDaily(validated); refreshWeeklyNotification(); return true }
        catch { context.rollback(); record = try? context.fetch(FetchDescriptor<SavedLedger>()).first; self.error = true; return false }
    }
    func changeExtras(_ change: (inout BudgetExtras) -> Void) { var next = ledger; var ex = next.options; change(&ex); next.extras = ex; save(next) }
    func refreshPlans() { var next = ledger; next.postDue(); if next != ledger { save(next) } }
    func settings(_ change: (inout BudgetSettings) -> Void) { var next = ledger; change(&next.settings); save(next) }
    func upsert(_ entry: Entry) -> Bool { var next = ledger; if let i = next.entries.firstIndex(where: {$0.id == entry.id}) { next.entries[i] = entry } else { next.entries.append(entry) }; let before = Summary(ledger: ledger).available
        let result = save(next)
        if result && UserDefaults.standard.bool(forKey: "budgetWarnings") && before >= 0 && Summary(ledger: next).available < 0 {
            let content = UNMutableNotificationContent(); content.title = l("Budget limit reached", "Bütçe limiti aşıldı"); content.body = l("Review your spending in Loglet.", "Loglet'te harcamalarını gözden geçir."); content.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "loglet-limit", content: content, trigger: nil))
        }
        return result }
    func remove(_ entry: Entry) { var next = ledger; next.trashEntries([entry.id]); if save(next) { deleted = entry } }
    func undo() { if let deleted { var next = ledger; next.restoreEntry(deleted.id); if save(next) { self.deleted = nil } } }
    func bulkRemove(_ ids: Set<UUID>) { var next = ledger; next.trashEntries(ids); save(next) }
    func restoreTrash(_ id: UUID) { var next = ledger; next.restoreEntry(id); save(next) }
    func purgeTrash() { var next = ledger; var ex = next.options; let before = ex.trash; ex.trash = ex.trash?.filter { Date().timeIntervalSince($0.removed) < 30*86400 }; if before != ex.trash { next.extras = ex; save(next) } }
    func refreshWeeklyNotification() {
        guard UserDefaults.standard.bool(forKey:"weeklySummary") else { return }
        let cal = Calendar.current
        let start = cal.date(byAdding:.day,value:-6,to:cal.startOfDay(for:Date())) ?? Date()
        let total = ledger.entries.filter {$0.kind == .expense && $0.date >= start && $0.date <= Date()}.reduce(Decimal.zero) {$0+$1.amount}
        let content = UNMutableNotificationContent()
        content.title = l("Weekly summary","Haftalık özet")
        content.body = l("Last recorded 7-day spending: ","Son kaydedilen 7 günlük harcama: ") + money(total)
        let trigger = UNCalendarNotificationTrigger(dateMatching:DateComponents(hour:18,minute:0,weekday:1),repeats:false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier:"loglet-weekly",content:content,trigger:trigger))
    }
    func categoryName(_ entry: Entry) -> String { if let id = entry.customCategoryID, let cat = ledger.options.customCategories?.first(where: {$0.id == id}) { return cat.name }; return t(entry.category.rawValue) }
    func customCategory(_ entry: Entry) -> CustomCategory? { ledger.options.customCategories?.first { $0.id == entry.customCategoryID } }
    @discardableResult func merge(_ entries: [Entry]) -> Bool {
        var next = ledger; let ids = Set(next.entries.map(\.id))
        next.entries += entries.filter {!ids.contains($0.id)}
        next.settings.onboarded = true
        return save(next)
    }
    // Full restore is explicit. Preserve the current stored bytes before replacing them.
    @discardableResult func restore(_ incoming: Ledger) -> Bool {
        do {
            var next = try incoming.validated()
            next.settings.onboarded = true
            guard !readOnly || record != nil else { error = true; return false }
            if let record { try LocalSnapshots.preserveBeforeRestore(record.payload) }
            let previousReadOnly = readOnly
            readOnly = false
            if save(next) { deleted = nil; return true }
            readOnly = previousReadOnly
            return false
        } catch { self.error = true; return false }
    }
    var language: String { let selected = ledger.settings.language; return selected == "system" ? (Bundle.main.preferredLocalizations.first ?? "en") : selected }
    var direction: LayoutDirection { Locale.Language(identifier: language).characterDirection == .rightToLeft ? .rightToLeft : .leftToRight }
    var haptics: Bool { ledger.options.haptics ?? true }
    func selectionFeedback() { if haptics { UISelectionFeedbackGenerator().selectionChanged() } }
    func successFeedback() { if haptics { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    var locale: Locale { ledger.settings.language == "system" ? .current : Locale(identifier: language) }
    func t(_ key: String) -> String { let bundle = Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main; return bundle.localizedString(forKey: key, value: nil, table: nil) }
    func l(_ en: String, _ tr: String) -> String { if language == "tr" { return tr }; let translated = t(en); return translated == en ? en : translated }
    var accent: Color { themeColors(ledger.options.accent).accent }
    func money(_ amount: Decimal) -> String { amount.formatted(.currency(code: ledger.settings.currency).locale(locale)) }
    func date(_ date: Date) -> String { date.formatted(.dateTime.day().month(.abbreviated).locale(locale)) }
}
@main struct LogletApp: App {
    private let container: ModelContainer?
    init() { let config = ModelConfiguration(isStoredInMemoryOnly: false, cloudKitDatabase: .none); container = try? ModelContainer(for: SavedLedger.self, configurations: config) }
    var body: some Scene { WindowGroup { if let container { LaunchView(context: container.mainContext).modelContainer(container) } else { ContentUnavailableView(String(localized: "storageUnavailable"), systemImage: "externaldrive.badge.exclamationmark", description: Text(String(localized: "storageDetail"))) } } }
}
struct LaunchView: View {
    @StateObject private var store: Store
    init(context: ModelContext) { _store = StateObject(wrappedValue: Store(context: context)) }
    var body: some View { PrivacyGate { RootView().id(store.language).environment(\.locale, store.locale).environment(\.layoutDirection, store.direction) }.environmentObject(store).environment(\.locale, store.locale).environment(\.layoutDirection, store.direction).preferredColorScheme(store.ledger.settings.theme == "dark" ? .dark : store.ledger.settings.theme == "light" ? .light : nil).tint(store.accent).alert(store.t("error"), isPresented: $store.error) { Button(store.t("ok"), role: .cancel) {} } message: { Text(store.t("errorDetail")) } }
}
enum Palette {
    static let accent = Color(uiColor: UIColor { traits in traits.userInterfaceStyle == .dark ? UIColor(red: 0.46, green: 0.82, blue: 0.61, alpha: 1) : UIColor(red: 0.13, green: 0.43, blue: 0.31, alpha: 1) })
    static let mint = Color(red: 0.78, green: 0.95, blue: 0.80)
    static let ink = Color(red: 0.07, green: 0.19, blue: 0.14)
    static func color(_ c: Category) -> Color { switch c { case .food: return .orange; case .groceries: return .green; case .transport: return .blue; case .bills: return .indigo; case .fun: return .pink; case .shopping: return .purple; case .health: return .red; case .other: return .gray } }
}
struct RootView: View {
    @EnvironmentObject var store: Store
    @State private var editor: EntryDraft?
    @State private var hidden = false
    @State private var savedInEditor = false
    @State private var feedbackID: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    var body: some View {
        Group { if store.ledger.settings.onboarded {
            TabView {
                NavigationStack { Dashboard(hidden: $hidden, add: { editor = EntryDraft() }, edit: { editor = EntryDraft(entry: $0) }, quick: { editor = EntryDraft(entry: $0, isCopy: true) }) }.tabItem { Label(store.t("home"), systemImage: "house") }
                NavigationStack { History(edit: { editor = EntryDraft(entry: $0) }, add: { editor = EntryDraft() }, hidden: hidden) }.tabItem { Label(store.t("history"), systemImage: "list.bullet.rectangle") }
                NavigationStack { Reports(hidden: hidden) }.tabItem { Label(store.t("reports"), systemImage: "chart.bar.xaxis") }
                NavigationStack { FinanceHub() }.tabItem { Label(store.l("Plan", "Plan"), systemImage: "wallet.bifold") }
                NavigationStack { SettingsView() }.tabItem { Label(store.t("settings"), systemImage: "gearshape") }
            }.safeAreaInset(edge: .bottom) { if store.deleted != nil { HStack { Text(store.t("deleted")); Spacer(); Button(store.t("undo")) { store.undo() }.fontWeight(.semibold); Button { store.deleted = nil } label: { Image(systemName: "xmark").padding(6) }.accessibilityLabel(store.t("close")) }.font(.subheadline).padding(12).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14)).padding(.horizontal) } }
            .overlay(alignment:.top) {
                if feedbackID != nil {
                    MotionSuccessPill(title:store.l("Transaction saved","İşlem kaydedildi"),accent:store.accent)
                        .padding(.top,6)
                        .transition(reduceMotion ? .identity : .opacity.combined(with:.offset(y:-8)))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .task(id:feedbackID) {
                guard let current = feedbackID else { return }
                do { try await Task.sleep(for:.seconds(1.65)) } catch { return }
                if feedbackID == current { withAnimation(reduceMotion ? nil : LogletMotion.soft) { feedbackID = nil } }
            }
            .sheet(item:$editor,onDismiss:editorDidDismiss) { draft in
                EntryEditor(draft:draft,onSaved:{ savedInEditor = true })
                    .environment(\.locale,store.locale).environment(\.layoutDirection,store.direction)
            }
        } else { Onboarding() } }.onAppear { store.refreshPlans(); store.purgeTrash(); store.refreshWeeklyNotification() }.onChange(of: phase) { _, value in if value == .active { store.refreshPlans(); store.purgeTrash(); store.refreshWeeklyNotification() } }
    }
    private func editorDidDismiss() {
        guard savedInEditor else { return }
        savedInEditor = false
        withAnimation(reduceMotion ? nil : LogletMotion.soft) { feedbackID = UUID() }
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification:.announcement,argument:store.l("Transaction saved","İşlem kaydedildi")) }
    }
}
struct Onboarding: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var amount = ""
    @State private var step = 0
    @State private var appeared = false
    @State private var restoring = false
    @FocusState private var focused: Bool
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:24) {
                HStack {
                    Image("BrandMark").resizable().frame(width:52,height:52).clipShape(RoundedRectangle(cornerRadius:15)).accessibilityHidden(true)
                    Text("Loglet").font(.title2.bold())
                    Spacer()
                    Text("\(step+1) / 2").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                MotionPagination(step:step,count:2,accent:store.accent).frame(maxWidth:.infinity,alignment:.leading)
                if step == 0 {
                    VStack(alignment:.leading,spacing:16) {
                        Image(systemName:"wallet.bifold.fill").font(.system(size:44,weight:.medium)).foregroundStyle(.white)
                        Text(store.t("welcome")).font(.largeTitle.bold()).foregroundStyle(.white)
                        Text(store.t("welcomeDetail")).font(.body).foregroundStyle(.white.opacity(0.86))
                    }.padding(24).frame(maxWidth:.infinity,alignment:.leading).background(LinearGradient(colors:[themeColors(store.ledger.options.accent).start,themeColors(store.ledger.options.accent).end],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:26))
                    VStack(spacing:14) {
                        MenuTile(title:store.t("addExpense"),symbol:"plus.circle.fill",color:.orange)
                        MenuTile(title:store.t("reports"),symbol:"chart.bar.xaxis",color:.purple)
                        MenuTile(title:store.t("privateNote"),symbol:"lock.shield",color:.teal)
                    }.padding(18).background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:22))
                    Button { advance(1) } label: { Label(store.t("continue"),systemImage:"arrow.forward").frame(maxWidth:.infinity).padding(8) }.modifier(NativeActionStyle()).controlSize(.large)
                    Button { restoring = true } label: { MenuTile(title:store.t("restore"),symbol:"square.and.arrow.down",color:.blue) }.buttonStyle(.plain)
                } else {
                    VStack(alignment:.leading,spacing:14) {
                        Text(store.t("monthlyBudget")).font(.largeTitle.bold())
                        Text(store.l("Set a starting budget. You can change it anytime.","Başlangıç bütçeni belirle. Dilediğin zaman değiştirebilirsin.")).foregroundStyle(.secondary)
                        HStack {
                            Text(store.ledger.settings.currency).font(.headline).foregroundStyle(.secondary)
                            TextField("0",text:$amount).keyboardType(.decimalPad).font(.system(size:42,weight:.semibold,design:.rounded)).minimumScaleFactor(0.5).focused($focused).accessibilityLabel(store.t("monthlyBudget"))
                        }.padding(20).background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:20))
                        Picker(selection:Binding(get:{store.ledger.settings.cycleDay},set:{v in store.settings {$0.cycleDay = v}})) {
                            ForEach(1...31,id:\.self) { day in Text(day.formatted(.number.locale(store.locale))).tag(day) }
                        } label: { MenuTile(title:store.t("cycleDay"),symbol:"calendar",color:.blue) }
                        .padding(12).background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:16))
                        Button {
                            guard let value = Money.parse(amount,locale:store.locale) else {return}
                            var next = store.ledger; next.settings.budget = value; next.settings.onboarded = true
                            if store.save(next) { focused = false; store.successFeedback() }
                        } label: { Label(store.t("start"),systemImage:"arrow.forward").frame(maxWidth:.infinity).padding(8) }.modifier(NativeActionStyle()).controlSize(.large).disabled(Money.parse(amount,locale:store.locale) == nil)
                        Button(store.t("previous")) { focused = false; advance(0) }.frame(maxWidth:.infinity)
                    }
                }
            }.padding(24).padding(.top,12).frame(maxWidth:560).frame(maxWidth:.infinity)
            .opacity(reduceMotion || appeared ? 1 : 0).offset(y:reduceMotion || appeared ? 0 : 10)
        }.background(Color(uiColor:.systemGroupedBackground)).scrollDismissesKeyboard(.interactively)
        .onAppear { withAnimation(reduceMotion ? nil : LogletMotion.soft) { appeared = true } }
        .sheet(isPresented:$restoring) { NavigationStack { BackupImportView().toolbar { ToolbarItem(placement:.cancellationAction) { Button(store.t("close")) { restoring = false } } } } }
    }
    func advance(_ target:Int) { withAnimation(reduceMotion ? nil : LogletMotion.soft) { step = target }; store.selectionFeedback() }
}

struct Dashboard: View {
    @EnvironmentObject var store: Store
    @Binding var hidden: Bool
    let add: () -> Void
    let edit: (Entry) -> Void
    let quick: (Entry) -> Void
    var body: some View {
        TimelineView(.periodic(from:.now,by:60)) { tick in
            let s = Summary(ledger:store.ledger,date:tick.date)
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    BudgetHero(summary:s,date:tick.date,hidden:hidden).modifier(MotionArrival())
                    HStack(spacing:12) {
                        DashboardMetric(title:store.t("spent"),value:hidden ? "••••" : store.money(s.spent),icon:"arrow.up.right",color:.orange)
                        DashboardMetric(title:store.t("daily"),value:hidden ? "••••" : store.money(s.daily(from:tick.date)),icon:"calendar.day.timeline.left",color:store.accent)
                    }.modifier(MotionArrival(delay:0.035))
                    Button(action:add) { Label(store.t("addExpense"),systemImage:"plus.circle.fill").font(.headline).frame(maxWidth:.infinity).padding(8) }.modifier(NativeActionStyle()).controlSize(.large)
                    if !hidden {
                        QuickPanel(quick:quick)
                        VStack(alignment:.leading,spacing:12) {
                            Text(store.l("Spending this week","Son 7 gün")).font(.headline)
                            SpendingBars(entries:store.ledger.entries,start:Calendar.current.date(byAdding:.day,value:-6,to:Calendar.current.startOfDay(for:tick.date)) ?? tick.date,days:7)
                        }.padding(16).background(.background,in:RoundedRectangle(cornerRadius:20))
                        SavingsTips(summary:s)
                        NoSpendCard()
                    }
                    if store.ledger.options.showRecent {
                        HStack { Text(store.t("recent")).font(.title2.bold()); Spacer(); Text(String(s.entries.count)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary) }
                        if s.entries.isEmpty { EmptyLedger(add:add) }
                        else { VStack(spacing:0) { ForEach(Array(s.entries.prefix(6))) { e in
                            Button { edit(e) } label: { EntryRow(entry:e,hidden:hidden) }.buttonStyle(.plain)
                            if e.id != s.entries.prefix(6).last?.id { Divider().padding(.leading,56) }
                        } }.padding(.horizontal,14).background(.background,in:RoundedRectangle(cornerRadius:20)) }
                    }
                    if store.ledger.options.showPrivacy { Label(store.t("privateNote"),systemImage:"lock.shield").font(.footnote).foregroundStyle(.secondary) }
                }.padding(16)
            }.background(Color(uiColor:.systemGroupedBackground))
        }.navigationTitle("Loglet").toolbar { ToolbarItem(placement:.topBarTrailing) { Button { hidden.toggle() } label: { Image(systemName:hidden ? "eye.slash" : "eye") }.accessibilityLabel(store.t(hidden ? "show":"hide")) } }
    }
}
struct EmptyLedger: View { @EnvironmentObject var store: Store; let add: () -> Void; var body: some View { VStack(spacing: 10) { Image(systemName: "tray").font(.system(size: 30)).foregroundStyle(.secondary); Text(store.t("empty")).font(.headline); Text(store.t("emptyDetail")).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center); Button(store.t("addExpense"), action: add).buttonStyle(.bordered) }.frame(maxWidth: .infinity).padding(26).background(.background, in: RoundedRectangle(cornerRadius: 20)) } }
struct EntryRow: View {
    @EnvironmentObject var store: Store
    let entry: Entry; let hidden: Bool
    var body: some View { HStack(spacing: 12) { let color = entry.kind == .income ? Palette.accent : (store.customCategory(entry).map { categoryTint($0.color) } ?? Palette.color(entry.category)); Image(systemName: entry.kind == .income ? "arrow.down.left" : (store.customCategory(entry)?.symbol ?? entry.category.symbol)).font(.system(size: 18, weight: .medium)).foregroundStyle(color).frame(width: 44, height: 44).background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14)); VStack(alignment: .leading, spacing: 4) { Text(entry.note.isEmpty ? (entry.kind == .income ? store.t("income") : store.categoryName(entry)) : entry.note).font(.subheadline.weight(.semibold)).lineLimit(1); Text((entry.kind == .income ? store.t("income") : store.categoryName(entry)) + " · " + store.date(entry.date) + ((entry.tags ?? []).isEmpty ? "" : " · " + (entry.tags ?? []).joined(separator:", "))).font(.caption).foregroundStyle(.secondary); if let place = entry.location, !place.isEmpty { Label(place,systemImage:"mappin.and.ellipse").font(.caption).foregroundStyle(.secondary).lineLimit(1) } }; Spacer(); Text(hidden ? "••••" : (entry.kind == .income ? "+" : "−") + store.money(entry.amount)).font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(entry.kind == .income ? Color.green : Color.primary).minimumScaleFactor(0.6).lineLimit(1) }.padding(.vertical, 9).contentShape(Rectangle()).accessibilityElement(children: .combine) }
}
struct History: View {
    @EnvironmentObject var store: Store
    let edit: (Entry) -> Void; let add: () -> Void; let hidden: Bool
    @State private var search = ""
    @State private var filter = "all"
    @State private var bulk = false
    var entries: [Entry] { store.ledger.entries.filter { e in (filter == "all" || e.kind.rawValue == filter) && (search.isEmpty || e.note.localizedCaseInsensitiveContains(search) || (e.location ?? "").localizedCaseInsensitiveContains(search) || store.categoryName(e).localizedCaseInsensitiveContains(search) || (e.tags ?? []).contains { $0.localizedCaseInsensitiveContains(search) }) }.sorted { $0.date > $1.date } }
    var body: some View { List { Section { Picker(store.t("filter"), selection: $filter) { ForEach(["all","expense","income"], id: \.self) { Text(store.t($0)).tag($0) } }.pickerStyle(.segmented).listRowBackground(Color.clear) }; if entries.isEmpty { Section { EmptyLedger(add: add).listRowBackground(Color.clear) } } else { ForEach(entries) { e in Button { edit(e) } label: { EntryRow(entry: e, hidden: hidden) }.buttonStyle(.plain).swipeActions { Button(role: .destructive) { store.remove(e) } label: { Label(store.t("delete"), systemImage: "trash") } } } } }.navigationTitle(store.t("history")).searchable(text: $search, prompt: store.t("search")).toolbar { ToolbarItem(placement: .topBarTrailing) { Button(action: add) { Image(systemName: "plus") }.accessibilityLabel(store.t("addExpense")) }; ToolbarItem(placement: .topBarLeading) { Button { bulk = true } label: { Image(systemName:"checklist") } } }.sheet(isPresented:$bulk) { BulkEntries(entries:entries) } }
}
struct Reports: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let hidden: Bool
    @State private var date = Date()
    var body: some View { let s = Summary(ledger: store.ledger, date: date); ScrollView { VStack(alignment: .leading, spacing: 20) {
        HStack { Button { date = Calendar.current.date(byAdding: .day, value: -1, to: s.cycle.start) ?? date } label: { Image(systemName: "chevron.backward").frame(width: 44,height:44) }.accessibilityLabel(store.t("previous")); Spacer(); Text(store.date(s.cycle.start) + " – " + store.date(Calendar.current.date(byAdding: .day, value: -1, to: s.cycle.end) ?? s.cycle.end)).font(.headline); Spacer(); Button { date = s.cycle.end } label: { Image(systemName: "chevron.forward").frame(width:44,height:44) }.accessibilityLabel(store.t("next")) }
        VStack(alignment: .leading, spacing: 12) { Text(store.t("spent")).font(.subheadline).foregroundStyle(.secondary); Text(hidden ? "••••" : store.money(s.spent)).font(.largeTitle.bold().monospacedDigit()).contentTransition(hidden || reduceMotion ? .identity : .numericText()).animation(hidden || reduceMotion ? nil : LogletMotion.settle,value:s.spent); if hidden { Label(store.t("hidden"), systemImage: "eye.slash").frame(maxWidth: .infinity).padding(30) } else if s.spent == 0 { Text(store.t("empty")).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(30) } else { SpendingBars(entries:s.entries,start:s.cycle.start,days:days(s.cycle).count).accessibilityLabel(store.t("dailyChart")) } }.padding(18).background(.background, in: RoundedRectangle(cornerRadius: 20))
        if !hidden { VStack(spacing:12) { NavigationLink { PeriodReport() } label: { MenuTile(title:store.l("Custom date report","Özel tarih raporu"),symbol:"calendar.badge.clock",color:.blue) }; Divider(); NavigationLink { WrappedView() } label: { MenuTile(title:"Loglet Wrapped",symbol:"sparkles",color:.purple) } }.buttonStyle(.plain).padding(14).background(.background,in:RoundedRectangle(cornerRadius:20)); TopExpenses(summary:s); AdvancedReports(summary: s, date: date) }
        if !hidden { CustomCategoryReport(entries:s.entries) }
        Text(store.t("categories")).font(.title2.bold()); VStack(spacing: 16) { ForEach(Category.allCases) { c in let total = s.total(c); VStack(alignment: .leading, spacing: 8) { HStack { Label(store.t(c.rawValue), systemImage: c.symbol).foregroundStyle(Palette.color(c)); Spacer(); Text(hidden ? "••••" : store.money(total)).monospacedDigit() }.font(.subheadline.weight(.medium)); if !hidden { MotionProgress(value:s.spent == 0 ? 0 : min(1,NSDecimalNumber(decimal:total/s.spent).doubleValue),tint:Palette.color(c)).accessibilityLabel(store.t(c.rawValue)) } } } }.padding(18).background(.background, in: RoundedRectangle(cornerRadius: 20))
    }.padding(18) }.background(Color(uiColor: .systemGroupedBackground)).navigationTitle(store.t("reports")) }
    func days(_ cycle: Cycle) -> [Date] { var dates: [Date] = []; var d = cycle.start; while d < cycle.end && dates.count < 32 { dates.append(d); guard let next = Calendar.current.date(byAdding: .day, value: 1, to: d) else { break }; d = next }; return dates }
}
