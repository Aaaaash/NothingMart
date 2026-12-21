import Foundation

public enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case english
    case chinese

    public var id: String { rawValue }

    public var isChinese: Bool {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--lang-zh") { return true }
        if args.contains("--lang-en") { return false }

        switch self {
        case .english:
            return false
        case .chinese:
            return true
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.hasPrefix("zh")
        }
    }

    public func displayLabel(inZh zh: Bool) -> String {
        switch self {
        case .system: return zh ? "跟随系统" : "System"
        case .english: return "English"
        case .chinese: return "简体中文"
        }
    }
}

public enum L10n {
    public static func t(_ en: String, _ zh: String, isZh: Bool) -> String {
        isZh ? zh : en
    }

    public static func topDateString(for date: Date, isZh: Bool) -> String {
        let f = DateFormatter()
        if isZh {
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = "M月d日 EEE · HH:mm"
            return f.string(from: date)
        } else {
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "EEE, MMM d · h:mm a"
            return f.string(from: date).uppercased()
        }
    }

    public static func receiptDateString(for date: Date, isZh: Bool) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = isZh ? "yyyy-MM-dd HH:mm" : "MMM d, yyyy HH:mm"
        return isZh ? f.string(from: date) : f.string(from: date).uppercased()
    }

    public static func widgetDateString(for date: Date, isZh: Bool) -> String {
        let f = DateFormatter()
        if isZh {
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = "M月d日 EEE"
            return f.string(from: date)
        } else {
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "EEE MMM d"
            return f.string(from: date).uppercased()
        }
    }
}
