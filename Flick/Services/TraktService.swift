import Foundation

enum TraktError: LocalizedError {
    case missingClientID
    case invalidURL
    case http(Int)
    case notFound

    var errorDescription: String? {
        switch self {
        case .missingClientID:
            "Add Trakt Client ID in CatalogConfiguration.swift (free at trakt.tv/oauth/applications)"
        case .invalidURL: "Invalid Trakt URL"
        case .http(let code): "Trakt error (\(code))"
        case .notFound: "Movie not found"
        }
    }
}

/// Trakt.tv — бесплатный API, Client ID выдают сразу, большой каталог, постеры в ответе.
actor TraktService {
    static let shared = TraktService()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let baseURL = URL(string: "https://api.trakt.tv")!

    init(session: URLSession = .shared) {
        self.session = session
        self.decoder = JSONDecoder()
    }

    private func clientID() throws -> String {
        let id = CatalogConfiguration.traktClientID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { throw TraktError.missingClientID }
        return id
    }

    private func request<T: Decodable>(
        path: String,
        query: [String: String] = [:]
    ) async throws -> T {
        let id = try clientID()
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else { throw TraktError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("2", forHTTPHeaderField: "trakt-api-version")
        request.setValue(id, forHTTPHeaderField: "trakt-api-key")
        request.setValue("Flick/2.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw TraktError.http(-1) }
        guard (200...299).contains(http.statusCode) else { throw TraktError.http(http.statusCode) }
        return try decoder.decode(T.self, from: data)
    }

    func popularMovies(page: Int = 1, genreIds: [Int] = []) async throws -> [Movie] {
        var query: [String: String] = [
            "page": "\(page)",
            "limit": "20",
            "extended": "full,images",
        ]
        let genres = GenreCatalog.traktGenreSlugs(for: genreIds)
        if !genres.isEmpty {
            query["genres"] = genres.joined(separator: ",")
        }
        let items: [TraktMovie] = try await request(path: "/movies/popular", query: query)
        return items.map { $0.toMovie() }
    }

    func trendingMovies() async throws -> [Movie] {
        struct Row: Decodable { let movie: TraktMovie }
        let rows: [Row] = try await request(
            path: "/movies/trending",
            query: ["limit": "20", "extended": "full,images"]
        )
        return rows.map { $0.movie.toMovie() }
    }

    func playedMovies(page: Int = 1) async throws -> [Movie] {
        struct Row: Decodable { let movie: TraktMovie }
        let rows: [Row] = try await request(
            path: "/movies/played/weekly",
            query: ["page": "\(page)", "limit": "20", "extended": "full,images"]
        )
        return rows.map { $0.movie.toMovie() }
    }

    func movieDetails(traktId: Int) async throws -> MovieDetails {
        let movie: TraktMovie = try await request(
            path: "/movies/\(traktId)",
            query: ["extended": "full,images"]
        )
        return movie.toDetails()
    }

    func similarMovies(traktId: Int) async throws -> [Movie] {
        let items: [TraktMovie] = try await request(
            path: "/movies/\(traktId)/related",
            query: ["limit": "12", "extended": "full,images"]
        )
        return items.map { $0.toMovie() }
    }
}

// MARK: - Trakt models

private struct TraktMovie: Decodable {
    let title: String
    let year: Int?
    let ids: TraktIds
    let overview: String?
    let runtime: Int?
    let genres: [String]?
    let rating: Double?
    let images: TraktImages?

    func toMovie() -> Movie {
        let poster = images?.poster?.first
        let yearStr = year.map { "\($0)-01-01" } ?? ""
        return Movie(
            id: ids.catalogId,
            title: title,
            overview: overview ?? "",
            posterPath: poster,
            backdropPath: images?.fanart?.first,
            releaseDate: yearStr,
            voteAverage: rating ?? 0,
            genreIds: GenreCatalog.ids(fromTraktSlugs: genres ?? []),
            popularity: (rating ?? 5) * 10,
            traktId: ids.trakt
        )
    }

    func toDetails() -> MovieDetails {
        MovieDetails(
            id: ids.catalogId,
            title: title,
            overview: overview ?? "",
            posterPath: images?.poster?.first,
            backdropPath: images?.fanart?.first,
            releaseDate: year.map { "\($0)-01-01" } ?? "",
            voteAverage: rating ?? 0,
            runtime: runtime,
            tagline: nil,
            genres: (genres ?? []).map { Genre(id: $0.hashValue, name: $0.capitalized) },
            traktId: ids.trakt
        )
    }
}

private struct TraktIds: Decodable {
    let trakt: Int
    let tmdb: Int?
    let imdb: String?
    let slug: String?

    /// Стабильный id для UI; предпочитаем TMDB, иначе Trakt.
    var catalogId: Int { tmdb ?? trakt }
}

private struct TraktImages: Decodable {
    let poster: [String]?
    let fanart: [String]?
}
