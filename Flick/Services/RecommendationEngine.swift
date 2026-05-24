import Foundation

enum RecommendationPhase: Sendable {
    case coldStart
    case learning
    case personalized
}

struct TasteSignal: Sendable {
    let movie: Movie
    let weight: Double
}

/// Многомерный «отпечаток» вкуса — жанры, лексика, эпоха, качество, мейнстрим vs ниша.
struct TasteFingerprint: Sendable {
    var genreAffinity: [Int: Double]
    var lexicon: [String: Double]
    var yearMean: Double
    var yearSpread: Double
    var ratingMean: Double
    var ratingSpread: Double
    var popularityLogMean: Double
    var popularityLogSpread: Double
    var blockbusterLean: Double
    var hasData: Bool

    static let empty = TasteFingerprint(
        genreAffinity: [:],
        lexicon: [:],
        yearMean: 2012,
        yearSpread: 12,
        ratingMean: 7.2,
        ratingSpread: 1.1,
        popularityLogMean: 2.6,
        popularityLogSpread: 0.9,
        blockbusterLean: 0.35,
        hasData: false
    )
}

struct PersonalizedDiscoverParams: Sendable {
    var genreIds: [Int]
    var releaseYearMin: Int?
    var releaseYearMax: Int?
    var minVoteAverage: Double
}

struct RecommendationContext: Sendable {
    var swipeCount: Int
    var trendingIds: Set<Int>
    var onboardingGenreIds: [Int]
    var positiveSignals: [TasteSignal]
    var negativeSignals: [TasteSignal]
    var fingerprint: TasteFingerprint
    /// Фильмы из TMDB similar/recommendations/personalized discover — сильнее буст.
    var personalizedPoolIds: Set<Int>
}

enum RecommendationEngine {
    private static let coldStartSwipeLimit = 6
    private static let learningSwipeLimit = 20

    private static let stopWords: Set<String> = [
        "with", "from", "that", "this", "their", "when", "after", "before",
        "into", "through", "about", "must", "find", "life", "world", "film",
        "movie", "story", "young", "woman", "man", "team", "family", "only",
        "will", "they", "them", "what", "where", "while", "whose", "which",
        "being", "been", "have", "has", "had", "were", "was", "are", "his", "her",
    ]

    static func phase(for swipeCount: Int) -> RecommendationPhase {
        if swipeCount < coldStartSwipeLimit { return .coldStart }
        if swipeCount < learningSwipeLimit { return .learning }
        return .personalized
    }

    static func personalizationStrength(for swipeCount: Int) -> Double {
        min(Double(swipeCount - coldStartSwipeLimit) / Double(learningSwipeLimit - coldStartSwipeLimit), 1.0)
    }

    static func applyPositiveGenreWeights(
        _ weights: [String: Int],
        genreIds: [Int],
        action: SwipeAction
    ) -> [String: Int] {
        var updated = weights
        let delta: Int = switch action {
        case .favorite: 5
        case .interested: 3
        case .watched: 2
        case .dislike: -4
        }
        for genreId in genreIds {
            guard let key = GenreCatalog.key(for: genreId) else { continue }
            if action == .dislike {
                updated[key, default: 0] = max((updated[key] ?? 0) - 4, -20)
            } else {
                updated[key, default: 0] = min((updated[key] ?? 0) + delta, 30)
            }
        }
        return updated
    }

    static func topGenres(from weights: [String: Int], limit: Int = 6) -> [(key: String, score: Int)] {
        weights
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { (key: $0.key, score: $0.value) }
    }

    static func makeContext(
        swipeCount: Int,
        trendingIds: Set<Int>,
        onboardingGenreIds: [Int],
        favorites: [Movie],
        interestedIds: Set<Int>,
        watchedIds: Set<Int>,
        likedMoviesCache: [Int: Movie],
        dislikedMovies: [Movie],
        userRatings: [Int: Double],
        personalizedPoolIds: Set<Int> = []
    ) -> RecommendationContext {
        var positive: [TasteSignal] = []
        var negative: [TasteSignal] = []

        for movie in favorites {
            positive.append(TasteSignal(movie: movie, weight: 1.0))
        }

        for id in interestedIds {
            guard let movie = likedMoviesCache[id] else { continue }
            if favorites.contains(where: { $0.id == id }) { continue }
            positive.append(TasteSignal(movie: movie, weight: 0.92))
        }

        for id in watchedIds {
            guard let movie = likedMoviesCache[id] else { continue }
            if favorites.contains(where: { $0.id == id }) { continue }
            if interestedIds.contains(id) { continue }
            var weight = 0.58
            if let rating = userRatings[id] {
                weight = 0.35 + (rating / 10.0) * 0.65
            }
            if weight > 0.45 { positive.append(TasteSignal(movie: movie, weight: weight)) }
            else { negative.append(TasteSignal(movie: movie, weight: 1.0 - weight)) }
        }

        for movie in dislikedMovies {
            negative.append(TasteSignal(movie: movie, weight: 1.0))
        }

        let fingerprint = buildFingerprint(
            positive: positive,
            negative: negative,
            onboardingGenreIds: onboardingGenreIds
        )

        return RecommendationContext(
            swipeCount: swipeCount,
            trendingIds: trendingIds,
            onboardingGenreIds: onboardingGenreIds,
            positiveSignals: positive,
            negativeSignals: negative,
            fingerprint: fingerprint,
            personalizedPoolIds: personalizedPoolIds
        )
    }

    static func personalizedDiscoverParams(from context: RecommendationContext) -> PersonalizedDiscoverParams? {
        guard context.swipeCount >= coldStartSwipeLimit else { return nil }

        let fp = context.fingerprint
        var genreIds: [Int] = []

        if fp.hasData {
            genreIds = fp.genreAffinity
                .filter { $0.value > 0.15 }
                .sorted { $0.value > $1.value }
                .prefix(5)
                .map(\.key)
        }

        if genreIds.isEmpty, !context.onboardingGenreIds.isEmpty {
            genreIds = Array(context.onboardingGenreIds.prefix(5))
        }

        guard !genreIds.isEmpty else { return nil }

        let yearMin = fp.hasData ? Int(fp.yearMean - fp.yearSpread * 2.5) : 1985
        let yearMax = fp.hasData ? Int(fp.yearMean + fp.yearSpread * 2.5) : nil
        let minRating = fp.hasData ? max(5.5, fp.ratingMean - 1.5) : 5.8

        return PersonalizedDiscoverParams(
            genreIds: Array(genreIds.prefix(5)),
            releaseYearMin: yearMin,
            releaseYearMax: yearMax,
            minVoteAverage: minRating
        )
    }

    /// Жанры для отдельных discover-запросов (шире, чем 3 жанра в одном фильтре).
    static func tasteGenreIds(from context: RecommendationContext) -> [Int] {
        var ids: [Int] = []
        if context.fingerprint.hasData {
            ids = context.fingerprint.genreAffinity
                .filter { $0.value > 0.1 }
                .sorted { $0.value > $1.value }
                .map(\.key)
        }
        if ids.isEmpty {
            ids = context.onboardingGenreIds
        }
        return Array(ids.prefix(6))
    }

    /// Ранжирование + гарантия минимального размера ленты.
    static func buildFeed(
        movies: [Movie],
        context: RecommendationContext,
        seenIds: Set<Int>,
        minimumCount: Int = 55
    ) -> [Movie] {
        let ranked = rank(movies: movies, context: context, seenIds: seenIds)
        guard ranked.count < minimumCount else { return ranked }

        let rankedIds = Set(ranked.map(\.id))
        let filler = movies
            .filter { !seenIds.contains($0.id) && !rankedIds.contains($0.id) }
            .filter { passesQualityGate(movie: $0, context: context, phase: phase(for: context.swipeCount)) }
            .sorted { lhs, rhs in
                let left = lhs.popularity + lhs.voteAverage * 12
                let right = rhs.popularity + rhs.voteAverage * 12
                return left > right
            }
            .prefix(max(0, minimumCount - ranked.count))

        return ranked + filler
    }

    static func rank(
        movies: [Movie],
        context: RecommendationContext,
        seenIds: Set<Int>
    ) -> [Movie] {
        let phase = phase(for: context.swipeCount)
        let strength = max(personalizationStrength(for: context.swipeCount), 0)

        let scored = movies
            .filter { !seenIds.contains($0.id) }
            .filter { passesQualityGate(movie: $0, context: context, phase: phase) }
            .map { movie -> Movie in
                var copy = movie
                copy.recommendationScore = score(
                    movie: movie,
                    context: context,
                    phase: phase,
                    strength: strength
                )
                return copy
            }
            .sorted { ($0.recommendationScore ?? 0) > ($1.recommendationScore ?? 0) }

        return diversifyMMR(scored, context: context)
    }

    // MARK: - Fingerprint

    static func buildFingerprint(
        positive: [TasteSignal],
        negative: [TasteSignal],
        onboardingGenreIds: [Int]
    ) -> TasteFingerprint {
        guard !positive.isEmpty else {
            var genreAffinity: [Int: Double] = [:]
            for id in onboardingGenreIds {
                genreAffinity[id] = 0.4
            }
            return TasteFingerprint(
                genreAffinity: genreAffinity,
                lexicon: [:],
                yearMean: 2012,
                yearSpread: 14,
                ratingMean: 7.1,
                ratingSpread: 1.2,
                popularityLogMean: 2.7,
                popularityLogSpread: 1.0,
                blockbusterLean: 0.3,
                hasData: false
            )
        }

        var genreAffinity: [Int: Double] = [:]
        var lexicon: [String: Double] = [:]
        var years: [(Double, Double)] = []
        var ratings: [(Double, Double)] = []
        var popLogs: [(Double, Double)] = []

        for signal in positive {
            let genreShare = signal.weight / Double(max(signal.movie.genreIds.count, 1))
            for gid in signal.movie.genreIds {
                genreAffinity[gid, default: 0] += genreShare
            }
            for token in overviewTokens(signal.movie.overview) {
                lexicon[token, default: 0] += signal.weight * 1.1
            }
            for token in titleTokens(signal.movie.title) {
                lexicon[token, default: 0] += signal.weight * 0.6
            }
            if let year = year(from: signal.movie.releaseDate) {
                years.append((Double(year), signal.weight))
            }
            ratings.append((signal.movie.voteAverage, signal.weight))
            popLogs.append((log10(max(signal.movie.popularity, 1)), signal.weight))
        }

        for signal in negative {
            let genreShare = signal.weight * 0.92 / Double(max(signal.movie.genreIds.count, 1))
            for gid in signal.movie.genreIds {
                genreAffinity[gid, default: 0] -= genreShare
            }
            for token in overviewTokens(signal.movie.overview) {
                lexicon[token, default: 0] -= signal.weight * 0.85
            }
            for token in titleTokens(signal.movie.title) {
                lexicon[token, default: 0] -= signal.weight * 0.5
            }
        }

        lexicon = lexicon.filter { abs($0.value) > 0.25 }

        let yearMean = weightedMean(years) ?? 2012
        let ratingMean = weightedMean(ratings) ?? 7.2
        let popMean = weightedMean(popLogs) ?? 2.6
        let yearSpread = max(weightedSpread(years, mean: yearMean), 6)
        let ratingSpread = max(weightedSpread(ratings, mean: ratingMean), 0.7)
        let popSpread = max(weightedSpread(popLogs, mean: popMean), 0.6)

        let blockbusterLean = min(max((popMean - 2.2) / 1.8, -1), 1)

        return TasteFingerprint(
            genreAffinity: genreAffinity,
            lexicon: lexicon,
            yearMean: yearMean,
            yearSpread: yearSpread,
            ratingMean: ratingMean,
            ratingSpread: ratingSpread,
            popularityLogMean: popMean,
            popularityLogSpread: popSpread,
            blockbusterLean: blockbusterLean,
            hasData: true
        )
    }

    // MARK: - Scoring

    static func score(
        movie: Movie,
        context: RecommendationContext,
        phase: RecommendationPhase,
        strength: Double
    ) -> Double {
        let cold = coldStartScore(movie: movie, context: context)
        let personal = personalizedScore(movie: movie, context: context)

        let blended: Double = switch phase {
        case .coldStart: cold
        case .learning: cold * (1 - strength * 0.85) + personal * (strength * 0.85)
        case .personalized: personal
        }

        if hasStrongNegativeGenreConflict(movie: movie, context: context) {
            return max(blended * 0.45, 8)
        }
        return max(blended, 10)
    }

    private static func coldStartScore(movie: Movie, context: RecommendationContext) -> Double {
        var score = 0.0
        let fp = context.fingerprint

        score += min(movie.voteAverage / 10.0, 1.0) * 48
        let popLog = log10(max(movie.popularity, 1))
        score += gaussian(value: popLog, mean: 2.75, spread: 1.1) * 30

        if context.trendingIds.contains(movie.id) {
            score += 24
        }

        if !context.onboardingGenreIds.isEmpty {
            let onboarding = Set(context.onboardingGenreIds)
            let overlap = Double(Set(movie.genreIds).intersection(onboarding).count)
            score += min(overlap * 8, 22)
        }

        score += genreFingerprintScore(movie: movie, fingerprint: fp) * 12
        score -= obscurityPenalty(movie: movie, fingerprint: fp.hasData ? fp : nil)

        if context.personalizedPoolIds.contains(movie.id) {
            score += 14
        }

        return max(score, 0)
    }

    private static func personalizedScore(movie: Movie, context: RecommendationContext) -> Double {
        var score = 0.0
        let fp = context.fingerprint

        score += seedResonance(movie: movie, signals: context.positiveSignals, multiplier: 78)
        score -= seedResonance(movie: movie, signals: context.negativeSignals, multiplier: 72)

        score += genreFingerprintScore(movie: movie, fingerprint: fp) * 42
        score += lexiconCosine(movie: movie, fingerprint: fp) * 34

        if fp.hasData {
            let year = Double(year(from: movie.releaseDate) ?? 2000)
            score += gaussian(value: year, mean: fp.yearMean, spread: fp.yearSpread) * 16
            score += gaussian(value: movie.voteAverage, mean: fp.ratingMean, spread: fp.ratingSpread) * 14
            score += gaussian(
                value: log10(max(movie.popularity, 1)),
                mean: fp.popularityLogMean,
                spread: fp.popularityLogSpread
            ) * 12

            let mainstreamFit = fp.blockbusterLean * (log10(max(movie.popularity, 1)) - 2.0) / 1.5
            score += min(max(mainstreamFit * 8, -8), 8)
        }

        score += min(movie.voteAverage / 10.0, 1.0) * 8

        if context.trendingIds.contains(movie.id) {
            score += 6
        }

        if context.personalizedPoolIds.contains(movie.id) {
            score += 28
        }

        score -= obscurityPenalty(movie: movie, fingerprint: fp.hasData ? fp : nil)

        return max(score, 0)
    }

    private static func seedResonance(
        movie: Movie,
        signals: [TasteSignal],
        multiplier: Double
    ) -> Double {
        guard !signals.isEmpty else { return 0 }

        let weighted = signals.map { signal -> Double in
            movieSimilarity(movie, signal.movie) * signal.weight
        }.sorted(by: >)

        let topK = weighted.prefix(8)
        guard !topK.isEmpty else { return 0 }

        let best = topK.first ?? 0
        let meanTop = topK.reduce(0, +) / Double(topK.count)
        let blended = best * 0.62 + meanTop * 0.38
        guard blended > 0.08 else { return 0 }
        return blended * multiplier
    }

    private static func genreFingerprintScore(movie: Movie, fingerprint: TasteFingerprint) -> Double {
        guard !movie.genreIds.isEmpty else { return 0 }

        if fingerprint.genreAffinity.isEmpty, !fingerprint.hasData {
            return 0
        }

        var affinitySum = 0.0
        var conflictSum = 0.0
        for gid in movie.genreIds {
            let affinity = fingerprint.genreAffinity[gid] ?? 0
            if affinity > 0 { affinitySum += affinity }
            if affinity < -0.3 { conflictSum += abs(affinity) }
        }

        let normalized = affinitySum / Double(movie.genreIds.count)
        return max(normalized * 18 - conflictSum * 6, -20)
    }

    private static func lexiconCosine(movie: Movie, fingerprint: TasteFingerprint) -> Double {
        guard !fingerprint.lexicon.isEmpty else { return 0 }

        let movieTokens = overviewTokens(movie.overview).union(titleTokens(movie.title))
        guard !movieTokens.isEmpty else { return 0 }

        var dot = 0.0
        var movieNorm = 0.0
        var fpNorm = 0.0

        for token in movieTokens {
            let movieWeight = 1.0
            movieNorm += movieWeight * movieWeight
            if let fpWeight = fingerprint.lexicon[token] {
                dot += movieWeight * fpWeight
            }
        }

        for weight in fingerprint.lexicon.values {
            fpNorm += weight * weight
        }

        guard movieNorm > 0, fpNorm > 0 else { return 0 }
        let cosine = dot / (sqrt(movieNorm) * sqrt(fpNorm))
        return max(cosine, 0) * 22
    }

    private static func hasStrongNegativeGenreConflict(movie: Movie, context: RecommendationContext) -> Bool {
        let fp = context.fingerprint
        guard fp.hasData else { return false }
        let conflicts = movie.genreIds.compactMap { fp.genreAffinity[$0] }.filter { $0 < -0.55 }
        return conflicts.count >= 2 || conflicts.contains(where: { $0 < -0.9 })
    }

    private static func obscurityPenalty(movie: Movie, fingerprint: TasteFingerprint?) -> Double {
        var penalty = 0.0
        let popLog = log10(max(movie.popularity, 1))

        if movie.voteAverage < 5.0 { penalty += 35 }
        else if movie.voteAverage < 5.5 { penalty += 18 }
        else if movie.voteAverage < 6.0 { penalty += 8 }

        if popLog < 0.4 { penalty += 18 }
        else if popLog < 0.9 { penalty += 8 }

        if movie.voteAverage < 5.8 && popLog < 1.0 { penalty += 10 }

        if let fingerprint, fingerprint.hasData {
            if popLog < fingerprint.popularityLogMean - 2.2 { penalty += 10 }
            if movie.voteAverage < fingerprint.ratingMean - 1.8 { penalty += 8 }
        }

        return penalty
    }

    private static func passesQualityGate(
        movie: Movie,
        context: RecommendationContext,
        phase: RecommendationPhase
    ) -> Bool {
        if movie.voteAverage < 5.0 { return false }

        let popLog = log10(max(movie.popularity, 1))
        if movie.voteAverage < 5.4 && popLog < 0.5 { return false }

        if context.personalizedPoolIds.contains(movie.id) {
            return movie.voteAverage >= 5.2
        }

        return true
    }

    static func movieSimilarity(_ a: Movie, _ b: Movie) -> Double {
        let genreScore = weightedGenreOverlap(a.genreIds, b.genreIds)
        let decadeScore = decadeSimilarity(a.releaseDate, b.releaseDate)
        let ratingScore = gaussian(value: a.voteAverage, mean: b.voteAverage, spread: 2.2)
        let popularityScore = gaussian(
            value: log10(max(a.popularity, 1)),
            mean: log10(max(b.popularity, 1)),
            spread: 1.4
        )
        let overviewScore = overviewSimilarityBetween(a.overview, b.overview)
        let titleScore = titleSimilarity(a.title, b.title)

        return genreScore * 0.24
            + decadeScore * 0.18
            + ratingScore * 0.22
            + popularityScore * 0.14
            + overviewScore * 0.14
            + titleScore * 0.08
    }

    // MARK: - Diversification (MMR)

    private static func diversifyMMR(_ movies: [Movie], context: RecommendationContext) -> [Movie] {
        guard movies.count > 2 else { return movies }

        let lambda = context.fingerprint.hasData ? 0.88 : 0.9
        var remaining = movies
        var result: [Movie] = []

        result.append(remaining.removeFirst())

        while !remaining.isEmpty {
            let bestIndex = remaining.indices.max { i, j in
                mmrScore(remaining[i], selected: result, lambda: lambda)
                    < mmrScore(remaining[j], selected: result, lambda: lambda)
            } ?? 0
            result.append(remaining.remove(at: bestIndex))
        }

        return result
    }

    private static func mmrScore(_ movie: Movie, selected: [Movie], lambda: Double) -> Double {
        let relevance = movie.recommendationScore ?? 0
        let maxSim = selected.suffix(5).map { movieSimilarity(movie, $0) }.max() ?? 0
        return lambda * relevance - (1 - lambda) * maxSim * 28
    }

    // MARK: - Helpers

    private static func gaussian(value: Double, mean: Double, spread: Double) -> Double {
        let sigma = max(spread, 0.35)
        let z = (value - mean) / sigma
        return exp(-0.5 * z * z)
    }

    private static func weightedMean(_ values: [(Double, Double)]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sum = values.reduce(0) { $0 + $1.0 * $1.1 }
        let weight = values.reduce(0) { $0 + $1.1 }
        guard weight > 0 else { return nil }
        return sum / weight
    }

    private static func weightedSpread(_ values: [(Double, Double)], mean: Double) -> Double {
        guard !values.isEmpty else { return 1 }
        let variance = values.reduce(0.0) { partial, item in
            let diff = item.0 - mean
            return partial + item.1 * diff * diff
        } / max(values.reduce(0) { $0 + $1.1 }, 1)
        return sqrt(variance)
    }

    private static func year(from date: String) -> Int? {
        Int(date.prefix(4))
    }

    private static func overviewTokens(_ text: String) -> Set<String> {
        Set(
            text.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count > 3 && !stopWords.contains($0) }
        )
    }

    private static func titleTokens(_ title: String) -> Set<String> {
        Set(
            title.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count > 2 && !stopWords.contains($0) }
        )
    }

    private static func overviewSimilarityBetween(_ a: String, _ b: String) -> Double {
        jaccard(overviewTokens(a), overviewTokens(b))
    }

    private static func titleSimilarity(_ a: String, _ b: String) -> Double {
        jaccard(titleTokens(a), titleTokens(b))
    }

    private static func weightedGenreOverlap(_ a: [Int], _ b: [Int]) -> Double {
        let setA = Set(a)
        let setB = Set(b)
        guard !setA.isEmpty, !setB.isEmpty else { return 0 }
        let intersection = Double(setA.intersection(setB).count)
        let union = Double(setA.union(setB).count)
        return intersection / union
    }

    private static func jaccard(_ a: Set<String>, _ b: Set<String>) -> Double {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        return Double(a.intersection(b).count) / Double(a.union(b).count)
    }

    private static func decadeSimilarity(_ dateA: String, _ dateB: String) -> Double {
        guard let yearA = year(from: dateA), let yearB = year(from: dateB) else { return 0.5 }
        let gap = abs(yearA - yearB)
        switch gap {
        case 0...3: return 1.0
        case 4...7: return 0.72
        case 8...14: return 0.42
        case 15...22: return 0.18
        default: return 0.04
        }
    }
}
