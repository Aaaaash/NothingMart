import Photos
import SwiftUI
import UIKit

public enum ExportSaveResult: Sendable {
    case saved
    case permissionDenied
    case failed
}

@MainActor
public enum ReceiptExporter {
    /// Renders a crisp 1080px-wide adaptive-height PNG suitable for Instagram/TikTok/Messages.
    /// For <= 5 items, maintains a balanced 3:4 portrait frame; for longer receipts, expands naturally.
    public static func renderImage(for receipt: ReceiptPresentation) -> UIImage? {
        let exportWidth: CGFloat = 360 // rendered at @3x -> 1080px exact width
        let minHeight: CGFloat = receipt.items.count <= 5 ? 480 : 0 // 3:4 minimum for concise receipts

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

    public static func saveToPhotos(_ image: UIImage) async -> ExportSaveResult {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            return .permissionDenied
        }

        return await withCheckedContinuation { continuation in
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { success, _ in
                continuation.resume(returning: success ? .saved : .failed)
            }
        }
    }
}
