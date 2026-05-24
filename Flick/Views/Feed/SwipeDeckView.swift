import SwiftUI

struct FlyAwayRequest: Equatable {
    let movieId: Int
    let action: SwipeAction
}

struct SwipeDeckView: View {
    let movies: [Movie]
    let excludedIds: Set<Int>
    @Binding var flyAwayRequest: FlyAwayRequest?
    var cardWidth: CGFloat = 360
    var cardHeight: CGFloat = 533
    var cardPadding: CGFloat = 14
    var isCompact: Bool = false
    var onTopMovieChange: ((Movie?) -> Void)?
    let onSwipe: (Movie, SwipeAction) -> Void
    let onTap: (Movie) -> Void

    @State private var deck: [Movie] = []
    @State private var dragOffset: CGSize = .zero
    @State private var pendingExcludedIds: Set<Int> = []

    @State private var exitMovie: Movie?
    @State private var exitOffset: CGSize = .zero
    @State private var exitRotation: Double = 0
    @State private var exitScale: CGFloat = 1
    @State private var exitAction: SwipeAction?

    private var threshold: CGFloat { isCompact ? 90 : 110 }
    private var isExitAnimating: Bool { exitMovie != nil }

    private var blockedIds: Set<Int> {
        excludedIds.union(pendingExcludedIds)
    }

    private var availableMovies: [Movie] {
        movies.filter { !blockedIds.contains($0.id) }
    }

    var body: some View {
        ZStack {
            ForEach(Array(deck.enumerated()), id: \.element.id) { index, movie in
                let isTop = index == 0
                let depth = CGFloat(index)

                MovieCardView(
                    movie: movie,
                    dragOffset: isTop ? dragOffset : .zero,
                    isTop: isTop,
                    contentPadding: cardPadding,
                    isCompact: isCompact
                )
                .scaleEffect(cardScale(depth: depth))
                .offset(y: depth * (isCompact ? 8 : 12))
                .zIndex(Double(deck.count - index))
                .allowsHitTesting(isTop && !isExitAnimating)
                .animation(.spring(response: 0.35, dampingFraction: 0.82), value: deck.map(\.id))
                .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.72), value: dragOffset)
                .onTapGesture {
                    if isTop { onTap(movie) }
                }
                .gesture(isTop && !isExitAnimating ? dragGesture(for: movie) : nil)
            }

            if let exitMovie, let exitAction {
                MovieCardView(
                    movie: exitMovie,
                    dragOffset: exitOffset,
                    isTop: true,
                    contentPadding: cardPadding,
                    isCompact: isCompact,
                    extraRotation: exitRotation,
                    actionStamp: exitAction,
                    actionStampProgress: 1
                )
                .scaleEffect(exitScale)
                .zIndex(1000)
                .allowsHitTesting(false)
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .onAppear {
            syncDeck(force: true)
            onTopMovieChange?(deck.first)
            prefetchNextPosters()
        }
        .onChange(of: availableMovies.map(\.id)) { _, _ in
            syncDeck(force: false)
            prefetchNextPosters()
        }
        .onChange(of: deck.first?.id) { _, _ in onTopMovieChange?(deck.first) }
        .onChange(of: blockedIds) { _, _ in
            deck.removeAll { blockedIds.contains($0.id) }
            refillDeck()
            onTopMovieChange?(deck.first)
        }
        .onChange(of: flyAwayRequest) { _, request in
            guard let request, let top = deck.first, top.id == request.movieId, !isExitAnimating else { return }
            flyAwayRequest = nil
            flyAway(movie: top, direction: request.action)
        }
    }

    private func cardScale(depth: CGFloat) -> CGFloat {
        1.0 - depth * 0.04
    }

    private func syncDeck(force: Bool) {
        deck.removeAll { blockedIds.contains($0.id) }

        if force || deck.isEmpty {
            deck = Array(availableMovies.prefix(3))
            return
        }

        if deck.count < 3 {
            refillDeck()
        }
    }

    private func refillDeck() {
        var next = deck.filter { !blockedIds.contains($0.id) }
        let deckIds = Set(next.map(\.id))
        for movie in availableMovies {
            guard next.count < 3 else { break }
            if !deckIds.contains(movie.id) {
                next.append(movie)
            }
        }
        deck = next
    }

    private func advanceDeck(afterRemoving movie: Movie) {
        deck.removeAll { $0.id == movie.id }
        refillDeck()
        onTopMovieChange?(deck.first)
    }

    private func dragGesture(for movie: Movie) -> some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation
            }
            .onEnded { value in
                let width = value.translation.width
                if width > threshold {
                    flyAway(movie: movie, direction: .interested)
                } else if width < -threshold {
                    flyAway(movie: movie, direction: .dislike)
                } else {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.68)) {
                        dragOffset = .zero
                    }
                }
            }
    }

    private func flyAway(movie: Movie, direction: SwipeAction) {
        guard !isExitAnimating else { return }

        pendingExcludedIds.insert(movie.id)
        onSwipe(movie, direction)

        let capturedOffset = dragOffset
        let params = flyParams(for: direction)
        haptic(for: direction)

        advanceDeck(afterRemoving: movie)
        dragOffset = .zero
        prefetchNextPosters()

        exitMovie = movie
        exitAction = direction
        exitOffset = capturedOffset
        exitRotation = 0
        exitScale = 1

        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            exitOffset = params.offset
            exitRotation = params.rotation
            exitScale = params.scale
        }

        let swipedId = movie.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
            pendingExcludedIds.remove(swipedId)
            guard exitMovie?.id == swipedId else { return }
            exitMovie = nil
            exitAction = nil
            exitOffset = .zero
            exitRotation = 0
            exitScale = 1
        }
    }

    private struct FlyParams {
        var offset: CGSize
        var rotation: Double
        var scale: CGFloat
    }

    private func flyParams(for direction: SwipeAction) -> FlyParams {
        switch direction {
        case .interested:
            FlyParams(offset: CGSize(width: 560, height: 80), rotation: 16, scale: 0.92)
        case .dislike:
            FlyParams(offset: CGSize(width: -560, height: 80), rotation: -16, scale: 0.92)
        case .watched:
            FlyParams(offset: CGSize(width: 0, height: -760), rotation: -4, scale: 0.78)
        case .favorite:
            FlyParams(offset: CGSize(width: 30, height: -760), rotation: 10, scale: 1.06)
        }
    }

    private func haptic(for direction: SwipeAction) {
        switch direction {
        case .interested: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .dislike: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .watched: UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case .favorite: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        }
    }

    private func prefetchNextPosters() {
        let paths = deck.prefix(2).map(\.posterPath)
        ImageURLBuilder.prefetchPosters(paths, limit: 2)
    }
}
