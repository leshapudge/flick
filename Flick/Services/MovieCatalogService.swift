import Foundation

/// Единая точка загрузки фильмов — Trakt, TMDB или demo.
actor MovieCatalogService {
    static let shared = MovieCatalogService()

    var provider: CatalogProvider { CatalogConfiguration.activeProvider }
    var isDemoMode: Bool { CatalogConfiguration.usesDemo }

    func searchMovies(query: String) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            let q = query.lowercased()
            return MockMovieData.catalog.filter {
                $0.title.lowercased().contains(q) || $0.overview.lowercased().contains(q)
            }
        case .trakt:
            let all = try await TraktService.shared.popularMovies(page: 1)
            let q = query.lowercased()
            return all.filter { $0.title.lowercased().contains(q) }
        case .tmdb:
            return try await TMDBService.shared.searchMovies(query: query)
        }
    }

    func popularMovies(page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.popular(page: page)
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.popularMovies(page: page)
        }
    }

    func trendingMovies() async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.trending()
        case .trakt:
            return try await TraktService.shared.trendingMovies()
        case .tmdb:
            return try await TMDBService.shared.trendingMovies()
        }
    }

    func discoverMovies(page: Int = 1, genreIds: [Int] = []) async throws -> [Movie] {
        try await discoverQualityMovies(page: page)
    }

    func discoverBroadMovies(page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.discover(page: page, genreIds: [])
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.discoverBroad(page: page)
        }
    }

    func discoverBalancedMovies(page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.popular(page: page)
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.discoverMovies(page: page, mode: .balanced)
        }
    }

    func discoverByGenre(genreId: Int, page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.discover(page: page, genreIds: [genreId])
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.discoverByGenre(genreId: genreId, page: page)
        }
    }

    func nowPlayingMovies(page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.trending()
        case .trakt:
            return try await TraktService.shared.trendingMovies()
        case .tmdb:
            return try await TMDBService.shared.nowPlayingMovies(page: page)
        }
    }

    func discoverQualityMovies(page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.discover(page: page, genreIds: []).filter { $0.voteAverage >= 6.5 }
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.discoverMovies(page: page, mode: .quality)
        }
    }

    func topRatedMovies(page: Int = 1) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.catalog.sorted { $0.voteAverage > $1.voteAverage }
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.topRatedMovies(page: page)
        }
    }

    func movieDetails(for movieId: Int, traktId: Int?) async throws -> MovieDetails {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            guard let d = MockMovieData.details(for: movieId) else { throw TraktError.notFound }
            return d
        case .trakt:
            let id = traktId ?? movieId
            return try await TraktService.shared.movieDetails(traktId: id)
        case .tmdb:
            return try await TMDBService.shared.movieDetails(id: movieId)
        }
    }

    func similarMovies(for movie: Movie) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.similar(to: movie.id)
        case .trakt:
            let id = movie.traktId ?? movie.id
            return try await TraktService.shared.similarMovies(traktId: id)
        case .tmdb:
            return try await TMDBService.shared.similarMovies(id: movie.id)
        }
    }

    func recommendations(for movie: Movie) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.similar(to: movie.id)
        case .trakt:
            let id = movie.traktId ?? movie.id
            return try await TraktService.shared.similarMovies(traktId: id)
        case .tmdb:
            return try await TMDBService.shared.recommendations(id: movie.id)
        }
    }

    func discoverPersonalized(
        page: Int,
        params: PersonalizedDiscoverParams
    ) async throws -> [Movie] {
        switch CatalogConfiguration.activeProvider {
        case .demo:
            return MockMovieData.discover(page: page, genreIds: params.genreIds)
                .filter { $0.voteAverage >= params.minVoteAverage }
        case .trakt:
            return try await TraktService.shared.popularMovies(page: page)
        case .tmdb:
            return try await TMDBService.shared.discoverPersonalized(
                page: page,
                genreIds: params.genreIds,
                releaseYearMin: params.releaseYearMin,
                releaseYearMax: params.releaseYearMax,
                minVoteAverage: params.minVoteAverage
            )
        }
    }

    func credits(movieId: Int) async throws -> [CastMember] {
        if CatalogConfiguration.activeProvider == .tmdb {
            return try await TMDBService.shared.credits(id: movieId)
        }
        return MockMovieData.cast(for: movieId)
    }

    func videos(movieId: Int) async throws -> [Video] {
        if CatalogConfiguration.activeProvider == .tmdb {
            return try await TMDBService.shared.videos(id: movieId)
        }
        return []
    }

    private func mergeUnique(_ movies: [Movie]) -> [Movie] {
        var map: [Int: Movie] = [:]
        for m in movies { map[m.id] = m }
        return Array(map.values)
    }
}
