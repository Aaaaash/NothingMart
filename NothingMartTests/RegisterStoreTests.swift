import Vision
import XCTest
@testable import NothingMart

private final class MutableClock: @unchecked Sendable {
    private let lock = NSLock()
    private var currentDate: Date

    init(_ date: Date) {
        self.currentDate = date
    }

    func now() -> Date {
        lock.lock()
        defer { lock.unlock() }
        return currentDate
    }

    func set(_ date: Date) {
        lock.lock()
        defer { lock.unlock() }
        currentDate = date
    }
}

@MainActor
final class RegisterStoreTests: XCTestCase {
    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suite = "com.nothingmart.tests.\(UUID().uuidString)"
        return (UserDefaults(suiteName: suite)!, suite)
    }

    func testInitialShelfHasSixUniqueItemsAndZeroLogged() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(), defaults: defaults)
        XCTAssertEqual(store.dayState.shelfItems.count, 6)
        XCTAssertEqual(Set(store.dayState.shelfItems.map(\.id)).count, 6)
        XCTAssertEqual(store.loggedCount, 0)
    }

    func testShuffleKeepsLoggedItemsIntact() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(), defaults: defaults)
        let first = store.dayState.shelfItems[0]
        let second = store.dayState.shelfItems[1]
        store.toggleItem(first)
        store.toggleItem(second)

        store.shuffleUnselected()

        XCTAssertEqual(store.dayState.shelfItems[0].id, first.id)
        XCTAssertEqual(store.dayState.shelfItems[1].id, second.id)
        XCTAssertTrue(store.isLogged(first.id))
        XCTAssertTrue(store.isLogged(second.id))
    }

    func testCompAllSelectsAndClearsAll() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(), defaults: defaults)
        store.toggleCompAll()
        XCTAssertTrue(store.allShelfSelected)
        XCTAssertEqual(store.loggedCount, 6)

        store.toggleCompAll()
        XCTAssertFalse(store.allShelfSelected)
        XCTAssertEqual(store.loggedCount, 0)
    }

    func testMidnightRolloverResetsLoggedItems() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let day1 = Date()
        let day2 = Calendar.current.date(byAdding: .day, value: 1, to: day1)!
        let clock = MutableClock(day1)

        let store = RegisterStore(
            bank: CopyBankLoader.load(),
            defaults: defaults,
            clock: { clock.now() }
        )

        store.toggleItem(store.dayState.shelfItems[0])
        XCTAssertEqual(store.loggedCount, 1)

        clock.set(day2)
        store.checkMidnightRollover()
        XCTAssertEqual(store.loggedCount, 0)
        XCTAssertEqual(store.dayState.dayKey, WidgetSnapshot.todayKey(for: day2))
    }

    func testZeroItemsUsesZeroCountVerdictPool() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(), defaults: defaults)
        let verdicts = store.matchedVerdicts()
        XCTAssertFalse(verdicts.isEmpty)
        XCTAssertTrue(verdicts.allSatisfy { $0.countRule == "zero" })
    }

    func testAddCustomItemWithFriendModeLogsAndUpdatesGuest() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(isChinese: false), defaults: defaults)
        store.preferences.language = .english
        store.addCustomItem(
            name: "Fold the Laundry",
            desc: "The chair holds it fine.",
            friendMode: true,
            friendGuestName: "Alex"
        )

        XCTAssertEqual(store.loggedCount, 1)
        XCTAssertTrue(store.dayState.isFriendMode)
        XCTAssertEqual(store.dayState.guestName, "ALEX")
        let receipt = store.currentReceipt()
        XCTAssertEqual(receipt.items.first?.name, "Fold the Laundry")
        XCTAssertNotNil(receipt.friendNote)
    }

    func testReceiptWallArchivesPersonalAndFriendSeparatelyDeletesAndRendersPoster() throws {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(isChinese: false), defaults: defaults)
        store.preferences.keepSevenDayBox = true
        store.toggleItem(store.dayState.shelfItems[0])
        store.archiveCurrentReceiptIfEnabled()
        XCTAssertEqual(store.savedReceipts.count, 1)
        XCTAssertEqual(store.totalArchivedSkippedCount, 1)

        // Same-day friend gift receipt stays separate on the wall
        store.updateGuest(name: "Alex", isFriendMode: true)
        store.toggleItem(store.dayState.shelfItems[1])
        store.archiveCurrentReceiptIfEnabled()
        XCTAssertEqual(store.savedReceipts.count, 2)
        XCTAssertEqual(store.totalArchivedSkippedCount, 3)

        // Poster export renders crisp 1080px-wide image
        let poster = try XCTUnwrap(
            ReceiptExporter.renderWallImage(
                receipts: store.savedReceipts,
                totalSkipped: store.totalArchivedSkippedCount,
                isZh: false
            )
        )
        XCTAssertEqual(Int(poster.size.width * poster.scale), 1080)

        // Tear single receipt off wall
        let firstID = store.savedReceipts[0].id
        store.deleteSavedReceipt(id: firstID)
        XCTAssertEqual(store.savedReceipts.count, 1)

        store.clearReceiptDrawer()
        XCTAssertTrue(store.savedReceipts.isEmpty)
    }

    func testCurrentReceiptIsStableAcrossRepeatedCalls() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = RegisterStore(bank: CopyBankLoader.load(isChinese: false), defaults: defaults)
        store.toggleItem(store.dayState.shelfItems[0])
        let first = store.currentReceipt()
        let second = store.currentReceipt()
        XCTAssertEqual(first, second)
    }

    func testScannableCode128BarcodeDecodesBackToEasterEgg() throws {
        let expected = BarcodeEasterEgg.payload(for: "NO. 2026-1221-003")
        let cgImage = try XCTUnwrap(
            BarcodeEasterEgg.generateCGImage(payload: expected, ink: .black, background: .white)
        )
        XCTAssertGreaterThan(cgImage.width, 200)
        XCTAssertGreaterThan(cgImage.height, 80)

        let request = VNDetectBarcodesRequest()
        request.revision = VNDetectBarcodesRequestRevision1
        request.symbologies = [.code128]
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        let decoded = request.results?.first?.payloadStringValue
        XCTAssertEqual(decoded, expected)
    }

    func testBilingualCopyBanksHaveExpandedPoolAndLanguageSwitchPreservesLoggedIDs() {
        let (defaults, suite) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let enBank = CopyBankLoader.load(isChinese: false)
        let zhBank = CopyBankLoader.load(isChinese: true)
        XCTAssertEqual(enBank.items.count, 180)
        XCTAssertEqual(zhBank.items.count, 180)
        XCTAssertEqual(enBank.verdicts.count, 70)
        XCTAssertEqual(zhBank.verdicts.count, 70)
        XCTAssertEqual(enBank.stamps.count, 24)
        XCTAssertEqual(zhBank.stamps.count, 24)
        XCTAssertEqual(enBank.items.map(\.id), zhBank.items.map(\.id))
        XCTAssertEqual(Set(enBank.items.map(\.name)).count, 180)
        XCTAssertEqual(Set(zhBank.items.map(\.name)).count, 180)
        XCTAssertEqual(zhBank.store.defaultName, "无事便利店")

        let store = RegisterStore(defaults: defaults)
        store.preferences.language = .english
        let picked = store.dayState.shelfItems[0]
        store.toggleItem(picked)
        XCTAssertEqual(store.loggedCount, 1)

        store.preferences.language = .chinese
        XCTAssertTrue(store.isZh)
        XCTAssertEqual(store.loggedCount, 1)
        XCTAssertEqual(store.dayState.logged[0].itemID, picked.id)
        XCTAssertEqual(store.effectiveStoreName, "无事便利店")
    }
}
