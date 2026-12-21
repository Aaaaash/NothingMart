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
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(zh ? "无事便利店" : "NOTHING MART")
                                .font(NothingTokens.mono(10.5, weight: .semibold))
                                .tracking(0.6)
                                .foregroundStyle(NothingTokens.inkSecondary)

                            Text(L10n.t("Settings", "设置", isZh: zh))
                                .font(NothingTokens.sans(30, weight: .bold))
                                .tracking(-0.5)
                                .foregroundStyle(NothingTokens.ink)
                        }

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Text(L10n.t("Done", "完成", isZh: zh))
                                .font(NothingTokens.sans(14.5, weight: .semibold))
                                .foregroundStyle(NothingTokens.ink)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(NothingTokens.paper, in: Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(NothingTokens.hairline, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 6)
                    }

                    settingsGroup

                    customStoreSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 28)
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
            .sheet(isPresented: $showingDrawer) {
                ReceiptDrawerView(store: store)
            }
        }
    }

    private var settingsGroup: some View {
        VStack(spacing: 0) {
            NavigationLink {
                SkinPickerView(store: store)
            } label: {
                rowContent(title: L10n.t("Receipt Skin", "小票皮肤", isZh: zh), value: store.preferences.skin.displayName(isZh: zh))
            }
            .buttonStyle(.plain)

            rowDivider

            NavigationLink {
                ClerkPickerView(store: store)
            } label: {
                let clerkVal = zh ? store.effectiveClerkDisplay : store.effectiveClerkDisplay.capitalized
                rowContent(title: L10n.t("Clerk", "收银员", isZh: zh), value: clerkVal)
            }
            .buttonStyle(.plain)

            rowDivider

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
                rowContent(title: L10n.t("Language", "语言", isZh: zh), value: store.preferences.language.displayLabel(inZh: zh))
            }
            .buttonStyle(.plain)

            rowDivider

            Toggle(L10n.t("7-Day Receipt Box", "最近 7 天小票", isZh: zh), isOn: $store.preferences.keepSevenDayBox)
                .font(NothingTokens.sans(15))
                .foregroundStyle(NothingTokens.ink)
                .toggleStyle(InkToggleStyle())
                .padding(.horizontal, 16)
                .frame(height: 50)

            if store.preferences.keepSevenDayBox && !store.savedReceipts.isEmpty {
                rowDivider
                Button {
                    showingDrawer = true
                } label: {
                    rowContent(
                        title: L10n.t("Receipt Drawer", "小票夹", isZh: zh),
                        value: zh ? "\(store.savedReceipts.count) 张" : "\(store.savedReceipts.count)"
                    )
                }
                .buttonStyle(.plain)
            }

            rowDivider

            Toggle(L10n.t("Haptics", "触感", isZh: zh), isOn: $store.preferences.hapticsEnabled)
                .font(NothingTokens.sans(15))
                .foregroundStyle(NothingTokens.ink)
                .toggleStyle(InkToggleStyle())
                .padding(.horizontal, 16)
                .frame(height: 50)

            rowDivider

            Button {
                confirmClearRegister = true
            } label: {
                HStack {
                    Text(L10n.t("Clear Today", "清空今日", isZh: zh))
                        .font(NothingTokens.sans(15))
                        .foregroundStyle(NothingTokens.inkSecondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .frame(height: 50)
            }
            .buttonStyle(.plain)
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(NothingTokens.paper)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(NothingTokens.hairline, lineWidth: 1)
        )
    }

    private var customStoreSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.t("STORE NAME", "自定义店名", isZh: zh))
                .font(NothingTokens.mono(10, weight: .medium))
                .foregroundStyle(NothingTokens.inkSecondary)

            TextField(zh ? "无事便利店" : "NOTHING MART", text: $store.preferences.customStoreName)
                .font(NothingTokens.mono(14))
                .foregroundStyle(NothingTokens.ink)
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(NothingTokens.paper)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(NothingTokens.hairline, lineWidth: 1)
                )
        }
    }

    private func rowContent(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(NothingTokens.sans(15))
                .foregroundStyle(NothingTokens.ink)
            Spacer()
            Text(value)
                .font(NothingTokens.sans(14))
                .foregroundStyle(NothingTokens.inkSecondary)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(NothingTokens.inkSecondary.opacity(0.7))
        }
        .padding(.horizontal, 16)
        .frame(height: 50)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(NothingTokens.hairline.opacity(0.7))
            .frame(height: 1)
            .padding(.leading, 16)
    }
}

private struct SkinPickerView: View {
    @Bindable var store: RegisterStore
    private var zh: Bool { store.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(ReceiptSkin.allCases) { skin in
                    Button {
                        store.preferences.skin = skin
                    } label: {
                        HStack(spacing: 14) {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(skin.paperColor)
                                .frame(width: 44, height: 54)
                                .overlay(
                                    VStack(spacing: 4) {
                                        Rectangle().fill(skin.inkColor).frame(width: 24, height: 3)
                                        Rectangle().fill(skin.secondaryInkColor).frame(width: 28, height: 2)
                                        Rectangle().fill(skin.inkColor).frame(width: 20, height: 2)
                                    }
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .stroke(skin.ruleColor, lineWidth: 1)
                                )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(skin.displayName(isZh: zh))
                                    .font(NothingTokens.sans(15.5, weight: .semibold))
                                    .foregroundStyle(NothingTokens.ink)
                                Text(skin.subtitle(isZh: zh))
                                    .font(NothingTokens.mono(10.5))
                                    .foregroundStyle(NothingTokens.inkSecondary)
                            }

                            Spacer()

                            if store.preferences.skin == skin {
                                Text(zh ? "[使用中]" : "[ACTIVE]")
                                    .font(NothingTokens.mono(10, weight: .bold))
                                    .foregroundStyle(NothingTokens.ink)
                            }
                        }
                        .padding(14)
                        .background(NothingTokens.paper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(store.preferences.skin == skin ? NothingTokens.ink : NothingTokens.hairline, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
        }
        .background(NothingTokens.canvasBg.ignoresSafeArea())
        .navigationTitle(L10n.t("Receipt Skin", "小票皮肤", isZh: zh))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ClerkPickerView: View {
    @Bindable var store: RegisterStore
    private var zh: Bool { store.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(store.bank.clerks, id: \.self) { clerk in
                    Button {
                        store.preferences.clerkName = clerk
                    } label: {
                        HStack {
                            Text(clerk)
                                .font(NothingTokens.mono(13, weight: .medium))
                                .foregroundStyle(NothingTokens.ink)
                            Spacer()
                            if store.effectiveClerkDisplay == clerk {
                                Text(zh ? "[值班中]" : "[ON DUTY]")
                                    .font(NothingTokens.mono(10, weight: .bold))
                                    .foregroundStyle(NothingTokens.ink)
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .background(NothingTokens.paper, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(store.effectiveClerkDisplay == clerk ? NothingTokens.ink : NothingTokens.hairline, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
        }
        .background(NothingTokens.canvasBg.ignoresSafeArea())
        .navigationTitle(L10n.t("Clerk", "收银员", isZh: zh))
        .navigationBarTitleDisplayMode(.inline)
    }
}
