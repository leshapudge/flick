import Foundation

enum ImageURLBuilder {
    private static let base = "https://image.tmdb.org/t/p"

    static func poster(_ path: String?, size: String = "w500") -> URL? {
        guard let path else { return nil }
        if path.hasPrefix("http") { return URL(string: path) }
        return URL(string: "\(base)/\(size)\(path)")
    }

    static func backdrop(_ path: String?, size: String = "w780") -> URL? {
        guard let path else { return nil }
        if path.hasPrefix("http") { return URL(string: path) }
        return URL(string: "\(base)/\(size)\(path)")
    }

    static func profile(_ path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "\(base)/w185\(path)")
    }

    private static var prefetchTask: Task<Void, Never>?

    /// Прогрев 1–2 следующих постеров (без блокировки UI).
    static func prefetchPosters(_ paths: [String?], size: String = "w342", limit: Int = 2) {
        prefetchTask?.cancel()
        let targets = paths.compactMap { $0 }.prefix(limit)
        guard !targets.isEmpty else { return }

        prefetchTask = Task { @MainActor in
            for path in targets {
                guard !Task.isCancelled else { return }
                guard let url = poster(path, size: size) else { continue }
                if PosterImageCache.image(for: url) != nil { continue }
                _ = await PosterImageCache.load(url: url)
            }
        }
    }
}
