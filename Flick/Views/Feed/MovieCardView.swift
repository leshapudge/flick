import SwiftUI

struct MovieCardView: View {
    let movie: Movie
    var dragOffset: CGSize = .zero
    var isTop = true
    var contentPadding: CGFloat = 14
    var isCompact: Bool = false
    var extraRotation: Double = 0
    var actionStamp: SwipeAction?
    var actionStampProgress: Double = 0

    private var rotation: Double {
        Double(dragOffset.width / 18) + extraRotation
    }

    private var interestedProgress: Double {
        min(max(Double(dragOffset.width) / 120.0, 0), 1)
    }

    private var dislikeProgress: Double {
        min(max(Double(-dragOffset.width) / 120.0, 0), 1)
    }

    var body: some View {
        ZStack {
            Color.black

            PosterImageView(
                path: movie.posterPath,
                posterSize: "w500",
                contentMode: .fit
            )

            if isTop {
                if let action = actionStamp, actionStampProgress > 0 {
                    flyAwayStamp(for: action)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, isCompact ? 16 : 22)
                } else {
                    HStack {
                        stamp("WANT", color: FlickTheme.success, progress: interestedProgress, rotation: -12)
                        Spacer()
                        stamp("NOPE", color: FlickTheme.accent, progress: dislikeProgress, rotation: 12)
                    }
                    .padding(.top, isCompact ? 12 : 18)
                    .padding(.horizontal, contentPadding)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.35), .black.opacity(0.82)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: isCompact ? 128 : 140)

                infoBlock
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: isCompact ? 18 : 22))
        .overlay {
            RoundedRectangle(cornerRadius: isCompact ? 18 : 22)
                .stroke(.white.opacity(0.1), lineWidth: 1)
        }
        .shadow(color: .black.opacity(isTop ? 0.45 : 0.3), radius: isTop ? 16 : 8, y: isTop ? 8 : 4)
        .rotationEffect(.degrees(isTop ? rotation : 0))
        .offset(isTop ? dragOffset : .zero)
    }

    private var infoBlock: some View {
        VStack(alignment: .leading, spacing: isCompact ? 4 : 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(movie.title)
                    .font(isCompact ? .headline.weight(.bold) : .title3.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                RatingBadgeView(rating: movie.voteAverage)
            }

            Text(metaLine)
                .font(isCompact ? .caption : .subheadline)
                .foregroundStyle(.white.opacity(0.88))
                .lineLimit(1)

            if !isCompact {
                GenreTagsView(genreIds: movie.genreIds)
            }

            Text(Formatters.truncated(movie.overview, max: isCompact ? 72 : 100))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.72))
                .lineLimit(2)
        }
        .padding(.horizontal, contentPadding)
        .padding(.bottom, contentPadding)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black.opacity(0.82))
    }

    private var metaLine: String {
        var parts = [Formatters.year(from: movie.releaseDate)]
        if let genre = GenreCatalog.names(for: movie.genreIds, limit: 2).first {
            parts.append(genre)
        }
        if let score = movie.recommendationScore, score > 0 {
            parts.append("Match \(Int(score))")
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func flyAwayStamp(for action: SwipeAction) -> some View {
        let (text, color, rotation): (String, Color, Double) = switch action {
        case .interested: ("WANT", FlickTheme.success, -10)
        case .dislike: ("NOPE", FlickTheme.accent, 10)
        case .watched: ("SEEN", .cyan, 0)
        case .favorite: ("FAV", FlickTheme.gold, -6)
        }

        stamp(text, color: color, progress: actionStampProgress, rotation: rotation)
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func stamp(_ text: String, color: Color, progress: Double, rotation: Double) -> some View {
        Text(text)
            .font(isCompact ? .title3.weight(.black) : .title.weight(.black))
            .tracking(2)
            .foregroundStyle(color)
            .padding(.horizontal, isCompact ? 8 : 12)
            .padding(.vertical, isCompact ? 4 : 6)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color, lineWidth: isCompact ? 3 : 4))
            .rotationEffect(.degrees(rotation))
            .scaleEffect(0.55 + progress * 0.45)
            .opacity(progress)
            .animation(.spring(response: 0.22, dampingFraction: 0.65), value: progress)
    }
}
