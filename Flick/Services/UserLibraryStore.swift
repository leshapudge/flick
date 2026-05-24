import Foundation
import Observation

@Observable
@MainActor
final class UserLibraryStore {
    var feed: [Movie] = []
    var favorites: [Movie] = []
    var interestedIds: Set<Int> = []
    var watchedIds: Set<Int> = []
    var dislikedIds: Set<Int> = []
    var genrePreferences: [String: Int] = [:]
    var favoriteGenreIds: [Int] = []
    var onboardingComplete = false
    var isLoading = false
    var isLoadingMore = false
    var errorMessage: String?
    var totalSwipeCount = 0
    var userRatings: [Int: Double] = [:]

    private var excludedMovieIds: Set<Int> = []
    private var trendingIds: Set<Int> = []
    private var personalizedPoolIds: Set<Int> = []
    private var likedMoviesCache: [Int: Movie] = [:]
    private var dislikedMoviesCache: [Int: Movie] = [:]
    private var currentPage = 1
    private var consecutiveEmptyLoads = 0
    private var enrichTask: Task<Void, Never>?
    private let defaults = UserDefaults.standard

    init() {
        loadPersisted()
        reconcileExcludedIds()
        purgeSeenFromFeed()
    }

    var seenIds: Set<Int> {
        excludedMovieIds
    }

    var recommendationPhase: RecommendationPhase {
        RecommendationEngine.phase(for: totalSwipeCount)
    }

    func completeOnboarding(genreIds: [Int]) {
        favoriteGenreIds = genreIds
        onboardingComplete = true
        for id in genreIds {
            guard let key = GenreCatalog.key(for: id) else { continue }
            genrePreferences[key, default: 0] += 5
        }
        persist()
        Task { await loadFeed(refresh: true) }
    }

    func loadFeed(refresh: Bool = false) async {
        guard !isLoading else { return }

        enrichTask?.cancel()
        isLoading = feed.isEmpty || refresh
        isLoadingMore = !feed.isEmpty && !refresh
        if refresh && consecutiveEmptyLoads == 0 {
            errorMessage = nil
        }

        if refresh && consecutiveEmptyLoads == 0 {
            currentPage = 1
        }
        let startPage = max(currentPage, 1)

        do {
            if startPage == 1 && consecutiveEmptyLoads == 0 {
                let trendingList = try await MovieCatalogService.shared.trendingMovies()
                trendingIds = Set(trendingList.map(\.id))
            }

            var pool = try await fetchUnseenMovies(startingPage: startPage, maxPages: refresh ? 5 : 3)

            if pool.count < 20 {
                let deepStart = max(startPage + 5, 6)
                let extra = try await fetchUnseenMovies(startingPage: deepStart, maxPages: 4)
                var merged: [Int: Movie] = [:]
                for movie in pool { merged[movie.id] = movie }
                for movie in extra { merged[movie.id] = movie }
                pool = Array(merged.values)
                if !extra.isEmpty { currentPage = deepStart + 4 }
            }

            let ranked = rankForFeed(pool)

            if refresh {
                feed = ranked
            } else {
                feed = mergeAndRank(existing: feed, incoming: ranked)
            }

            purgeSeenFromFeed()

            if feed.isEmpty {
                consecutiveEmptyLoads += 1
                currentPage = max(currentPage, startPage) + 10
                if consecutiveEmptyLoads >= 3, errorMessage == nil {
                    errorMessage = "Новых фильмов в каталоге пока нет. Нажмите «Загрузить ещё» или найдите фильм в Поиске."
                }
            } else {
                consecutiveEmptyLoads = 0
                errorMessage = nil
                currentPage = max(currentPage, startPage + max(1, pool.count / 10))
            }

            isLoading = false
            isLoadingMore = false

            if !feed.isEmpty {
                ImageURLBuilder.prefetchPosters(feed.prefix(3).map(\.posterPath), limit: 3)
                if feed.count < 18 {
                    scheduleEnrichment(startingPage: currentPage)
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            isLoadingMore = false
            consecutiveEmptyLoads += 1
        }
    }

    private func rankForFeed(_ pool: [Movie]) -> [Movie] {
        RecommendationEngine.buildFeed(
            movies: pool,
            context: recommendationContext,
            seenIds: seenIds,
            minimumCount: min(40, max(pool.count, 20))
        )
    }

    /// Убираем фильм из ленты и исключаем из будущих рекомендаций.
    func excludeMovie(_ movie: Movie) {
        excludedMovieIds.insert(movie.id)
        feed.removeAll { $0.id == movie.id }
        persist()
    }

    func swipe(_ movie: Movie, action: SwipeAction, userRating: Double? = nil) {
        excludeMovie(movie)

        genrePreferences = RecommendationEngine.applyPositiveGenreWeights(
            genrePreferences,
            genreIds: movie.genreIds,
            action: action
        )

        totalSwipeCount += 1

        switch action {
        case .dislike:
            dislikedIds.insert(movie.id)
            dislikedMoviesCache[movie.id] = movie
            likedMoviesCache.removeValue(forKey: movie.id)
        case .interested:
            interestedIds.insert(movie.id)
            likedMoviesCache[movie.id] = movie
            dislikedMoviesCache.removeValue(forKey: movie.id)
        case .watched:
            watchedIds.insert(movie.id)
            likedMoviesCache[movie.id] = movie
            if let userRating {
                userRatings[movie.id] = userRating
            }
        case .favorite:
            if !favorites.contains(where: { $0.id == movie.id }) {
                favorites.append(movie)
            }
            likedMoviesCache[movie.id] = movie
            dislikedMoviesCache.removeValue(forKey: movie.id)
        }

        persist()

        ImageURLBuilder.prefetchPosters(feed.prefix(2).map(\.posterPath), limit: 2)

        if feed.count < 12, !isLoading {
            Task { await loadFeed() }
        }
    }

    func toggleFavorite(_ movie: Movie) {
        if isFavorite(movie.id) {
            removeFavorite(movieId: movie.id)
        } else {
            addFavorite(movie)
        }
    }

    func addFavorite(_ movie: Movie) {
        guard !isFavorite(movie.id) else { return }
        favorites.append(movie)
        likedMoviesCache[movie.id] = movie
        dislikedIds.remove(movie.id)
        dislikedMoviesCache.removeValue(forKey: movie.id)
        genrePreferences = RecommendationEngine.applyPositiveGenreWeights(
            genrePreferences,
            genreIds: movie.genreIds,
            action: .favorite
        )
        persist()
    }

    func removeFavorite(movieId: Int) {
        favorites.removeAll { $0.id == movieId }
        releaseMovieFromCacheIfNeeded(movieId: movieId)
        persist()
    }

    func userRating(for movieId: Int) -> Double? {
        userRatings[movieId]
    }

    func isFavorite(_ id: Int) -> Bool {
        favorites.contains { $0.id == id }
    }

    func isWatched(_ id: Int) -> Bool {
        watchedIds.contains(id)
    }

    func isInterested(_ id: Int) -> Bool {
        interestedIds.contains(id)
    }

    func isDisliked(_ id: Int) -> Bool {
        dislikedIds.contains(id)
    }

    func movies(on shelf: LibraryShelf) -> [LibraryMovie] {
        switch shelf {
        case .watched:
            return watchedIds.compactMap { id -> LibraryMovie? in
                guard let movie = movieForId(id) else { return nil }
                return LibraryMovie(movie: movie, userRating: userRatings[id])
            }
            .sorted { ($0.userRating ?? 0) > ($1.userRating ?? 0) }
        case .interested:
            return interestedIds.compactMap { id -> LibraryMovie? in
                guard let movie = movieForId(id) else { return nil }
                return LibraryMovie(movie: movie, userRating: nil)
            }
            .sorted { $0.movie.title.localizedCaseInsensitiveCompare($1.movie.title) == .orderedAscending }
        case .favorites:
            return favorites.map { movie in
                LibraryMovie(movie: movie, userRating: userRatings[movie.id])
            }
        }
    }

    func markWatched(_ movie: Movie, rating: Double?) {
        excludeMovie(movie)
        watchedIds.insert(movie.id)
        interestedIds.remove(movie.id)
        dislikedIds.remove(movie.id)
        dislikedMoviesCache.removeValue(forKey: movie.id)
        likedMoviesCache[movie.id] = movie

        if let rating {
            userRatings[movie.id] = rating
        }

        genrePreferences = RecommendationEngine.applyPositiveGenreWeights(
            genrePreferences,
            genreIds: movie.genreIds,
            action: .watched
        )
        persist()
    }

    func updateWatchedRating(movieId: Int, rating: Double) {
        guard watchedIds.contains(movieId) else { return }
        userRatings[movieId] = rating
        persist()
    }

    func clearWatchedRating(movieId: Int) {
        userRatings.removeValue(forKey: movieId)
        persist()
    }

    func unmarkWatched(movieId: Int) {
        watchedIds.remove(movieId)
        userRatings.removeValue(forKey: movieId)
        releaseMovieFromCacheIfNeeded(movieId: movieId)
        persist()
    }

    func markInterested(_ movie: Movie) {
        excludeMovie(movie)
        interestedIds.insert(movie.id)
        watchedIds.remove(movie.id)
        userRatings.removeValue(forKey: movie.id)
        dislikedIds.remove(movie.id)
        dislikedMoviesCache.removeValue(forKey: movie.id)
        likedMoviesCache[movie.id] = movie
        genrePreferences = RecommendationEngine.applyPositiveGenreWeights(
            genrePreferences,
            genreIds: movie.genreIds,
            action: .interested
        )
        persist()
    }

    func unmarkInterested(movieId: Int) {
        interestedIds.remove(movieId)
        releaseMovieFromCacheIfNeeded(movieId: movieId)
        persist()
    }

    func markDisliked(_ movie: Movie) {
        excludeMovie(movie)
        dislikedIds.insert(movie.id)
        dislikedMoviesCache[movie.id] = movie
        interestedIds.remove(movie.id)
        watchedIds.remove(movie.id)
        userRatings.removeValue(forKey: movie.id)
        favorites.removeAll { $0.id == movie.id }
        likedMoviesCache.removeValue(forKey: movie.id)
        genrePreferences = RecommendationEngine.applyPositiveGenreWeights(
            genrePreferences,
            genreIds: movie.genreIds,
            action: .dislike
        )
        persist()
    }

    private func movieForId(_ id: Int) -> Movie? {
        if let movie = likedMoviesCache[id] { return movie }
        if let movie = favorites.first(where: { $0.id == id }) { return movie }
        if let movie = feed.first(where: { $0.id == id }) { return movie }
        return nil
    }

    private func releaseMovieFromCacheIfNeeded(movieId: Int) {
        let stillTracked = watchedIds.contains(movieId)
            || interestedIds.contains(movieId)
            || favorites.contains { $0.id == movieId }
            || dislikedIds.contains(movieId)

        if !stillTracked {
            likedMoviesCache.removeValue(forKey: movieId)
            excludedMovieIds.remove(movieId)
        }
    }

    var recommendationContext: RecommendationContext {
        RecommendationEngine.makeContext(
            swipeCount: totalSwipeCount,
            trendingIds: trendingIds,
            onboardingGenreIds: favoriteGenreIds,
            favorites: favorites,
            interestedIds: interestedIds,
            watchedIds: watchedIds,
            likedMoviesCache: likedMoviesCache,
            dislikedMovies: Array(dislikedMoviesCache.values),
            userRatings: userRatings,
            personalizedPoolIds: personalizedPoolIds
        )
    }

    private var likedMoviesForSimilarity: [Movie] {
        var map = likedMoviesCache
        for movie in favorites { map[movie.id] = movie }
        return Array(map.values)
    }

    private struct CatalogBatch {
        var movies: [Movie]
        var trendingIds: Set<Int>?
        var personalizedIds: Set<Int> = []
    }

    private func fetchUnseenMovies(startingPage: Int, maxPages: Int) async throws -> [Movie] {
        var pool: [Int: Movie] = [:]
        var page = startingPage
        let endPage = startingPage + maxPages - 1
        let targetCount = 50

        while pool.count < targetCount && page <= endPage {
            let batch = try await fetchCatalogBatch(
                page: page,
                includeTrending: page == startingPage && startingPage == 1,
                context: recommendationContext
            )
            for movie in batch.movies where !seenIds.contains(movie.id) {
                pool[movie.id] = movie
            }
            personalizedPoolIds.formUnion(batch.personalizedIds)
            page += 1
        }

        return Array(pool.values)
    }

    private func fetchCatalogBatch(
        page: Int,
        includeTrending: Bool,
        context: RecommendationContext
    ) async throws -> CatalogBatch {
        let catalog = MovieCatalogService.shared

        async let popularTask = catalog.popularMovies(page: page)
        async let topRatedTask = catalog.topRatedMovies(page: page)
        async let broadTask = catalog.discoverBroadMovies(page: page)

        let popularList = try await popularTask
        let topRatedList = try await topRatedTask
        let broadList = try await broadTask

        var merged: [Int: Movie] = [:]
        var personalizedIds = Set<Int>()

        for movie in popularList + topRatedList + broadList {
            merged[movie.id] = movie
        }

        if page == 1 {
            if let params = RecommendationEngine.personalizedDiscoverParams(from: context),
               let tailored = try? await catalog.discoverPersonalized(page: 1, params: params) {
                for movie in tailored {
                    merged[movie.id] = movie
                    personalizedIds.insert(movie.id)
                }
            }

            let genreId = RecommendationEngine.tasteGenreIds(from: context).first
            if let genreId, let genreMovies = try? await catalog.discoverByGenre(genreId: genreId, page: 1) {
                for movie in genreMovies {
                    merged[movie.id] = movie
                    personalizedIds.insert(movie.id)
                }
            }
        }

        var batchTrendingIds: Set<Int>?
        if includeTrending {
            let trendingList = try await catalog.trendingMovies()
            batchTrendingIds = Set(trendingList.map(\.id))
            for movie in trendingList {
                merged[movie.id] = movie
            }
        }

        return CatalogBatch(
            movies: Array(merged.values),
            trendingIds: batchTrendingIds,
            personalizedIds: personalizedIds
        )
    }

    private func scheduleEnrichment(startingPage: Int) {
        enrichTask?.cancel()
        enrichTask = Task {
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            await enrichFeed(startingPage: startingPage)
        }
    }

    private func enrichFeed(startingPage: Int) async {
        guard !Task.isCancelled else { return }
        guard feed.count < 18, !isLoading else { return }

        do {
            let catalog = MovieCatalogService.shared
            var pool: [Int: Movie] = [:]

            for page in startingPage...(startingPage + 1) {
                guard !Task.isCancelled else { return }
                let batch = try await fetchCatalogBatch(
                    page: page,
                    includeTrending: false,
                    context: recommendationContext
                )
                personalizedPoolIds.formUnion(batch.personalizedIds)
                for movie in batch.movies where !seenIds.contains(movie.id) {
                    pool[movie.id] = movie
                }
            }

            for seed in tasteSeedMovies().prefix(2) {
                guard !Task.isCancelled else { return }
                if let related = try? await catalog.recommendations(for: seed) {
                    for movie in related where !seenIds.contains(movie.id) {
                        pool[movie.id] = movie
                        personalizedPoolIds.insert(movie.id)
                    }
                }
            }

            guard !Task.isCancelled, !pool.isEmpty else { return }
            appendToFeed(Array(pool.values))
            purgeSeenFromFeed()
            currentPage = max(currentPage, startingPage + 2)
            ImageURLBuilder.prefetchPosters(feed.prefix(3).map(\.posterPath), limit: 3)
        } catch {
            return
        }
    }

    private func tasteSeedMovies() -> [Movie] {
        var ordered: [Movie] = []
        var ids = Set<Int>()

        for movie in favorites {
            guard !ids.contains(movie.id) else { continue }
            ordered.append(movie)
            ids.insert(movie.id)
        }

        let interested = interestedIds.compactMap { likedMoviesCache[$0] }
            .sorted { ($0.recommendationScore ?? $0.voteAverage) > ($1.recommendationScore ?? $1.voteAverage) }
        for movie in interested where !ids.contains(movie.id) {
            ordered.append(movie)
            ids.insert(movie.id)
        }

        let highlyRatedWatched = watchedIds.compactMap { id -> Movie? in
            guard let movie = likedMoviesCache[id] else { return nil }
            guard let rating = userRatings[id], rating >= 7.5 else { return nil }
            return movie
        }
        .sorted { (userRatings[$0.id] ?? 0) > (userRatings[$1.id] ?? 0) }

        for movie in highlyRatedWatched where !ids.contains(movie.id) {
            ordered.append(movie)
            ids.insert(movie.id)
        }

        return ordered
    }

    private func appendToFeed(_ incoming: [Movie]) {
        let ranked = RecommendationEngine.rank(
            movies: incoming,
            context: recommendationContext,
            seenIds: seenIds
        )
        var ids = Set(feed.map(\.id))
        for movie in ranked {
            guard !ids.contains(movie.id), !seenIds.contains(movie.id) else { continue }
            feed.append(movie)
            ids.insert(movie.id)
        }
        ImageURLBuilder.prefetchPosters(feed.suffix(3).map(\.posterPath), limit: 3)
    }

    private func mergeAndRank(existing: [Movie], incoming: [Movie]) -> [Movie] {
        let unseenExisting = existing.filter { !seenIds.contains($0.id) }
        var map: [Int: Movie] = [:]
        for movie in unseenExisting { map[movie.id] = movie }
        for movie in incoming where !seenIds.contains(movie.id) {
            map[movie.id] = movie
        }
        return RecommendationEngine.buildFeed(
            movies: Array(map.values),
            context: recommendationContext,
            seenIds: seenIds,
            minimumCount: min(40, map.count)
        )
    }

    private func purgeSeenFromFeed() {
        feed.removeAll { seenIds.contains($0.id) }
    }

    private func reconcileExcludedIds() {
        excludedMovieIds.formUnion(interestedIds)
        excludedMovieIds.formUnion(watchedIds)
        excludedMovieIds.formUnion(dislikedIds)
        excludedMovieIds.formUnion(favorites.map(\.id))
    }

    private func persist() {
        reconcileExcludedIds()
        defaults.set(onboardingComplete, forKey: "onboardingComplete")
        defaults.set(favoriteGenreIds, forKey: "favoriteGenreIds")
        defaults.set(genrePreferences, forKey: "genrePreferences")
        defaults.set(Array(interestedIds), forKey: "interestedIds")
        defaults.set(Array(watchedIds), forKey: "watchedIds")
        defaults.set(Array(dislikedIds), forKey: "dislikedIds")
        defaults.set(Array(excludedMovieIds), forKey: "excludedMovieIds")
        defaults.set(totalSwipeCount, forKey: "totalSwipeCount")
        if let ratingsData = try? JSONEncoder().encode(userRatings) {
            defaults.set(ratingsData, forKey: "userRatings")
        }
        if let data = try? JSONEncoder().encode(favorites) {
            defaults.set(data, forKey: "favorites")
        }
        persistMovieCache(
            likedMoviesCache,
            key: "likedMoviesCache",
            priorityIds: watchedIds.union(interestedIds).union(Set(favorites.map(\.id)))
        )
        persistMovieCache(dislikedMoviesCache, key: "dislikedMoviesCache")
    }

    private func persistMovieCache(
        _ cache: [Int: Movie],
        key: String,
        priorityIds: Set<Int> = []
    ) {
        var saved: [Movie] = []
        var seen = Set<Int>()

        for id in priorityIds {
            guard let movie = cache[id] ?? favorites.first(where: { $0.id == id }) else { continue }
            saved.append(movie)
            seen.insert(id)
        }

        for movie in cache.values where !seen.contains(movie.id) {
            saved.append(movie)
            seen.insert(movie.id)
        }

        if let data = try? JSONEncoder().encode(Array(saved.prefix(120))) {
            defaults.set(data, forKey: key)
        }
    }

    private func loadPersisted() {
        onboardingComplete = defaults.bool(forKey: "onboardingComplete")
        favoriteGenreIds = defaults.array(forKey: "favoriteGenreIds") as? [Int] ?? []
        genrePreferences = defaults.dictionary(forKey: "genrePreferences") as? [String: Int] ?? [:]
        interestedIds = Set(defaults.array(forKey: "interestedIds") as? [Int] ?? [])
        watchedIds = Set(defaults.array(forKey: "watchedIds") as? [Int] ?? [])
        dislikedIds = Set(defaults.array(forKey: "dislikedIds") as? [Int] ?? [])
        excludedMovieIds = Set(defaults.array(forKey: "excludedMovieIds") as? [Int] ?? [])
        totalSwipeCount = defaults.integer(forKey: "totalSwipeCount")
        if let ratingsData = defaults.data(forKey: "userRatings"),
           let ratings = try? JSONDecoder().decode([Int: Double].self, from: ratingsData) {
            userRatings = ratings
        }

        if let data = defaults.data(forKey: "favorites"),
           let decoded = try? JSONDecoder().decode([Movie].self, from: data) {
            favorites = decoded
            for movie in decoded { likedMoviesCache[movie.id] = movie }
        }

        loadMovieCache(key: "likedMoviesCache", into: &likedMoviesCache)
        loadMovieCache(key: "dislikedMoviesCache", into: &dislikedMoviesCache)
    }

    private func loadMovieCache(key: String, into cache: inout [Int: Movie]) {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([Movie].self, from: data) else { return }
        for movie in decoded { cache[movie.id] = movie }
    }
}
