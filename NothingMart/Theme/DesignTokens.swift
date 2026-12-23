import SwiftUI

public enum NothingTokens {
    // Direction A: Swiss Editorial Tally Sheet / Tactile Newsprint Palette (zero red, zero gradients)
    public static let canvasBg = Color(hex: 0xF4EFE4)
    public static let receiptBackdrop = Color(hex: 0xDCD4C2)
    public static let paper = Color(hex: 0xFFFDF7)
    public static let paperSelected = Color(hex: 0xE7E0CF)
    public static let ink = Color(hex: 0x1D1A15)
    public static let inkSecondary = Color(hex: 0x7A7162)
    public static let gridRule = Color(hex: 0x1D1A15, opacity: 0.24)
    public static let gridBorder = Color(hex: 0x1D1A15, opacity: 0.85)
    public static let hairline = Color(hex: 0xC9BFA9)

    public static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    public static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

public enum ReceiptSkin: String, Codable, CaseIterable, Identifiable, Sendable {
    case daylight
    case threeAM
    case cyber
    case cornerStore

    public var id: String { rawValue }

    public func displayName(isZh: Bool) -> String {
        switch self {
        case .daylight: return isZh ? "无事便利店" : "Daylight Mart"
        case .threeAM: return isZh ? "凌晨三点便利店" : "3AM Mart"
        case .cyber: return isZh ? "赛博便利店" : "Cyber Mart"
        case .cornerStore: return isZh ? "老家小卖部" : "Corner Store"
        }
    }

    public func storeHeader(isZh: Bool) -> String {
        switch self {
        case .daylight: return isZh ? "无事便利店" : "NOTHING MART"
        case .threeAM: return isZh ? "凌晨三点便利店" : "3AM MART"
        case .cyber: return isZh ? "赛博便利店 // V1.0" : "CYBER MART // V1.0"
        case .cornerStore: return isZh ? "老家小卖部" : "CORNER STORE"
        }
    }

    public func subtitle(isZh: Bool) -> String {
        switch self {
        case .daylight: return "TODAY, NOTHING HAPPENED"
        case .threeAM: return isZh ? "夜班营业中 · 还没睡" : "NIGHT SHIFT · STILL AWAKE"
        case .cyber: return isZh ? "ERR 404: 动力未响应" : "ERR 404: MOTIVATION"
        case .cornerStore: return isZh ? "胡同口手写记账本" : "NEIGHBORHOOD REGISTER"
        }
    }

    public var paperColor: Color {
        switch self {
        case .daylight: return Color(hex: 0xFFFDF7)
        case .threeAM: return Color(hex: 0xF7F7F5)
        case .cyber: return Color(hex: 0x111412)
        case .cornerStore: return Color(hex: 0xF6ECCE)
        }
    }

    public var backdropColor: Color {
        switch self {
        case .daylight: return Color(hex: 0xDCD4C2)
        case .threeAM: return Color(hex: 0x1A1917)
        case .cyber: return Color(hex: 0x090C0A)
        case .cornerStore: return Color(hex: 0xD9CCB0)
        }
    }

    public var inkColor: Color {
        switch self {
        case .daylight: return Color(hex: 0x1D1A15)
        case .threeAM: return Color(hex: 0x181818)
        case .cyber: return Color(hex: 0x7ED984)
        case .cornerStore: return Color(hex: 0x35291E)
        }
    }

    public var secondaryInkColor: Color {
        switch self {
        case .daylight: return Color(hex: 0x7A7162)
        case .threeAM: return Color(hex: 0x676767)
        case .cyber: return Color(hex: 0x4E8E53)
        case .cornerStore: return Color(hex: 0x7A6852)
        }
    }

    public var ruleColor: Color {
        switch self {
        case .daylight: return Color(hex: 0xC9BFA9)
        case .threeAM: return Color(hex: 0xCCCCCC)
        case .cyber: return Color(hex: 0x264429)
        case .cornerStore: return Color(hex: 0xC6B48F)
        }
    }

    public var isDarkBackdrop: Bool {
        self == .threeAM || self == .cyber
    }

    // Wall thumbnail paper palette: makes all 4 skins visually distinct on the warm archival pinboard.
    public var wallPaperColor: Color {
        switch self {
        case .daylight: return Color(hex: 0xFFFDF8)
        case .threeAM: return Color(hex: 0x1F1E1C)
        case .cyber: return Color(hex: 0x101714)
        case .cornerStore: return Color(hex: 0xF4EBD3)
        }
    }

    public var wallInkColor: Color {
        switch self {
        case .daylight: return Color(hex: 0x1D1A15)
        case .threeAM: return Color(hex: 0xF3F0E8)
        case .cyber: return Color(hex: 0x7BF1B8)
        case .cornerStore: return Color(hex: 0x35291E)
        }
    }

    public var wallSecondaryInkColor: Color {
        switch self {
        case .daylight: return Color(hex: 0x7A7162)
        case .threeAM: return Color(hex: 0xA49E92)
        case .cyber: return Color(hex: 0x52A87E)
        case .cornerStore: return Color(hex: 0x7A6852)
        }
    }

    public var wallRuleColor: Color {
        switch self {
        case .daylight: return Color(hex: 0xD2C9B6)
        case .threeAM: return Color(hex: 0x3D3A35)
        case .cyber: return Color(hex: 0x224234)
        case .cornerStore: return Color(hex: 0xC9B894)
        }
    }

    public var isDarkWallPaper: Bool {
        self == .threeAM || self == .cyber
    }
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
