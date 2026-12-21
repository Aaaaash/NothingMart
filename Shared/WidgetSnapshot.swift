import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

public struct WidgetLoggedPreview: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let stamp: String

    public init(id: String, name: String, stamp: String) {
        self.id = id
        self.name = name
        self.stamp = stamp
    }
}

public struct WidgetSnapshot: Codable, Hashable, Sendable {
    public static let suiteName = "group.com.baoxubing.nothingmart.shared"
    public static let storageKey = "nothingmart.widget.snapshot.v1"

    public let dayKey: String
    public let storeName: String
    public let dateLabel: String
    public let loggedCount: Int
    public let items: [WidgetLoggedPreview]
    public let isChinese: Bool

    public init(
        dayKey: String,
        storeName: String,
        dateLabel: String,
        loggedCount: Int,
        items: [WidgetLoggedPreview],
        isChinese: Bool = AppLanguage.system.isChinese
    ) {
        self.dayKey = dayKey
        self.storeName = storeName
        self.dateLabel = dateLabel
        self.loggedCount = loggedCount
        self.items = items
        self.isChinese = isChinese
    }

    public static var placeholder: WidgetSnapshot {
        let zh = AppLanguage.system.isChinese
        return WidgetSnapshot(
            dayKey: Self.todayKey(),
            storeName: zh ? "无事便利店" : "NOTHING MART",
            dateLabel: L10n.widgetDateString(for: Date(), isZh: zh),
            loggedCount: 3,
            items: zh
                ? [
                    WidgetLoggedPreview(id: "w1", name: "有氧运动", stamp: "已老实"),
                    WidgetLoggedPreview(id: "w2", name: "回复消息", stamp: "已转人工")
                ]
                : [
                    WidgetLoggedPreview(id: "w1", name: "Cardio", stamp: "SKIPPED"),
                    WidgetLoggedPreview(id: "w2", name: "Reply to Texts", stamp: "WAIVED")
                ],
            isChinese: zh
        )
    }

    public static func todayKey(for date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    public static func load() -> WidgetSnapshot {
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        let defaultZh = AppLanguage.system.isChinese
        guard let data = defaults.data(forKey: storageKey),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return WidgetSnapshot(
                dayKey: todayKey(),
                storeName: defaultZh ? "无事便利店" : "NOTHING MART",
                dateLabel: L10n.widgetDateString(for: Date(), isZh: defaultZh),
                loggedCount: 0,
                items: [],
                isChinese: defaultZh
            )
        }
        if snapshot.dayKey != todayKey() {
            return WidgetSnapshot(
                dayKey: todayKey(),
                storeName: snapshot.storeName,
                dateLabel: L10n.widgetDateString(for: Date(), isZh: snapshot.isChinese),
                loggedCount: 0,
                items: [],
                isChinese: snapshot.isChinese
            )
        }
        return snapshot
    }

    public func save() {
        let defaults = UserDefaults(suiteName: Self.suiteName) ?? .standard
        if let data = try? JSONEncoder().encode(self) {
            defaults.set(data, forKey: Self.storageKey)
        }
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
