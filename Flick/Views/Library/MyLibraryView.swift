import SwiftUI

struct MyLibraryView: View {
    @Environment(UserLibraryStore.self) private var library
    @State private var shelf: LibraryShelf = .watched
    @State private var ratingMovie: LibraryMovie?

    private var items: [LibraryMovie] {
        library.movies(on: shelf)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Полка", selection: $shelf) {
                    ForEach(LibraryShelf.allCases) { item in
                        Text(shortTitle(for: item)).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                if items.isEmpty {
                    ContentUnavailableView(
                        shelf.emptyTitle,
                        systemImage: emptyIcon(for: shelf),
                        description: Text(shelf.emptyHint)
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(items) { entry in
                            HStack(spacing: 0) {
                                NavigationLink(value: entry.movie) {
                                    libraryRowContent(entry)
                                }

                                if shelf == .watched {
                                    Button {
                                        ratingMovie = entry
                                    } label: {
                                        Image(systemName: "slider.horizontal.3")
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(FlickTheme.accent)
                                            .frame(width: 40, height: 40)
                                            .background(FlickTheme.surface, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.leading, 8)
                                }
                            }
                            .listRowBackground(FlickTheme.card)
                            .listRowSeparatorTint(FlickTheme.surface)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                if shelf == .watched {
                                    Button(role: .destructive) {
                                        library.unmarkWatched(movieId: entry.id)
                                    } label: {
                                        Label("Убрать", systemImage: "trash")
                                    }
                                } else if shelf == .interested {
                                    Button(role: .destructive) {
                                        library.unmarkInterested(movieId: entry.id)
                                    } label: {
                                        Label("Убрать", systemImage: "trash")
                                    }
                                } else {
                                    Button(role: .destructive) {
                                        library.removeFavorite(movieId: entry.id)
                                    } label: {
                                        Label("Убрать", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FlickTheme.background)
            .navigationTitle("Моё")
            .navigationDestination(for: Movie.self) { movie in
                MovieDetailView(movie: movie)
            }
            .sheet(item: $ratingMovie) { entry in
                WatchRatingSheet(
                    movie: entry.movie,
                    initialRating: entry.userRating ?? 7,
                    title: "Изменить оценку",
                    showsSkip: true,
                    onSubmit: { rating in
                        library.updateWatchedRating(movieId: entry.id, rating: rating)
                        ratingMovie = nil
                    },
                    onSkip: {
                        library.clearWatchedRating(movieId: entry.id)
                        ratingMovie = nil
                    }
                )
            }
        }
    }

    private func shortTitle(for shelf: LibraryShelf) -> String {
        switch shelf {
        case .watched: "Смотрел"
        case .interested: "Хочу"
        case .favorites: "Избранное"
        }
    }

    private func emptyIcon(for shelf: LibraryShelf) -> String {
        switch shelf {
        case .watched: "eye"
        case .interested: "heart"
        case .favorites: "star"
        }
    }

    @ViewBuilder
    private func libraryRowContent(_ entry: LibraryMovie) -> some View {
        HStack(alignment: .center, spacing: 14) {
            poster(entry.movie)

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.movie.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)

                Text(Formatters.year(from: entry.movie.releaseDate))
                    .font(.subheadline)
                    .foregroundStyle(FlickTheme.textSecondary)

                HStack(spacing: 10) {
                    RatingBadgeView(rating: entry.movie.voteAverage)
                    if shelf == .watched {
                        if let rating = entry.userRating {
                            Text("Твоя \(Formatters.rating(rating))")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(FlickTheme.gold)
                        } else {
                            Text("Без оценки")
                                .font(.caption)
                                .foregroundStyle(FlickTheme.textMuted)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 84, alignment: .leading)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func poster(_ movie: Movie) -> some View {
        if let url = ImageURLBuilder.poster(movie.posterPath, size: "w185") {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    Rectangle().fill(FlickTheme.surface)
                }
            }
            .frame(width: 56, height: 84)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        } else {
            RoundedRectangle(cornerRadius: 10)
                .fill(FlickTheme.surface)
                .frame(width: 56, height: 84)
        }
    }
}
