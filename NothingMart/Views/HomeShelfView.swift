import SwiftUI

public struct HomeShelfView: View {
    @Bindable var store: RegisterStore

    @State private var showingReceipt = false
    @State private var showingAddOwn = false
    @State private var showingSettings = false
    @State private var showingDrawer = false
    @State private var showingAnnual2026 = false
    @State private var startAnnualOnPreview = false
    @State private var printButtonPulse = false

    public init(store: RegisterStore) {
        self.store = store
    }

    private var zh: Bool { store.isZh }

    /// Pair shelf items into 2-column rows for a true zero-gap, shared-1px-border Swiss printed table.
    private var shelfRows: [[(Int, DontDoItem)]] {
        let indexed = Array(store.dayState.shelfItems.enumerated())
        var rows: [[(Int, DontDoItem)]] = []
        var idx = 0
        while idx < indexed.count {
            let end = min(idx + 2, indexed.count)
            rows.append(Array(indexed[idx..<end]))
            idx += 2
        }
        return rows
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            NothingTokens.canvasBg.ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        topBar
                            .padding(.top, 8)

                        Rectangle()
                            .fill(NothingTokens.gridBorder)
                            .frame(height: 1)
                            .padding(.top, 10)

                        masthead
                            .padding(.top, 14)
                            .padding(.bottom, 14)

                        Rectangle()
                            .fill(NothingTokens.ink)
                            .frame(height: 1.5)
                            .padding(.bottom, 12)

                        annual2026Banner
                            .padding(.bottom, 12)

                        tallyTable
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)
                }

                bottomDock
            }

            if let toast = store.toastMessage {
                Text(toast)
                    .font(NothingTokens.mono(11, weight: .medium))
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(NothingTokens.ink)
                    .padding(.bottom, 118)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.16), value: store.toastMessage)
        .sheet(isPresented: $showingAddOwn) {
            AddOwnSheetView(store: store)
                .presentationDetents([.height(415), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(4)
        }
        .fullScreenCover(isPresented: $showingReceipt) {
            ReceiptSheetView(store: store)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(store: store)
        }
        .fullScreenCover(isPresented: $showingDrawer) {
            ReceiptDrawerView(store: store)
        }
        .fullScreenCover(isPresented: $showingAnnual2026) {
            AnnualReceiptView(store: store, startOnPreview: startAnnualOnPreview)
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
                .tracking(0.3)
                .foregroundStyle(NothingTokens.inkSecondary)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 14) {
                Button {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    showingDrawer = true
                } label: {
                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "receipt")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(wallEntryLabel)
                                .font(NothingTokens.mono(10.5, weight: .semibold))
                                .tracking(0.3)
                        }
                        .foregroundStyle(NothingTokens.ink)

                        Rectangle()
                            .fill(NothingTokens.ink.opacity(0.75))
                            .frame(height: 1)
                    }
                    .fixedSize()
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("Receipt Wall", "收据墙", isZh: zh))

                Button {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    showingSettings = true
                } label: {
                    Text("[≡]")
                        .font(NothingTokens.mono(11.5, weight: .semibold))
                        .foregroundStyle(NothingTokens.ink)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("Settings", "设置", isZh: zh))
            }
        }
    }

    private var wallEntryLabel: String {
        let count = store.savedReceipts.count
        if count > 0 {
            return zh ? "收据墙 (\(count))" : "WALL (\(count))"
        }
        return zh ? "收据墙" : "WALL"
    }

    private var annual2026Banner: some View {
        Button {
            HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
            startAnnualOnPreview = false
            showingAnnual2026 = true
        } label: {
            HStack(spacing: 10) {
                Text("2026")
                    .font(NothingTokens.mono(10, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(NothingTokens.ink)

                VStack(alignment: .leading, spacing: 2) {
                    Text(zh ? "2026 年度一事无成总账单" : "2026 ANNUAL NOTHING RECEIPT")
                        .font(NothingTokens.mono(11.5, weight: .bold))
                        .foregroundStyle(NothingTokens.ink)
                        .lineLimit(1)

                    Text(zh ? "10 秒勾选 · 一键打印跨年摆烂小票" : "10-sec audit · Print your year-end receipt")
                        .font(NothingTokens.mono(9.5))
                        .foregroundStyle(NothingTokens.inkSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Text(zh ? "[印一张 →]" : "[PRINT →]")
                    .font(NothingTokens.mono(10, weight: .bold))
                    .foregroundStyle(NothingTokens.ink)
                    .fixedSize()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(NothingTokens.paper)
            .overlay(
                Rectangle()
                    .stroke(NothingTokens.ink, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var masthead: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: -2) {
                if zh {
                    Text("今日")
                        .font(NothingTokens.sans(32, weight: .heavy))
                        .tracking(-0.8)
                    Text("无事清单")
                        .font(NothingTokens.sans(32, weight: .heavy))
                        .tracking(-0.8)
                } else {
                    Text("NOTHING")
                        .font(NothingTokens.sans(31, weight: .heavy))
                        .tracking(-0.9)
                    Text("DONE")
                        .font(NothingTokens.sans(31, weight: .heavy))
                        .tracking(-0.9)
                }
            }
            .foregroundStyle(NothingTokens.ink)

            Spacer()

            // Sharp architectural tally counter box
            VStack(alignment: .trailing, spacing: 4) {
                Text(String(format: "%02d / %02d", store.loggedCount, store.dayState.shelfItems.count))
                    .font(NothingTokens.mono(15, weight: .bold))
                    .foregroundStyle(NothingTokens.ink)

                Text(zh ? "¥0.00" : "$0.00")
                    .font(NothingTokens.mono(14, weight: .semibold))
                    .foregroundStyle(NothingTokens.inkSecondary)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .background(NothingTokens.canvasBg)
            .overlay(
                Rectangle()
                    .stroke(NothingTokens.ink, lineWidth: 1.2)
            )
        }
    }

    /// Zero-radius, zero-gap 2-column Swiss printed dim-sum tally table with shared 1px borders.
    private var tallyTable: some View {
        VStack(spacing: 0) {
            ForEach(Array(shelfRows.enumerated()), id: \.offset) { rowIdx, row in
                if rowIdx > 0 {
                    Rectangle()
                        .fill(NothingTokens.gridBorder)
                        .frame(height: 1)
                }

                HStack(spacing: 0) {
                    TallyGridCell(
                        index: row[0].0 + 1,
                        item: row[0].1,
                        logged: store.loggedRecord(for: row[0].1.id),
                        hapticsEnabled: store.preferences.hapticsEnabled
                    ) {
                        store.toggleItem(row[0].1)
                    }

                    Rectangle()
                        .fill(NothingTokens.gridBorder)
                        .frame(width: 1)

                    if row.count > 1 {
                        TallyGridCell(
                            index: row[1].0 + 1,
                            item: row[1].1,
                            logged: store.loggedRecord(for: row[1].1.id),
                            hapticsEnabled: store.preferences.hapticsEnabled
                        ) {
                            store.toggleItem(row[1].1)
                        }
                    } else {
                        // Clean empty slot when odd number of custom items
                        Color.clear
                            .frame(maxWidth: .infinity, minHeight: 132)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .overlay(
            Rectangle()
                .stroke(NothingTokens.gridBorder, lineWidth: 1.2)
        )
    }

    private var bottomDock: some View {
        VStack(spacing: 12) {
            // Unboxed printed typography links — zero pill borders!
            HStack(spacing: 0) {
                unboxedAction(L10n.t("+ Add", "+ 记一件", isZh: zh)) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    showingAddOwn = true
                }

                Spacer()

                unboxedAction(
                    store.allShelfSelected
                        ? L10n.t("Clear All", "清空", isZh: zh)
                        : L10n.t("Comp All", "全部免单", isZh: zh)
                ) {
                    HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                    store.toggleCompAll()
                }

                Spacer()

                unboxedAction(L10n.t("Shuffle", "换一批", isZh: zh)) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    withAnimation(.easeInOut(duration: 0.14)) {
                        store.shuffleUnselected()
                    }
                }
            }
            .padding(.horizontal, 14)

            // Single heavy architectural CTA with side ticket tear-notches
            Button {
                HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                withAnimation(.easeInOut(duration: 0.08)) {
                    printButtonPulse = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    printButtonPulse = false
                    store.archiveCurrentReceiptIfEnabled()
                    showingReceipt = true
                }
            } label: {
                Text(L10n.t("PRINT RECEIPT  →", "打印今日小票  →", isZh: zh))
                    .font(NothingTokens.mono(13.5, weight: .bold))
                    .tracking(zh ? 1.8 : 1.3)
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        TicketNotchButtonShape(cornerRadius: 2, notchRadius: 5.5)
                            .fill(NothingTokens.ink)
                    )
                    .opacity(printButtonPulse ? 0.8 : 1.0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Print receipt", "打印今日小票", isZh: zh))
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(NothingTokens.canvasBg)
    }

    private func unboxedAction(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(NothingTokens.mono(12.5, weight: .medium))
                .foregroundStyle(NothingTokens.ink)
                .frame(minHeight: 40)
                .padding(.horizontal, 6)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func handleLaunchRouteIfNeeded() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--lang-en") {
            store.preferences.language = .english
        } else if args.contains("--lang-zh") {
            store.preferences.language = .chinese
        }
        if args.contains("--skin-3am") {
            store.preferences.skin = .threeAM
        } else if args.contains("--skin-daylight") {
            store.preferences.skin = .daylight
        }
        if args.contains("--seed-demo") && store.loggedCount == 0 {
            for item in store.dayState.shelfItems.prefix(3) {
                store.toggleItem(item)
            }
        }
        if args.contains("--seed-wall") {
            store.seedDemoWallIfNeeded()
        }
        if args.contains("--open-receipt") {
            showingReceipt = true
        } else if args.contains("--open-wall") {
            showingDrawer = true
        } else if args.contains("--open-add-own") {
            showingAddOwn = true
        } else if args.contains("--open-annual") {
            startAnnualOnPreview = false
            showingAnnual2026 = true
        } else if args.contains("--open-annual-preview") {
            startAnnualOnPreview = true
            showingAnnual2026 = true
        } else if args.contains("--open-settings") {
            showingSettings = true
        }
    }
}

private struct TallyGridCell: View {
    let index: Int
    let item: DontDoItem
    let logged: LoggedItem?
    let hapticsEnabled: Bool
    let onTap: () -> Void

    private var isSelected: Bool { logged != nil }

    var body: some View {
        Button {
            HapticsEngine.shared.cardStamp(enabled: hapticsEnabled)
            onTap()
        } label: {
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(String(format: "%02d", index))
                        .font(NothingTokens.mono(10, weight: .medium))
                        .foregroundStyle(NothingTokens.inkSecondary)

                    Text(item.name)
                        .font(NothingTokens.sans(15.5, weight: .bold))
                        .foregroundStyle(NothingTokens.ink)
                        .strikethrough(isSelected, color: NothingTokens.ink)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(item.desc)
                        .font(NothingTokens.sans(11.5))
                        .foregroundStyle(NothingTokens.inkSecondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 12)
                .padding(.top, 11)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)

                if let logged {
                    // Sharp 0px-radius printed ink stamp
                    Text(logged.stamp)
                        .font(NothingTokens.mono(9.5, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(NothingTokens.ink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(NothingTokens.paperSelected)
                        .overlay(
                            Rectangle()
                                .stroke(NothingTokens.ink, lineWidth: 1.3)
                        )
                        .rotationEffect(.degrees(-5))
                        .padding(.trailing, 10)
                        .padding(.bottom, 10)
                        .transition(.scale(scale: 1.18).combined(with: .opacity))
                } else {
                    // Minimal empty square tally box
                    Rectangle()
                        .stroke(NothingTokens.inkSecondary.opacity(0.65), lineWidth: 1)
                        .frame(width: 13, height: 13)
                        .padding(.trailing, 11)
                        .padding(.bottom, 11)
                }
            }
            .background(isSelected ? NothingTokens.paperSelected : NothingTokens.canvasBg)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: isSelected)
        .accessibilityLabel("\(item.name), \(isSelected ? (logged?.stamp ?? "logged") : "open")")
    }
}
