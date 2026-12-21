import SwiftUI

public struct ReceiptPaperView: View {
    public let receipt: ReceiptPresentation

    public init(receipt: ReceiptPresentation) {
        self.receipt = receipt
    }

    private var skin: ReceiptSkin { receipt.skin }
    private var zh: Bool { receipt.isChinese }

    public var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Store Header
            VStack(spacing: 3) {
                Text(receipt.storeName)
                    .font(NothingTokens.mono(17, weight: .bold))
                    .tracking(zh ? 2.2 : 1.4)
                    .foregroundStyle(skin.inkColor)
                    .multilineTextAlignment(.center)

                Text(receipt.subtitle)
                    .font(NothingTokens.mono(10, weight: .medium))
                    .tracking(0.8)
                    .foregroundStyle(skin.secondaryInkColor)
                    .multilineTextAlignment(.center)

                Text(receipt.receiptNo)
                    .font(NothingTokens.mono(10, weight: .regular))
                    .foregroundStyle(skin.secondaryInkColor)
                    .padding(.top, 1)
            }
            .frame(maxWidth: .infinity)

            DashedRule(color: skin.ruleColor)

            // Timestamp, Clerk & Guest
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.receiptDateString(for: receipt.printedAt, isZh: zh))
                    Spacer()
                    Text(zh ? "收银员：\(receipt.clerkName)" : "CLERK: \(receipt.clerkName)")
                }
                .font(NothingTokens.mono(10))
                .foregroundStyle(skin.inkColor)

                HStack(spacing: 4) {
                    Text(zh ? "顾客：\(receipt.guestName)" : "GUEST: \(receipt.guestName)")
                    Spacer()
                }
                .font(NothingTokens.mono(10))
                .foregroundStyle(skin.inkColor)

                if let friendNote = receipt.friendNote, receipt.isFriendMode {
                    Text(friendNote)
                        .font(NothingTokens.mono(9, weight: .medium))
                        .foregroundStyle(skin.secondaryInkColor)
                        .padding(.top, 1)
                }
            }

            DashedRule(color: skin.ruleColor)

            // Line Items or Empty State
            if receipt.items.isEmpty {
                VStack(spacing: 4) {
                    Text(zh ? "（ 今日尚未入账任何未完成事项 ）" : "( NO ITEMS LOGGED TODAY )")
                        .font(NothingTokens.mono(11, weight: .medium))
                        .foregroundStyle(skin.secondaryInkColor)
                    Text(zh ? "这也是一种极其体面的经营方式" : "Suspiciously productive, or in denial.")
                        .font(NothingTokens.mono(10))
                        .foregroundStyle(skin.secondaryInkColor)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(receipt.items) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(zh ? item.name : item.name.uppercased())
                                    .font(NothingTokens.mono(11.5, weight: .semibold))
                                    .foregroundStyle(skin.inkColor)
                                    .lineLimit(1)
                                Spacer(minLength: 6)
                                Text("[\(item.stamp)]")
                                    .font(NothingTokens.mono(10.5, weight: .medium))
                                    .foregroundStyle(skin.inkColor)
                            }
                            Text(item.desc)
                                .font(NothingTokens.mono(10))
                                .foregroundStyle(skin.secondaryInkColor)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.leading, 6)
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            DashedRule(color: skin.ruleColor)

            // Totals Block
            VStack(spacing: 5) {
                totalRow(
                    zh ? "合计" : "ITEMS SKIPPED",
                    zh ? "\(receipt.items.count) 件没做" : "\(receipt.items.count)"
                )
                if let bonusLabel = receipt.bonusLineLabel, let bonusValue = receipt.bonusLineValue {
                    totalRow(bonusLabel, bonusValue)
                } else if !receipt.items.isEmpty {
                    totalRow(zh ? "赠品" : "BONUS", zh ? "心安理得" : "PEACE OF MIND")
                }
                HStack {
                    Text(zh ? "实付" : "TOTAL PAID")
                        .font(NothingTokens.mono(11.5, weight: .bold))
                    Spacer()
                    Text(zh ? "0 元（本来也没打算付）" : "$0.00")
                        .font(NothingTokens.mono(11.5, weight: .bold))
                }
                .foregroundStyle(skin.inkColor)
                .padding(.top, 1)
            }

            DashedRule(color: skin.ruleColor)

            // Deadpan Verdict
            Text(receipt.verdictText)
                .font(NothingTokens.mono(10.5))
                .lineSpacing(3.5)
                .foregroundStyle(skin.inkColor.opacity(receipt.lowInkMode ? 0.52 : 0.94))
                .fixedSize(horizontal: false, vertical: true)

            // Decorative Barcode + Footer
            VStack(spacing: 7) {
                DecorativeBarcodeView(
                    seed: receipt.receiptNo,
                    inkColor: skin.inkColor.opacity(receipt.lowInkMode ? 0.45 : 0.92),
                    height: 32
                )
                .padding(.top, 4)

                if let eggNote = receipt.footerEggNote {
                    Text(eggNote)
                        .font(NothingTokens.mono(8.5, weight: .medium))
                        .foregroundStyle(skin.secondaryInkColor.opacity(receipt.lowInkMode ? 0.6 : 0.9))
                        .multilineTextAlignment(.center)
                }

                Text(receipt.footer)
                    .font(NothingTokens.mono(8))
                    .tracking(0.3)
                    .foregroundStyle(skin.secondaryInkColor.opacity(receipt.lowInkMode ? 0.5 : 0.85))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
        }
        .padding(.horizontal, 18)
        .padding(.top, 20)
        .padding(.bottom, 24)
        .background(skin.paperColor)
        .clipShape(SerratedReceiptShape(toothWidth: 11, toothHeight: 5))
    }

    private func totalRow(_ left: String, _ right: String) -> some View {
        HStack {
            Text(left)
            Spacer()
            Text(right)
        }
        .font(NothingTokens.mono(10.5))
        .foregroundStyle(skin.inkColor)
    }
}
