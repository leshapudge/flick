import SwiftUI

struct DiscoverView: View {
    @Environment(UserLibraryStore.self) private var library
    @State private var selectedMovie: Movie?
    @State private var flyAwayRequest: FlyAwayRequest?
    @State private var watchRatingMovie: Movie?
    @State private var topMovie: Movie?
    @State private var pendingWatchedRating: (movie: Movie, rating: Double?)?

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let isCompact = geo.size.width <= 375
                    || (geo.size.height - geo.safeAreaInsets.top - geo.safeAreaInsets.bottom) < 700
                let headerHeight = DiscoverView.estimatedHeaderHeight(
                    isCompact: isCompact,
                    showsSubtitle: !isCompact
                )
                let feedHeight = geo.size.height
                    - geo.safeAreaInsets.top
                    - geo.safeAreaInsets.bottom
                    - headerHeight
                let metrics = FlickLayoutMetrics.make(
                    size: CGSize(width: geo.size.width, height: feedHeight),
                    safeArea: .init()
                )

                VStack(spacing: 0) {
                    header(metrics: metrics)

                    Group {
                        if library.isLoading && library.feed.isEmpty {
                            ProgressView()
                                .tint(FlickTheme.accent)
                                .frame(maxHeight: .infinity)
                        } else if library.feed.isEmpty {
                            emptyFeedState
                        } else {
                            feedContent(metrics: metrics)
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .background(FlickTheme.background)
            .navigationDestination(item: $selectedMovie) { movie in
                MovieDetailView(movie: movie)
            }
            .sheet(item: $watchRatingMovie) { movie in
                WatchRatingSheet(
                    movie: movie,
                    onSubmit: { rating in
                        completeWatchedFlow(movie: movie, rating: rating)
                    },
                    onSkip: {
                        completeWatchedFlow(movie: movie, rating: nil)
                    }
                )
            }
            .task(id: library.onboardingComplete) {
                guard library.feed.isEmpty, !library.isLoading else { return }
                await library.loadFeed(refresh: true)
            }
        }
    }

    @ViewBuilder
    private func feedContent(metrics: FlickLayoutMetrics) -> some View {
        GeometryReader { feedGeo in
            let cardWidth = metrics.cardWidth - metrics.cardSizeInset * 2
            let cardHeight = max(
                feedGeo.size.height
                    - metrics.buttonRowHeight
                    - metrics.deckButtonGap
                    - metrics.bottomPadding
                    - metrics.feedBottomInset
                    - metrics.cardSizeInset
                    - metrics.deckTopPadding,
                120
            )

            VStack(spacing: metrics.deckButtonGap) {
                SwipeDeckView(
                    movies: library.feed,
                    excludedIds: library.seenIds,
                    flyAwayRequest: $flyAwayRequest,
                    cardWidth: cardWidth,
                    cardHeight: cardHeight,
                    cardPadding: metrics.cardPadding,
                    isCompact: metrics.isCompact,
                    onTopMovieChange: { topMovie = $0 },
                    onSwipe: { movie, action in
                        handleSwipe(movie: movie, action: action)
                    },
                    onTap: { selectedMovie = $0 }
                )
                .frame(width: cardWidth, height: cardHeight)
                .frame(maxWidth: .infinity)
                .padding(.top, metrics.deckTopPadding)

                ActionButtonsView(
                    buttonSize: metrics.buttonSize,
                    spacing: metrics.buttonSpacing,
                    rowHeight: metrics.buttonRowHeight,
                    isCompact: metrics.isCompact
                ) { action in
                    handleButtonAction(action)
                }
                .padding(.horizontal, metrics.horizontalPadding)
            }
            .padding(.bottom, metrics.feedBottomInset)
            .frame(width: feedGeo.size.width, height: feedGeo.size.height, alignment: .bottom)
        }
    }

    private var emptyFeedState: some View {
        Group {
            if library.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(FlickTheme.accent)
                    Text("Загружаем ленту…")
                        .font(.subheadline)
                        .foregroundStyle(FlickTheme.textSecondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                ContentUnavailableView {
                    Label("Нет новых фильмов", systemImage: "film.stack")
                } description: {
                    Text(library.errorMessage ?? "Попробуйте загрузить следующую порцию из каталога")
                } actions: {
                    Button("Загрузить ещё") {
                        Task { await library.loadFeed(refresh: false) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(FlickTheme.accent)
                }
                .frame(maxHeight: .infinity)
            }
        }
    }

    private func handleButtonAction(_ action: SwipeAction) {
        guard let movie = topMovie else { return }

        if action == .watched {
            watchRatingMovie = movie
            return
        }

        flyAwayRequest = FlyAwayRequest(movieId: movie.id, action: action)
    }

    private func completeWatchedFlow(movie: Movie, rating: Double?) {
        pendingWatchedRating = (movie, rating)
        watchRatingMovie = nil
        flyAwayRequest = FlyAwayRequest(movieId: movie.id, action: .watched)
    }

    private func handleSwipe(movie: Movie, action: SwipeAction) {
        if action == .watched,
           let pending = pendingWatchedRating,
           pending.movie.id == movie.id {
            library.swipe(movie, action: .watched, userRating: pending.rating)
            pendingWatchedRating = nil
        } else {
            library.swipe(movie, action: action)
        }
    }

    private func header(metrics: FlickLayoutMetrics) -> some View {
        VStack(spacing: metrics.isCompact ? 0 : 2) {
            Text("Flick")
                .font(metrics.isCompact ? .title2.weight(.black) : .largeTitle.weight(.black))
                .foregroundStyle(.white)
            if !metrics.isCompact {
                Text("Discover your next watch")
                    .font(.subheadline)
                    .foregroundStyle(FlickTheme.textSecondary)
            }
            if CatalogConfiguration.usesDemo {
                Text("Demo · без ключа")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(FlickTheme.gold)
            } else {
                Text(headerSubtitle)
                    .font(.caption2)
                    .foregroundStyle(FlickTheme.textMuted)
                    .lineLimit(1)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, metrics.horizontalPadding)
        .padding(.top, metrics.isCompact ? 0 : 2)
        .padding(.bottom, metrics.isCompact ? 2 : 4)
    }

    private var headerSubtitle: String {
        switch library.recommendationPhase {
        case .coldStart:
            return "Хиты под жанры из онбординга"
        case .learning:
            return "Смешиваем хиты и твой вкус"
        case .personalized:
            return "Под твои лайки, оценки и дизлайки"
        }
    }

    static func estimatedHeaderHeight(isCompact: Bool, showsSubtitle: Bool) -> CGFloat {
        if isCompact {
            return 34
        }
        return showsSubtitle ? 64 : 48
    }
}
