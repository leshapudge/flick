import Foundation

struct Movie: Identifiable, Codable, Hashable {
    let id: Int
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String
    let voteAverage: Double
    let genreIds: [Int]
    let popularity: Double
    var recommendationScore: Double?
    /// Trakt id — нужен для деталей, если нет TMDB id.
    var traktId: Int? = nil

    enum CodingKeys: String, CodingKey {
        case id, title, overview, popularity
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
        case genreIds = "genre_ids"
    }
}

struct MovieDetails: Codable {
    let id: Int
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String
    let voteAverage: Double
    let runtime: Int?
    let tagline: String?
    let genres: [Genre]
    var traktId: Int? = nil

    enum CodingKeys: String, CodingKey {
        case id, title, overview, runtime, tagline, genres
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
    }
}

struct Genre: Identifiable, Codable, Hashable {
    let id: Int
    let name: String
}

struct CastMember: Identifiable, Codable {
    let id: Int
    let name: String
    let character: String
    let profilePath: String?

    enum CodingKeys: String, CodingKey {
        case id, name, character
        case profilePath = "profile_path"
    }
}

struct Video: Codable {
    let id: String
    let key: String
    let name: String
    let site: String
    let type: String
}

struct TMDBListResponse<T: Codable>: Codable {
    let results: [T]
}

enum SwipeAction: String, Codable {
    case dislike
    case interested
    case watched
    case favorite
}

enum LibraryShelf: String, CaseIterable, Identifiable {
    case watched
    case interested
    case favorites

    var id: String { rawValue }

    var title: String {
        switch self {
        case .watched: "Смотрел"
        case .interested: "Хочу посмотреть"
        case .favorites: "Избранное"
        }
    }

    var emptyTitle: String {
        switch self {
        case .watched: "Пока нет просмотренных"
        case .interested: "Список пуст"
        case .favorites: "Нет избранного"
        }
    }

    var emptyHint: String {
        switch self {
        case .watched: "Отметь фильм как «Смотрел» в ленте, поиске или на странице фильма"
        case .interested: "Нажми «Хочу» — сохраним в список желаний"
        case .favorites: "Добавь звёздочку на карточке фильма"
        }
    }
}

struct LibraryMovie: Identifiable, Hashable {
    let movie: Movie
    var userRating: Double?

    var id: Int { movie.id }
}
