import Photos
import SwiftUI
import UIKit

public enum ExportSaveResult: Sendable {
    case saved
    case permissionDenied
    case failed
}

/// PhotoKit invokes `performChanges` and its completion handler on a private background queue.
/// Keeping this helper `nonisolated` prevents Swift 6 MainActor executor assertions (`_dispatch_assert_queue_fail`).
private func writePNGDataToPhotos(_ pngData: Data) async -> ExportSaveResult {
    let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
    guard status == .authorized || status == .limited else {
        return .permissionDenied
    }

    return await withCheckedContinuation { continuation in
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetCreationRequest.forAsset()
            let options = PHAssetResourceCreationOptions()
            options.uniformTypeIdentifier = "public.png"
            request.addResource(with: .photo, data: pngData, options: options)
        }, completionHandler: { success, _ in
            continuation.resume(returning: success ? .saved : .failed)
        })
    }
}

@MainActor
public enum ReceiptExporter {
    /// Renders a crisp 1080px-wide adaptive-height PNG suitable for sharing or saving.
    /// For <= 5 items, maintains a balanced 3:4 portrait frame; for longer receipts, expands naturally.
    public static func renderImage(for receipt: ReceiptPresentation) -> UIImage? {
        let exportWidth: CGFloat = 360 // rendered at @3x -> 1080px exact width
        let minHeight: CGFloat = receipt.items.count <= 5 ? 480 : 0

        let content = ZStack {
            receipt.skin.backdropColor
            VStack(spacing: 0) {
                ReceiptPaperView(receipt: receipt)
                    .shadow(color: Color.black.opacity(receipt.skin.isDarkBackdrop ? 0.35 : 0.10), radius: 14, y: 8)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 34)
        }
        .frame(width: exportWidth)
        .frame(minHeight: minHeight)
        .environment(\.colorScheme, receipt.skin.isDarkBackdrop ? .dark : .light)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 3.0
        renderer.isOpaque = true
        return renderer.uiImage
    }

    /// Renders a crisp 1080px-wide Receipt Wall poster (up to 12 most recent pinned receipts).
    public static func renderWallImage(
        receipts: [ReceiptPresentation],
        totalSkipped: Int,
        isZh: Bool
    ) -> UIImage? {
        guard !receipts.isEmpty else { return nil }
        let exportWidth: CGFloat = 360 // @3x -> 1080px exact width
        let poster = ReceiptWallPosterView(
            receipts: receipts,
            totalCount: receipts.count,
            totalSkipped: totalSkipped,
            isZh: isZh
        )
        .frame(width: exportWidth)
        .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3.0
        renderer.isOpaque = true
        return renderer.uiImage
    }

    public static func saveToPhotos(_ image: UIImage) async -> ExportSaveResult {
        guard let pngData = image.pngData() else {
            return .failed
        }
        return await writePNGDataToPhotos(pngData)
    }
}
