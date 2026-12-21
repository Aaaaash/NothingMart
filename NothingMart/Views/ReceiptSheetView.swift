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
                                    color: Color.black.opacity(receipt.skin.isDarkBackdrop ? 0.42 : 0.11),
                                    radius: 14,
                                    y: 8
                                )
                                .offset(y: (1 - feedProgress) * -220)
                                .opacity(feedProgress > 0.02 ? 1 : 0)
                                .padding(.horizontal, 26)
                                .padding(.top, 8)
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
                    .background(NothingTokens.ink.opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .padding(.bottom, 86)
                    .transition(.opacity)
            }
        }
        .onAppear {
            startThermalFeedAnimation()
        }
        .sheet(isPresented: $showingRenameSheet) {
            renameModal
                .presentationDetents([.height(265)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(22)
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
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .semibold))
                    Text(L10n.t("SHELF", "返回", isZh: zh))
                        .font(NothingTokens.mono(11, weight: .semibold))
                }
                .foregroundStyle(receipt.skin.isDarkBackdrop ? Color.white.opacity(0.78) : NothingTokens.ink)
                .padding(.vertical, 8)
                .padding(.horizontal, 6)
            }

            Spacer()

            Text(receipt.receiptNo)
                .font(NothingTokens.mono(10.5))
                .foregroundStyle(receipt.skin.isDarkBackdrop ? Color.white.opacity(0.55) : NothingTokens.inkSecondary)
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    private var bottomActionBar: some View {
        HStack(spacing: 8) {
            if receipt.items.isEmpty {
                actionButton(L10n.t("Back", "返回", isZh: zh), prominent: false) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    dismiss()
                }
                actionButton(L10n.t("Share", "分享", isZh: zh), prominent: true) {
                    triggerShare()
                }
            } else {
                actionButton(L10n.t("New Note", "换批语", isZh: zh), prominent: false) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    store.cycleVerdict()
                }

                actionButton(L10n.t("Rename", "换人名", isZh: zh), prominent: false) {
                    HapticsEngine.shared.buttonTap(enabled: store.preferences.hapticsEnabled)
                    renameText = store.dayState.guestName
                    renameFriendMode = store.dayState.isFriendMode
                    showingRenameSheet = true
                }

                actionButton(L10n.t("Save", "存图", isZh: zh), prominent: false) {
                    Task {
                        await saveReceiptToPhotos()
                    }
                }

                actionButton(L10n.t("Share", "分享", isZh: zh), prominent: true) {
                    triggerShare()
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 14)
    }

    private func actionButton(_ title: String, prominent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(NothingTokens.sans(13, weight: prominent ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundStyle(prominent ? NothingTokens.paper : NothingTokens.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(prominent ? NothingTokens.ink : NothingTokens.paper)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(prominent ? Color.clear : NothingTokens.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private var renameModal: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L10n.t("Guest", "顾客", isZh: zh))
                    .font(NothingTokens.sans(18, weight: .bold))
                    .foregroundStyle(NothingTokens.ink)
                Spacer()
                Button(L10n.t("Random", "随机", isZh: zh)) {
                    store.cycleGuestPreset()
                    renameText = store.dayState.guestName
                    renameFriendMode = false
                }
                .font(NothingTokens.mono(11.5, weight: .medium))
                .foregroundStyle(NothingTokens.inkSecondary)
            }

            TextField(L10n.t("Name", "名字", isZh: zh), text: $renameText)
                .font(NothingTokens.sans(15))
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(NothingTokens.paper)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(NothingTokens.hairline, lineWidth: 1)
                )

            Toggle(L10n.t("Friend Mode", "朋友代开", isZh: zh), isOn: $renameFriendMode)
                .font(NothingTokens.sans(14, weight: .medium))
                .foregroundStyle(NothingTokens.ink)
                .toggleStyle(InkToggleStyle())

            Button {
                store.updateGuest(name: renameText, isFriendMode: renameFriendMode)
                showingRenameSheet = false
            } label: {
                Text(L10n.t("DONE", "确定", isZh: zh))
                    .font(NothingTokens.mono(13, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(NothingTokens.paper)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(NothingTokens.ink, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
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
        withAnimation(.easeOut(duration: 0.2)) {
            localToast = message
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            if localToast == message {
                withAnimation(.easeOut(duration: 0.2)) {
                    localToast = nil
                }
            }
        }
    }
}
