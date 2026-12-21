import Foundation
import Observation
import os

@Observable
@MainActor
public final class RegisterStore {
    public static let shelfBaseCount = 6
    public static let maxLoggedItems = 20
    public static let maxSavedReceipts = 7

    public private(set) var bank: CopyBank
    public private(set) var dayState: DayState
    public var preferences: AppPreferences {
        didSet {
            let langChanged = oldValue.language != preferences.language
            savePreferences()
            if langChanged {
                reloadBankForCurrentLanguage()
            } else {
                syncWidget()
            }
        }
    }
    public private(set) var savedReceipts: [ReceiptPresentation]
    public private(set) var toastMessage: String?

    private let defaults: UserDefaults
    private let clock: @Sendable () -> Date
    private let bundle: Bundle
    private let logger = Logger(subsystem: "com.nothingmart.app", category: "RegisterStore")

    private static let dayStateKey = "nothingmart.dayState.v2"
    private static let prefsKey = "nothingmart.prefs.v2"
    private static let drawerKey = "nothingmart.drawer.v2"

    public init(
        bank: CopyBank? = nil,
        defaults: UserDefaults = .standard,
        bundle: Bundle = .main,
        clock: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.defaults = defaults
        self.bundle = bundle
        self.clock = clock

        let loadedPrefs: AppPreferences
        if let prefsData = defaults.data(forKey: Self.prefsKey),
           let decoded = try? JSONDecoder().decode(AppPreferences.self, from: prefsData) {
            loadedPrefs = decoded
        } else {
            loadedPrefs = AppPreferences()
        }
        self.preferences = loadedPrefs

        let zh = loadedPrefs.language.isChinese
        let resolvedBank = bank ?? CopyBankLoader.load(isChinese: zh, from: bundle)
        self.bank = resolvedBank

        if let drawerData = defaults.data(forKey: Self.drawerKey),
           let loadedDrawer = try? JSONDecoder().decode([ReceiptPresentation].self, from: drawerData) {
            self.savedReceipts = Array(loadedDrawer.prefix(Self.maxSavedReceipts))
        } else {
            self.savedReceipts = []
        }

        let now = clock()
        let today = WidgetSnapshot.todayKey(for: now)
        if let stateData = defaults.data(forKey: Self.dayStateKey),
           let loaded = try? JSONDecoder().decode(DayState.self, from: stateData),
           loaded.dayKey == today {
            self.dayState = loaded
            // Keep shelf/logged copy synced if launch argument forced a language override
            self.remapStateToCurrentBank()
        } else {
            self.dayState = Self.makeFreshDayState(bank: resolvedBank, date: now)
            self.persistDayState()
        }

        syncWidget()
    }

    // MARK: - Computed Properties

    public var isZh: Bool { preferences.language.isChinese }

    public var currentDate: Date { clock() }

    public var loggedCount: Int { dayState.logged.count }

    public var allShelfSelected: Bool {
        !dayState.shelfItems.isEmpty && dayState.shelfItems.allSatisfy { isLogged($0.id) }
    }

    public var effectiveStoreName: String {
        let custom = preferences.customStoreName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty {
            return isZh ? custom : custom.uppercased()
        }
        return preferences.skin.storeHeader(isZh: isZh)
    }

    public var effectiveClerkDisplay: String {
        let raw = preferences.clerkName.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty {
            return bank.clerks.first ?? (isZh ? "你自己" : "YOURSELF")
        }
        return raw
    }

    public func isLogged(_ itemID: String) -> Bool {
        dayState.logged.contains { $0.itemID == itemID }
    }

    public func loggedRecord(for itemID: String) -> LoggedItem? {
        dayState.logged.first { $0.itemID == itemID }
    }

    // MARK: - Language Switching

    public func reloadBankForCurrentLanguage() {
        let newBank = CopyBankLoader.load(isChinese: isZh, from: bundle)
        self.bank = newBank
        remapStateToCurrentBank()
        persistDayState()
        syncWidget()
    }

    private func remapStateToCurrentBank() {
        let itemMap = Dictionary(uniqueKeysWithValues: bank.items.map { ($0.id, $0) })

        dayState.shelfItems = dayState.shelfItems.map { existing in
            itemMap[existing.id] ?? existing
        }

        dayState.logged = dayState.logged.map { record in
            let mappedItem = itemMap[record.itemID]
            let newStamp = bank.stamps.contains(record.stamp)
                ? record.stamp
                : (bank.stamps.randomElement() ?? (isZh ? "已老实" : "SKIPPED"))
            return LoggedItem(
                id: record.id,
                itemID: record.itemID,
                name: mappedItem?.name ?? record.name,
                desc: mappedItem?.desc ?? record.desc,
                tags: mappedItem?.tags ?? record.tags,
                stamp: newStamp,
                order: record.order
            )
        }

        // Update default guest if it was a stock preset from the other language
        if !dayState.isFriendMode, !bank.defaultGuests.contains(dayState.guestName) {
            dayState.guestName = bank.defaultGuests.first ?? (isZh ? "沙发常驻市民" : "SOMEONE ON A COUCH")
        }
        if !bank.friendNotes.contains(dayState.friendNote) {
            dayState.friendNote = bank.friendNotes.first ?? (isZh ? "由热心朋友代开" : "PRINTED BY A CONCERNED FRIEND")
        }
        if !preferences.clerkName.isEmpty && !bank.clerks.contains(preferences.clerkName) {
            preferences.clerkName = bank.clerks.first ?? ""
        }
        refreshMatchedVerdict(avoidCurrent: false)
    }

    // MARK: - Daily Rollover

    public func checkMidnightRollover() {
        let now = clock()
        let today = WidgetSnapshot.todayKey(for: now)
        guard dayState.dayKey != today else { return }
        dayState = Self.makeFreshDayState(bank: bank, date: now)
        persistDayState()
        syncWidget()
    }

    // MARK: - Shelf Actions

    public func toggleItem(_ item: DontDoItem) {
        checkMidnightRollover()
        if let index = dayState.logged.firstIndex(where: { $0.itemID == item.id }) {
            dayState.logged.remove(at: index)
        } else {
            guard dayState.logged.count < Self.maxLoggedItems else {
                showToast(L10n.t("Register full (20 items). Print first.", "收银机满 20 件了，先打张小票吧", isZh: isZh))
                return
            }
            let stamp = bank.stamps.randomElement() ?? (isZh ? "已老实" : "SKIPPED")
            let nextOrder = (dayState.logged.map(\.order).max() ?? 0) + 1
            dayState.logged.append(
                LoggedItem(
                    itemID: item.id,
                    name: item.name,
                    desc: item.desc,
                    tags: item.tags,
                    stamp: stamp,
                    order: nextOrder
                )
            )
        }
        refreshMatchedVerdict(avoidCurrent: false)
        persistDayState()
        syncWidget()
    }

    public func toggleCompAll() {
        checkMidnightRollover()
        if allShelfSelected {
            dayState.logged.removeAll()
        } else {
            for item in dayState.shelfItems where !isLogged(item.id) {
                guard dayState.logged.count < Self.maxLoggedItems else { break }
                let stamp = bank.stamps.randomElement() ?? (isZh ? "已老实" : "SKIPPED")
                let nextOrder = (dayState.logged.map(\.order).max() ?? 0) + 1
                dayState.logged.append(
                    LoggedItem(
                        itemID: item.id,
                        name: item.name,
                        desc: item.desc,
                        tags: item.tags,
                        stamp: stamp,
                        order: nextOrder
                    )
                )
            }
        }
        refreshMatchedVerdict(avoidCurrent: false)
        persistDayState()
        syncWidget()
    }

    public func shuffleUnselected() {
        checkMidnightRollover()
        let unselectedIndices = dayState.shelfItems.indices.filter { !isLogged(dayState.shelfItems[$0].id) }
        guard !unselectedIndices.isEmpty else {
            showToast(L10n.t("Shelf cleared out. Head to checkout.", "货架已搬空，请直接打票结账", isZh: isZh))
            return
        }

        let currentIDs = Set(dayState.shelfItems.map(\.id))
        let candidates = prioritizedPool(for: clock()).filter { !currentIDs.contains($0.id) }
        guard !candidates.isEmpty else {
            showToast(L10n.t("Back room is empty. That's all we stock.", "仓库已搬空，今天只有这些货", isZh: isZh))
            return
        }

        let replaceCount = min(3, unselectedIndices.count, candidates.count)
        let targetIndices = Array(unselectedIndices.shuffled().prefix(replaceCount))
        let replacements = Array(candidates.shuffled().prefix(replaceCount))

        for (slotIdx, newItem) in zip(targetIndices, replacements) {
            dayState.shelfItems[slotIdx] = newItem
        }
        persistDayState()
    }

    public func addCustomItem(
        name rawName: String,
        desc rawDesc: String,
        friendMode: Bool,
        friendGuestName: String
    ) {
        checkMidnightRollover()
        let maxLen = isZh ? 12 : 18
        let cleanName = String(rawName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxLen))
        guard !cleanName.isEmpty else { return }

        let cleanDesc = String(rawDesc.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
        let finalDesc = cleanDesc.isEmpty
            ? L10n.t("Filed under not happening today.", "今天已确认不发生", isZh: isZh)
            : cleanDesc
        let item = DontDoItem(
            id: "custom_\(UUID().uuidString.prefix(8))",
            name: cleanName,
            desc: finalDesc,
            tags: ["self"],
            isCustom: true
        )

        dayState.shelfItems.append(item)

        if dayState.logged.count < Self.maxLoggedItems {
            let stamp = bank.stamps.randomElement() ?? (isZh ? "已老实" : "SKIPPED")
            let nextOrder = (dayState.logged.map(\.order).max() ?? 0) + 1
            dayState.logged.append(
                LoggedItem(
                    itemID: item.id,
                    name: item.name,
                    desc: item.desc,
                    tags: item.tags,
                    stamp: stamp,
                    order: nextOrder
                )
            )
        }

        dayState.isFriendMode = friendMode
        if friendMode {
            let trimmedGuest = friendGuestName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedGuest.isEmpty {
                dayState.guestName = isZh ? trimmedGuest : trimmedGuest.uppercased()
            }
            if dayState.friendNote.isEmpty {
                dayState.friendNote = bank.friendNotes.randomElement() ?? L10n.t("PRINTED BY A CONCERNED FRIEND", "由热心朋友代开", isZh: isZh)
            }
        }

        refreshMatchedVerdict(avoidCurrent: false)
        persistDayState()
        syncWidget()
    }

    // MARK: - Receipt Controls

    public func cycleVerdict() {
        refreshMatchedVerdict(avoidCurrent: true)
        persistDayState()
    }

    public func cycleGuestPreset() {
        let guests = bank.defaultGuests
        guard !guests.isEmpty else { return }
        if let idx = guests.firstIndex(of: dayState.guestName) {
            dayState.guestName = guests[(idx + 1) % guests.count]
        } else {
            dayState.guestName = guests[0]
        }
        dayState.isFriendMode = false
        persistDayState()
    }

    public func updateGuest(name: String, isFriendMode: Bool) {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.isEmpty {
            dayState.guestName = bank.defaultGuests.first ?? (isZh ? "沙发常驻市民" : "WALK-IN GUEST")
        } else {
            dayState.guestName = isZh ? cleaned : cleaned.uppercased()
        }
        dayState.isFriendMode = isFriendMode
        if isFriendMode {
            dayState.friendNote = bank.friendNotes.randomElement() ?? L10n.t("PRINTED BY A CONCERNED FRIEND", "由热心朋友代开", isZh: isZh)
        }
        persistDayState()
    }

    public func currentReceipt(isProUnlocked: Bool) -> ReceiptPresentation {
        let zh = isZh
        let activeSkin = (!preferences.skin.isPro || isProUnlocked) ? preferences.skin : .daylight
        let verdict = bank.verdicts.first(where: { $0.id == dayState.verdictID }) ?? matchedVerdicts().first ?? bank.verdicts[0]

        let sortedItems = dayState.logged.sorted { $0.order < $1.order }
        let bulkRule = bank.easterEggs.first { $0.type == "bonusLine" }
        let qualifiesBulk = sortedItems.count >= (bulkRule?.minItems ?? 5)

        let lowInkEgg = bank.easterEggs.first { $0.type == "lowInk" }
        let luckyEgg = bank.easterEggs.first { $0.type == "footerNote" }

        var footerEgg: String?
        if dayState.lowInkTriggered, let note = lowInkEgg?.note {
            footerEgg = note
        } else if dayState.luckyEggTriggered, let note = luckyEgg?.note {
            footerEgg = note
        }

        let storeTitle: String
        let customStore = preferences.customStoreName.trimmingCharacters(in: .whitespacesAndNewlines)
        if isProUnlocked, !customStore.isEmpty {
            storeTitle = zh ? customStore : customStore.uppercased()
        } else {
            storeTitle = activeSkin.storeHeader(isZh: zh)
        }

        let clerk: String
        if isProUnlocked {
            clerk = zh ? effectiveClerkDisplay : effectiveClerkDisplay.uppercased()
        } else {
            clerk = bank.clerks.first ?? (zh ? "你自己" : "YOURSELF")
        }

        return ReceiptPresentation(
            id: "\(dayState.dayKey)_\(dayState.receiptNo)",
            dayKey: dayState.dayKey,
            printedAt: clock(),
            receiptNo: dayState.receiptNo,
            storeName: storeTitle,
            subtitle: activeSkin.subtitle(isZh: zh),
            clerkName: clerk,
            guestName: dayState.guestName,
            isFriendMode: dayState.isFriendMode,
            friendNote: dayState.isFriendMode ? dayState.friendNote : nil,
            items: sortedItems,
            verdictText: verdict.text,
            skin: activeSkin,
            lowInkMode: dayState.lowInkTriggered,
            bonusLineLabel: qualifiesBulk ? (bulkRule?.label ?? (zh ? "满额加赠" : "BULK BONUS")) : nil,
            bonusLineValue: qualifiesBulk ? (bulkRule?.value ?? (zh ? "空气 1 份" : "1 BAG OF AIR")) : nil,
            footerEggNote: footerEgg,
            footer: bank.store.footer,
            isChinese: zh
        )
    }

    public func archiveCurrentReceiptIfEnabled(isProUnlocked: Bool) {
        guard preferences.keepSevenDayBox else { return }
        let receipt = currentReceipt(isProUnlocked: isProUnlocked)
        savedReceipts.removeAll { $0.dayKey == receipt.dayKey }
        savedReceipts.insert(receipt, at: 0)
        if savedReceipts.count > Self.maxSavedReceipts {
            savedReceipts = Array(savedReceipts.prefix(Self.maxSavedReceipts))
        }
        persistDrawer()
    }

    public func clearTodayRegister() {
        dayState = Self.makeFreshDayState(bank: bank, date: clock())
        persistDayState()
        syncWidget()
        showToast(L10n.t("Today's register cleared.", "今日记录已清空", isZh: isZh))
    }

    public func clearReceiptDrawer() {
        savedReceipts.removeAll()
        persistDrawer()
        showToast(L10n.t("Receipt box emptied.", "小票夹已清空", isZh: isZh))
    }

    public func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }

    // MARK: - Smart Verdict Matching

    public func currentTimeSlot(for date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 0..<5: return "late_night"
        case 5..<12: return "morning"
        case 12..<18: return "afternoon"
        default: return "evening"
        }
    }

    public func matchedVerdicts() -> [Verdict] {
        let count = dayState.logged.count
        if count == 0 {
            let zeroPool = bank.verdicts.filter { $0.countRule == "zero" }
            return zeroPool.isEmpty ? bank.verdicts : zeroPool
        }

        let slot = currentTimeSlot(for: clock())
        let activeTags = Set(dayState.logged.flatMap(\.tags))

        var pool: [Verdict] = []
        if count >= 6 {
            pool.append(contentsOf: bank.verdicts.filter { $0.countRule == "bulk" })
        }
        pool.append(contentsOf: bank.verdicts.filter { $0.countRule == "any" && $0.timeSlot == slot })
        let tagMatched = bank.verdicts.filter { v in
            v.countRule == "any" && v.timeSlot == "any" && !v.tags.contains("any") && !Set(v.tags).isDisjoint(with: activeTags)
        }
        pool.append(contentsOf: tagMatched)
        let universal = bank.verdicts.filter { $0.countRule == "any" && $0.timeSlot == "any" && $0.tags.contains("any") }
        pool.append(contentsOf: universal)

        var seen = Set<String>()
        let unique = pool.filter { seen.insert($0.id).inserted }
        return unique.isEmpty ? bank.verdicts : unique
    }

    private func refreshMatchedVerdict(avoidCurrent: Bool) {
        let pool = matchedVerdicts()
        guard !pool.isEmpty else { return }

        if !avoidCurrent, pool.contains(where: { $0.id == dayState.verdictID }) {
            return
        }

        let filtered = pool.filter { $0.id != dayState.verdictID }
        let pickPool = filtered.isEmpty ? pool : filtered
        if let chosen = pickPool.randomElement() {
            dayState.verdictID = chosen.id
        }
    }

    // MARK: - Helpers & Persistence

    private func prioritizedPool(for date: Date) -> [DontDoItem] {
        let weekday = Calendar.current.component(.weekday, from: date)
        let todayDayTags: Set<String>
        switch weekday {
        case 2: todayDayTags = ["monday", "weekday"]
        case 6: todayDayTags = ["friday", "weekday"]
        case 1, 7: todayDayTags = ["weekend"]
        default: todayDayTags = ["weekday"]
        }

        let matchingDay = bank.items.filter { item in
            guard let tags = item.dayTags else { return false }
            return !Set(tags).isDisjoint(with: todayDayTags)
        }.shuffled()

        let general = bank.items.filter { $0.dayTags == nil }.shuffled()
        return Array(matchingDay.prefix(2)) + general + Array(matchingDay.dropFirst(2))
    }

    private static func makeFreshDayState(bank: CopyBank, date: Date) -> DayState {
        let dayKey = WidgetSnapshot.todayKey(for: date)
        let compactDate = dayKey.replacingOccurrences(of: "-", with: "")
        let mmdd = String(compactDate.suffix(4))
        let yyyy = String(compactDate.prefix(4))
        let serial = String(format: "%03d", Int.random(in: 1...999))
        let receiptNo = "NO. \(yyyy)-\(mmdd)-\(serial)"

        let shelf = Array(bank.items.shuffled().prefix(shelfBaseCount))
        let zeroVerdict = bank.verdicts.first(where: { $0.countRule == "zero" }) ?? bank.verdicts.first
        let lowInkRoll = Double.random(in: 0..<1) < 0.05
        let luckyRoll = !lowInkRoll && (Double.random(in: 0..<1) < 0.08)

        return DayState(
            dayKey: dayKey,
            shelfItems: shelf,
            logged: [],
            receiptNo: receiptNo,
            guestName: bank.defaultGuests.first ?? "WALK-IN GUEST",
            isFriendMode: false,
            friendNote: bank.friendNotes.first ?? "PRINTED BY A CONCERNED FRIEND",
            verdictID: zeroVerdict?.id ?? "",
            lowInkTriggered: lowInkRoll,
            luckyEggTriggered: luckyRoll
        )
    }

    private func persistDayState() {
        do {
            let data = try JSONEncoder().encode(dayState)
            defaults.set(data, forKey: Self.dayStateKey)
        } catch {
            logger.error("Failed to save DayState: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func savePreferences() {
        do {
            let data = try JSONEncoder().encode(preferences)
            defaults.set(data, forKey: Self.prefsKey)
        } catch {
            logger.error("Failed to save preferences: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func persistDrawer() {
        do {
            let data = try JSONEncoder().encode(savedReceipts)
            defaults.set(data, forKey: Self.drawerKey)
        } catch {
            logger.error("Failed to save receipt drawer: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func syncWidget() {
        let previews = dayState.logged
            .sorted { $0.order < $1.order }
            .prefix(2)
            .map { WidgetLoggedPreview(id: $0.id, name: $0.name, stamp: $0.stamp) }

        let snapshot = WidgetSnapshot(
            dayKey: dayState.dayKey,
            storeName: effectiveStoreName,
            dateLabel: L10n.widgetDateString(for: clock(), isZh: isZh),
            loggedCount: dayState.logged.count,
            items: Array(previews),
            isChinese: isZh
        )
        snapshot.save()
    }
}
