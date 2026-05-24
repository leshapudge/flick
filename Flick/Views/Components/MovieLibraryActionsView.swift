import SwiftUI

struct MovieLibraryActionsView: View {
    let movie: Movie

    @Environment(UserLibraryStore.self) private var library
    @State private var showRatingSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Добавить в коллекцию")
                .font(.headline)
                .foregroundStyle(.white)

            HStack(spacing: 10) {
                shelfButton(
                    title: "Смотрел",
                    icon: "eye.fill",
                    color: .cyan,
                    isActive: library.isWatched(movie.id),
                    detail: watchedDetail
                ) {
                    showRatingSheet = true
                }

                shelfButton(
                    title: "Хочу",
                    icon: "heart.fill",
                    color: FlickTheme.accentSoft,
                    isActive: library.isInterested(movie.id),
                    detail: nil
                ) {
                    toggleInterested()
                }

                shelfButton(
                    title: "Избранное",
                    icon: "star.fill",
                    color: FlickTheme.gold,
                    isActive: library.isFavorite(movie.id),
                    detail: nil
                ) {
                    library.toggleFavorite(movie)
                }
            }

            if library.isDisliked(movie.id) {
                Label("Отмечен как «не моё»", systemImage: "hand.thumbsdown.fill")
                    .font(.caption)
                    .foregroundStyle(FlickTheme.textMuted)
            }
        }
        .sheet(isPresented: $showRatingSheet) {
            WatchRatingSheet(
                movie: movie,
                initialRating: library.userRating(for: movie.id),
                title: library.isWatched(movie.id) ? "Изменить оценку" : "Как фильм?",
                showsSkip: !library.isWatched(movie.id),
                onSubmit: { rating in
                    library.markWatched(movie, rating: rating)
                },
                onSkip: library.isWatched(movie.id) ? nil : {
                    library.markWatched(movie, rating: nil)
                }
            )
        }
    }

    private var watchedDetail: String? {
        if let rating = library.userRating(for: movie.id) {
            return Formatters.rating(rating)
        }
        return library.isWatched(movie.id) ? "Без оценки" : nil
    }

    private func toggleInterested() {
        if library.isInterested(movie.id) {
            library.unmarkInterested(movieId: movie.id)
        } else {
            library.markInterested(movie)
        }
    }

    private func shelfButton(
        title: String,
        icon: String,
        color: Color,
        isActive: Bool,
        detail: String?,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isActive ? color : .white.opacity(0.7))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                if let detail {
                    Text(detail)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(FlickTheme.gold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                isActive ? color.opacity(0.2) : FlickTheme.surface,
                in: RoundedRectangle(cornerRadius: 14)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isActive ? color.opacity(0.5) : .white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
