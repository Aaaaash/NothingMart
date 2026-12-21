import Foundation
import os

public enum CopyBankLoader {
    private static let logger = Logger(subsystem: "com.nothingmart.app", category: "CopyBankLoader")

    public static func load(isChinese: Bool = AppLanguage.system.isChinese, from bundle: Bundle = .main) -> CopyBank {
        let resourceName = isChinese ? "copy-bank-zh-v1" : "copy-bank-en-v1"
        if let url = bundle.url(forResource: resourceName, withExtension: "json") {
            do {
                let data = try Data(contentsOf: url)
                return try JSONDecoder().decode(CopyBank.self, from: data)
            } catch {
                logger.error("Failed to decode \(resourceName, privacy: .public).json: \(error.localizedDescription, privacy: .public)")
            }
        }
        return isChinese ? fallbackChineseBank : fallbackEnglishBank
    }

    public static let fallbackEnglishBank = CopyBank(
        schemaVersion: "1.0.0-fallback",
        locale: "en-US",
        store: .init(
            defaultName: "NOTHING MART",
            subtitle: "TODAY, NOTHING HAPPENED",
            currencySymbol: "$",
            footer: "VALID TODAY ONLY · NO REFUNDS · SEE YOU TOMORROW (OR NOT)"
        ),
        stamps: ["SKIPPED", "NOT TODAY", "WAIVED", "NOPE", "ON HOLD", "VOID"],
        clerks: ["YOURSELF", "SELF-CHECKOUT", "STRAY CAT", "INSOMNIA"],
        defaultGuests: ["SOMEONE ON A COUCH", "WALK-IN GUEST"],
        friendNotes: ["PRINTED BY A CONCERNED FRIEND"],
        easterEggs: [],
        items: [
            DontDoItem(id: "i001", name: "Cardio", desc: "Muscles and couch signed a peace treaty.", tags: ["body"]),
            DontDoItem(id: "i002", name: "Read 10 Pages", desc: "Opened to page 7. Felt rushed. Closed it.", tags: ["focus"]),
            DontDoItem(id: "i003", name: "Wake Up Early", desc: "Alarm rang six times and lost the argument.", tags: ["body"]),
            DontDoItem(id: "i004", name: "Reply to Texts", desc: "Read. Soul transferred to voicemail.", tags: ["social"]),
            DontDoItem(id: "i005", name: "Clean Room", desc: "Preserving local indoor biodiversity.", tags: ["home"]),
            DontDoItem(id: "i006", name: "Be Better", desc: "Better version of me called in sick.", tags: ["self"])
        ],
        verdicts: [
            Verdict(
                id: "v01",
                text: "CERTIFIED: You did nothing today, yet your phone battery dropped from 100% to 37%. Your phone is confused.",
                tags: ["any"],
                timeSlot: "any",
                countRule: "any"
            ),
            Verdict(
                id: "v39",
                text: "Zero items logged. Suspiciously functional, or deeply in denial. Store takes no position.",
                tags: ["any"],
                timeSlot: "any",
                countRule: "zero"
            )
        ]
    )

    public static let fallbackChineseBank = CopyBank(
        schemaVersion: "1.0.0-fallback",
        locale: "zh-Hans",
        store: .init(
            defaultName: "无事便利店",
            subtitle: "TODAY, NOTHING HAPPENED",
            currencySymbol: "¥",
            footer: "本小票仅限当日有效，过期作废 · 不退不换 · 明天再来（不来也行）"
        ),
        stamps: ["已老实", "下次一定", "已转人工", "此单免了", "已休眠", "已退群"],
        clerks: ["你自己", "无人收银", "一只路过的猫", "值班的困意"],
        defaultGuests: ["沙发常驻市民", "路过的一位顾客"],
        friendNotes: ["由热心朋友代开"],
        easterEggs: [],
        items: [
            DontDoItem(id: "i001", name: "有氧运动", desc: "肌肉和沙发已达成停战协议", tags: ["body"]),
            DontDoItem(id: "i002", name: "阅读十页", desc: "书翻到第 7 页，开始替自己着急", tags: ["focus"]),
            DontDoItem(id: "i003", name: "早起意图", desc: "闹钟响到第六次，先哭了", tags: ["body"]),
            DontDoItem(id: "i004", name: "回复消息", desc: "已读，灵魂已转人工", tags: ["social"]),
            DontDoItem(id: "i005", name: "整理房间", desc: "房间正在维持生物多样性", tags: ["home"]),
            DontDoItem(id: "i006", name: "成为更好的自己", desc: "更好的自己今日罢工，在门口吹风", tags: ["self"])
        ],
        verdicts: [
            Verdict(
                id: "v01",
                text: "本小票证明：你今天什么都没干，但手机电量从 100% 掉到了 37%。手机表示不理解。",
                tags: ["any"],
                timeSlot: "any",
                countRule: "any"
            ),
            Verdict(
                id: "v39",
                text: "今日清单为空。要么你什么都做完了，要么你什么都没敢承认。本店不予追究。",
                tags: ["any"],
                timeSlot: "any",
                countRule: "zero"
            )
        ]
    )
}
