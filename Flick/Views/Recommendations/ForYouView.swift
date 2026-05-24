import SwiftUI

struct ForYouView: View {
    @Environment(UserLibraryStore.self) private var library
    @State private var forYou: [Movie] = []
    @State private var trending: [Movie] = []
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            Group {
                if isLoading && forYou.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(FlickTheme.accent)
                        Text("Подбираем рекомендации…")
                            .font(.subheadline)
                            .foregroundStyle(FlickTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        movieRow(title: "Top picks", subtitle: forYouSubtitle, movies: forYou)
                        movieRow(title: "Trending now", subtitle: "What everyone's watching", movies: trending)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FlickTheme.background)
            .navigationTitle("For You")
            .refreshable { await load() }
            .task { await load() }
            .navigationDestination(for: Movie.self) { movie in
                MovieDetailView(movie: movie)
            }
        }
    }

    private var forYouSubtitle: String {
        switch library.recommendationPhase {
        case .coldStart:
            return "Популярное под твои жанры"
        case .learning:
            return "Уже подстраиваемся под тебя"
        case .personalized:
            return "Подобрано по твоим лайкам и оценкам"
        }
    }

    private func movieRow(title: String, subtitle: String, movies: [Movie]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.title3.weight(.bold)).foregroundStyle(.white)
                Text(subtitle).font(.subheadline).foregroundStyle(FlickTheme.textSecondary)
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(movies) { movie in
                        NavigationLink(value: movie) {
                            VStack(alignment: .leading, spacing: 8) {
                                if let url = ImageURLBuilder.poster(movie.posterPath, size: "w342") {
                                    AsyncImage(url: url) { phase in
                                        if case .success(let image) = phase {
                                            image.resizable().scaledToFill()
                                        } else {
                                            Rectangle().fill(FlickTheme.surface)
                                        }
                                    }
                                    .frame(width: 130, height: 195)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                Text(movie.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                    .frame(width: 130, alignment: .leading)
                                if let match = movie.recommendationScore, match > 0 {
                                    Text("Match \(Int(match))")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(FlickTheme.gold)
                                }
                                RatingBadgeView(rating: movie.voteAverage)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .padding(.bottom, 28)
    }

    private func load() async {
        isLoading = true
        do {
            let catalog = MovieCatalogService.shared
            let context = library.recommendationContext
            var pool: [Int: Movie] = [:]

            async let popular = catalog.popularMovies()
            async let topRated = catalog.topRatedMovies()
            async let quality = catalog.discoverQualityMovies()
            async let broad = catalog.discoverBroadMovies()
            async let balanced = catalog.discoverBalancedMovies()
            let trend = try await catalog.trendingMovies()

            for movie in (try await popular) + (try await topRated) + (try await quality)
                + (try await broad) + (try await balanced) {
                pool[movie.id] = movie
            }

            if let params = RecommendationEngine.personalizedDiscoverParams(from: context) {
                let tailored = try await catalog.discoverPersonalized(page: 1, params: params)
                for movie in tailored { pool[movie.id] = movie }
            }

            for genreId in RecommendationEngine.tasteGenreIds(from: context).prefix(3) {
                if let genreMovies = try? await catalog.discoverByGenre(genreId: genreId) {
                    for movie in genreMovies { pool[movie.id] = movie }
                }
            }

            for seed in library.favorites.prefix(5) {
                let related = (try? await catalog.recommendations(for: seed)) ?? []
                for movie in related { pool[movie.id] = movie }
            }

            forYou = RecommendationEngine.buildFeed(
                movies: Array(pool.values),
                context: context,
                seenIds: library.seenIds,
                minimumCount: 24
            ).prefix(24).map { $0 }

            trending = Array(trend.prefix(12))
        } catch {
            forYou = []
            trending = []
        }
        isLoading = false
    }
}
