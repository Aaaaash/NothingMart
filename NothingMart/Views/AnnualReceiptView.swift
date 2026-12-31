import SwiftUI
import UIKit

private struct AnnualSharePayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

private struct AnnualActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

public struct AnnualReceiptView: View {
    @Bindable var store: RegisterStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedIDs: [String] = AnnualReceiptCatalog.defaultSelectedIDs
    @State private var guestName: String = ""
    @State private var showingPrintedReceipt = false
    @State private var activeSkin: ReceiptSkin = .daylight
    @State private var feedProgress: CGFloat = 0
    @State private var sharePayload: AnnualSharePayload?
    @State private var localToast: String?
    @State private var didPinToWall = false

    public init(store: RegisterStore, startOnPreview: Bool = false) {
        self.store = store
        _showingPrintedReceipt = State(initialValue: startOnPreview)
    }

    private var zh: Bool { store.isZh }

    private var currentReceipt: ReceiptPresentation {
        AnnualReceiptCatalog.makeReceipt(
            selectedIDs: selectedIDs,
            guestName: guestName,
            skin: activeSkin,
            isZh: zh,
            date: store.currentDate
        )
    }

    private var optionRows: [[AnnualReceiptOption]] {
        var rows: [[AnnualReceiptOption]] = []
        var idx = 0
        let all = AnnualReceiptCatalog.options
        while idx < all.count {
            rows.append(Array(all[idx..<min(idx + 2, all.count)]))
            idx += 2
        }
        return rows
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            if showingPrintedReceipt {
                printedReceiptStage
            } else {
                pickerStage
            }

            if let localToast {
                Text(localToast)
                    .font(NothingTokens.mono(11, weight: .medium))
                    .foregroundStyle(NothingTokens.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(NothingTokens.ink)
                    .padding(.bottom, 86)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.16), value: localToast)
        .onAppear {
            activeSkin = store.preferences.skin
            if guestName.isEmpty {
                guestName = store.dayState.guestName
            }
            if showingPrintedReceipt {
                startThermalFeed()
            }
        }
        .sheet(item: $sharePayload) { payload in
            AnnualActivityShareSheet(items: [payload.image])
        }
    }

    // MARK: - Stage 1: 10-Second 2026 Tally Picker

    private var pickerStage: some View {
        ZStack {
            NothingTokens.canvasBg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        dismiss()
                    } label: {
                        Text(zh ? "← 返回" : "← BACK")
                            .font(NothingTokens.mono(11, weight: .semibold))
                            .foregroundStyle(NothingTokens.ink)
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        randomizeSelection()
                    } label: {
                        Text(zh ? "[随机勾 6 件]" : "[RANDOM 6]")
                            .font(NothingTokens.mono(10.5, weight: .semibold))
                            .foregroundStyle(NothingTokens.ink)
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                Rectangle()
                    .fill(NothingTokens.gridBorder)
                    .frame(height: 1)
                    .padding(.horizontal, 18)
                    .padding(.top, 8)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        // Editorial Header
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Text("2026 SPECIAL")
                                    .font(NothingTokens.mono(9.5, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(NothingTokens.paper)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(NothingTokens.ink)

                                Text(zh ? "10 秒生成年度摆烂小票" : "10-SEC YEAR-END AUDIT")
                                    .font(NothingTokens.mono(10, weight: .medium))
                                    .foregroundStyle(NothingTokens.inkSecondary)
                            }

                            Text(zh ? "2026 年度一事无成总账单" : "2026 ANNUAL NOTHING RECEIPT")
                                .font(NothingTokens.mono(19, weight: .bold))
                                .foregroundStyle(NothingTokens.ink)

                            Text(zh ? "勾选今年干过的废事（建议 4–8 条），一键打印你的跨年反焦虑小票。" : "Pick the unproductive highlights of your year (4–8 recommended) and print your 2026 receipt.")
                                .font(NothingTokens.mono(10.5))
                                .foregroundStyle(NothingTokens.inkSecondary)
                                .lineSpacing(3)
                        }
                        .padding(.top, 14)

                        // Optional Guest Name Row
                        HStack(spacing: 8) {
                            Text(zh ? "抬头顾客：" : "GUEST:")
                                .font(NothingTokens.mono(10.5, weight: .semibold))
                                .foregroundStyle(NothingTokens.inkSecondary)

                            TextField(
                                zh ? "2026 幸存者" : "2026 SURVIVOR",
                                text: $guestName
                            )
                            .font(NothingTokens.mono(11.5, weight: .medium))
                            .foregroundStyle(NothingTokens.ink)
                            .textInputAutocapitalization(.words)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(NothingTokens.paper)
                        .overlay(
                            Rectangle().stroke(NothingTokens.gridBorder, lineWidth: 1)
                        )

                        // Swiss 2-Column Tally Table
                        VStack(spacing: 0) {
                            ForEach(Array(optionRows.enumerated()), id: \.offset) { rowIdx, row in
                                HStack(spacing: 0) {
                                    ForEach(Array(row.enumerated()), id: \.element.id) { colIdx, opt in
                                        optionCell(opt)
                                        if colIdx == 0 && row.count == 2 {
                                            Rectangle()
                                                .fill(NothingTokens.gridBorder)
                                                .frame(width: 1)
                                        }
                                    }
                                }
                                if rowIdx < optionRows.count - 1 {
                                    Rectangle()
                                        .fill(NothingTokens.gridBorder)
                                        .frame(height: 1)
                                }
                            }
                        }
                        .overlay(Rectangle().stroke(NothingTokens.gridBorder, lineWidth: 1))
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 22)
                }

                // Bottom Print Dock
                VStack(spacing: 0) {
                    Rectangle().fill(NothingTokens.ink).frame(height: 1)

                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        didPinToWall = false
                        showingPrintedReceipt = true
                        startThermalFeed()
                    } label: {
                        HStack {
                            Text(zh ? "打印 2026 年度总账单" : "PRINT 2026 ANNUAL RECEIPT")
                                .font(NothingTokens.mono(13, weight: .bold))
                                .tracking(0.6)
                            Spacer()
                            Text("[\(selectedIDs.count)] →")
                                .font(NothingTokens.mono(12, weight: .bold))
                        }
                        .foregroundStyle(NothingTokens.paper)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 15)
                        .background(selectedIDs.isEmpty ? NothingTokens.ink.opacity(0.35) : NothingTokens.ink)
                    }
                    .buttonStyle(.plain)
                    .disabled(selectedIDs.isEmpty)
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                    .padding(.bottom, 12)
                }
                .background(NothingTokens.canvasBg)
            }
        }
    }

    private func optionCell(_ opt: AnnualReceiptOption) -> some View {
        let isSelected = selectedIDs.contains(opt.id)
        return Button {
            HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
            toggleOption(opt.id)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    Text(isSelected ? "[✓]" : "[ ]")
                        .font(NothingTokens.mono(11, weight: .bold))
                        .foregroundStyle(isSelected ? NothingTokens.ink : NothingTokens.inkSecondary)
                    Spacer()
                    Text(zh ? opt.zhStamp : opt.enStamp)
                        .font(NothingTokens.mono(9.5, weight: .semibold))
                        .foregroundStyle(isSelected ? NothingTokens.ink : NothingTokens.inkSecondary)
                }

                Text(zh ? opt.zhName : opt.enName)
                    .font(NothingTokens.mono(12, weight: .semibold))
                    .foregroundStyle(NothingTokens.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(zh ? opt.zhDesc : opt.enDesc)
                    .font(NothingTokens.mono(9.5))
                    .foregroundStyle(NothingTokens.inkSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .padding(11)
            .background(isSelected ? NothingTokens.ink.opacity(0.07) : NothingTokens.paper)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stage 2: Thermal Printed Annual Receipt + Export

    private var printedReceiptStage: some View {
        let receipt = currentReceipt
        let barFg = receipt.skin.isDarkBackdrop ? Color.white.opacity(0.86) : NothingTokens.ink

        return ZStack {
            receipt.skin.backdropColor.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        showingPrintedReceipt = false
                    } label: {
                        Text(zh ? "← 重选条目" : "← EDIT")
                            .font(NothingTokens.mono(11, weight: .semibold))
                            .foregroundStyle(barFg)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        cycleSkin()
                    } label: {
                        Text(zh ? "[换纸]" : "[PAPER]")
                            .font(NothingTokens.mono(11, weight: .semibold))
                            .foregroundStyle(barFg)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        dismiss()
                    } label: {
                        Text("[×]")
                            .font(NothingTokens.mono(12, weight: .bold))
                            .foregroundStyle(barFg)
                            .padding(.leading, 12)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                ZStack(alignment: .top) {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            ReceiptPaperView(receipt: receipt)
                                .shadow(
                                    color: Color.black.opacity(receipt.skin.isDarkBackdrop ? 0.45 : 0.12),
                                    radius: 16,
                                    y: 9
                                )
                                .offset(y: (1 - feedProgress) * -220)
                                .opacity(feedProgress > 0.02 ? 1 : 0)
                                .padding(.horizontal, 28)
                                .padding(.top, 5)
                                .padding(.bottom, 28)
                        }
                    }
                    .clipped()

                    PrinterSlotView(isDarkBackdrop: receipt.skin.isDarkBackdrop)
                        .padding(.horizontal, 20)
                }

                // Bottom Action Bar
                HStack(spacing: 10) {
                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        saveToPhotos()
                    } label: {
                        Text(zh ? "存相册" : "SAVE")
                            .font(NothingTokens.mono(11.5, weight: .semibold))
                            .foregroundStyle(barFg)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .overlay(
                                Rectangle().stroke(barFg.opacity(0.45), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        pinAnnualReceipt()
                    } label: {
                        Text(didPinToWall ? (zh ? "已上墙" : "PINNED") : (zh ? "贴上墙" : "PIN"))
                            .font(NothingTokens.mono(11.5, weight: .semibold))
                            .foregroundStyle(barFg)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .overlay(
                                Rectangle().stroke(barFg.opacity(0.45), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(didPinToWall)

                    Button {
                        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                        shareImage()
                    } label: {
                        Text(zh ? "分享年度小票" : "SHARE 2026")
                            .font(NothingTokens.mono(11.5, weight: .bold))
                            .foregroundStyle(receipt.skin.isDarkBackdrop ? NothingTokens.ink : NothingTokens.paper)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(barFg)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 14)
            }
        }
    }

    // MARK: - Actions

    private func toggleOption(_ id: String) {
        if let idx = selectedIDs.firstIndex(of: id) {
            selectedIDs.remove(at: idx)
        } else {
            if selectedIDs.count >= 10 {
                showToast(zh ? "最多勾选 10 条年度事项" : "Max 10 items per annual receipt")
                return
            }
            selectedIDs.append(id)
        }
    }

    private func randomizeSelection() {
        let shuffled = AnnualReceiptCatalog.options.shuffled().prefix(6)
        selectedIDs = shuffled.map(\.id)
    }

    private func cycleSkin() {
        let all = ReceiptSkin.allCases
        if let idx = all.firstIndex(of: activeSkin) {
            activeSkin = all[(idx + 1) % all.count]
        }
    }

    private func startThermalFeed() {
        if reduceMotion {
            feedProgress = 1
            return
        }
        feedProgress = 0
        HapticsEngine.shared.thermalPaperFeed(enabled: store.preferences.hapticsEnabled)
        withAnimation(.timingCurve(0.22, 0.88, 0.34, 1.0, duration: 0.72)) {
            feedProgress = 1
        }
    }

    private func saveToPhotos() {
        guard let img = ReceiptExporter.renderImage(for: currentReceipt) else {
            showToast(zh ? "生成图片失败" : "Could not render image")
            return
        }
        Task {
            let result = await ReceiptExporter.saveToPhotos(img)
            await MainActor.run {
                switch result {
                case .saved:
                    showToast(zh ? "已保存 2026 年度小票到相册" : "Saved 2026 receipt to Photos")
                case .permissionDenied:
                    showToast(zh ? "请在设置中允许相册写入权限" : "Allow Photos access in Settings")
                case .failed:
                    showToast(zh ? "保存失败，请重试" : "Save failed")
                }
            }
        }
    }

    private func pinAnnualReceipt() {
        store.archiveCustomReceipt(currentReceipt)
        didPinToWall = true
        showToast(zh ? "已贴上收据墙" : "Pinned to Receipt Wall")
    }

    private func shareImage() {
        guard let img = ReceiptExporter.renderImage(for: currentReceipt) else {
            showToast(zh ? "生成图片失败" : "Could not render image")
            return
        }
        sharePayload = AnnualSharePayload(image: img)
    }

    private func showToast(_ text: String) {
        localToast = text
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            await MainActor.run {
                if localToast == text {
                    localToast = nil
                }
            }
        }
    }
}
