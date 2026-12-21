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
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L10n.t("NEW ENTRY", "新增事项", isZh: zh))
                    .font(NothingTokens.mono(13.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(NothingTokens.ink)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Text(L10n.t("CLOSE", "关闭", isZh: zh))
                        .font(NothingTokens.mono(11.5, weight: .medium))
                        .foregroundStyle(NothingTokens.inkSecondary)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }

            Rectangle()
                .fill(NothingTokens.ink)
                .frame(height: 1.2)

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("01  ITEM", "01  事项", isZh: zh))
                    .font(NothingTokens.mono(10.5, weight: .medium))
                    .foregroundStyle(NothingTokens.inkSecondary)

                TextField(L10n.t("Fold the Laundry", "叠椅子上的衣服", isZh: zh), text: $itemName)
                    .font(NothingTokens.sans(15))
                    .foregroundStyle(NothingTokens.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(NothingTokens.paper)
                    .overlay(
                        Rectangle()
                            .stroke(NothingTokens.gridBorder, lineWidth: 1)
                    )
                    .onChange(of: itemName) { _, newValue in
                        if newValue.count > maxNameLen {
                            itemName = String(newValue.prefix(maxNameLen))
                        }
                    }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("02  NOTE", "02  描述", isZh: zh))
                    .font(NothingTokens.mono(10.5, weight: .medium))
                    .foregroundStyle(NothingTokens.inkSecondary)

                TextField(L10n.t("The chair holds it fine.", "椅子承载表现很稳定", isZh: zh), text: $noteText)
                    .font(NothingTokens.sans(15))
                    .foregroundStyle(NothingTokens.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(NothingTokens.paper)
                    .overlay(
                        Rectangle()
                            .stroke(NothingTokens.gridBorder, lineWidth: 1)
                    )
                    .onChange(of: noteText) { _, newValue in
                        if newValue.count > 48 {
                            noteText = String(newValue.prefix(48))
                        }
                    }
            }

            Rectangle()
                .fill(NothingTokens.gridRule)
                .frame(height: 1)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("03  FRIEND MODE", "03  替朋友开", isZh: zh))
                        .font(NothingTokens.mono(12, weight: .medium))
                        .foregroundStyle(NothingTokens.ink)
                    Spacer()
                    SquareCheckboxToggle(
                        isOn: $printForFriend,
                        onLabel: zh ? "开" : "ON",
                        offLabel: zh ? "关" : "OFF"
                    )
                }

                if printForFriend {
                    TextField(L10n.t("Guest name", "朋友名字", isZh: zh), text: $friendGuestName)
                        .font(NothingTokens.sans(15))
                        .foregroundStyle(NothingTokens.ink)
                        .padding(.horizontal, 12)
                        .frame(height: 42)
                        .background(NothingTokens.paper)
                        .overlay(
                            Rectangle()
                                .stroke(NothingTokens.gridBorder, lineWidth: 1)
                        )
                        .transition(.opacity)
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
                Text(L10n.t("LOG TO SHEET  →", "记入清单  →", isZh: zh))
                    .font(NothingTokens.mono(13, weight: .bold))
                    .tracking(zh ? 1.8 : 1.1)
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        TicketNotchButtonShape(cornerRadius: 2, notchRadius: 5)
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
        .background(NothingTokens.canvasBg)
        .animation(.easeInOut(duration: 0.16), value: printForFriend)
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("--open-add-own") {
                itemName = zh ? "叠椅子上的衣服" : "Fold the Laundry"
                noteText = zh ? "椅子承载表现很稳定" : "The chair holds it fine."
                printForFriend = true
                friendGuestName = zh ? "李小明" : "Alex"
            }
        }
    }
}
