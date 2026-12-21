import SwiftUI

public struct SettingsView: View {
    @Bindable var store: RegisterStore
    let proManager: ProStoreManager

    @Environment(\.dismiss) private var dismiss
    @State private var confirmClearRegister = false
    @State private var showingDrawer = false

    public init(store: RegisterStore, proManager: ProStoreManager) {
        self.store = store
        self.proManager = proManager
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

                            Text(L10n.t("Settings", "店铺设置", isZh: zh))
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

                    proPassCard

                    settingsGroup

                    if proManager.isProUnlocked {
                        customStoreSection
                    }

                    footerLinks
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 28)
            }
            .background(NothingTokens.canvasBg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .confirmationDialog(
                L10n.t("Clear today's logged items and start a blank register?", "确定清空今天已入账的全部事项吗？", isZh: zh),
                isPresented: $confirmClearRegister,
                titleVisibility: .visible
            ) {
                Button(L10n.t("Clear Today's Register", "清空今日记录", isZh: zh)) {
                    store.clearTodayRegister()
                }
                Button(L10n.t("Keep as Is", "先留着", isZh: zh), role: .cancel) {}
            }
            .sheet(isPresented: $showingDrawer) {
                ReceiptDrawerView(store: store)
            }
        }
    }

    private var proPassCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    proManager.isProUnlocked
                        ? L10n.t("LIFETIME STORE PASS · ACTIVE", "终身会员卡 · 已生效", isZh: zh)
                        : L10n.t("LIFETIME STORE PASS", "一次性终身通行证", isZh: zh)
                )
                .font(NothingTokens.mono(10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(NothingTokens.inkSecondary)

                Text(L10n.t("Nothing Mart Pro", "无事便利店 Pro", isZh: zh))
                    .font(NothingTokens.sans(22, weight: .bold))
                    .foregroundStyle(NothingTokens.ink)
            }

            VStack(alignment: .leading, spacing: 6) {
                bulletRow(L10n.t("All receipt skins (3AM, Cyber, Corner)", "解锁全部皮肤（凌晨三点 / 赛博 / 小卖部）", isZh: zh))
                bulletRow(L10n.t("Custom store name & clerk", "自定义便利店名与收银员称呼", isZh: zh))
                bulletRow(L10n.t("7-day receipt drawer & widgets", "最近 7 天小票夹与桌面小组件", isZh: zh))
            }

            if !proManager.isProUnlocked {
                Button {
                    Task { await proManager.purchasePro() }
                } label: {
                    HStack {
                        if proManager.isPurchasing {
                            ProgressView()
                                .tint(NothingTokens.paper)
                        } else {
                            let priceText = zh && proManager.product == nil ? "¥18" : proManager.displayPrice
                            Text(zh ? "一次性买断 — \(priceText)" : "UNLOCK ONCE — \(priceText)")
                                .font(NothingTokens.mono(12.5, weight: .bold))
                                .tracking(0.8)
                        }
                    }
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(NothingTokens.ink, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(proManager.isPurchasing)

                Text(L10n.t("No subscription. No account.", "非订阅 · 无账号 · 一次买断永久有效", isZh: zh))
                    .font(NothingTokens.sans(11.5))
                    .foregroundStyle(NothingTokens.inkSecondary)
                    .frame(maxWidth: .infinity)
            } else {
                Text(L10n.t("Thank you for funding an extremely unnecessary store.", "感谢赞助一家毫无用处的便利店。", isZh: zh))
                    .font(NothingTokens.mono(10.5))
                    .foregroundStyle(NothingTokens.inkSecondary)
            }

            if let msg = proManager.statusMessage {
                Text(msg)
                    .font(NothingTokens.mono(10.5))
                    .foregroundStyle(NothingTokens.inkSecondary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .background(NothingTokens.paper)
        .clipShape(PerforatedTicketShape(toothWidth: 10, toothDepth: 3))
        .overlay(
            PerforatedTicketShape(toothWidth: 10, toothDepth: 3)
                .stroke(NothingTokens.ink, lineWidth: 1.2)
        )
    }

    private func bulletRow(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("-")
                .font(NothingTokens.mono(12, weight: .bold))
                .foregroundStyle(NothingTokens.inkSecondary)
            Text(text)
                .font(NothingTokens.mono(11.5))
                .foregroundStyle(NothingTokens.ink)
        }
    }

    private var settingsGroup: some View {
        VStack(spacing: 0) {
            NavigationLink {
                SkinPickerView(store: store, proManager: proManager)
            } label: {
                rowContent(title: L10n.t("Receipt Skin", "小票皮肤", isZh: zh), value: store.preferences.skin.displayName(isZh: zh))
            }
            .buttonStyle(.plain)

            rowDivider

            NavigationLink {
                ClerkPickerView(store: store, proManager: proManager)
            } label: {
                let clerkVal = zh ? store.effectiveClerkDisplay : store.effectiveClerkDisplay.capitalized
                rowContent(title: L10n.t("Clerk Name", "收银员", isZh: zh), value: clerkVal)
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
                rowContent(title: L10n.t("Language", "语言 / Language", isZh: zh), value: store.preferences.language.displayLabel(inZh: zh))
            }
            .buttonStyle(.plain)

            rowDivider

            Toggle(L10n.t("7-Day Receipt Box", "保留最近 7 张小票", isZh: zh), isOn: $store.preferences.keepSevenDayBox)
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
                        title: L10n.t("Open Receipt Drawer", "打开小票夹", isZh: zh),
                        value: zh ? "已存 \(store.savedReceipts.count) 张" : "\(store.savedReceipts.count) saved"
                    )
                }
                .buttonStyle(.plain)
            }

            rowDivider

            Toggle(L10n.t("Haptic Paper Feed", "出纸触感反馈", isZh: zh), isOn: $store.preferences.hapticsEnabled)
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
                    Text(L10n.t("Clear Today's Register", "清空今日记录", isZh: zh))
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
            Text(L10n.t("CUSTOM STORE NAME (PRO)", "自定义店名（PRO）", isZh: zh))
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

    private var footerLinks: some View {
        VStack(spacing: 8) {
            Button(L10n.t("Restore Purchases", "恢复购买", isZh: zh)) {
                Task { await proManager.restorePurchases() }
            }
            .font(NothingTokens.mono(11.5, weight: .medium))
            .foregroundStyle(NothingTokens.inkSecondary)

            Text(L10n.t("100% local · Zero accounts · Zero tracking · v1.0", "纯本地存储 · 无账号 · 无追踪 · v1.0", isZh: zh))
                .font(NothingTokens.mono(10))
                .foregroundStyle(NothingTokens.inkSecondary.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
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
    let proManager: ProStoreManager

    private var zh: Bool { store.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(ReceiptSkin.allCases) { skin in
                    let locked = skin.isPro && !proManager.isProUnlocked
                    Button {
                        if locked {
                            Task { await proManager.purchasePro() }
                        } else {
                            store.preferences.skin = skin
                        }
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
                                HStack(spacing: 6) {
                                    Text(skin.displayName(isZh: zh))
                                        .font(NothingTokens.sans(15.5, weight: .semibold))
                                        .foregroundStyle(NothingTokens.ink)
                                    Text(skin.badgeLabel(isZh: zh))
                                        .font(NothingTokens.mono(9, weight: .bold))
                                        .foregroundStyle(NothingTokens.inkSecondary)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 3)
                                                .stroke(NothingTokens.hairline, lineWidth: 1)
                                        )
                                }
                                Text(skin.subtitle(isZh: zh))
                                    .font(NothingTokens.mono(10.5))
                                    .foregroundStyle(NothingTokens.inkSecondary)
                            }

                            Spacer()

                            if store.preferences.skin == skin {
                                Text(zh ? "[使用中]" : "[ACTIVE]")
                                    .font(NothingTokens.mono(10, weight: .bold))
                                    .foregroundStyle(NothingTokens.ink)
                            } else if locked {
                                Image(systemName: "lock")
                                    .font(.system(size: 12))
                                    .foregroundStyle(NothingTokens.inkSecondary)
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
    let proManager: ProStoreManager

    private var zh: Bool { store.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(Array(store.bank.clerks.enumerated()), id: \.element) { idx, clerk in
                    let locked = idx > 0 && !proManager.isProUnlocked
                    Button {
                        if locked {
                            Task { await proManager.purchasePro() }
                        } else {
                            store.preferences.clerkName = clerk
                        }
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
                            } else if locked {
                                Text("PRO")
                                    .font(NothingTokens.mono(10))
                                    .foregroundStyle(NothingTokens.inkSecondary)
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
        .navigationTitle(L10n.t("Clerk Name", "收银员", isZh: zh))
        .navigationBarTitleDisplayMode(.inline)
    }
}
