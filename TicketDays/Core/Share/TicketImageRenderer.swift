import LinkPresentation
import Photos
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
enum TicketImageRenderer {
    static func render(ticket: Ticket, size: CGSize = CGSize(width: 390, height: 214)) -> UIImage? {
        let view = TicketSnapshotView(ticket: ticket)
            .frame(width: size.width, height: size.height)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        renderer.isOpaque = false
        return renderer.uiImage
    }

    static func shareItem(for ticket: Ticket) -> TicketImageShareItem? {
        guard let image = render(ticket: ticket) else { return nil }
        return TicketImageShareItem(image: image, title: ticket.title)
    }
}

final class TicketImageShareItem: NSObject, UIActivityItemSource {
    private let image: UIImage
    private let title: String

    init(image: UIImage, title: String) {
        self.image = image
        self.title = title
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        dataTypeIdentifierForActivityType activityType: UIActivity.ActivityType?
    ) -> String {
        UTType.png.identifier
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        subjectForActivityType activityType: UIActivity.ActivityType?
    ) -> String {
        title
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        thumbnailImageForActivityType activityType: UIActivity.ActivityType?,
        suggestedSize size: CGSize
    ) -> UIImage? {
        image
    }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title.isEmpty ? "Ticket Days" : title
        metadata.imageProvider = NSItemProvider(object: image)
        metadata.iconProvider = NSItemProvider(object: image)
        return metadata
    }
}

final class SaveTicketImageActivity: UIActivity {
    private var image: UIImage?

    override class var activityCategory: UIActivity.Category {
        .action
    }

    override var activityType: UIActivity.ActivityType? {
        UIActivity.ActivityType("app.Ochiai.gil.TicketDays.saveImage")
    }

    override var activityTitle: String? {
        "画像を保存"
    }

    override var activityImage: UIImage? {
        UIImage(systemName: "square.and.arrow.down")
    }

    override func canPerform(withActivityItems activityItems: [Any]) -> Bool {
        activityItems.contains { item in
            if item is UIImage { return true }
            if item is TicketImageShareItem { return true }
            return false
        }
    }

    override func prepare(withActivityItems activityItems: [Any]) {
        image = activityItems.compactMap { item in
            if let image = item as? UIImage {
                return image
            }

            if let shareItem = item as? TicketImageShareItem {
                return shareItem.previewImage
            }

            return nil
        }.first
    }

    override func perform() {
        guard let image else {
            activityDidFinish(false)
            return
        }

        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        } completionHandler: { [weak self] success, _ in
            DispatchQueue.main.async {
                self?.activityDidFinish(success)
            }
        }
    }
}

private extension TicketImageShareItem {
    var previewImage: UIImage {
        image
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: [SaveTicketImageActivity()])
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
