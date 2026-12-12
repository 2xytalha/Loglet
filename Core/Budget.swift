import Foundation

public enum Category: String, CaseIterable, Codable, Identifiable {
    case food, groceries, transport, bills, fun, shopping, health, other
    public var id: String { rawValue }
    public var symbol: String {
        switch self { case .food: return "fork.knife"; case .groceries: return "basket"; case .transport: return "tram"; case .bills: return "bolt"; case .fun: return "sparkles"; case .shopping: return "bag"; case .health: return "cross.case"; case .other: return "ellipsis" }
    }
}
public enum EntryKind: String, Codable, CaseIterable { case expense, income }
public struct Entry: Codable, Identifiable, Equatable {
    public var id: UUID = UUID()
    public var amount: Decimal
    public var category: Category
    public var note: String = ""
    public var date: Date = Date()
    public var kind: EntryKind = .expense
    public var walletID: UUID? = nil
    public var planID: UUID? = nil
    public var customCategoryID: UUID?
    public var tags: [String]?
    public var receipt: ReceiptFile?
    public var refundOf: UUID?
    public var location: String?
    public init(id: UUID = UUID(), amount: Decimal, category: Category, note: String = "", date: Date = Date(), kind: EntryKind = .expense, walletID: UUID? = nil, planID: UUID? = nil) { self.walletID = walletID; self.planID = planID; self.id = id; self.amount = amount; self.category = category; self.note = note; self.date = date; self.kind = kind }
}
public struct BudgetSettings: Codable, Equatable {
    public var budget: Decimal = 0
    public var cycleDay = 1
    public var currency = Locale.current.currency?.identifier ?? "USD"
    public var language = "system"
    public var theme = "system"
    public var onboarded = false
    public init() {}
}
public struct Ledger: Codable, Equatable {
    public var version = 1
    public var settings = BudgetSettings()
    public var entries: [Entry] = []
    public var extras: BudgetExtras? = nil
    public init() {}
    public func validated() throws -> Ledger {
        guard version == 1, (1...31).contains(settings.cycleDay), Money.valid(settings.budget, allowZero: true), Locale.commonISOCurrencyCodes.contains(settings.currency), Set(entries.map(\.id)).count == entries.count, entries.allSatisfy({ Money.valid($0.amount) && $0.date.timeIntervalSinceReferenceDate.isFinite && $0.note.count <= 500 && ($0.location?.count ?? 0) <= 120 && ($0.receipt?.data.count ?? 0) <= 2_000_000 && ($0.tags ?? []).count <= 20 }), ["system","light","dark"].contains(settings.theme), (["system"] + ["en","tr","de","fr","es","it","pt","ru","zh-Hans","ja","ko","ar"]).contains(settings.language) else { throw LedgerError.invalid }
        var migrated = self
        if migrated.extras?.accent == "forest" { migrated.extras?.accent = "green" }
        if let extras = migrated.extras { guard extras.valid else { throw LedgerError.invalid } }
        return migrated
    }
}
public enum LedgerError: Error { case invalid, csv }
public enum Money {
    public static func valid(_ value: Decimal, allowZero: Bool = false) -> Bool { !value.isNaN && (allowZero ? value >= 0 : value > 0) && value <= 999_999_999_999 && rounded(value, scale: 3) == value }
    public static func rounded(_ value: Decimal, scale: Int = 2) -> Decimal { var v = value; var result = Decimal(); NSDecimalRound(&result, &v, scale, .plain); return result }
    public static func parse(_ raw: String, locale: Locale) -> Decimal? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: locale.decimalSeparator ?? ".", with: ".").replacingOccurrences(of: "٫", with: ".").map { character in character.wholeNumberValue.map(String.init) ?? String(character) }.joined()
        guard s.range(of: #"^[0-9]+(\.[0-9]{0,3})?$"#, options: .regularExpression) != nil, let v = Decimal(string: s, locale: Locale(identifier: "en_US_POSIX")), valid(v, allowZero: true) else { return nil }; return v
    }
}
public struct Cycle: Equatable {
    public let start: Date
    public let end: Date // exclusive
    public init(containing date: Date, day: Int, calendar: Calendar = .current) {
        let month = calendar.dateInterval(of: .month, for: date)!.start
        func anchor(_ month: Date) -> Date { let maxDay = calendar.range(of: .day, in: .month, for: month)!.count; return calendar.date(byAdding: .day, value: min(max(1, day), maxDay)-1, to: month)! }
        let current = anchor(month)
        let startMonth = date >= current ? month : calendar.date(byAdding: .month, value: -1, to: month)!
        start = anchor(startMonth); end = anchor(calendar.date(byAdding: .month, value: 1, to: startMonth)!)
    }
    public func contains(_ date: Date) -> Bool { date >= start && date < end }
    public func daysRemaining(from date: Date, calendar: Calendar = .current) -> Int { max(1, calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: end).day ?? 1) }
}
public struct Summary {
    public let cycle: Cycle
    public let entries: [Entry]
    public let budget: Decimal
    public let spent: Decimal
    public let income: Decimal
    public var available: Decimal { budget + income - spent }
    public func daily(from date: Date, calendar: Calendar = .current) -> Decimal { max(0, available) / Decimal(cycle.daysRemaining(from: date, calendar: calendar)) }
    public func total(_ category: Category) -> Decimal { entries.filter { $0.kind == .expense && $0.category == category && $0.customCategoryID == nil }.reduce(0) { $0 + $1.amount } }
    public init(ledger: Ledger, date: Date = Date(), calendar: Calendar = .current) { let currentCycle = Cycle(containing: date, day: ledger.settings.cycleDay, calendar: calendar); cycle = currentCycle; entries = ledger.entries.filter { currentCycle.contains($0.date) }.sorted { $0.date > $1.date }; budget = ledger.settings.budget + ledger.carryover(before: currentCycle.start, calendar: calendar); spent = entries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }; income = entries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount } }
}

public struct Wallet: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var opening: Decimal = 0
}
public struct Goal: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var target: Decimal
    public var saved: Decimal = 0
}
public struct Debt: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var total: Decimal
    public var paid: Decimal = 0
    public var receivable = false
}
public struct PaymentPlan: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var amount: Decimal
    public var category: Category
    public var kind: EntryKind = .expense
    public var walletID: UUID?
    public var next: Date
    public var frequency: String = "monthly"
    public var remaining: Int? // nil means ongoing
    public var installmentTotal: Decimal?
    public var installmentCount: Int?
    public var anchorDay: Int?
    public var subscription: Bool?
}
public struct BudgetExtras: Codable, Equatable {
    public var wallets: [Wallet] = []
    public var goals: [Goal] = []
    public var debts: [Debt] = []
    public var plans: [PaymentPlan] = []
    public var limits: [String: Decimal] = [:]
    public var rollover = false
    public var accent = "green"
    public var showRecent = true
    public var showPrivacy = true
    public var customCategories: [CustomCategory]?
    public var favorites: [FavoriteEntry]?
    public var trash: [TrashedEntry]?
    public var wishlist: [WishItem]?
    public var haptics: Bool?
    public init() {}
    public var valid: Bool {
        func unique<T: Identifiable>(_ values: [T]) -> Bool where T.ID == UUID { Set(values.map(\.id)).count == values.count }
        return unique(wallets) && unique(goals) && unique(debts) && unique(plans)
        && wallets.allSatisfy { !$0.name.isEmpty && $0.name.count <= 100 && Money.valid(abs($0.opening), allowZero: true) }
        && goals.allSatisfy { !$0.name.isEmpty && $0.name.count <= 100 && Money.valid($0.target) && Money.valid($0.saved, allowZero: true) && $0.saved <= $0.target }
        && debts.allSatisfy { !$0.name.isEmpty && $0.name.count <= 100 && Money.valid($0.total) && Money.valid($0.paid, allowZero: true) && $0.paid <= $0.total }
        && plans.allSatisfy { !$0.name.isEmpty && $0.name.count <= 100 && Money.valid($0.amount) && ["weekly","monthly","yearly"].contains($0.frequency) && ($0.remaining.map { (0...120).contains($0) } ?? true) && $0.next.timeIntervalSinceReferenceDate.isFinite && ($0.installmentTotal.map { Money.valid($0) } ?? true) && ($0.installmentCount.map { (2...120).contains($0) } ?? true) && ($0.anchorDay.map { (1...31).contains($0) } ?? true) }
        && limits.allSatisfy { Category(rawValue: $0.key) != nil && Money.valid($0.value) }
        && ["green","blue","purple","orange","pink","ocean","midnight","sunset","lavender"].contains(accent)
        && (customCategories ?? []).allSatisfy { !$0.name.isEmpty && $0.name.count <= 80 }
        && (favorites ?? []).allSatisfy { Money.valid($0.entry.amount) }
        && (trash ?? []).count <= 1000
        && unique(wishlist ?? []) && (wishlist ?? []).allSatisfy { !$0.name.isEmpty && $0.name.count <= 100 && Money.valid($0.price) }
    }
}
public extension Ledger {
    var options: BudgetExtras { extras ?? BudgetExtras() }
    func balance(_ wallet: Wallet) -> Decimal {
        entries.filter { $0.walletID == wallet.id }.reduce(wallet.opening) { $0 + ($1.kind == .income ? $1.amount : -$1.amount) }
    }
    func carryover(before date: Date, calendar: Calendar = .current) -> Decimal {
        guard options.rollover, let earliest = entries.filter({$0.date < date}).map(\.date).min() else { return 0 }
        var cycle = Cycle(containing: earliest, day: settings.cycleDay, calendar: calendar)
        var carry: Decimal = 0
        var count = 0
        while cycle.start < date && count < 1200 {
            let net = entries.filter { cycle.contains($0.date) }.reduce(Decimal.zero) { $0 + ($1.kind == .income ? $1.amount : -$1.amount) }
            carry = max(0, settings.budget + carry + net)
            cycle = Cycle(containing: cycle.end, day: settings.cycleDay, calendar: calendar)
            count += 1
        }
        return carry
    }
    mutating func postDue(through today: Date = Date(), calendar: Calendar = .current) {
        guard var ex = extras else { return }
        let end = calendar.startOfDay(for: today)
        for i in ex.plans.indices {
            var p = ex.plans[i]
            var safety = 0
            while calendar.startOfDay(for: p.next) <= end && p.remaining != 0 && safety < 1200 {
                var value = p.amount
                if p.remaining == 1, let total = p.installmentTotal, let count = p.installmentCount {
                    value = total - p.amount * Decimal(count - 1)
                }
                if Money.valid(value), !entries.contains(where: { $0.planID == p.id && calendar.isDate($0.date, inSameDayAs: p.next) }) {
                    entries.append(Entry(amount: value, category: p.category, note: p.name, date: min(p.next,today), kind: p.kind, walletID: p.walletID, planID: p.id))
                }
                if let remaining = p.remaining { p.remaining = max(0, remaining - 1) }
                if p.frequency == "weekly" {
                    guard let next = calendar.date(byAdding: .day, value: 7, to: p.next) else { break }; p.next = next
                } else {
                    let anchor = p.anchorDay ?? calendar.component(.day, from: p.next)
                    p.anchorDay = anchor
                    let start = calendar.dateInterval(of: .month, for: p.next)!.start
                    guard let month = calendar.date(byAdding: .month, value: p.frequency == "yearly" ? 12 : 1, to: start), let range = calendar.range(of: .day, in: .month, for: month), let next = calendar.date(byAdding: .day, value: min(anchor, range.count) - 1, to: month) else { break }
                    p.next = next
                }
                safety += 1
            }
            ex.plans[i] = p
        }
        extras = ex
    }
    static func demo(from original: Ledger, today: Date = Date(), calendar: Calendar = .current) -> Ledger {
        var l = Ledger(); l.settings = original.settings; l.settings.onboarded = true
        if l.settings.budget == 0 { l.settings.budget = l.settings.currency == "TRY" ? 25000 : 2000 }
        let scale = l.settings.budget / 1000
        var ex = BudgetExtras()
        let cash = Wallet(name: "Cash", opening: 0), bank = Wallet(name: "Bank", opening: l.settings.budget)
        ex.wallets = [cash, bank]
        ex.goals = [Goal(name: "Holiday", target: l.settings.budget, saved: Money.rounded(l.settings.budget / 3))]
        ex.debts = [Debt(name: "Example", total: Money.rounded(l.settings.budget / 5), paid: Money.rounded(l.settings.budget / 10))]
        for offset in 0..<365 {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            if calendar.component(.day, from: date) == 1 { l.entries.append(Entry(amount: Money.rounded(l.settings.budget), category: .other, note: "Sample income", date: date, kind: .income, walletID: bank.id)) }
            for _ in 0..<Int.random(in: 0...3) {
                let c = Category.allCases.randomElement() ?? .other
                let amount = max(Decimal(string:"0.01")!, Money.rounded(Decimal(Int.random(in: 3...35)) * scale))
                l.entries.append(Entry(amount: amount, category: c, date: date, walletID: Bool.random() ? bank.id : cash.id))
            }
        }
        let sampleCategory = CustomCategory(name: "Coffee", symbol: "cup.and.saucer", color: "orange")
        ex.customCategories = [sampleCategory]
        let sampleAmount = max(Decimal(string:"0.01")!, Money.rounded(l.settings.budget / 100))
        let next = calendar.date(byAdding: .day, value: 5, to: today) ?? today
        var sub = PaymentPlan(name:"Music",amount:sampleAmount,category:.fun,walletID:bank.id,next:next)
        sub.subscription = true
        var installment = PaymentPlan(name:"Laptop",amount:sampleAmount,category:.shopping,walletID:bank.id,next:next)
        installment.remaining = 4; installment.installmentCount = 4; installment.installmentTotal = sampleAmount * 4
        ex.plans = [sub,installment]
        if !l.entries.isEmpty { l.entries[0].tags = ["Sample"]; ex.favorites = [FavoriteEntry(entry:l.entries[0])] }
        l.extras = ex
        return l
    }
}

public struct CustomCategory: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var symbol: String
    public var color: String
}
public struct ReceiptFile: Codable, Equatable {
    public var name: String
    public var data: Data
}
public struct FavoriteEntry: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var entry: Entry
}
public struct TrashedEntry: Codable, Identifiable, Equatable {
    public var id: UUID { entry.id }
    public var entry: Entry
    public var removed: Date = Date()
}
public extension Ledger {
    mutating func trashEntries(_ ids: Set<UUID>, now: Date = Date()) {
        var ex = options
        var trash = (ex.trash ?? []).filter { now.timeIntervalSince($0.removed) < 30*86400 }
        trash.append(contentsOf: entries.filter { ids.contains($0.id) }.map { TrashedEntry(entry:$0,removed:now) })
        ex.trash = Array(trash.suffix(1000)); extras = ex
        entries.removeAll { ids.contains($0.id) }
    }
    mutating func restoreEntry(_ id: UUID) {
        var ex = options
        guard let item = ex.trash?.first(where: { $0.id == id }), Date().timeIntervalSince(item.removed) < 30*86400 else { return }
        if !entries.contains(where: { $0.id == id }) { entries.append(item.entry) }
        ex.trash?.removeAll { $0.id == id }; extras = ex
    }
    func refundable(_ id: UUID) -> Decimal {
        guard let original = entries.first(where: {$0.id == id && $0.kind == .expense}) else { return 0 }
        return max(0,original.amount-entries.filter {$0.refundOf == id && $0.kind == .income}.reduce(0) {$0+$1.amount})
    }
    func subscriptionAnnual(_ plan: PaymentPlan) -> Decimal {
        plan.amount * Decimal(plan.frequency == "weekly" ? 52 : plan.frequency == "yearly" ? 1 : 12)
    }
    func noSpendDays(from: Date, through: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for:from), end = calendar.startOfDay(for:through)
        guard end >= start else { return 0 }
        let days = (calendar.dateComponents([.day],from:start,to:end).day ?? 0)+1
        let spent = Set(entries.filter {$0.kind == .expense && $0.date >= start && calendar.startOfDay(for:$0.date) <= end}.map {calendar.startOfDay(for:$0.date)})
        return max(0,days-spent.count)
    }
}

public struct WishItem: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var price: Decimal
    public var purchased: Bool = false
}
public extension Summary {
    func paydayCountdown(from date: Date, calendar: Calendar = .current) -> Int {
        max(0, calendar.dateComponents([.day], from:calendar.startOfDay(for:date), to:calendar.startOfDay(for:cycle.end)).day ?? 0)
    }
    func canAfford(_ amount: Decimal) -> Bool { amount > 0 && amount <= available }
    var largestExpenses: [Entry] { Array(entries.filter {$0.kind == .expense}.sorted {$0.amount > $1.amount}.prefix(10)) }
}
