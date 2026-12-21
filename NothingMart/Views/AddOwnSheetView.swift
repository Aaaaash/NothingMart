import SwiftUI

public struct AddOwnSheetView: View {
    @Bindable var store: RegisterStore
    @Environment(\.dismiss) private var dismiss

    @State private var itemName: String = ""
    @State private var noteText: String = ""
    @State private var printForFriend: Bool = false
    @State private var friendGuestName: String = ""

    public init(store: RegisterStore) {
        self.store = store
    }

    private var zh: Bool { store.isZh }
    private var maxNameLen: Int { zh ? 12 : 18 }

    private var canSubmit: Bool {
        !itemName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L10n.t("Log Your Own", "记一件自己的", isZh: zh))
                    .font(NothingTokens.sans(20, weight: .bold))
                    .foregroundStyle(NothingTokens.ink)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(NothingTokens.inkSecondary)
                        .frame(width: 30, height: 30)
                        .background(NothingTokens.paperSelected, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("Close", "关闭", isZh: zh))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("ITEM (MAX 18 CHARS)", "今天不打算做的事（12 字内）", isZh: zh))
                    .font(NothingTokens.mono(10, weight: .medium))
                    .tracking(0.5)
                    .foregroundStyle(NothingTokens.inkSecondary)

                TextField(L10n.t("e.g. Fold the Laundry", "比如：叠椅子上的衣服", isZh: zh), text: $itemName)
                    .font(NothingTokens.sans(15))
                    .foregroundStyle(NothingTokens.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(NothingTokens.paper)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(NothingTokens.hairline, lineWidth: 1)
                    )
                    .onChange(of: itemName) { _, newValue in
                        if newValue.count > maxNameLen {
                            itemName = String(newValue.prefix(maxNameLen))
                        }
                    }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("NOTE (OPTIONAL)", "机打描述（选填）", isZh: zh))
                    .font(NothingTokens.mono(10, weight: .medium))
                    .tracking(0.5)
                    .foregroundStyle(NothingTokens.inkSecondary)

                TextField(L10n.t("e.g. The chair holds it fine.", "比如：椅子承载表现一直很稳定", isZh: zh), text: $noteText)
                    .font(NothingTokens.sans(15))
                    .foregroundStyle(NothingTokens.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(NothingTokens.paper)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(NothingTokens.hairline, lineWidth: 1)
                    )
                    .onChange(of: noteText) { _, newValue in
                        if newValue.count > 48 {
                            noteText = String(newValue.prefix(48))
                        }
                    }
            }

            DashedRule(color: NothingTokens.hairline)

            VStack(alignment: .leading, spacing: 10) {
                Toggle(L10n.t("Print for a Friend", "替朋友开一张", isZh: zh), isOn: $printForFriend)
                    .font(NothingTokens.sans(14.5, weight: .medium))
                    .foregroundStyle(NothingTokens.ink)
                    .toggleStyle(InkToggleStyle())

                if printForFriend {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(L10n.t("GUEST NAME", "朋友名字", isZh: zh))
                            .font(NothingTokens.mono(10, weight: .medium))
                            .tracking(0.5)
                            .foregroundStyle(NothingTokens.inkSecondary)

                        TextField(L10n.t("Alex", "例如：李小明", isZh: zh), text: $friendGuestName)
                            .font(NothingTokens.sans(15))
                            .foregroundStyle(NothingTokens.ink)
                            .padding(.horizontal, 12)
                            .frame(height: 42)
                            .background(NothingTokens.paper)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(NothingTokens.hairline, lineWidth: 1)
                            )

                        Text(
                            L10n.t(
                                "Adds 'PRINTED BY A CONCERNED FRIEND' to receipt.",
                                "小票上将加印「由热心朋友代开」备注。",
                                isZh: zh
                            )
                        )
                        .font(NothingTokens.sans(11))
                        .foregroundStyle(NothingTokens.inkSecondary)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }

            Spacer(minLength: 4)

            Button {
                HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                store.addCustomItem(
                    name: itemName,
                    desc: noteText,
                    friendMode: printForFriend,
                    friendGuestName: friendGuestName
                )
                dismiss()
            } label: {
                Text(L10n.t("LOG TO RECEIPT", "记入今日小票", isZh: zh))
                    .font(NothingTokens.mono(13, weight: .bold))
                    .tracking(zh ? 1.8 : 1.1)
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(canSubmit ? NothingTokens.ink : NothingTokens.ink.opacity(0.35))
                    )
            }
            .buttonStyle(.plain)
            .disabled(!canSubmit)
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(NothingTokens.paper)
        .animation(.easeInOut(duration: 0.18), value: printForFriend)
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("--open-add-own") {
                itemName = zh ? "叠椅子上的衣服" : "Fold the Laundry"
                noteText = zh ? "椅子承载表现一直很稳定" : "The chair holds it fine."
                printForFriend = true
                friendGuestName = zh ? "李小明" : "Alex"
            }
        }
    }
}
