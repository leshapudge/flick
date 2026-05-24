import Foundation

enum GenreCatalog {
    static let all: [Genre] = [
        Genre(id: 28, name: "Action"),
        Genre(id: 12, name: "Adventure"),
        Genre(id: 16, name: "Animation"),
        Genre(id: 35, name: "Comedy"),
        Genre(id: 80, name: "Crime"),
        Genre(id: 99, name: "Documentary"),
        Genre(id: 18, name: "Drama"),
        Genre(id: 10751, name: "Family"),
        Genre(id: 14, name: "Fantasy"),
        Genre(id: 36, name: "History"),
        Genre(id: 27, name: "Horror"),
        Genre(id: 10402, name: "Music"),
        Genre(id: 9648, name: "Mystery"),
        Genre(id: 10749, name: "Romance"),
        Genre(id: 878, name: "Science Fiction"),
        Genre(id: 53, name: "Thriller"),
        Genre(id: 10752, name: "War"),
        Genre(id: 37, name: "Western"),
    ]

    static let onboarding: [Genre] = all

    static func key(for genreId: Int) -> String? {
        switch genreId {
        case 28: "action"
        case 12: "adventure"
        case 16: "animation"
        case 35: "comedy"
        case 80: "crime"
        case 99: "documentary"
        case 18: "drama"
        case 10751: "family"
        case 14: "fantasy"
        case 36: "history"
        case 27: "horror"
        case 10402: "music"
        case 9648: "mystery"
        case 10749: "romance"
        case 878: "sci_fi"
        case 53: "thriller"
        case 10752: "war"
        case 37: "western"
        default: nil
        }
    }

    static func id(forKey key: String) -> Int? {
        all.first { GenreCatalog.key(for: $0.id) == key }?.id
    }

    static func name(forKey key: String) -> String {
        all.first { GenreCatalog.key(for: $0.id) == key }?.name
            ?? key.replacingOccurrences(of: "_", with: " ").capitalized
    }

    static func names(for ids: [Int], limit: Int = 3) -> [String] {
        ids.prefix(limit).compactMap { id in all.first { $0.id == id }?.name }
    }

    /// Trakt жанры — строковые slug в API.
    static func traktGenreSlugs(for ids: [Int]) -> [String] {
        ids.compactMap { traktSlug(for: $0) }
    }

    static func ids(fromTraktSlugs slugs: [String]) -> [Int] {
        slugs.compactMap { slug in
            all.first { traktSlug(for: $0.id) == slug.lowercased() }?.id
        }
    }

    private static func traktSlug(for genreId: Int) -> String? {
        switch genreId {
        case 28: "action"
        case 12: "adventure"
        case 16: "animation"
        case 35: "comedy"
        case 80: "crime"
        case 99: "documentary"
        case 18: "drama"
        case 10751: "family"
        case 14: "fantasy"
        case 36: "history"
        case 27: "horror"
        case 10402: "music"
        case 9648: "mystery"
        case 10749: "romance"
        case 878: "science-fiction"
        case 53: "thriller"
        case 10752: "war"
        case 37: "western"
        default: nil
        }
    }
}
