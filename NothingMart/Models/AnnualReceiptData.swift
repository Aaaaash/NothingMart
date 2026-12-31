import Foundation

public struct AnnualReceiptOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let zhName: String
    public let zhDesc: String
    public let zhStamp: String
    public let enName: String
    public let enDesc: String
    public let enStamp: String

    public func toLoggedItem(order: Int, isZh: Bool) -> LoggedItem {
        LoggedItem(
            id: "annual-2026-\(id)",
            itemID: "annual-2026-\(id)",
            name: isZh ? zhName : enName,
            desc: isZh ? zhDesc : enDesc,
            tags: ["annual", "2026"],
            stamp: isZh ? zhStamp : enStamp,
            order: order
        )
    }
}

public enum AnnualReceiptCatalog {
    public static let yearLabel = "2026"

    public static let defaultSelectedIDs: [String] = [
        "bookmarks",
        "snooze",
        "daydream",
        "flags",
        "survived"
    ]

    public static let options: [AnnualReceiptOption] = [
        AnnualReceiptOption(
            id: "bookmarks",
            zhName: "收藏吃灰教程",
            zhDesc: "放进收藏夹的那一刻，我就已经学会了。",
            zhStamp: "×86",
            enName: "Bookmarked Tutorials",
            enDesc: "Saving the link felt close enough to learning it.",
            enStamp: "x86"
        ),
        AnnualReceiptOption(
            id: "snooze",
            zhName: "把闹钟按掉再睡五分钟",
            zhDesc: "每天早上与物理定律进行三次无效谈判。",
            zhStamp: "×312",
            enName: "Snoozed the Alarm",
            enDesc: "Renegotiated morning reality three times a day.",
            enStamp: "x312"
        ),
        AnnualReceiptOption(
            id: "daydream",
            zhName: "带薪发呆与精神离职",
            zhDesc: "人在工位坐，魂已环游世界。",
            zhStamp: "400H",
            enName: "Dissociated on the Clock",
            enDesc: "Physically at desk. Spiritually in another timezone.",
            enStamp: "400H"
        ),
        AnnualReceiptOption(
            id: "gym",
            zhName: "年卡去过两次健身房",
            zhDesc: "一次办卡，一次路过借厕所。",
            zhStamp: "×2",
            enName: "Gym Membership Tourist",
            enDesc: "Visited twice: once to sign up, once for the Wi-Fi.",
            enStamp: "x2"
        ),
        AnnualReceiptOption(
            id: "sleep_vow",
            zhName: "深夜立下早睡毒誓",
            zhDesc: "凌晨两点认真研究明天如何十点入睡。",
            zhStamp: "×94",
            enName: "2 AM Sleep Resolutions",
            enDesc: "Researched how to sleep early until 2:15 AM.",
            enStamp: "x94"
        ),
        AnnualReceiptOption(
            id: "cart",
            zhName: "购物车加满又清空",
            zhDesc: "以零成本体验了亿万富翁的克制。",
            zhStamp: "¥0",
            enName: "Window-Shopped Online",
            enDesc: "Filled the cart, felt rich, closed the tab.",
            enStamp: "$0"
        ),
        AnnualReceiptOption(
            id: "unread",
            zhName: "在脑海里礼貌回复消息",
            zhDesc: "已读不回，但内心已经聊完三轮。",
            zhStamp: "99+",
            enName: "Mentally Replied to Texts",
            enDesc: "Crafted a warm reply entirely inside my head.",
            enStamp: "99+"
        ),
        AnnualReceiptOption(
            id: "books",
            zhName: "买了三本没拆塑封的书",
            zhDesc: "放在床头，通过量子纠缠吸收知识。",
            zhStamp: "未拆",
            enName: "Unopened Nightstand Books",
            enDesc: "Absorbing wisdom strictly via proximity.",
            enStamp: "MINT"
        ),
        AnnualReceiptOption(
            id: "flags",
            zhName: "年初立过但忘了的 Flag",
            zhDesc: "一月写得像招股书，十二月只记得要活着。",
            zhStamp: "作废",
            enName: "Forgotten 2026 Goals",
            enDesc: "January was ambitious. December is realistic.",
            enStamp: "VOID"
        ),
        AnnualReceiptOption(
            id: "coffee",
            zhName: "喝掉两百杯续命冰美式",
            zhDesc: "主要功效是让心跳快到以为自己在努力。",
            zhStamp: "×204",
            enName: "Iced Coffee as Personality",
            enDesc: "Fast heartbeat successfully mistaken for momentum.",
            enStamp: "x204"
        ),
        AnnualReceiptOption(
            id: "bed_weekend",
            zhName: "周末两天几乎没下床",
            zhDesc: "深度参与地球自转，坚持低碳生活。",
            zhStamp: "48H",
            enName: "Horizontal Weekend",
            enDesc: "Low-carbon lifestyle. Maximum gravity compliance.",
            enStamp: "48H"
        ),
        AnnualReceiptOption(
            id: "scroll_doc",
            zhName: "假装认真看长文档",
            zhDesc: "匀速滚动鼠标滚轮以维持专业假象。",
            zhStamp: "熟练",
            enName: "Stared Intently at a Screen",
            enDesc: "Scrolled slowly to maintain a convincing aura.",
            enStamp: "PRO"
        ),
        AnnualReceiptOption(
            id: "tomorrow",
            zhName: "把明天再说贯彻到底",
            zhDesc: "成功将 2026 的烦恼战略转移至 2027。",
            zhStamp: "延期",
            enName: "Deferred Until Tomorrow",
            enDesc: "Strategically migrated 2026 problems into 2027.",
            enStamp: "LATER"
        ),
        AnnualReceiptOption(
            id: "doomscroll",
            zhName: "刷手机刷到只剩 1% 电",
            zhDesc: "毫无收获，但大拇指肌耐力显著提升。",
            zhStamp: "999H",
            enName: "Scrolled Until 1% Battery",
            enDesc: "Zero insights gained. Elite thumb endurance.",
            enStamp: "999H"
        ),
        AnnualReceiptOption(
            id: "declined",
            zhName: "果断推掉不想去的局",
            zhDesc: "今年最体面的成年人决策，没有之一。",
            zhStamp: "免单",
            enName: "Declined Plans Gracefully",
            enDesc: "Canceled with zero guilt. Peak adulthood.",
            enStamp: "FREE"
        ),
        AnnualReceiptOption(
            id: "survived",
            zhName: "啥也没干但活到了年底",
            zhDesc: "经本商店核验，本题直接给满分。",
            zhStamp: "满分",
            enName: "Survived Until Dec 31",
            enDesc: "Audited and verified. Full credit awarded.",
            enStamp: "A+"
        )
    ]

    public static func verdict(for count: Int, isZh: Bool) -> String {
        if isZh {
            switch count {
            case 0...2:
                return "经 2026 年度核算，你今年摆得还不够彻底。明年请放松一点，别把自己逼太紧。本单免付，祝 2027 松弛。"
            case 3...5:
                return "2026 年度结算完毕：你成功避开了大多数无效内卷。年度宏伟成就 ¥0.00，但你平平安安走到了 2027 门口，本单直接免单。"
            case 6...8:
                return "尊贵的无事商店年度黑卡会员：你用整整一年证明了，什么都不做天也不会塌下来。2027 欢迎继续光临。"
            default:
                return "年度终极摆烂大师认证！你在 2026 完成了高难度的精神节能，经系统核验：活着本身就是今年最值钱的成就。"
            }
        } else {
            switch count {
            case 0...2:
                return "2026 audit complete. Honestly, you could have slacked a little harder. Zero charged — take it easier in 2027."
            case 3...5:
                return "2026 year-end summary: $0.00 in hustle trophies, 100% survival rate. You made it to 2027 intact. No further action required."
            case 6...8:
                return "Annual VIP Member of Nothing Mart. You spent 365 days proving the sky does not fall when you rest. See you in 2027."
            default:
                return "Master-level energy conservation achieved in 2026. Audited total: $0.00. Still being here is the only line item that mattered."
            }
        }
    }

    public static func makeReceipt(
        selectedIDs: [String],
        guestName: String,
        skin: ReceiptSkin,
        isZh: Bool,
        date: Date = Date()
    ) -> ReceiptPresentation {
        let lookup = Dictionary(uniqueKeysWithValues: options.map { ($0.id, $0) })
        let items: [LoggedItem] = selectedIDs.enumerated().compactMap { idx, id in
            lookup[id]?.toLoggedItem(order: idx, isZh: isZh)
        }
        let cleanedGuest = guestName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalGuest = cleanedGuest.isEmpty
            ? (isZh ? "2026 幸存者" : "2026 SURVIVOR")
            : cleanedGuest

        return ReceiptPresentation(
            id: "annual-2026-\(UUID().uuidString.prefix(8))",
            dayKey: "2026-ANNUAL",
            printedAt: date,
            receiptNo: "#2026-ANNUAL-FINAL",
            storeName: isZh ? "无事商店 · 2026" : "NOTHING MART · 2026",
            subtitle: isZh ? "二零二六 · 一事无成年度总账单" : "ANNUAL AUDIT OF DOING NOTHING",
            clerkName: isZh ? "岁末值班员" : "YEAR-END CLERK",
            guestName: finalGuest,
            isFriendMode: false,
            friendNote: nil,
            items: items,
            verdictText: verdict(for: items.count, isZh: isZh),
            skin: skin,
            lowInkMode: false,
            bonusLineLabel: isZh ? "年度赠品" : "2026 BONUS",
            bonusLineValue: isZh ? "活着本身 · 无价" : "STILL HERE · PRICELESS",
            footerEggNote: isZh
                ? "★ 2027 豁免券：凭此票明年可合法再摆一年 ★"
                : "★ 2027 PASS: VALID FOR ONE MORE YEAR OF REST ★",
            footer: isZh
                ? "NOTHING MART · 2026 年度特辑 · 祝 2027 平安松弛"
                : "NOTHING MART · 2026 EDITION · SEE YOU IN 2027",
            isChinese: isZh
        )
    }
}
