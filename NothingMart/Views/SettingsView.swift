import SwiftUI

public struct SettingsView: View {
    @Bindable var store: RegisterStore

    @Environment(\.dismiss) private var dismiss
    @State private var confirmClearRegister = false
    @State private var showingDrawer = false

    public init(store: RegisterStore) {
        self.store = store
    }

    private var zh: Bool { store.isZh }

    public var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Swiss Index Header
                    HStack(alignment: .firstTextBaseline) {
                        Text(L10n.t("INDEX / SETTINGS", "索引 / 设置", isZh: zh))
                            .font(NothingTokens.mono(14, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(NothingTokens.ink)

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Text(L10n.t("CLOSE", "关闭", isZh: zh))
                                .font(NothingTokens.mono(12, weight: .semibold))
                                .foregroundStyle(NothingTokens.ink)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 18)
                    .padding(.bottom, 12)

                    Rectangle()
                        .fill(NothingTokens.ink)
                        .frame(height: 1.5)

                    // 01 SKIN
                    NavigationLink {
                        SkinPickerView(store: store)
                    } label: {
                        indexLinkRow(
                            num: "01",
                            label: L10n.t("SKIN", "小票皮肤", isZh: zh),
                            value: store.preferences.skin.displayName(isZh: zh)
                        )
                    }
                    .buttonStyle(.plain)

                    rowRule

                    // 02 CLERK
                    NavigationLink {
                        ClerkPickerView(store: store)
                    } label: {
                        let clerkVal = zh ? store.effectiveClerkDisplay : store.effectiveClerkDisplay.capitalized
                        indexLinkRow(
                            num: "02",
                            label: L10n.t("CLERK", "收银员", isZh: zh),
                            value: clerkVal
                        )
                    }
                    .buttonStyle(.plain)

                    rowRule

                    // 03 LANGUAGE
                    Menu {
                        ForEach(AppLanguage.allCases) { lang in
                            Button {
                                store.preferences.language = lang
                            } label: {
                                if store.preferences.language == lang {
                                    Label(lang.displayLabel(inZh: zh), systemImage: "checkmark")
                                } else {
                                    Text(lang.displayLabel(inZh: zh))
                                }
                            }
                        }
                    } label: {
                        indexLinkRow(
                            num: "03",
                            label: L10n.t("LANGUAGE", "语言", isZh: zh),
                            value: store.preferences.language.displayLabel(inZh: zh)
                        )
                    }
                    .buttonStyle(.plain)

                    rowRule

                    // 04 AUTO-PIN RECEIPT WALL
                    indexToggleRow(
                        num: "04",
                        label: L10n.t("RECEIPT WALL", "自动贴上收据墙", isZh: zh),
                        isOn: $store.preferences.keepSevenDayBox
                    )

                    if store.preferences.keepSevenDayBox || !store.savedReceipts.isEmpty {
                        rowRule
                        Button {
                            showingDrawer = true
                        } label: {
                            indexLinkRow(
                                num: "04b",
                                label: L10n.t("OPEN WALL", "打开收据墙", isZh: zh),
                                value: zh ? "\(store.savedReceipts.count) 张" : "\(store.savedReceipts.count)"
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    rowRule

                    // 05 HAPTICS
                    indexToggleRow(
                        num: "05",
                        label: L10n.t("HAPTICS", "出纸触感", isZh: zh),
                        isOn: $store.preferences.hapticsEnabled
                    )

                    rowRule

                    // 06 STORE NAME (inline editorial field — zero floating card)
                    HStack(spacing: 10) {
                        Text("06")
                            .font(NothingTokens.mono(11.5))
                            .foregroundStyle(NothingTokens.inkSecondary)
                        Text(L10n.t("STORE NAME", "店名", isZh: zh))
                            .font(NothingTokens.mono(12.5, weight: .medium))
                            .foregroundStyle(NothingTokens.ink)
                        DotLeader()
                        TextField(
                            zh ? "无事便利店" : "NOTHING MART",
                            text: $store.preferences.customStoreName
                        )
                        .font(NothingTokens.mono(12.5, weight: .semibold))
                        .foregroundStyle(NothingTokens.ink)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 150)
                    }
                    .frame(height: 54)

                    rowRule

                    // 07 CLEAR TODAY
                    HStack(spacing: 10) {
                        Text("07")
                            .font(NothingTokens.mono(11.5))
                            .foregroundStyle(NothingTokens.inkSecondary)
                        Text(L10n.t("CLEAR TODAY", "清空今日", isZh: zh))
                            .font(NothingTokens.mono(12.5, weight: .medium))
                            .foregroundStyle(NothingTokens.ink)
                        DotLeader()
                        Button {
                            confirmClearRegister = true
                        } label: {
                            Text(L10n.t("RESET", "清空", isZh: zh))
                                .font(NothingTokens.mono(11, weight: .bold))
                                .tracking(0.6)
                                .foregroundStyle(NothingTokens.ink)
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .overlay(
                                    Rectangle()
                                        .stroke(NothingTokens.ink, lineWidth: 1.1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(height: 54)

                    Rectangle()
                        .fill(NothingTokens.ink)
                        .frame(height: 1.2)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(NothingTokens.canvasBg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .confirmationDialog(
                L10n.t("Clear today's register?", "清空今日记录？", isZh: zh),
                isPresented: $confirmClearRegister,
                titleVisibility: .visible
            ) {
                Button(L10n.t("Clear", "清空", isZh: zh)) {
                    store.clearTodayRegister()
                }
                Button(L10n.t("Cancel", "取消", isZh: zh), role: .cancel) {}
            }
            .fullScreenCover(isPresented: $showingDrawer) {
                ReceiptDrawerView(store: store)
            }
        }
    }

    private func indexLinkRow(num: String, label: String, value: String) -> some View {
        HStack(spacing: 10) {
            Text(num)
                .font(NothingTokens.mono(11.5))
                .foregroundStyle(NothingTokens.inkSecondary)
            Text(label)
                .font(NothingTokens.mono(12.5, weight: .medium))
                .foregroundStyle(NothingTokens.ink)
                .fixedSize()
            DotLeader()
            Text(value)
                .font(NothingTokens.mono(12.5, weight: .semibold))
                .foregroundStyle(NothingTokens.ink)
                .fixedSize()
        }
        .frame(height: 54)
        .contentShape(Rectangle())
    }

    private func indexToggleRow(num: String, label: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            Text(num)
                .font(NothingTokens.mono(11.5))
                .foregroundStyle(NothingTokens.inkSecondary)
            Text(label)
                .font(NothingTokens.mono(12.5, weight: .medium))
                .foregroundStyle(NothingTokens.ink)
                .fixedSize()
            DotLeader()
            SquareCheckboxToggle(
                isOn: isOn,
                onLabel: zh ? "开" : "ON",
                offLabel: zh ? "关" : "OFF"
            )
        }
        .frame(height: 54)
    }

    private var rowRule: some View {
        Rectangle()
            .fill(NothingTokens.gridBorder.opacity(0.65))
            .frame(height: 1)
    }
}

private struct SkinPickerView: View {
    @Bindable var store: RegisterStore
    private var zh: Bool { store.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(ReceiptSkin.allCases.enumerated()), id: \.element.id) { idx, skin in
                    if idx > 0 {
                        Rectangle().fill(NothingTokens.gridBorder.opacity(0.65)).frame(height: 1)
                    }
                    Button {
                        store.preferences.skin = skin
                    } label: {
                        HStack(spacing: 14) {
                            Rectangle()
                                .fill(skin.paperColor)
                                .frame(width: 34, height: 42)
                                .overlay(
                                    VStack(spacing: 4) {
                                        Rectangle().fill(skin.inkColor).frame(width: 18, height: 2.5)
                                        Rectangle().fill(skin.secondaryInkColor).frame(width: 22, height: 1.5)
                                        Rectangle().fill(skin.inkColor).frame(width: 14, height: 1.5)
                                    }
                                )
                                .overlay(
                                    Rectangle()
                                        .stroke(NothingTokens.gridBorder, lineWidth: 1)
                                )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(skin.displayName(isZh: zh))
                                    .font(NothingTokens.mono(13.5, weight: .bold))
                                    .foregroundStyle(NothingTokens.ink)
                                Text(skin.subtitle(isZh: zh))
                                    .font(NothingTokens.mono(10))
                                    .foregroundStyle(NothingTokens.inkSecondary)
                            }

                            Spacer()

                            if store.preferences.skin == skin {
                                Text(zh ? "[使用中]" : "[ACTIVE]")
                                    .font(NothingTokens.mono(10.5, weight: .bold))
                                    .foregroundStyle(NothingTokens.ink)
                            }
                        }
                        .padding(.vertical, 14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Rectangle().fill(NothingTokens.ink).frame(height: 1.2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .background(NothingTokens.canvasBg.ignoresSafeArea())
        .navigationTitle(L10n.t("SKIN", "小票皮肤", isZh: zh))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ClerkPickerView: View {
    @Bindable var store: RegisterStore
    private var zh: Bool { store.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(store.bank.clerks.enumerated()), id: \.element) { idx, clerk in
                    if idx > 0 {
                        Rectangle().fill(NothingTokens.gridBorder.opacity(0.65)).frame(height: 1)
                    }
                    Button {
                        store.preferences.clerkName = clerk
                    } label: {
                        HStack(spacing: 10) {
                            Text(String(format: "%02d", idx + 1))
                                .font(NothingTokens.mono(11))
                                .foregroundStyle(NothingTokens.inkSecondary)
                            Text(clerk)
                                .font(NothingTokens.mono(13, weight: .medium))
                                .foregroundStyle(NothingTokens.ink)
                            DotLeader()
                            if store.effectiveClerkDisplay == clerk {
                                Text(zh ? "[值班]" : "[ON]")
                                    .font(NothingTokens.mono(10.5, weight: .bold))
                                    .foregroundStyle(NothingTokens.ink)
                            }
                        }
                        .frame(height: 50)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Rectangle().fill(NothingTokens.ink).frame(height: 1.2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .background(NothingTokens.canvasBg.ignoresSafeArea())
        .navigationTitle(L10n.t("CLERK", "收银员", isZh: zh))
        .navigationBarTitleDisplayMode(.inline)
    }
}
