import Foundation

public struct CopyBank: Codable, Sendable {
    public struct StoreDefaults: Codable, Sendable {
        public let defaultName: String
        public let subtitle: String
        public let currencySymbol: String
        public let footer: String
    }

    public struct EasterEggRule: Codable, Sendable, Identifiable {
        public let id: String
        public let type: String
        public let probability: Double?
        public let minItems: Int?
        public let label: String?
        public let value: String?
        public let note: String?
    }

    public let schemaVersion: String
    public let locale: String
    public let store: StoreDefaults
    public let stamps: [String]
    public let clerks: [String]
    public let defaultGuests: [String]
    public let friendNotes: [String]
    public let easterEggs: [EasterEggRule]
    public let items: [DontDoItem]
    public let verdicts: [Verdict]
}

public struct DontDoItem: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let desc: String
    public let tags: [String]
    public let dayTags: [String]?
    public let isCustom: Bool?

    public init(
        id: String,
        name: String,
        desc: String,
        tags: [String] = ["self"],
        dayTags: [String]? = nil,
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.desc = desc
        self.tags = tags
        self.dayTags = dayTags
        self.isCustom = isCustom
    }
}

public struct LoggedItem: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let itemID: String
    public let name: String
    public let desc: String
    public let tags: [String]
    public let stamp: String
    public let order: Int

    public init(
        id: String = UUID().uuidString,
        itemID: String,
        name: String,
        desc: String,
        tags: [String],
        stamp: String,
        order: Int
    ) {
        self.id = id
        self.itemID = itemID
        self.name = name
        self.desc = desc
        self.tags = tags
        self.stamp = stamp
        self.order = order
    }
}

public struct Verdict: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let text: String
    public let tags: [String]
    public let timeSlot: String
    public let countRule: String
}

public struct ReceiptPresentation: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let dayKey: String
    public let printedAt: Date
    public let receiptNo: String
    public let storeName: String
    public let subtitle: String
    public let clerkName: String
    public let guestName: String
    public let isFriendMode: Bool
    public let friendNote: String?
    public let items: [LoggedItem]
    public let verdictText: String
    public let skin: ReceiptSkin
    public let lowInkMode: Bool
    public let bonusLineLabel: String?
    public let bonusLineValue: String?
    public let footerEggNote: String?
    public let footer: String
    public let isChinese: Bool
}

public struct DayState: Codable, Sendable {
    public var dayKey: String
    public var updatedAt: Date
    public var shelfItems: [DontDoItem]
    public var logged: [LoggedItem]
    public var receiptNo: String
    public var guestName: String
    public var isFriendMode: Bool
    public var friendNote: String
    public var verdictID: String
    public var lowInkTriggered: Bool
    public var luckyEggTriggered: Bool
}

public struct AppPreferences: Codable, Sendable {
    public var language: AppLanguage = .system
    public var skin: ReceiptSkin = .daylight
    public var clerkName: String = ""
    public var customStoreName: String = ""
    public var keepSevenDayBox: Bool = true
    public var hapticsEnabled: Bool = true
}
