import SwiftUI
import UIKit

private struct ShareSheetPayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

public struct ReceiptSheetView: View {
    @Bindable var store: RegisterStore

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var feedProgress: CGFloat = 0
    @State private var showingRenameSheet = false
    @State private var renameText = ""
    @State private var renameFriendMode = false
    @State private var sharePayload: ShareSheetPayload?
    @State private var localToast: String?

    public init(store: RegisterStore) {
        self.store = store
    }

    private var receipt: ReceiptPresentation {
        store.currentReceipt()
    }

    private var zh: Bool { store.isZh }

    private var barForeground: Color {
        receipt.skin.isDarkBackdrop ? Color.white.opacity(0.84) : NothingTokens.ink
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            receipt.skin.backdropColor.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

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

                bottomActionBar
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
        .onAppear {
            startThermalFeedAnimation()
        }
        .preferredColorScheme(receipt.skin.isDarkBackdrop ? .dark : .light)
        .sheet(isPresented: $showingRenameSheet) {
            renameModal
                .presentationDetents([.height(260)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(4)
        }
        .sheet(item: $sharePayload) { payload in
            ActivityShareSheet(items: [payload.image])
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                dismiss()
            } label: {
                Text(L10n.t("← SHEET", "← 返回", isZh: zh))
                    .font(NothingTokens.mono(11.5, weight: .semibold))
                    .foregroundStyle(barForeground)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(receipt.receiptNo)
                .font(NothingTokens.mono(10.5))
                .foregroundStyle(barForeground.opacity(0.6))
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    /// Direction A clean bottom bar: unboxed mono links on the left + single sharp ink CTA on the right.
    private var bottomActionBar: some View {
        HStack(spacing: 16) {
            if receipt.items.isEmpty {
                unboxedBarButton(L10n.t("Back", "返回", isZh: zh)) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    dismiss()
                }
                Spacer()
                primaryShareButton
            } else {
                unboxedBarButton(L10n.t("Note", "换批语", isZh: zh)) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    store.cycleVerdict()
                    store.syncArchivedCurrentReceiptIfEnabled()
                }

                unboxedBarButton(L10n.t("Name", "换人名", isZh: zh)) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    renameText = store.dayState.guestName
                    renameFriendMode = store.dayState.isFriendMode
                    showingRenameSheet = true
                }

                unboxedBarButton(L10n.t("Save", "存图", isZh: zh)) {
                    Task {
                        await saveReceiptToPhotos()
                    }
                }

                Spacer()

                primaryShareButton
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 14)
    }

    private func unboxedBarButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(NothingTokens.mono(12.5, weight: .medium))
                .foregroundStyle(barForeground)
                .frame(minHeight: 42)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var primaryShareButton: some View {
        Button {
            triggerShare()
        } label: {
            Text(L10n.t("SHARE", "分享", isZh: zh))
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

    private var renameModal: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L10n.t("GUEST", "顾客", isZh: zh))
                    .font(NothingTokens.mono(13, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(NothingTokens.ink)
                Spacer()
                Button(L10n.t("RANDOM", "随机", isZh: zh)) {
                    store.cycleGuestPreset()
                    renameText = store.dayState.guestName
                    renameFriendMode = false
                }
                .font(NothingTokens.mono(11.5, weight: .medium))
                .foregroundStyle(NothingTokens.inkSecondary)
            }

            TextField(L10n.t("Name", "名字", isZh: zh), text: $renameText)
                .font(NothingTokens.mono(14))
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(NothingTokens.paper)
                .overlay(
                    Rectangle()
                        .stroke(NothingTokens.gridBorder, lineWidth: 1)
                )

            HStack {
                Text(L10n.t("FRIEND MODE", "朋友代开", isZh: zh))
                    .font(NothingTokens.mono(12.5, weight: .medium))
                    .foregroundStyle(NothingTokens.ink)
                Spacer()
                SquareCheckboxToggle(
                    isOn: $renameFriendMode,
                    onLabel: zh ? "开" : "ON",
                    offLabel: zh ? "关" : "OFF"
                )
            }

            Button {
                store.updateGuest(name: renameText, isFriendMode: renameFriendMode)
                store.syncArchivedCurrentReceiptIfEnabled()
                showingRenameSheet = false
            } label: {
                Text(L10n.t("UPDATE  →", "更新小票  →", isZh: zh))
                    .font(NothingTokens.mono(12.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(TicketNotchButtonShape(cornerRadius: 2, notchRadius: 5).fill(NothingTokens.ink))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(NothingTokens.canvasBg)
    }

    private func startThermalFeedAnimation() {
        if reduceMotion {
            feedProgress = 1
            return
        }
        feedProgress = 0
        HapticsEngine.shared.thermalPaperFeed(enabled: store.preferences.hapticsEnabled)

        withAnimation(.easeOut(duration: 0.18)) { feedProgress = 0.35 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.19) {
            withAnimation(.easeOut(duration: 0.18)) { feedProgress = 0.72 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            withAnimation(.easeOut(duration: 0.22)) { feedProgress = 1.0 }
        }
    }

    private func triggerShare() {
        HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
        guard let image = ReceiptExporter.renderImage(for: receipt) else {
            flashToast(L10n.t("Render failed.", "生成失败", isZh: zh))
            return
        }
        sharePayload = ShareSheetPayload(image: image)
    }

    private func saveReceiptToPhotos() async {
        guard let image = ReceiptExporter.renderImage(for: receipt) else {
            flashToast(L10n.t("Render failed.", "生成失败", isZh: zh))
            return
        }
        let result = await ReceiptExporter.saveToPhotos(image)
        switch result {
        case .saved:
            HapticsEngine.shared.cardStamp(enabled: store.preferences.hapticsEnabled)
            flashToast(L10n.t("Saved.", "已保存", isZh: zh))
        case .permissionDenied:
            flashToast(L10n.t("Photos access needed.", "请开启相册权限", isZh: zh))
        case .failed:
            flashToast(L10n.t("Save failed.", "保存失败", isZh: zh))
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
