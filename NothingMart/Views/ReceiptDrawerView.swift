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
                        VStack(spacing: 0) {
                            ForEach(Array(store.savedReceipts.enumerated()), id: \.element.id) { idx, receipt in
                                if idx > 0 {
                                    Rectangle().fill(NothingTokens.gridBorder.opacity(0.65)).frame(height: 1)
                                }
                                Button {
                                    selectedReceipt = receipt
                                } label: {
                                    HStack(spacing: 10) {
                                        Text(String(format: "%02d", idx + 1))
                                            .font(NothingTokens.mono(11))
                                            .foregroundStyle(NothingTokens.inkSecondary)
                                        Text(receipt.dayKey)
                                            .font(NothingTokens.mono(12.5, weight: .bold))
                                            .foregroundStyle(NothingTokens.ink)
                                        DotLeader()
                                        Text(zh ? "\(receipt.items.count) 件" : "\(receipt.items.count) ITEMS")
                                            .font(NothingTokens.mono(11.5))
                                            .foregroundStyle(NothingTokens.inkSecondary)
                                    }
                                    .frame(height: 52)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            Rectangle().fill(NothingTokens.ink).frame(height: 1.2)

                            Button(L10n.t("[ EMPTY BOX ]", "[ 清空小票夹 ]", isZh: zh)) {
                                store.clearReceiptDrawer()
                            }
                            .font(NothingTokens.mono(11.5))
                            .foregroundStyle(NothingTokens.inkSecondary)
                            .padding(.top, 18)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    }
                }
            }
            .background(NothingTokens.canvasBg.ignoresSafeArea())
            .navigationTitle(L10n.t("7-DAY BOX", "最近 7 天", isZh: zh))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("CLOSE", "关闭", isZh: zh)) { dismiss() }
                        .font(NothingTokens.mono(12, weight: .semibold))
                        .foregroundStyle(NothingTokens.ink)
                }
            }
            .sheet(item: $selectedReceipt) { receipt in
                ScrollView {
                    ReceiptPaperView(receipt: receipt)
                        .shadow(color: Color.black.opacity(0.12), radius: 14, y: 8)
                        .padding(24)
                }
                .background(receipt.skin.backdropColor.ignoresSafeArea())
            }
        }
    }
}
