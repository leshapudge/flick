import Foundation

enum TMDBError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case http(Int)
    case notFound

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: "Add tmdbAPIKey in CatalogConfiguration.swift"
        case .invalidURL: "Invalid TMDB URL"
        case .http(let code): "TMDB error (\(code))"
        case .notFound: "Movie not found"
        }
    }
}

enum DiscoverMode: Sendable {
    case balanced
    case quality
}

actor TMDBService {
    static let shared = TMDBService()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let baseURL = URL(string: "https://api.themoviedb.org/3")!
    private var responseCache: [String: (Date, Data)] = [:]
    private let cacheTTL: TimeInterval = 600

    init(session: URLSession = .shared) {
        self.session = session
        self.decoder = JSONDecoder()
    }

    private func apiKey() throws -> String {
        let key = CatalogConfiguration.tmdbAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw TMDBError.missingAPIKey }
        return key
    }

    /// JWT Read Access Token (eyJ…) → Bearer. Старый API Key (32 символа) → api_key в query.
    private var usesBearerToken: Bool {
        let key = CatalogConfiguration.tmdbAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return key.hasPrefix("eyJ")
    }

    private func request<T: Decodable>(path: String, query: [String: String] = [:]) async throws -> T {
        let cacheKey = path + "?" + query.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: "&")
        if let cached = responseCache[cacheKey],
           Date().timeIntervalSince(cached.0) < cacheTTL {
            return try decoder.decode(T.self, from: cached.1)
        }

        let key = try apiKey()
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        var items = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        items.append(URLQueryItem(name: "language", value: "en-US"))
        if !usesBearerToken {
            items.append(URLQueryItem(name: "api_key", value: key))
        }
        components.queryItems = items
        guard let url = components.url else { throw TMDBError.invalidURL }

        var urlRequest = URLRequest(url: url)
        urlRequest.cachePolicy = .returnCacheDataElseLoad
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        if usesBearerToken {
            urlRequest.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: urlRequest)
        guard let http = response as? HTTPURLResponse else { throw TMDBError.http(-1) }
        guard (200...299).contains(http.statusCode) else { throw TMDBError.http(http.statusCode) }

        responseCache[cacheKey] = (Date(), data)
        return try decoder.decode(T.self, from: data)
    }

    func searchMovies(query: String, page: Int = 1) async throws -> [Movie] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let response: TMDBListResponse<Movie> = try await request(
            path: "search/movie",
            query: ["query": trimmed, "page": "\(page)", "include_adult": "false"]
        )
        return response.results
    }

    func popularMovies(page: Int = 1) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(path: "movie/popular", query: ["page": "\(page)"])
        return response.results
    }

    func trendingMovies() async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(path: "trending/movie/week")
        return response.results
    }

    func discoverMovies(page: Int = 1, genreIds: [Int] = []) async throws -> [Movie] {
        try await discoverMovies(page: page, genreIds: genreIds, mode: .balanced)
    }

    func discoverMovies(
        page: Int = 1,
        genreIds: [Int] = [],
        mode: DiscoverMode = .balanced
    ) async throws -> [Movie] {
        var query = ["page": "\(page)"]
        switch mode {
        case .balanced:
            query["sort_by"] = "popularity.desc"
            query["vote_count.gte"] = "300"
            query["vote_average.gte"] = "6.4"
        case .quality:
            query["sort_by"] = "vote_average.desc"
            query["vote_count.gte"] = "800"
            query["vote_average.gte"] = "7.0"
        }
        if !genreIds.isEmpty {
            query["with_genres"] = genreIds.map(String.init).joined(separator: ",")
        }
        let response: TMDBListResponse<Movie> = try await request(path: "discover/movie", query: query)
        return response.results
    }

    func topRatedMovies(page: Int = 1) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(
            path: "movie/top_rated",
            query: ["page": "\(page)"]
        )
        return response.results
    }

    func movieDetails(id: Int) async throws -> MovieDetails {
        try await request(path: "movie/\(id)")
    }

    func similarMovies(id: Int) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(path: "movie/\(id)/similar")
        return Array(response.results.prefix(12))
    }

    func recommendations(id: Int) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(path: "movie/\(id)/recommendations")
        return Array(response.results.prefix(15))
    }

    /// Широкая выборка — больше фильмов в ленту, без жёсткого отсева.
    func discoverBroad(page: Int = 1) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(
            path: "discover/movie",
            query: [
                "page": "\(page)",
                "sort_by": "popularity.desc",
                "vote_count.gte": "80",
                "vote_average.gte": "5.5",
            ]
        )
        return response.results
    }

    func discoverByGenre(genreId: Int, page: Int = 1) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(
            path: "discover/movie",
            query: [
                "page": "\(page)",
                "with_genres": "\(genreId)",
                "sort_by": "popularity.desc",
                "vote_count.gte": "100",
                "vote_average.gte": "5.8",
            ]
        )
        return response.results
    }

    func nowPlayingMovies(page: Int = 1) async throws -> [Movie] {
        let response: TMDBListResponse<Movie> = try await request(
            path: "movie/now_playing",
            query: ["page": "\(page)"]
        )
        return response.results
    }

    func discoverPersonalized(
        page: Int = 1,
        genreIds: [Int],
        releaseYearMin: Int?,
        releaseYearMax: Int?,
        minVoteAverage: Double
    ) async throws -> [Movie] {
        var query: [String: String] = [
            "page": "\(page)",
            "sort_by": "popularity.desc",
            "vote_count.gte": "120",
            "vote_average.gte": String(format: "%.1f", min(minVoteAverage, 6.0)),
        ]
        if !genreIds.isEmpty {
            query["with_genres"] = genreIds.map(String.init).joined(separator: "|")
        }
        if let releaseYearMin {
            query["primary_release_date.gte"] = "\(max(releaseYearMin, 1975))-01-01"
        }
        if let releaseYearMax {
            query["primary_release_date.lte"] = "\(releaseYearMax)-12-31"
        }
        let response: TMDBListResponse<Movie> = try await request(path: "discover/movie", query: query)
        return response.results
    }

    func credits(id: Int) async throws -> [CastMember] {
        struct CreditsResponse: Codable { let cast: [CastMember] }
        let response: CreditsResponse = try await request(path: "movie/\(id)/credits")
        return Array(response.cast.prefix(12))
    }

    func videos(id: Int) async throws -> [Video] {
        let response: TMDBListResponse<Video> = try await request(path: "movie/\(id)/videos")
        return response.results.filter { $0.site == "YouTube" && $0.type == "Trailer" }
    }
}
