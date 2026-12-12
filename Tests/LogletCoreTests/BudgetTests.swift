import XCTest
@testable import LogletCore
final class BudgetTests: XCTestCase {
    var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!; return c }
    func date(_ y: Int,_ m: Int,_ d: Int) -> Date { cal.date(from: DateComponents(year:y,month:m,day:d))! }
    func testPaydayClampsAndCrossesYear() { let c = Cycle(containing: date(2026,2,28), day:31, calendar:cal); XCTAssertEqual(c.start,date(2026,2,28)); XCTAssertEqual(c.end,date(2026,3,31)); let j = Cycle(containing:date(2026,1,1),day:15,calendar:cal); XCTAssertEqual(j.start,date(2025,12,15)); XCTAssertEqual(j.end,date(2026,1,15)) }
    func testBoundaryAndDaily() { var l = Ledger(); l.settings.budget=100; l.settings.cycleDay=15; l.entries=[Entry(amount:30,category:.food,date:date(2026,12,15)),Entry(amount:20,category:.other,date:date(2026,12,14)),Entry(amount:10,category:.other,date:date(2026,12,15),kind:.income)]; let s=Summary(ledger:l,date:date(2027,1,14),calendar:cal); XCTAssertEqual(s.available,80); XCTAssertEqual(s.daily(from:date(2027,1,14),calendar:cal),80); XCTAssertEqual(s.total(.food),30) }
    func testJSONAndCSV() throws { var l=Ledger(); l.entries=[Entry(amount:12.125,category:.food,note:"a, \"b\"\nç",date:date(2026,1,1))]; XCTAssertEqual(try Transfer.decodeJSON(Transfer.json(l)),l); XCTAssertEqual(try Transfer.decodeCSV(Transfer.csv(l.entries)),l.entries) }
    func testRejectInvalid() throws { XCTAssertNil(Money.parse("1e5",locale:Locale(identifier:"en"))); XCTAssertEqual(Money.parse("12,50",locale:Locale(identifier:"tr")),12.5); XCTAssertThrowsError(try Transfer.decodeCSV(Data("id,date,amount,category,note,kind\n\"bad".utf8))); var l=Ledger(); l.settings.cycleDay=32; XCTAssertThrowsError(try l.validated()) }
    func testOverspend() { var l=Ledger(); l.settings.budget=10; l.entries=[Entry(amount:20,category:.food,date:date(2026,12,12))]; let s=Summary(ledger:l,date:date(2026,12,12),calendar:cal); XCTAssertEqual(s.available,-10); XCTAssertEqual(s.daily(from:date(2026,12,12),calendar:cal),0) }
}


extension BudgetTests {
    func testPlanPostsOnce() {
        var l = Ledger(); var ex = BudgetExtras()
        let now = Date()
        ex.plans = [PaymentPlan(name:"Rent",amount:100,category:.bills,walletID:nil,next:now)]
        l.extras = ex; l.postDue(through:now); l.postDue(through:now)
        XCTAssertEqual(l.entries.count,1)
        XCTAssertEqual(l.entries.first?.amount,100)
    }
}

extension BudgetTests {
    func testTrashAndRestore() {
        var ledger = Ledger()
        let e = Entry(amount:10,category:.food)
        ledger.entries = [e]; ledger.trashEntries([e.id])
        XCTAssertTrue(ledger.entries.isEmpty)
        ledger.restoreEntry(e.id)
        XCTAssertEqual(ledger.entries,[e])
    }
    func testRefundRemaining() {
        var l = Ledger(); let e = Entry(amount:100,category:.shopping)
        var refund = Entry(amount:30,category:.shopping,kind:.income)
        refund.refundOf = e.id; l.entries = [e,refund]
        XCTAssertEqual(l.refundable(e.id),70)
    }
}

extension BudgetTests {
    func testWishlistValidationAndRanking() throws {
        var l = Ledger(); l.settings.budget = 100
        var ex = l.options; ex.wishlist = [WishItem(name:"Book",price:20)]; l.extras = ex
        l.entries = [Entry(amount:10,category:.food),Entry(amount:25,category:.shopping)]
        _ = try l.validated()
        let s = Summary(ledger:l)
        XCTAssertEqual(s.largestExpenses.first?.amount,25)
        XCTAssertTrue(s.canAfford(20))
        XCTAssertFalse(s.canAfford(100))
        XCTAssertGreaterThan(s.paydayCountdown(from:Date()),0)
    }
}

extension BudgetTests {
    func testPlaceRoundTripAndLegacyCSV() throws {
        var ledger = Ledger()
        var entry = Entry(amount:42,category:.food,date:date(2026,12,12))
        entry.location = "Cafe, Istanbul"
        ledger.entries = [entry]
        XCTAssertEqual(try Transfer.decodeJSON(Transfer.json(ledger)),ledger)
        XCTAssertEqual(try Transfer.decodeCSV(Transfer.csv(ledger.entries)),ledger.entries)
        let old = "id,date,amount,category,note,kind\n\(entry.id.uuidString),2026-12-12T00:00:00Z,42,food,,expense"
        XCTAssertNil(try Transfer.decodeCSV(Data(old.utf8)).first?.location)
        ledger.entries[0].location = String(repeating:"x",count:121)
        XCTAssertThrowsError(try ledger.validated())
    }
}

extension BudgetTests {
    func testRetiredForestThemeMigration() throws {
        var ledger = Ledger()
        var options = BudgetExtras(); options.accent = "forest"; ledger.extras = options
        let e = Entry(amount:23,category:.food)
        ledger.entries = [e]
        let migrated = try ledger.validated()
        XCTAssertEqual(migrated.options.accent,"green")
        XCTAssertEqual(migrated.entries,[e])
        XCTAssertEqual(try Transfer.decodeJSON(Transfer.json(ledger)).options.accent,"green")
    }
}

extension BudgetTests {
    func testFullBackupImportWithBOMAndPlanning() throws {
        var ledger = Ledger()
        ledger.settings.budget = 2500
        ledger.settings.language = "tr"
        ledger.settings.currency = "TRY"
        ledger.settings.onboarded = true
        var extras = BudgetExtras()
        let wallet = Wallet(name:"Cash",opening:100)
        extras.wallets = [wallet]
        extras.goals = [Goal(name:"Travel",target:1000,saved:250)]
        extras.wishlist = [WishItem(name:"Book",price:20)]
        var entry = Entry(amount:42,category:.food,note:"Lunch",date:date(2026,12,12),walletID:wallet.id)
        entry.location = "Cafe"; entry.tags = ["Lunch"]; entry.receipt = ReceiptFile(name:"test.jpg",data:Data([1,2,3]))
        extras.favorites = [FavoriteEntry(entry:entry)]
        ledger.extras = extras; ledger.entries = [entry]
        var bytes = Data([0xEF,0xBB,0xBF]); bytes.append(try Transfer.json(ledger))
        guard case .ledger(let loaded) = try Transfer.decodeBackup(bytes) else { return XCTFail("Expected JSON") }
        XCTAssertEqual(loaded,ledger)
    }
    func testBackupFormatDetectionAndLegacyJSON() throws {
        let id = UUID()
        let old = """
        {"version":1,"settings":{"budget":1000,"cycleDay":1,"currency":"TRY","language":"tr","theme":"system","onboarded":true},"entries":[{"id":"\(id.uuidString)","amount":50,"category":"food","note":"old","date":"2026-12-12T00:00:00Z","kind":"expense"}]}
        """
        guard case .ledger(let ledger) = try Transfer.decodeBackup(Data(old.utf8)) else { return XCTFail("Expected ledger") }
        XCTAssertEqual(ledger.entries.first?.id,id)
        XCTAssertNil(ledger.extras)
        let csv = "id,date,amount,category,note,kind\n\(id.uuidString),2026-12-12T00:00:00Z,50,food,old,expense\n\n"
        guard case .transactions(let entries) = try Transfer.decodeBackup(Data(csv.utf8)) else { return XCTFail("Expected CSV") }
        XCTAssertEqual(entries,ledger.entries)
        XCTAssertThrowsError(try Transfer.decodeBackup(Data("{}".utf8)))
        XCTAssertThrowsError(try Transfer.decodeBackup(Data("".utf8)))
    }
}
