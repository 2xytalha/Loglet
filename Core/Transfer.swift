import Foundation
public enum ImportedBackup {
    case ledger(Ledger)
    case transactions([Entry])
}
public enum Transfer {
    public static func decodeBackup(_ data: Data) throws -> ImportedBackup {
        guard var text = String(data:data,encoding:.utf8) else { throw LedgerError.invalid }
        if text.first == "\u{FEFF}" { text.removeFirst() }
        let normalized = text.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !normalized.isEmpty else { throw LedgerError.invalid }
        if normalized.first == "{" { return .ledger(try decodeJSON(Data(normalized.utf8))) }
        return .transactions(try decodeCSV(Data(normalized.utf8)))
    }
    static let legacyHeader = ["id", "date", "amount", "category", "note", "kind"]
    static let header = legacyHeader + ["location"]
    public static func json(_ ledger: Ledger) throws -> Data { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]; e.dateEncodingStrategy = .custom { date, encoder in var c = encoder.singleValueContainer(); try c.encode(formatDate(date)) }; return try e.encode(ledger) }
    public static func decodeJSON(_ data: Data) throws -> Ledger { let d = JSONDecoder(); d.dateDecodingStrategy = .custom { decoder in let c = try decoder.singleValueContainer(); let value = try c.decode(String.self); guard let date = parseDate(value) else { throw LedgerError.invalid }; return date }; let bytes = data.starts(with:[0xEF,0xBB,0xBF]) ? Data(data.dropFirst(3)) : data; return try d.decode(Ledger.self, from: bytes).validated() }
    public static func csv(_ entries: [Entry]) -> Data {
        let iso = ISO8601DateFormatter(); iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        func quote(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        let rows = entries.map { e in [e.id.uuidString, iso.string(from: e.date), NSDecimalNumber(decimal: e.amount).stringValue, e.category.rawValue, e.note, e.kind.rawValue, e.location ?? ""].map(quote).joined(separator: ",") }
        return Data(([header.joined(separator: ",")] + rows).joined(separator: "\r\n").utf8)
    }
    public static func decodeCSV(_ data: Data) throws -> [Entry] {
        guard var s = String(data: data, encoding: .utf8) else { throw LedgerError.csv }; if s.first == "\u{FEFF}" { s.removeFirst() }
        let rows = try parseRows(s).filter { !($0.count == 1 && $0[0].trimmingCharacters(in:.whitespacesAndNewlines).isEmpty) }; guard let columns = rows.first, columns == header || columns == legacyHeader else { throw LedgerError.csv }
        var ids = Set<UUID>(); return try rows.dropFirst().map { r in
            guard r.count == columns.count, let id = UUID(uuidString: r[0]), ids.insert(id).inserted, let date = parseDate(r[1]), let amount = Money.parse(r[2], locale: Locale(identifier: "en_US_POSIX")), Money.valid(amount), let cat = Category(rawValue: r[3]), let kind = EntryKind(rawValue: r[5]), r[4].count <= 500 else { throw LedgerError.csv }
            var entry = Entry(id: id, amount: amount, category: cat, note: r[4], date: date, kind: kind)
            if columns == header { guard r[6].count <= 120 else { throw LedgerError.csv }; entry.location = r[6].isEmpty ? nil : r[6] }
            return entry
        }
    }
    static func formatDate(_ date: Date) -> String { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f.string(from: date) }
    static func parseDate(_ raw: String) -> Date? { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; if let date = f.date(from: raw) { return date }; f.formatOptions = [.withInternetDateTime]; return f.date(from: raw) }
    static func parseRows(_ s: String) throws -> [[String]] {
        let chars = Array(s.unicodeScalars); var i = 0; var rows: [[String]] = []; var row: [String] = []; var field = ""; var quoted = false; var closed = false
        func finishField() { row.append(field); field = ""; closed = false }
        func finishRow() { finishField(); rows.append(row); row = [] }
        while i < chars.count {
            let c = chars[i]
            if quoted { if c == "\"" { if i+1 < chars.count && chars[i+1] == "\"" { field += "\""; i += 1 } else { quoted = false; closed = true } } else { field.unicodeScalars.append(c) } }
            else if c == "," { finishField() }
            else if c == "\r" || c == "\n" { finishRow(); if c == "\r" && i+1 < chars.count && chars[i+1] == "\n" { i += 1 } }
            else if c == "\"" && field.isEmpty && !closed { quoted = true }
            else { guard !closed && c != "\"" else { throw LedgerError.csv }; field.unicodeScalars.append(c) }
            i += 1
        }
        guard !quoted else { throw LedgerError.csv }; if !row.isEmpty || !field.isEmpty || closed { finishRow() }; return rows
    }
}
