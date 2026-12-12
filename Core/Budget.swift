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
    public init(id: UUID = UUID(), amount: Decimal, category: Category, note: String = "", date: Date = Date(), kind: EntryKind = .expense) { self.id = id; self.amount = amount; self.category = category; self.note = note; self.date = date; self.kind = kind }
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
    public init() {}
    public func validated() throws -> Ledger {
        guard version == 1, (1...31).contains(settings.cycleDay), Money.valid(settings.budget, allowZero: true), Locale.commonISOCurrencyCodes.contains(settings.currency), Set(entries.map(\.id)).count == entries.count, entries.allSatisfy({ Money.valid($0.amount) && $0.date.timeIntervalSinceReferenceDate.isFinite && $0.note.count <= 500 }), ["system","light","dark"].contains(settings.theme), (["system"] + ["en","tr","de","fr","es","it","pt","ru","zh-Hans","ja","ko","ar"]).contains(settings.language) else { throw LedgerError.invalid }
        return self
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
    public func total(_ category: Category) -> Decimal { entries.filter { $0.kind == .expense && $0.category == category }.reduce(0) { $0 + $1.amount } }
    public init(ledger: Ledger, date: Date = Date(), calendar: Calendar = .current) { let currentCycle = Cycle(containing: date, day: ledger.settings.cycleDay, calendar: calendar); cycle = currentCycle; entries = ledger.entries.filter { currentCycle.contains($0.date) }.sorted { $0.date > $1.date }; budget = ledger.settings.budget; spent = entries.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }; income = entries.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount } }
}
