import SwiftUI

public struct ReceiptDrawerView: View {
    @Bindable var store: RegisterStore
    @Environment(\.dismiss) private var dismiss
    @State private var selectedReceipt: ReceiptPresentation?

    public init(store: RegisterStore) {
        self.store = store
    }

    private var zh: Bool { store.isZh }

    public var body: some View {
        NavigationStack {
            Group {
                if store.savedReceipts.isEmpty {
                    Text(zh ? "（ 暂无小票 ）" : "( EMPTY )")
                        .font(NothingTokens.mono(12, weight: .medium))
                        .foregroundStyle(NothingTokens.inkSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(store.savedReceipts) { receipt in
                                Button {
                                    selectedReceipt = receipt
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(receipt.dayKey)
                                                .font(NothingTokens.mono(12, weight: .bold))
                                                .foregroundStyle(NothingTokens.ink)
                                            Text(
                                                zh
                                                    ? "\(receipt.storeName) · \(receipt.items.count) 件没做"
                                                    : "\(receipt.storeName) · \(receipt.items.count) skipped"
                                            )
                                            .font(NothingTokens.mono(10.5))
                                            .foregroundStyle(NothingTokens.inkSecondary)
                                        }
                                        Spacer()
                                        Text(zh ? "0 元" : "$0.00")
                                            .font(NothingTokens.mono(12, weight: .semibold))
                                            .foregroundStyle(NothingTokens.ink)
                                    }
                                    .padding(16)
                                    .background(NothingTokens.paper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(NothingTokens.hairline, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }

                            Button(L10n.t("Empty Receipt Box", "清空小票夹", isZh: zh)) {
                                store.clearReceiptDrawer()
                            }
                            .font(NothingTokens.mono(11.5))
                            .foregroundStyle(NothingTokens.inkSecondary)
                            .padding(.top, 12)
                        }
                        .padding(18)
                    }
                }
            }
            .background(NothingTokens.canvasBg.ignoresSafeArea())
            .navigationTitle(L10n.t("Last 7 Receipts", "最近 7 张小票", isZh: zh))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("Done", "完成", isZh: zh)) { dismiss() }
                        .foregroundStyle(NothingTokens.ink)
                }
            }
            .sheet(item: $selectedReceipt) { receipt in
                ScrollView {
                    ReceiptPaperView(receipt: receipt)
                        .shadow(color: Color.black.opacity(0.1), radius: 12, y: 6)
                        .padding(24)
                }
                .background(receipt.skin.backdropColor.ignoresSafeArea())
            }
        }
    }
}
