import SwiftUI
import UIKit

private struct WallSharePayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

private struct WallActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Deterministic fastener style per receipt ID (A3: translucent washi tape + minimal flat pinhole dots, zero binder clips).
enum WallFastenerStyle: CaseIterable {
    case topCenterTape
    case topRightTape
    case blackPin
    case topLeftTape
    case brassPin

    static func forReceiptID(_ id: String, index: Int) -> WallFastenerStyle {
        // Keep the first visible 6 receipts balanced across tape & pinhole accents like the editorial A3 composition.
        switch index {
        case 0: return .topCenterTape
        case 1: return .topCenterTape
        case 2: return .topRightTape
        case 3: return .blackPin
        case 4: return .brassPin
        case 5: return .topLeftTape
        default:
            var hash: UInt64 = 5381
            for byte in id.utf8 {
                hash = ((hash << 5) &+ hash) &+ UInt64(byte)
            }
            let styles = Self.allCases
            return styles[Int(hash % UInt64(styles.count))]
        }
    }

    static func paperTiltDegrees(for id: String) -> Double {
        var hash: UInt64 = 1469598103934665603
        for byte in id.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        let angles: [Double] = [-1.25, -0.75, 0.65, 1.15, -0.95, 0.9]
        return angles[Int(hash % UInt64(angles.count))]
    }
}

/// Greedy 2-column masonry splitter that balances column heights so receipts sit organically staggered.
struct MasonryColumns {
    let left: [(Int, ReceiptPresentation)]
    let right: [(Int, ReceiptPresentation)]

    static func split(_ receipts: [ReceiptPresentation]) -> MasonryColumns {
        var left: [(Int, ReceiptPresentation)] = []
        var right: [(Int, ReceiptPresentation)] = []
        var leftHeight: CGFloat = 0
        var rightHeight: CGFloat = 0

        for (index, receipt) in receipts.enumerated() {
            let estimated = estimatedTileHeight(for: receipt)
            if leftHeight <= rightHeight {
                left.append((index, receipt))
                leftHeight += estimated + 22
            } else {
                right.append((index, receipt))
                rightHeight += estimated + 22
            }
        }
        return MasonryColumns(left: left, right: right)
    }

    static func estimatedTileHeight(for receipt: ReceiptPresentation) -> CGFloat {
        let shownItems = max(1, min(receipt.items.count, 5))
        var height: CGFloat = 92
        height += CGFloat(shownItems) * 18
        if receipt.items.count > 5 { height += 14 }
        if receipt.isFriendMode { height += 20 }
        if !receipt.items.isEmpty { height += 30 } // stamp
        if receipt.items.count >= 3 { height += 28 } // mini barcode
        return height
    }
}

/// A3 Staggered Masonry Receipt Wall (replaces the old plain-text 7-day drawer).
public struct ReceiptDrawerView: View {
    @Bindable var store: RegisterStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedReceipt: ReceiptPresentation?
    @State private var sharePayload: WallSharePayload?
    @State private var confirmClearWall = false
    @State private var localToast: String?

    public init(store: RegisterStore) {
        self.store = store
    }

    private var zh: Bool { store.isZh }

    private var columns: MasonryColumns {
        MasonryColumns.split(store.savedReceipts)
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                NothingTokens.canvasBg.ignoresSafeArea()
                ArchivalDotGridView()
                    .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                headerBar
                ledgerSummaryBar

                if store.savedReceipts.isEmpty {
                    emptyWallState
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            masonryBoard
                                .padding(.horizontal, 16)
                                .padding(.top, 22)
                                .padding(.bottom, 26)

                            wallFooter
                                .padding(.bottom, 34)
                        }
                    }
                }
            }

            if let localToast {
                Text(localToast)
                    .font(NothingTokens.mono(11, weight: .medium))
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(NothingTokens.ink)
                    .padding(.bottom, 28)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.light)
        .fullScreenCover(item: $selectedReceipt) { receipt in
            WallReceiptDetailSheet(
                receipt: receipt,
                isZh: zh,
                hapticsEnabled: store.preferences.hapticsEnabled,
                onDelete: {
                    HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                    store.deleteSavedReceipt(id: receipt.id)
                    selectedReceipt = nil
                    flashToast(L10n.t("Torn off wall.", "已从墙上撕下", isZh: zh))
                }
            )
        }
        .sheet(item: $sharePayload) { payload in
            WallActivityShareSheet(items: [payload.image])
        }
        .confirmationDialog(
            L10n.t("Clear all pinned receipts?", "清空整面收据墙？", isZh: zh),
            isPresented: $confirmClearWall,
            titleVisibility: .visible
        ) {
            Button(L10n.t("Clear Wall", "清空收据墙", isZh: zh), role: .destructive) {
                HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
                store.clearReceiptDrawer()
            }
            Button(L10n.t("Cancel", "取消", isZh: zh), role: .cancel) {}
        }
    }

    // MARK: - Header & 3-Column Swiss Ledger

    private var headerBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    dismiss()
                } label: {
                    Text(L10n.t("‹ BACK", "‹ 返回", isZh: zh))
                        .font(NothingTokens.mono(11.5, weight: .semibold))
                        .foregroundStyle(NothingTokens.ink)
                        .frame(minHeight: 38, alignment: .leading)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(L10n.t("RECEIPT WALL", "收据墙", isZh: zh))
                    .font(NothingTokens.mono(14.5, weight: .heavy))
                    .tracking(zh ? 1.5 : 1.0)
                    .foregroundStyle(NothingTokens.ink)

                Spacer()

                Button {
                    triggerShareWall()
                } label: {
                    Text(L10n.t("SHARE WALL", "分享拼墙", isZh: zh))
                        .font(NothingTokens.mono(11, weight: .semibold))
                        .tracking(0.3)
                        .foregroundStyle(
                            store.savedReceipts.isEmpty
                                ? NothingTokens.inkSecondary.opacity(0.45)
                                : NothingTokens.ink
                        )
                        .frame(minHeight: 38, alignment: .trailing)
                }
                .buttonStyle(.plain)
                .disabled(store.savedReceipts.isEmpty)
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 8)

            Rectangle()
                .fill(NothingTokens.ink)
                .frame(height: 1.5)
        }
        .background(NothingTokens.canvasBg)
    }

    private var ledgerSummaryBar: some View {
        ReceiptWallLedgerBar(
            receiptCount: store.savedReceipts.count,
            skippedCount: store.totalArchivedSkippedCount,
            isZh: zh
        )
        .background(NothingTokens.canvasBg)
    }

    // MARK: - Masonry Wall

    private var masonryBoard: some View {
        HStack(alignment: .top, spacing: 14) {
            LazyVStack(spacing: 22) {
                ForEach(columns.left, id: \.1.id) { idx, receipt in
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        selectedReceipt = receipt
                    } label: {
                        WallReceiptTile(
                            receipt: receipt,
                            fastener: WallFastenerStyle.forReceiptID(receipt.id, index: idx),
                            tiltDegrees: WallFastenerStyle.paperTiltDegrees(for: receipt.id),
                            isZh: zh
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)

            LazyVStack(spacing: 22) {
                ForEach(columns.right, id: \.1.id) { idx, receipt in
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        selectedReceipt = receipt
                    } label: {
                        WallReceiptTile(
                            receipt: receipt,
                            fastener: WallFastenerStyle.forReceiptID(receipt.id, index: idx),
                            tiltDegrees: WallFastenerStyle.paperTiltDegrees(for: receipt.id),
                            isZh: zh
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var emptyWallState: some View {
        VStack(spacing: 18) {
            Spacer()

            ZStack(alignment: .top) {
                VStack(spacing: 10) {
                    Text(L10n.t("NO RECEIPTS PINNED", "墙上还空着", isZh: zh))
                        .font(NothingTokens.mono(13, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(NothingTokens.ink)

                    Text(
                        L10n.t(
                            "Print today's receipt and it will be taped right here. No streaks, no empty calendar gaps.",
                            "打印今日小票后会自动贴在这里。\n没有打卡日历，也不催你补签。",
                            isZh: zh
                        )
                    )
                    .font(NothingTokens.sans(12.5))
                    .foregroundStyle(NothingTokens.inkSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 30)
                .frame(maxWidth: 270)
                .background(NothingTokens.paper.opacity(0.65))
                .overlay(
                    Rectangle()
                        .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                        .foregroundStyle(NothingTokens.inkSecondary.opacity(0.55))
                )
                .padding(.top, 8)

                WashiTapeStripView()
                    .rotationEffect(.degrees(-2))
            }

            Button {
                HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                dismiss()
            } label: {
                Text(L10n.t("BACK TO TODAY'S SHEET  →", "回去勾选今天没做的事  →", isZh: zh))
                    .font(NothingTokens.mono(11.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 18)
                    .frame(height: 42)
                    .background(TicketNotchButtonShape(cornerRadius: 2, notchRadius: 4.5).fill(NothingTokens.ink))
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding(.horizontal, 24)
    }

    private var wallFooter: some View {
        VStack(spacing: 10) {
            Text(
                L10n.t(
                    "NO STREAKS · ONLY DAYS YOU LET YOURSELF OFF THE HOOK",
                    "不计连续打卡 · 只收藏合法摆烂的日子",
                    isZh: zh
                )
            )
            .font(NothingTokens.mono(9.5, weight: .medium))
            .tracking(0.5)
            .foregroundStyle(NothingTokens.inkSecondary.opacity(0.8))

            Button {
                confirmClearWall = true
            } label: {
                Text(L10n.t("[ CLEAR WALL ]", "[ 清空收据墙 ]", isZh: zh))
                    .font(NothingTokens.mono(11, weight: .medium))
                    .foregroundStyle(NothingTokens.inkSecondary)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
    }

    private func triggerShareWall() {
        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
        guard let image = ReceiptExporter.renderWallImage(
            receipts: store.savedReceipts,
            totalSkipped: store.totalArchivedSkippedCount,
            isZh: zh
        ) else {
            flashToast(L10n.t("Render failed.", "生成失败", isZh: zh))
            return
        }
        sharePayload = WallSharePayload(image: image)
    }

    private func flashToast(_ message: String) {
        withAnimation(.easeOut(duration: 0.16)) {
            localToast = message
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            if localToast == message {
                withAnimation(.easeOut(duration: 0.16)) {
                    localToast = nil
                }
            }
        }
    }
}

// MARK: - Reusable Wall Subcomponents (Shared by Live Wall & Poster Export)

public struct ArchivalDotGridView: View {
    public var spacing: CGFloat = 16
    public var dotSize: CGFloat = 1.4

    public init(spacing: CGFloat = 16, dotSize: CGFloat = 1.4) {
        self.spacing = spacing
        self.dotSize = dotSize
    }

    public var body: some View {
        Canvas { context, size in
            let color = NothingTokens.ink.opacity(0.085)
            var y: CGFloat = spacing / 2
            while y < size.height {
                var x: CGFloat = spacing / 2
                while x < size.width {
                    let rect = CGRect(x: x - dotSize / 2, y: y - dotSize / 2, width: dotSize, height: dotSize)
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                    x += spacing
                }
                y += spacing
            }
        }
        .allowsHitTesting(false)
    }
}

public struct ReceiptWallLedgerBar: View {
    public let receiptCount: Int
    public let skippedCount: Int
    public let isZh: Bool

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ledgerCell(
                    value: "\(receiptCount)",
                    label: L10n.t("RECEIPTS", "张小票", isZh: isZh)
                )
                Rectangle()
                    .fill(NothingTokens.ink.opacity(0.45))
                    .frame(width: 1, height: 34)
                ledgerCell(
                    value: "\(skippedCount)",
                    label: L10n.t("SKIPPED", "件没做", isZh: isZh)
                )
                Rectangle()
                    .fill(NothingTokens.ink.opacity(0.45))
                    .frame(width: 1, height: 34)
                ledgerCell(
                    value: isZh ? "¥0.00" : "$0.00",
                    label: L10n.t("EARNED", "总收益", isZh: isZh)
                )
            }
            .padding(.vertical, 7)

            Rectangle()
                .fill(NothingTokens.ink)
                .frame(height: 1.2)
        }
    }

    private func ledgerCell(value: String, label: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(NothingTokens.mono(13, weight: .bold))
                .foregroundStyle(NothingTokens.ink)
            Text(label)
                .font(NothingTokens.mono(9, weight: .medium))
                .tracking(0.6)
                .foregroundStyle(NothingTokens.inkSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct WashiTapeStripView: View {
    var width: CGFloat = 46
    var height: CGFloat = 14

    var body: some View {
        TapeEdgeShape()
            .fill(Color(hex: 0xDDD4C0).opacity(0.76))
            .overlay(
                TapeEdgeShape()
                    .stroke(Color(hex: 0xB8AD96).opacity(0.42), lineWidth: 0.6)
            )
            .frame(width: width, height: height)
            .shadow(color: Color.black.opacity(0.05), radius: 1, y: 1)
    }

    private struct TapeEdgeShape: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            let jag: CGFloat = 1.6
            p.move(to: CGPoint(x: rect.minX + jag, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX - jag, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.25))
            p.addLine(to: CGPoint(x: rect.maxX - jag, y: rect.minY + rect.height * 0.5))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.78))
            p.addLine(to: CGPoint(x: rect.maxX - jag, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX + jag, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.72))
            p.addLine(to: CGPoint(x: rect.minX + jag, y: rect.minY + rect.height * 0.45))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.2))
            p.closeSubpath()
            return p
        }
    }
}

struct MinimalPinDotView: View {
    let isBrass: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.24))
                .frame(width: 7.5, height: 7.5)
                .offset(x: 0.7, y: 1.2)
            Circle()
                .fill(isBrass ? Color(hex: 0xB0965E) : Color(hex: 0x22201C))
                .frame(width: 7.5, height: 7.5)
                .overlay(
                    Circle()
                        .fill(Color.white.opacity(isBrass ? 0.42 : 0.22))
                        .frame(width: 2.3, height: 2.3)
                        .offset(x: -1.4, y: -1.4)
                )
        }
    }
}

struct WallReceiptTile: View {
    let receipt: ReceiptPresentation
    let fastener: WallFastenerStyle
    let tiltDegrees: Double
    let isZh: Bool

    private var skin: ReceiptSkin { receipt.skin }
    private var currencyZero: String { (receipt.isChinese || isZh) ? "¥0.00" : "$0.00" }
    private var displayedItems: [LoggedItem] { Array(receipt.items.prefix(5)) }
    private var overflowCount: Int { max(0, receipt.items.count - displayedItems.count) }
    private var primaryStamp: String? { receipt.items.first?.stamp }

    private var shortDateLabel: String {
        let parts = receipt.dayKey.split(separator: "-")
        guard parts.count == 3, let month = Int(parts[1]), let day = Int(parts[2]) else {
            return receipt.dayKey
        }
        if isZh {
            return "\(month)月\(day)日"
        }
        let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
        let monthText = (1...12).contains(month) ? months[month - 1] : "\(month)"
        return "\(monthText) \(String(format: "%02d", day))"
    }

    var body: some View {
        ZStack(alignment: .top) {
            receiptBody
                .padding(.top, fastener == .topCenterTape ? 6 : 0)

            fastenerOverlay
        }
        .rotationEffect(.degrees(tiltDegrees))
    }

    private var receiptBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Top breathing room for pinhole dot when pinned inside paper
            if fastener == .blackPin || fastener == .brassPin {
                Spacer().frame(height: 6)
            }

            // Date + Store Title
            VStack(spacing: 2) {
                Text(shortDateLabel)
                    .font(NothingTokens.mono(8.5, weight: .medium))
                    .tracking(0.6)
                    .foregroundStyle(skin.wallSecondaryInkColor)

                Text(receipt.storeName)
                    .font(NothingTokens.mono(10.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(skin.wallInkColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 2)

            Rectangle()
                .fill(skin.wallRuleColor)
                .frame(height: 0.8)

            // Friend Mode badge
            if receipt.isFriendMode {
                Text(isZh ? "代开: \(receipt.guestName)" : "GIFT: \(receipt.guestName)")
                    .font(NothingTokens.mono(8, weight: .semibold))
                    .foregroundStyle(skin.wallInkColor)
                    .lineLimit(1)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(skin.wallInkColor.opacity(skin.isDarkWallPaper ? 0.14 : 0.08))
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            // Line Items
            if displayedItems.isEmpty {
                HStack(spacing: 4) {
                    Text(L10n.t("NOTHING LOGGED", "今日空白", isZh: isZh))
                        .font(NothingTokens.mono(8.5, weight: .medium))
                        .foregroundStyle(skin.wallSecondaryInkColor)
                    Spacer(minLength: 2)
                    Text(currencyZero)
                        .font(NothingTokens.mono(8.5))
                        .foregroundStyle(skin.wallSecondaryInkColor)
                }
                .padding(.vertical, 3)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(displayedItems) { item in
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(receipt.isChinese ? item.name : item.name.uppercased())
                                .font(NothingTokens.mono(8.2, weight: .medium))
                                .foregroundStyle(skin.wallInkColor)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .layoutPriority(1)

                            MiniDotLeader(color: skin.wallSecondaryInkColor.opacity(0.45))
                                .frame(minWidth: 6)

                            Text(currencyZero)
                                .font(NothingTokens.mono(8))
                                .foregroundStyle(skin.wallSecondaryInkColor)
                                .fixedSize()
                                .layoutPriority(2)
                        }
                    }

                    if overflowCount > 0 {
                        Text(isZh ? "+ 另有 \(overflowCount) 件" : "+ \(overflowCount) MORE")
                            .font(NothingTokens.mono(7.5, weight: .medium))
                            .foregroundStyle(skin.wallSecondaryInkColor)
                            .padding(.top, 1)
                    }
                }
            }

            Rectangle()
                .fill(skin.wallRuleColor)
                .frame(height: 0.8)

            // Total Row
            HStack {
                Text(L10n.t("TOTAL", "合计", isZh: isZh))
                    .font(NothingTokens.mono(9, weight: .bold))
                    .foregroundStyle(skin.wallInkColor)
                Spacer()
                Text(currencyZero)
                    .font(NothingTokens.mono(9, weight: .bold))
                    .foregroundStyle(skin.wallInkColor)
            }

            // Monochrome Box Stamp
            if let primaryStamp {
                Text(primaryStamp)
                    .font(NothingTokens.mono(8.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(skin.wallInkColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .overlay(
                        Rectangle()
                            .stroke(skin.wallInkColor.opacity(0.85), lineWidth: 1.0)
                    )
                    .rotationEffect(.degrees(-4))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 3)
            }

            // Mini Barcode on richer receipts (>= 3 items) for authentic visual rhythm
            if receipt.items.count >= 3 {
                DashedRule(color: skin.wallRuleColor)
                    .padding(.top, 2)

                DecorativeBarcodeView(
                    seed: receipt.receiptNo,
                    inkColor: skin.wallInkColor.opacity(0.86),
                    height: 19
                )
                .padding(.top, 1)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 11)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            SerratedReceiptShape(toothWidth: 7.5, toothHeight: 4)
                .fill(skin.wallPaperColor)
        )
        .overlay(
            SerratedReceiptShape(toothWidth: 7.5, toothHeight: 4)
                .stroke(
                    skin.isDarkWallPaper
                        ? Color.white.opacity(0.08)
                        : NothingTokens.ink.opacity(0.11),
                    lineWidth: 0.6
                )
        )
        .shadow(color: Color.black.opacity(skin.isDarkWallPaper ? 0.16 : 0.085), radius: 7, y: 4)
    }

    @ViewBuilder
    private var fastenerOverlay: some View {
        switch fastener {
        case .topCenterTape:
            WashiTapeStripView(width: 44, height: 13)
                .rotationEffect(.degrees(tiltDegrees > 0 ? -2.2 : 2.0))
                .offset(y: -1)
        case .topRightTape:
            HStack {
                Spacer()
                WashiTapeStripView(width: 42, height: 12)
                    .rotationEffect(.degrees(34))
                    .offset(x: 9, y: 4)
            }
        case .topLeftTape:
            HStack {
                WashiTapeStripView(width: 42, height: 12)
                    .rotationEffect(.degrees(-34))
                    .offset(x: -9, y: 4)
                Spacer()
            }
        case .blackPin:
            MinimalPinDotView(isBrass: false)
                .offset(y: 6)
        case .brassPin:
            MinimalPinDotView(isBrass: true)
                .offset(y: 6)
        }
    }
}

private struct MiniDotLeader: View {
    let color: Color

    var body: some View {
        Line()
            .stroke(color, style: StrokeStyle(lineWidth: 0.9, lineCap: .round, dash: [0.3, 3.2]))
            .frame(height: 8)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: rect.minX + 1, y: rect.maxY - 2))
            p.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.maxY - 2))
            return p
        }
    }
}

/// Exportable poster view used by `ReceiptExporter.renderWallImage`.
public struct ReceiptWallPosterView: View {
    public let receipts: [ReceiptPresentation]
    public let totalCount: Int
    public let totalSkipped: Int
    public let isZh: Bool

    public init(receipts: [ReceiptPresentation], totalCount: Int, totalSkipped: Int, isZh: Bool) {
        self.receipts = Array(receipts.prefix(12))
        self.totalCount = totalCount
        self.totalSkipped = totalSkipped
        self.isZh = isZh
    }

    public var body: some View {
        let cols = MasonryColumns.split(receipts)
        ZStack {
            NothingTokens.canvasBg
            ArchivalDotGridView(spacing: 14, dotSize: 1.2)

            VStack(spacing: 0) {
                HStack {
                    Text(L10n.t("NOTHING MART", "无事便利店", isZh: isZh))
                        .font(NothingTokens.mono(10, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(NothingTokens.inkSecondary)
                    Spacer()
                    Text(L10n.t("RECEIPT WALL", "收据墙", isZh: isZh))
                        .font(NothingTokens.mono(12, weight: .heavy))
                        .tracking(1.0)
                        .foregroundStyle(NothingTokens.ink)
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 10)
                .background(NothingTokens.canvasBg)

                Rectangle()
                    .fill(NothingTokens.ink)
                    .frame(height: 1.5)

                ReceiptWallLedgerBar(
                    receiptCount: totalCount,
                    skippedCount: totalSkipped,
                    isZh: isZh
                )
                .background(NothingTokens.canvasBg)

                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 18) {
                        ForEach(cols.left, id: \.1.id) { idx, receipt in
                            WallReceiptTile(
                                receipt: receipt,
                                fastener: WallFastenerStyle.forReceiptID(receipt.id, index: idx),
                                tiltDegrees: WallFastenerStyle.paperTiltDegrees(for: receipt.id),
                                isZh: isZh
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 18) {
                        ForEach(cols.right, id: \.1.id) { idx, receipt in
                            WallReceiptTile(
                                receipt: receipt,
                                fastener: WallFastenerStyle.forReceiptID(receipt.id, index: idx),
                                tiltDegrees: WallFastenerStyle.paperTiltDegrees(for: receipt.id),
                                isZh: isZh
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 16)

                Text(L10n.t("TODAY, NOTHING HAPPENED · $0.00", "今日无事发生 · 实付 ¥0.00", isZh: isZh))
                    .font(NothingTokens.mono(8.5, weight: .medium))
                    .tracking(0.8)
                    .foregroundStyle(NothingTokens.inkSecondary)
                    .padding(.bottom, 18)
            }
        }
    }
}

// MARK: - Full-Size Pinned Receipt Detail Sheet

private struct WallReceiptDetailSheet: View {
    let receipt: ReceiptPresentation
    let isZh: Bool
    let hapticsEnabled: Bool
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sharePayload: WallSharePayload?
    @State private var confirmDelete = false
    @State private var localToast: String?

    private var barForeground: Color {
        receipt.skin.isDarkBackdrop ? Color.white.opacity(0.84) : NothingTokens.ink
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            receipt.skin.backdropColor.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: hapticsEnabled)
                        dismiss()
                    } label: {
                        Text(L10n.t("← WALL", "← 收据墙", isZh: isZh))
                            .font(NothingTokens.mono(11.5, weight: .semibold))
                            .foregroundStyle(barForeground)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text(receipt.receiptNo)
                        .font(NothingTokens.mono(10.5))
                        .foregroundStyle(barForeground.opacity(0.62))
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 8)

                ScrollView(showsIndicators: false) {
                    ReceiptPaperView(receipt: receipt)
                        .shadow(
                            color: Color.black.opacity(receipt.skin.isDarkBackdrop ? 0.45 : 0.14),
                            radius: 16,
                            y: 9
                        )
                        .padding(.horizontal, 28)
                        .padding(.top, 12)
                        .padding(.bottom, 28)
                }

                HStack(spacing: 18) {
                    Button {
                        Task { await saveToPhotos() }
                    } label: {
                        Text(L10n.t("Save", "存图", isZh: isZh))
                            .font(NothingTokens.mono(12.5, weight: .medium))
                            .foregroundStyle(barForeground)
                            .frame(minHeight: 42)
                    }
                    .buttonStyle(.plain)

                    Button {
                        confirmDelete = true
                    } label: {
                        Text(L10n.t("Tear Off", "撕掉", isZh: isZh))
                            .font(NothingTokens.mono(12.5, weight: .medium))
                            .foregroundStyle(barForeground.opacity(0.72))
                            .frame(minHeight: 42)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        triggerShare()
                    } label: {
                        Text(L10n.t("SHARE", "分享", isZh: isZh))
                            .font(NothingTokens.mono(12, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(receipt.skin.isDarkBackdrop ? NothingTokens.ink : NothingTokens.paper)
                            .padding(.horizontal, 22)
                            .frame(height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .fill(receipt.skin.isDarkBackdrop ? NothingTokens.paper : NothingTokens.ink)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 14)
            }

            if let localToast {
                Text(localToast)
                    .font(NothingTokens.mono(11, weight: .medium))
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(NothingTokens.ink)
                    .padding(.bottom, 84)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(receipt.skin.isDarkBackdrop ? .dark : .light)
        .sheet(item: $sharePayload) { payload in
            WallActivityShareSheet(items: [payload.image])
        }
        .confirmationDialog(
            L10n.t("Tear this receipt off the wall?", "要把这张小票从墙上撕掉吗？", isZh: isZh),
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button(L10n.t("Tear Off", "撕掉", isZh: isZh), role: .destructive) {
                onDelete()
            }
            Button(L10n.t("Cancel", "取消", isZh: isZh), role: .cancel) {}
        }
    }

    private func triggerShare() {
        HapticsEngine.shared.buttonTap(enabled: hapticsEnabled)
        guard let image = ReceiptExporter.renderImage(for: receipt) else {
            flashToast(L10n.t("Render failed.", "生成失败", isZh: isZh))
            return
        }
        sharePayload = WallSharePayload(image: image)
    }

    private func saveToPhotos() async {
        guard let image = ReceiptExporter.renderImage(for: receipt) else {
            flashToast(L10n.t("Render failed.", "生成失败", isZh: isZh))
            return
        }
        let result = await ReceiptExporter.saveToPhotos(image)
        switch result {
        case .saved:
            HapticsEngine.shared.cardStamp(enabled: hapticsEnabled)
            flashToast(L10n.t("Saved.", "已保存", isZh: isZh))
        case .permissionDenied:
            flashToast(L10n.t("Photos access needed.", "请开启相册权限", isZh: isZh))
        case .failed:
            flashToast(L10n.t("Save failed.", "保存失败", isZh: isZh))
        }
    }

    private func flashToast(_ message: String) {
        withAnimation(.easeOut(duration: 0.16)) {
            localToast = message
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            if localToast == message {
                withAnimation(.easeOut(duration: 0.16)) {
                    localToast = nil
                }
            }
        }
    }
}
