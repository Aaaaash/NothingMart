import SwiftUI

public struct HomeShelfView: View {
    @Bindable var store: RegisterStore
    let proManager: ProStoreManager

    @State private var showingReceipt = false
    @State private var showingAddOwn = false
    @State private var showingSettings = false
    @State private var showingDrawer = false
    @State private var printButtonPulse = false

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    public init(store: RegisterStore, proManager: ProStoreManager) {
        self.store = store
        self.proManager = proManager
    }

    private var zh: Bool { store.isZh }

    public var body: some View {
        ZStack(alignment: .bottom) {
            NothingTokens.canvasBg.ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        topBar
                            .padding(.top, 8)

                        headerSection
                            .padding(.top, 14)

                        statusStrip
                            .padding(.top, 12)
                            .padding(.bottom, 12)

                        shelfGrid
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }

                bottomDock
            }

            if let toast = store.toastMessage {
                Text(toast)
                    .font(NothingTokens.mono(11, weight: .medium))
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(NothingTokens.ink.opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .padding(.bottom, 132)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: store.toastMessage)
        .sheet(isPresented: $showingAddOwn) {
            AddOwnSheetView(store: store)
                .presentationDetents([.height(455), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(22)
        }
        .fullScreenCover(isPresented: $showingReceipt) {
            ReceiptSheetView(store: store, proManager: proManager)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(store: store, proManager: proManager)
        }
        .sheet(isPresented: $showingDrawer) {
            ReceiptDrawerView(store: store)
        }
        .onAppear {
            store.checkMidnightRollover()
            handleLaunchRouteIfNeeded()
        }
    }

    // MARK: - Subviews

    private var topBar: some View {
        HStack(spacing: 10) {
            Text(L10n.topDateString(for: store.currentDate, isZh: zh))
                .font(NothingTokens.mono(10.5, weight: .medium))
                .foregroundStyle(NothingTokens.inkSecondary)

            Spacer()

            HStack(spacing: 12) {
                if store.preferences.keepSevenDayBox && !store.savedReceipts.isEmpty {
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        showingDrawer = true
                    } label: {
                        Image(systemName: "tray")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(NothingTokens.inkSecondary)
                            .frame(width: 28, height: 28)
                    }
                    .accessibilityLabel(L10n.t("Saved receipts", "最近 7 张小票", isZh: zh))
                }

                Button {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    showingSettings = true
                } label: {
                    HStack(spacing: 4) {
                        Text(store.effectiveStoreName)
                            .font(NothingTokens.mono(10.5, weight: .semibold))
                            .tracking(0.5)
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(NothingTokens.inkSecondary)
                    .padding(.vertical, 4)
                }
                .accessibilityLabel(L10n.t("Store settings", "店铺设置", isZh: zh))
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.t("Today's Don't-Do List", "今日未完成清单", isZh: zh))
                .font(NothingTokens.sans(26, weight: .bold))
                .tracking(-0.4)
                .foregroundStyle(NothingTokens.ink)

            Text(L10n.t("Tap what isn't happening today.", "今天不打算做的事，点一下，记你账上。", isZh: zh))
                .font(NothingTokens.sans(14, weight: .regular))
                .foregroundStyle(NothingTokens.inkSecondary)
        }
    }

    private var statusStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(
                zh
                    ? "已入账 \(store.loggedCount) 件 · 今日营业额：0 元"
                    : "\(store.loggedCount) LOGGED · REVENUE: $0.00"
            )
            .font(NothingTokens.mono(11, weight: .medium))
            .tracking(0.4)
            .foregroundStyle(NothingTokens.inkSecondary)

            Rectangle()
                .fill(NothingTokens.hairline.opacity(0.85))
                .frame(height: 1)
        }
    }

    private var shelfGrid: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(store.dayState.shelfItems) { item in
                ShelfItemCard(
                    item: item,
                    logged: store.loggedRecord(for: item.id),
                    isZh: zh,
                    hapticsEnabled: store.preferences.hapticsEnabled
                ) {
                    store.toggleItem(item)
                }
            }
        }
    }

    private var bottomDock: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                utilityButton(title: L10n.t("Add Own", "记一件", isZh: zh), systemImage: "plus") {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    showingAddOwn = true
                }

                utilityButton(
                    title: store.allShelfSelected
                        ? L10n.t("Clear All", "全部清空", isZh: zh)
                        : L10n.t("Comp All", "全部免单", isZh: zh),
                    systemImage: store.allShelfSelected ? "xmark" : "checkmark"
                ) {
                    HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                    store.toggleCompAll()
                }

                utilityButton(title: L10n.t("Shuffle", "换一批", isZh: zh), systemImage: "shuffle") {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    withAnimation(.easeInOut(duration: 0.16)) {
                        store.shuffleUnselected()
                    }
                }
            }

            Button {
                HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                withAnimation(.easeInOut(duration: 0.1)) {
                    printButtonPulse = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    printButtonPulse = false
                    store.archiveCurrentReceiptIfEnabled(isProUnlocked: proManager.isProUnlocked)
                    showingReceipt = true
                }
            } label: {
                Text(L10n.t("PRINT RECEIPT", "打印今日小票", isZh: zh))
                    .font(NothingTokens.mono(13.5, weight: .bold))
                    .tracking(zh ? 2.0 : 1.2)
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(NothingTokens.ink)
                    )
                    .opacity(printButtonPulse ? 0.82 : 1.0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Print today's receipt", "打印今日小票", isZh: zh))

            Text(L10n.t("AUTO-CLEARS AT MIDNIGHT", "营业时间 00:00—23:59 · 0 点自动清机", isZh: zh))
                .font(NothingTokens.mono(9.5, weight: .medium))
                .tracking(0.6)
                .foregroundStyle(NothingTokens.inkSecondary)
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(
            NothingTokens.canvasBg
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(NothingTokens.hairline.opacity(0.45))
                        .frame(height: 1)
                }
        )
    }

    private func utilityButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .medium))
                Text(title)
                    .font(NothingTokens.sans(12.5, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(NothingTokens.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(NothingTokens.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(NothingTokens.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func handleLaunchRouteIfNeeded() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--seed-demo") && store.loggedCount == 0 {
            for item in store.dayState.shelfItems.prefix(3) {
                store.toggleItem(item)
            }
        }
        if args.contains("--open-receipt") {
            showingReceipt = true
        } else if args.contains("--open-add-own") {
            showingAddOwn = true
        } else if args.contains("--open-settings") {
            showingSettings = true
        }
    }
}

private struct ShelfItemCard: View {
    let item: DontDoItem
    let logged: LoggedItem?
    let isZh: Bool
    let hapticsEnabled: Bool
    let onTap: () -> Void

    @State private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isSelected: Bool { logged != nil }

    var body: some View {
        Button {
            HapticsEngine.shared.cardStamp(enabled: hapticsEnabled)
            if !reduceMotion {
                withAnimation(.spring(response: 0.16, dampingFraction: 0.65)) {
                    pressed = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                    withAnimation(.spring(response: 0.18, dampingFraction: 0.72)) {
                        pressed = false
                    }
                }
            }
            onTap()
        } label: {
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Spacer()
                        Text(isSelected ? L10n.t("LOGGED", "已入账", isZh: isZh) : L10n.t("OPEN", "待入账", isZh: isZh))
                            .font(NothingTokens.mono(9, weight: .medium))
                            .tracking(0.6)
                            .foregroundStyle(NothingTokens.inkSecondary)
                    }

                    Text(item.name)
                        .font(NothingTokens.sans(15, weight: .semibold))
                        .foregroundStyle(NothingTokens.ink)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(item.desc)
                        .font(NothingTokens.sans(11.5))
                        .foregroundStyle(NothingTokens.inkSecondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 18)
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)

                if let logged {
                    Text(logged.stamp)
                        .font(NothingTokens.mono(9.5, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(NothingTokens.ink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(NothingTokens.paperSelected.opacity(0.95))
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(NothingTokens.ink, lineWidth: 1.2)
                        )
                        .rotationEffect(.degrees(-6))
                        .padding(.trailing, 10)
                        .padding(.bottom, 10)
                        .transition(.scale(scale: 1.25).combined(with: .opacity))
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? NothingTokens.paperSelected : NothingTokens.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? NothingTokens.ink.opacity(0.32) : NothingTokens.hairline, lineWidth: 1)
            )
            .scaleEffect(pressed ? 0.96 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.14), value: isSelected)
        .accessibilityLabel("\(item.name), \(isSelected ? (logged?.stamp ?? "logged") : "open")")
    }
}
