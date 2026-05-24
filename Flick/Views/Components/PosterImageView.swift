import SwiftUI
import UIKit

@MainActor
enum PosterImageCache {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for url: URL) -> UIImage? {
        cache.object(forKey: url.absoluteString as NSString)
    }

    static func store(_ image: UIImage, for url: URL) {
        cache.setObject(image, forKey: url.absoluteString as NSString)
    }

    static func load(url: URL) async -> UIImage? {
        if let cached = image(for: url) { return cached }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let image = UIImage(data: data) else { return nil }
            store(image, for: url)
            return image
        } catch {
            return nil
        }
    }
}

struct PosterImageView: View {
    let path: String?
    var posterSize: String = "w500"
    var cornerRadius: CGFloat = 0
    var contentMode: ContentMode = .fill

    @State private var loadedImage: UIImage?

    var body: some View {
        Group {
            if let loadedImage {
                Image(uiImage: loadedImage)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                placeholder
                    .overlay {
                        if path != nil {
                            ProgressView().tint(FlickTheme.accent)
                        }
                    }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .animation(nil, value: path)
        .task(id: taskKey) {
            await loadImage()
        }
    }

    private var taskKey: String {
        "\(path ?? "")|\(posterSize)|\(contentMode == .fit ? "fit" : "fill")"
    }

    private var placeholder: some View {
        Rectangle().fill(FlickTheme.surface)
    }

    private func loadImage() async {
        guard let url = ImageURLBuilder.poster(path, size: posterSize) else {
            loadedImage = nil
            return
        }
        if let cached = PosterImageCache.image(for: url) {
            loadedImage = cached
            return
        }
        loadedImage = await PosterImageCache.load(url: url)
    }
}
