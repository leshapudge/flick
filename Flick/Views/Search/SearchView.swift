import SwiftUI

struct SearchView: View {
    @Environment(UserLibraryStore.self) private var library
    @State private var query = ""
    @State private var results: [Movie] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            Group {
                if query.trimmingCharacters(in: .whitespaces).count < 2 {
                    ContentUnavailableView {
                        Label("Поиск фильмов", systemImage: "magnifyingglass")
                    } description: {
                        Text("Введите название — откройте карточку, поставьте оценку или добавьте в избранное")
                    }
                } else if isSearching && results.isEmpty {
                    ProgressView()
                        .tint(FlickTheme.accent)
                        .frame(maxHeight: .infinity)
                } else if let errorMessage, results.isEmpty {
                    ContentUnavailableView("Ошибка", systemImage: "wifi.exclamationmark", description: Text(errorMessage))
                } else if results.isEmpty {
                    ContentUnavailableView("Ничего не найдено", systemImage: "film", description: Text("Попробуйте другое название"))
                } else {
                    List(results) { movie in
                        NavigationLink(value: movie) {
                            SearchResultRow(movie: movie, library: library)
                        }
                        .listRowBackground(FlickTheme.card)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(FlickTheme.background)
            .navigationTitle("Поиск")
            .searchable(text: $query, prompt: "Название фильма")
            .onChange(of: query) { _, newValue in
                scheduleSearch(for: newValue)
            }
            .navigationDestination(for: Movie.self) { movie in
                MovieDetailView(movie: movie)
            }
        }
    }

    private func scheduleSearch(for text: String) {
        searchTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2 else {
            results = []
            errorMessage = nil
            isSearching = false
            return
        }

        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            await performSearch(trimmed)
        }
    }

    private func performSearch(_ text: String) async {
        isSearching = true
        errorMessage = nil
        do {
            let found = try await MovieCatalogService.shared.searchMovies(query: text)
            guard !Task.isCancelled else { return }
            results = found
        } catch {
            results = []
            errorMessage = error.localizedDescription
        }
        isSearching = false
    }
}

private struct SearchResultRow: View {
    let movie: Movie
    let library: UserLibraryStore

    var body: some View {
        HStack(spacing: 14) {
            poster
            VStack(alignment: .leading, spacing: 6) {
                Text(movie.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text(Formatters.year(from: movie.releaseDate))
                    .font(.subheadline)
                    .foregroundStyle(FlickTheme.textSecondary)
                HStack(spacing: 8) {
                    RatingBadgeView(rating: movie.voteAverage)
                    if let userRating = library.userRating(for: movie.id) {
                        Text("Твоя \(Formatters.rating(userRating))")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(FlickTheme.gold)
                    }
                    if library.isWatched(movie.id) {
                        statusPill("Смотрел", color: .cyan)
                    }
                    if library.isInterested(movie.id) {
                        statusPill("Хочу", color: FlickTheme.accentSoft)
                    }
                    if library.isFavorite(movie.id) {
                        statusPill("★", color: FlickTheme.gold)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var poster: some View {
        if let url = ImageURLBuilder.poster(movie.posterPath, size: "w185") {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    Rectangle().fill(FlickTheme.surface)
                }
            }
            .frame(width: 52, height: 78)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        } else {
            RoundedRectangle(cornerRadius: 10)
                .fill(FlickTheme.surface)
                .frame(width: 52, height: 78)
        }
    }

    private func statusPill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
    }
}
