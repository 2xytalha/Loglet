import SwiftUI
import UIKit
import LocalAuthentication
import UserNotifications
import Charts

struct LogletDeveloper: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Form {
            Section {
                VStack(spacing: 9) {
                    DeveloperAvatar()
                    Text("Talha Ateş").font(.title2.bold())
                    Text(store.l("Independent iOS developer", "Bağımsız iOS geliştiricisi")).font(.subheadline).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(.vertical, 16)
            }
            Section(store.l("Links", "Bağlantılar")) {
                Link(destination: URL(string: "https://github.com/2xytalha")!) { MenuTile(title:"GitHub · @2xytalha",symbol:"chevron.left.forwardslash.chevron.right",color:.purple) }
                Link(destination: URL(string: "https://talhaates.qd.je")!) { MenuTile(title:store.l("Website","Web sitesi"),symbol:"globe",color:.blue) }
                Link(destination: URL(string: "https://github.com/2xytalha/Loglet")!) { MenuTile(title:store.l("Source code","Kaynak kodu"),symbol:"folder",color:.orange) }
                Link(destination: URL(string: "https://github.com/2xytalha/Loglet/issues/new")!) { MenuTile(title:store.l("Feedback and bugs","Geri bildirim ve hatalar"),symbol:"bubble.left.and.bubble.right",color:.teal) }
            }
            Section {
                Toggle(isOn:Binding(get:{store.demoMode},set:{_ in store.toggleDemo()})) { MenuTile(title:store.l("Debug mode","Debug modu"),symbol:"flask",color:.orange) }
                if store.demoMode { Button(store.l("Regenerate demo data","Örnek verileri yenile")) { store.toggleDemo(); store.toggleDemo() }; LabeledContent(store.l("Transactions","İşlemler"),value:String(store.ledger.entries.count)) }
            } footer: { Text(store.l("Try one year of random sample transactions. Real data stays untouched. Sample changes disappear when you switch off or restart.", "Bir yıllık rastgele örnek işlemleri dene. Gerçek veriler korunur. Modu kapatınca veya uygulamayı yeniden açınca örnek değişiklikler silinir.")) }
        }.navigationTitle(store.l("Developer", "Geliştirici"))
    }
}

struct PrivacyGate<Content: View>: View {
    @AppStorage("appLock") private var enabled = false
    @Environment(\.scenePhase) private var phase
    @EnvironmentObject var store: Store
    @State private var unlocked = false
    @State private var busy = false
    let content: () -> Content
    var body: some View {
        ZStack {
            if !enabled || unlocked { content() }
            else {
                VStack(spacing: 20) {
                    Image(systemName: "lock.shield.fill").font(.system(size: 48)).foregroundStyle(store.accent)
                    Text("Loglet").font(.largeTitle.bold())
                    Button(store.l("Unlock", "Kilidi aç")) { authenticate() }.buttonStyle(.borderedProminent).disabled(busy)
                }.frame(maxWidth: .infinity, maxHeight: .infinity).background(.background)
            }
            if phase != .active { Color(uiColor:.systemBackground).ignoresSafeArea().overlay { Text("Loglet").font(.title.bold()) }.zIndex(10) }
        }.onAppear { if enabled { authenticate() } }.onChange(of: phase) { _, v in
            if v == .background { unlocked = false }
            if v == .active && enabled && !unlocked { authenticate() }
        }.onChange(of: enabled) { _, v in unlocked = !v; if v { authenticate() } }
    }
    func authenticate() {
        guard !busy else { return }; busy = true
        let context = LAContext()
        Task { @MainActor in
            var error: NSError?
            if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
                unlocked = (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: store.l("Unlock Loglet", "Loglet kilidini aç"))) ?? false
            }
            busy = false
        }
    }
}
struct SecuritySettings: View {
    @EnvironmentObject var store: Store
    @AppStorage("appLock") private var lock = false
    @AppStorage("budgetWarnings") private var warnings = false
    @AppStorage("dailyReminder") private var reminder = false
    @AppStorage("paymentReminder") private var payment = false
    @AppStorage("weeklySummary") private var weekly = false
    @State private var denied = false
    var body: some View {
        Form {
            Section(store.l("Privacy", "Gizlilik")) {
                Toggle(store.l("Face ID / Touch ID", "Face ID / Touch ID"), isOn: Binding(get: { lock }, set: { v in
                    Task { @MainActor in
                        let ctx = LAContext(); var e: NSError?
                        guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &e) else { denied = true; return }
                        if (try? await ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: store.l("Confirm app lock", "Uygulama kilidini onayla"))) == true { lock = v }
                    }
                }))
            }
            Section(store.l("Notifications", "Bildirimler")) {
                Toggle(isOn:Binding(get:{reminder},set:{v in configure(v,type:"daily")})) { MenuTile(title:store.l("Daily logging reminder · 20:00","Günlük kayıt hatırlatıcısı · 20:00"),symbol:"bell",color:.blue) }
                Toggle(store.l("Weekly summary","Haftalık özet"),isOn:Binding(get:{weekly},set:{v in Task { @MainActor in
                    if v { guard (try? await UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound])) == true else { denied = true; return }; weekly = true; store.refreshWeeklyNotification() }
                    else { weekly = false; UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["loglet-weekly"]) }
                } }))
                Toggle(isOn:Binding(get:{warnings},set:{v in configure(v,type:"warning")})) { MenuTile(title:store.l("Budget limit warning","Bütçe limiti uyarısı"),symbol:"exclamationmark.triangle",color:.orange) }
                Toggle(isOn:Binding(get:{payment},set:{v in configure(v,type:"payment")})) { MenuTile(title:store.l("Payment reminder · 09:00","Ödeme hatırlatıcısı · 09:00"),symbol:"calendar.badge.clock",color:.purple) }
            }
        }.navigationTitle(store.l("Security & reminders", "Güvenlik ve hatırlatmalar")).alert(store.l("Permission unavailable", "İzin kullanılamıyor"), isPresented: $denied) { Button("OK") {} }
    }
    func configure(_ value: Bool, type: String) {
        Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            if value {
                guard (try? await center.requestAuthorization(options: [.alert,.sound,.badge])) == true else { denied = true; return }
            }
            switch type {
            case "daily": reminder = value
            case "payment": payment = value
            default: warnings = value
            }
            let id = "loglet-" + type
            center.removePendingNotificationRequests(withIdentifiers: [id])
            if value && type != "warning" {
                let c = UNMutableNotificationContent(); c.title = "Loglet"; c.sound = .default
                c.body = type == "daily" ? store.l("Log today's spending.", "Bugünkü harcamalarını kaydet.") : store.l("Review your upcoming payments.", "Yaklaşan ödemelerini kontrol et.")
                do { try await center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: type == "daily" ? 20 : 9, minute: 0), repeats: true))) } catch { denied = true; if type == "daily" { reminder = false } else { payment = false } }
            }
        }
    }
}
struct CalculatorPanel: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Binding var amount: String
    @State private var lhs = ""
    @State private var rhs = ""
    @State private var op = "+"
    var result: Decimal? {
        guard let a = Money.parse(lhs, locale: store.locale), let b = Money.parse(rhs, locale: store.locale) else { return nil }
        let v: Decimal
        switch op { case "+": v = a+b; case "−": v = a-b; case "×": v = a*b; default: guard b != 0 else { return nil }; v = a/b }
        let rounded = Money.rounded(v); return Money.valid(rounded, allowZero: true) ? rounded : nil
    }
    var body: some View { NavigationStack { Form {
        TextField("0", text: $lhs).keyboardType(.decimalPad)
        Picker(store.l("Operation", "İşlem"), selection: $op) { ForEach(["+","−","×","÷"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
        TextField("0", text: $rhs).keyboardType(.decimalPad)
        if let result { Text(store.money(result)).font(.largeTitle.bold()) }
        Button(store.l("Use amount", "Tutarı kullan")) { if let result { amount = NSDecimalNumber(decimal: result).stringValue.replacingOccurrences(of: ".", with: store.locale.decimalSeparator ?? "."); dismiss() } }.disabled(result == nil)
    }.navigationTitle(store.l("Calculator", "Hesap makinesi")).toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("cancel")) { dismiss() } } }.onAppear { lhs = amount } } }
}

enum PlanScreen: String, Identifiable {
    case recurring, installments, wallets, goals, debts, limits
    var id: String { rawValue }
}
struct FinanceHub: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section(store.l("Payments","Ödemeler")) {
                nav(.recurring, "Recurring transactions", "Tekrarlayan işlemler", "repeat")
                nav(.installments, "Installments", "Taksitler", "creditcard")
                NavigationLink { SubscriptionCenter() } label: { MenuTile(title:store.l("Subscriptions","Abonelikler"),symbol:"arrow.triangle.2.circlepath",color:.purple) }
                NavigationLink { UpcomingPayments() } label: { MenuTile(title:store.l("Upcoming payments","Yaklaşan ödemeler"),symbol:"calendar.badge.clock",color:.orange) }
                }
            Section(store.l("Accounts and goals","Hesaplar ve hedefler")) {
                nav(.wallets, "Wallets", "Cüzdanlar", "wallet.bifold")
                nav(.goals, "Savings goals", "Birikim hedefleri", "target")
                nav(.debts, "Debts & receivables", "Borç ve alacaklar", "arrow.left.arrow.right")
                nav(.limits, "Category budgets", "Kategori bütçeleri", "chart.pie")
                Toggle(isOn:Binding(get:{store.ledger.options.rollover},set:{v in store.changeExtras {$0.rollover = v}})) { MenuTile(title:store.l("Carry over unused budget","Kalan bütçeyi devret"),symbol:"arrow.right.circle",color:.green) }
            }
            Section(store.l("Tools","Araçlar")) { NavigationLink { SpendingCalendar() } label: { MenuTile(title:store.l("Spending calendar","Harcama takvimi"),symbol:"calendar",color:.blue) }; NavigationLink { WishlistView() } label: { MenuTile(title:store.l("Shopping wishlist","Alışveriş istek listesi"),symbol:"cart",color:.orange) } }
        }.navigationTitle(store.l("Plan", "Plan"))
    }
    func nav(_ kind: PlanScreen, _ en: String, _ tr: String, _ icon: String) -> some View {
        NavigationLink { PlanList(kind: kind, title: store.l(en,tr)) } label: { MenuTile(title:store.l(en,tr),symbol:icon,color:kind.tone) }
    }
}
extension PlanScreen {
    var symbol: String {
        switch self {
        case .recurring: return "repeat"
        case .installments: return "creditcard"
        case .wallets: return "wallet.bifold"
        case .goals: return "target"
        case .debts: return "arrow.left.arrow.right"
        case .limits: return "chart.pie"
        }
    }
    var tone: Color {
        switch self {
        case .recurring: return .blue
        case .installments: return .purple
        case .wallets: return .teal
        case .goals: return .green
        case .debts: return .orange
        case .limits: return .indigo
        }
    }
}
struct PlanList: View {
    @EnvironmentObject var store: Store
    let kind: PlanScreen
    let title: String
    @State private var draft: PlanDraft?
    var plans: [PaymentPlan] { store.ledger.options.plans.filter { ($0.installmentCount != nil) == (kind == .installments) } }
    var count: Int {
        let ex = store.ledger.options
        switch kind { case .wallets: return ex.wallets.count; case .goals: return ex.goals.count; case .debts: return ex.debts.count; case .limits: return ex.limits.count; default: return plans.count }
    }
    var headlineValue: Decimal {
        let ex = store.ledger.options
        switch kind {
        case .wallets: return ex.wallets.reduce(0) { $0 + store.ledger.balance($1) }
        case .goals: return ex.goals.reduce(0) { $0 + $1.saved }
        case .debts: return ex.debts.filter {!$0.receivable}.reduce(0) {$0 + $1.total - $1.paid}
        case .limits: return ex.limits.values.reduce(0,+)
        case .recurring: return plans.filter {$0.remaining != 0 && $0.kind == .expense}.reduce(0) {$0 + store.ledger.subscriptionAnnual($1)/12}
        case .installments: return plans.filter {$0.remaining != 0}.reduce(0) {$0 + $1.amount}
        }
    }
    var metricTitle: String {
        switch kind {
        case .wallets: return store.l("Total","Toplam")
        case .goals: return store.l("Saved so far","Biriken tutar")
        case .debts: return store.l("Payable","Borç")
        case .limits: return store.l("Total","Toplam")
        default: return store.l("Monthly equivalent","Aylık karşılığı")
        }
    }
    var body: some View {
        List {
            Section {
                DetailHero(title:metricTitle,value:store.money(headlineValue),symbol:kind.symbol,color:kind.tone,subtitle:title)
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section(title) {
                if count == 0 && kind != .limits {
                    DetailEmpty(symbol:kind.symbol,title:store.t("empty"),color:kind.tone)
                    Button { draft = PlanDraft(kind:kind) } label: { MenuTile(title:store.l("Add","Ekle"),symbol:"plus.circle.fill",color:kind.tone) }
                }
                switch kind {
                case .wallets:
                    ForEach(store.ledger.options.wallets) { w in
                        Button { draft = PlanDraft(kind:kind,wallet:w) } label: {
                            DetailRow(title:w.name,value:store.money(store.ledger.balance(w)),symbol:kind.symbol,color:kind.tone,subtitle:store.l("Opening balance","Başlangıç bakiyesi") + " · " + store.money(w.opening))
                        }.buttonStyle(.plain)
                    }
                case .goals:
                    ForEach(store.ledger.options.goals) { g in
                        Button { draft = PlanDraft(kind:kind,goal:g) } label: {
                            VStack(spacing:10) {
                                DetailRow(title:g.name,value:store.money(g.saved),symbol:kind.symbol,color:kind.tone,subtitle:store.money(g.target))
                                ProgressView(value:ratio(g.saved,g.target)).tint(kind.tone)
                            }.padding(.vertical,4)
                        }.buttonStyle(.plain)
                    }
                case .debts:
                    ForEach(store.ledger.options.debts) { d in
                        Button { draft = PlanDraft(kind:kind,debt:d) } label: {
                            VStack(spacing:10) {
                                DetailRow(title:d.name,value:store.money(d.total-d.paid),symbol:d.receivable ? "arrow.down.left" : "arrow.up.right",color:d.receivable ? .green : .orange,subtitle:d.receivable ? store.l("Receivable","Alacak") : store.l("Payable","Borç"))
                                ProgressView(value:ratio(d.paid,d.total)).tint(d.receivable ? .green : .orange)
                            }.padding(.vertical,4)
                        }.buttonStyle(.plain)
                    }
                case .recurring, .installments:
                    ForEach(plans) { p in
                        Button { draft = PlanDraft(kind:kind,plan:p) } label: {
                            VStack(spacing:10) {
                                DetailRow(title:p.name,value:store.money(p.amount),symbol:kind == .installments ? "creditcard" : p.category.symbol,color:kind.tone,subtitle:p.remaining == 0 ? store.l("Completed","Tamamlandı") : store.date(p.next))
                                if let total = p.installmentCount, let left = p.remaining, total > 0 {
                                    HStack { ProgressView(value:Double(max(0,total-left))/Double(total)).tint(kind.tone); Text("\(total-left)/\(total)").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                                }
                            }.padding(.vertical,4)
                        }.buttonStyle(.plain)
                    }
                case .limits:
                    ForEach(Category.allCases) { c in
                        Button { draft = PlanDraft(kind:kind,category:c,limit:store.ledger.options.limits[c.rawValue]) } label: {
                            let spent = Summary(ledger:store.ledger).total(c)
                            let limit = store.ledger.options.limits[c.rawValue]
                            VStack(spacing:10) {
                                DetailRow(title:store.t(c.rawValue),value:store.money(spent),symbol:c.symbol,color:Palette.color(c),subtitle:limit.map {store.money($0)} ?? store.l("No limit","Limit yok"))
                                if let limit { ProgressView(value:ratio(spent,limit)).tint(spent > limit ? .red : Palette.color(c)) }
                            }.padding(.vertical,4)
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.listStyle(.insetGrouped).navigationTitle(title)
         .toolbar { if kind != .limits { ToolbarItem(placement:.topBarTrailing) { Button { draft = PlanDraft(kind:kind) } label: { Image(systemName:"plus") }.accessibilityLabel(store.l("Add","Ekle")) } } }
         .sheet(item:$draft) { PlanEditor(draft:$0) }
    }
    func ratio(_ n:Decimal,_ d:Decimal) -> Double { d > 0 ? min(1,max(0,NSDecimalNumber(decimal:n/d).doubleValue)) : 0 }
}
struct PlanDraft: Identifiable {
    var id = UUID()
    let kind: PlanScreen
    var subscription = false
    var wallet: Wallet? = nil
    var goal: Goal? = nil
    var debt: Debt? = nil
    var plan: PaymentPlan? = nil
    var category: Category? = nil
    var limit: Decimal? = nil
}
struct PlanEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let draft: PlanDraft
    @State private var name = ""
    @State private var amount = ""
    @State private var progress = ""
    @State private var category: Category = .bills
    @State private var date = Date()
    @State private var frequency = "monthly"
    @State private var subscription = false
    @State private var count = 3
    @State private var entryKind: EntryKind = .expense
    @State private var wallet: UUID?
    @State private var receivable = false
    @State private var negative = false
    @State private var confirm = false
    var value: Decimal? { Money.parse(amount, locale: store.locale) }
    var paid: Decimal? { progress.isEmpty ? 0 : Money.parse(progress, locale: store.locale) }
    var existing: Bool { draft.wallet != nil || draft.goal != nil || draft.debt != nil || draft.plan != nil || draft.limit != nil }
    var valid: Bool {
        guard let a = value, Money.valid(a, allowZero: draft.kind == .wallets), draft.kind == .limits || !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if draft.kind == .goals || draft.kind == .debts { guard let p = paid, p <= a else { return false } }
        if draft.kind == .installments && draft.plan == nil { let part = Money.rounded(a / Decimal(count), scale: 2); return part > 0 && a - part * Decimal(count - 1) > 0 }
        return true
    }
    var body: some View {
        NavigationStack { Form {
            Section { DetailHero(title:store.l(existing ? "Edit" : "Add",existing ? "Düzenle" : "Ekle"),value:value.map {store.money($0)} ?? store.money(0),symbol:draft.kind.symbol,color:draft.kind.tone,subtitle:draft.kind == .limits ? store.t(category.rawValue) : name).listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
            Section {
            if draft.kind != .limits { TextField(store.l("Name", "Ad"), text: $name).onChange(of: name) { _, v in name = String(v.prefix(100)) } }
            if draft.kind == .limits { Text(store.t(category.rawValue)) }
            TextField(draft.kind == .wallets ? store.l("Opening balance", "Başlangıç bakiyesi") : store.l("Amount", "Tutar"), text: $amount).keyboardType(.decimalPad).disabled(draft.kind == .installments && draft.plan != nil)
            if draft.kind == .wallets { Toggle(store.l("Negative opening balance", "Negatif başlangıç bakiyesi"), isOn: $negative) }
            if draft.kind == .goals || draft.kind == .debts { TextField(draft.kind == .goals ? store.l("Saved so far", "Biriken tutar") : store.l("Paid so far", "Ödenen tutar"), text: $progress).keyboardType(.decimalPad) }
            if draft.kind == .debts { Toggle(store.l("Money owed to me", "Bana ödenecek alacak"), isOn: $receivable) }
            }
            if draft.kind == .recurring || draft.kind == .installments {
                Section(store.l("Payments","Ödemeler")) {
                if draft.kind == .recurring {
                    Toggle(store.l("Subscription","Abonelik"),isOn:$subscription)
                    Picker(store.t("type"), selection: $entryKind) { Text(store.t("expense")).tag(EntryKind.expense); Text(store.t("income")).tag(EntryKind.income) }
                    Picker(store.l("Frequency", "Sıklık"), selection: $frequency) { Text(store.l("Weekly", "Haftalık")).tag("weekly"); Text(store.l("Monthly", "Aylık")).tag("monthly"); Text(store.l("Yearly", "Yıllık")).tag("yearly") }
                } else { Stepper(store.l("Installments", "Taksit sayısı") + ": \(count)", value: $count, in: 2...120).disabled(draft.plan != nil) }
                if entryKind == .expense { Picker(store.t("categories"), selection: $category) { ForEach(Category.allCases) { c in Text(store.t(c.rawValue)).tag(c) } } }
                Picker(store.l("Wallet", "Cüzdan"), selection: $wallet) { Text(store.l("Unassigned", "Atanmamış")).tag(UUID?.none); ForEach(store.ledger.options.wallets) { w in Text(w.name).tag(Optional(w.id)) } }
                DatePicker(store.l("Next payment", "Sonraki ödeme"), selection: $date, displayedComponents: .date)
                }
            }
            if existing { Section { Button(role:.destructive) { confirm = true } label: { MenuTile(title:store.t("delete"),symbol:"trash",color:.red,destructive:true) } } }
        }.navigationTitle(store.l(existing ? "Edit" : "Add", existing ? "Düzenle" : "Ekle")).toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(store.t("cancel")) { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button(store.t("save")) { save() }.disabled(!valid) }
        }.alert(store.t("delete"), isPresented: $confirm) { Button(store.t("cancel"), role: .cancel) {}; Button(store.t("delete"), role: .destructive) { remove(); dismiss() } } message: { Text(store.l("Existing transactions are kept.", "Mevcut işlemler korunur.")) }.onAppear { load() } }
    }
    func formatted(_ a: Decimal) -> String { NSDecimalNumber(decimal: a).stringValue.replacingOccurrences(of: ".", with: store.locale.decimalSeparator ?? ".") }
    func load() {
        subscription = draft.plan?.subscription ?? draft.subscription
        if let w = draft.wallet { name = w.name; amount = formatted(abs(w.opening)); negative = w.opening < 0 }
        if let g = draft.goal { name = g.name; amount = formatted(g.target); progress = formatted(g.saved) }
        if let d = draft.debt { name = d.name; amount = formatted(d.total); progress = formatted(d.paid); receivable = d.receivable }
        if let p = draft.plan { name = p.name; amount = formatted(p.installmentTotal ?? p.amount); category = p.category; date = p.next; frequency = p.frequency; count = p.installmentCount ?? 3; entryKind = p.kind; wallet = p.walletID }
        if let c = draft.category { category = c; if let l = draft.limit { amount = formatted(l) } }
    }
    func save() {
        guard valid, let a = value else { return }
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        store.changeExtras { ex in
            switch draft.kind {
            case .wallets: var w = draft.wallet ?? Wallet(name:n); w.name = n; w.opening = negative ? -a : a; ex.wallets.removeAll { $0.id == w.id }; ex.wallets.append(w)
            case .goals: var g = draft.goal ?? Goal(name:n,target:a); g.name = n; g.target = a; g.saved = paid ?? 0; ex.goals.removeAll { $0.id == g.id }; ex.goals.append(g)
            case .debts: var d = draft.debt ?? Debt(name:n,total:a); d.name = n; d.total = a; d.paid = paid ?? 0; d.receivable = receivable; ex.debts.removeAll { $0.id == d.id }; ex.debts.append(d)
            case .limits: ex.limits[category.rawValue] = a
            case .recurring, .installments:
                var p = draft.plan ?? PaymentPlan(name:n, amount:a, category:category, walletID: wallet, next:date)
                p.subscription = draft.kind == .recurring && subscription; p.name = n; p.category = entryKind == .income ? .other : category; p.walletID = wallet; p.kind = entryKind; p.next = date; p.frequency = draft.kind == .installments ? "monthly" : frequency; p.anchorDay = Calendar.current.component(.day, from: date)
                if draft.kind == .installments { if draft.plan == nil { p.installmentTotal = a; p.installmentCount = count; p.remaining = count; p.amount = Money.rounded(a / Decimal(count)) } } else { p.amount = a }
                ex.plans.removeAll { $0.id == p.id }; ex.plans.append(p)
            }
        }
        store.refreshPlans(); dismiss()
    }
    func remove() { store.changeExtras { ex in
        if let w = draft.wallet { ex.wallets.removeAll { $0.id == w.id }; for i in ex.plans.indices where ex.plans[i].walletID == w.id { ex.plans[i].walletID = nil } }
        if let g = draft.goal { ex.goals.removeAll { $0.id == g.id } }
        if let d = draft.debt { ex.debts.removeAll { $0.id == d.id } }
        if let p = draft.plan { ex.plans.removeAll { $0.id == p.id } }
        if draft.kind == .limits { ex.limits.removeValue(forKey: category.rawValue) }
    } }
}

struct SpendingCalendar: View {
    @EnvironmentObject var store: Store
    @State private var date = Date()
    var body: some View {
        List {
            Section { DatePicker(store.t("date"), selection: $date, displayedComponents: .date).datePickerStyle(.graphical).tint(store.accent) }
            let entries = store.ledger.entries.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            Section(store.date(date)) {
                DetailRow(title:store.t("spent"),value:store.money(entries.filter {$0.kind == .expense}.reduce(0) {$0+$1.amount}),symbol:"calendar",color:.blue)
                ForEach(entries.sorted { $0.date > $1.date }) { EntryRow(entry: $0, hidden: false) }
                if entries.isEmpty { DetailEmpty(symbol:"calendar",title:store.t("empty"),color:.blue) }
            }
        }.navigationTitle(store.l("Spending calendar", "Harcama takvimi"))
    }
}
struct AdvancedReports: View {
    @EnvironmentObject var store: Store
    let summary: Summary
    let date: Date
    @State private var pdf: URL?
    var calendar: Calendar { .current }
    var months: [Date] { (0..<12).reversed().compactMap { calendar.date(byAdding: .month, value: -$0, to: calendar.dateInterval(of: .month, for: date)!.start) } }
    func total(_ day: Date) -> Decimal { store.ledger.entries.filter { $0.kind == .expense && calendar.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.amount } }
    func monthly(_ day: Date) -> Decimal { store.ledger.entries.filter { $0.kind == .expense && calendar.isDate($0.date, equalTo: day, toGranularity: .month) }.reduce(0) { $0 + $1.amount } }
    var forecast: Decimal {
        let days = max(1,calendar.dateComponents([.day],from:summary.cycle.start,to:min(calendar.startOfDay(for:Date()),summary.cycle.end)).day ?? 0)
        let length = max(1,calendar.dateComponents([.day],from:summary.cycle.start,to:summary.cycle.end).day ?? 1)
        return summary.budget + summary.income - summary.spent / Decimal(min(length,days + 1)) * Decimal(length)
    }
    var heatDays: [Date] { (0..<364).reversed().compactMap { calendar.date(byAdding:.day,value: -$0,to:calendar.startOfDay(for:date)) } }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            let previous = Summary(ledger: store.ledger, date: calendar.date(byAdding:.day,value:-1,to:summary.cycle.start) ?? date)
            let yearly = months.reduce(Decimal.zero) { $0 + monthly($1) }
            Text(store.l("Comparisons", "Karşılaştırmalar")).font(.title2.bold())
            LabeledContent(store.l("Previous cycle", "Önceki dönem"), value: store.money(previous.spent))
            LabeledContent(store.l("Change", "Değişim"), value: store.money(summary.spent-previous.spent))
            LabeledContent(store.l("Last 12 calendar months", "Son 12 takvim ayı"), value: store.money(yearly))
            Chart(months, id:\.self) { m in BarMark(x:.value("Month",m,unit:.month), y:.value("Amount",NSDecimalNumber(decimal:monthly(m)).doubleValue)).foregroundStyle(store.accent) }.frame(height:145)
            Divider()
            Text(store.l("End-of-cycle estimate", "Dönem sonu tahmini")).font(.headline)
            Text(store.money(forecast)).font(.title2.bold()).foregroundStyle(forecast < 0 ? Color.red : store.accent)
            Text(store.l("Based on average daily expenses; not a guarantee.", "Ortalama günlük harcamaya göre tahmindir.")).font(.caption).foregroundStyle(.secondary)
            if let top = Category.allCases.max(by: { summary.total($0) < summary.total($1) }), summary.spent > 0 {
                LabeledContent(store.l("Top category", "En çok harcanan kategori"), value: store.t(top.rawValue))
                LabeledContent(store.l("Transactions", "İşlem sayısı"), value: String(summary.entries.count))
            }
            Divider()
            Text(store.l("Spending heatmap · 52 weeks", "Harcama ısı haritası · 52 hafta")).font(.headline)
            ScrollView(.horizontal) {
                LazyHGrid(rows: Array(repeating:GridItem(.fixed(10),spacing:3),count:7),spacing:3) {
                    ForEach(heatDays,id:\.self) { d in
                        let v = total(d); let intensity = min(1,NSDecimalNumber(decimal:v/max(1,summary.budget/30)).doubleValue)
                        RoundedRectangle(cornerRadius:2).fill(v == 0 ? Color.secondary.opacity(0.12) : store.accent.opacity(max(0.2,intensity))).frame(width:10,height:10).accessibilityLabel(store.date(d) + " " + store.money(v))
                    }
                }.padding(.vertical,3)
            }
            Button { makePDF(annual: false) } label: { Label(store.l("Prepare monthly PDF", "Aylık PDF hazırla"), systemImage:"doc") }
            Button { makePDF(annual: true) } label: { Label(store.l("Prepare annual PDF", "Yıllık PDF hazırla"), systemImage:"doc") }
            if let pdf { ShareLink(item:pdf) { Label(store.l("Share PDF", "PDF paylaş"), systemImage:"square.and.arrow.up") } }
        }.padding(18).background(.background,in:RoundedRectangle(cornerRadius:20))
    }
    func makePDF(annual: Bool) {
        let bounds = CGRect(x:0,y:0,width:595,height:842)
        let renderer = UIGraphicsPDFRenderer(bounds:bounds)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = 36
            func line(_ s: String, size: CGFloat = 14) {
                if y > 790 { ctx.beginPage(); y = 36 }
                (s as NSString).draw(in:CGRect(x:36,y:y,width:523,height:44),withAttributes:[.font:UIFont.systemFont(ofSize:size),.foregroundColor:UIColor.black])
                y += size + 13
            }
            line("Loglet · " + (annual ? store.l("Annual report","Yıllık rapor") : store.l("Monthly report","Aylık rapor")),size:24)
            if annual {
                for m in months { line(m.formatted(.dateTime.month(.wide).year().locale(store.locale)) + "  " + store.money(monthly(m))) }
                line(store.l("Total", "Toplam") + ": " + store.money(months.reduce(0) { $0 + monthly($1) }),size:18)
            } else {
                line(store.date(summary.cycle.start) + " – " + store.date(summary.cycle.end))
                line(store.t("spent") + ": " + store.money(summary.spent)); line(store.t("remaining") + ": " + store.money(summary.available))
                for c in Category.allCases { line(store.t(c.rawValue) + ": " + store.money(summary.total(c))) }
                for e in summary.entries { line(store.date(e.date) + "  " + store.t(e.kind.rawValue) + "  " + store.money(e.amount) + "  " + String(e.note.prefix(35))) }
            }
        }
        do { let url = FileManager.default.temporaryDirectory.appendingPathComponent("Loglet-\(annual ? "annual" : "monthly")-\(UUID().uuidString).pdf"); try data.write(to:url,options:.atomic); pdf = url } catch { store.error = true }
    }
}
