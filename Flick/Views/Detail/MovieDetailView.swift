import SwiftUI
import SafariServices

struct MovieDetailView: View {
    let movie: Movie

    private var movieId: Int { movie.id }
    @Environment(UserLibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var details: MovieDetails?
    @State private var cast: [CastMember] = []
    @State private var similar: [Movie] = []
    @State private var trailerKey: String?
    @State private var isLoadingDetails = true
    @State private var isLoadingExtras = false
    @State private var errorMessage: String?
    @State private var showTrailer = false

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                heroBackdrop
                contentBlock
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(FlickTheme.background)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationDestination(for: Movie.self) { item in
            MovieDetailView(movie: item)
        }
        .sheet(isPresented: $showTrailer) {
            if let key = trailerKey {
                SafariView(url: URL(string: "https://www.youtube.com/watch?v=\(key)")!)
            }
        }
        .task(id: movieId) {
            await loadDetails()
            await loadExtras()
        }
    }

    @ViewBuilder
    private var heroBackdrop: some View {
        ZStack(alignment: .bottom) {
            Group {
                if let path = details?.backdropPath ?? movie.backdropPath,
                   let url = ImageURLBuilder.backdrop(path) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                        } else {
                            Rectangle().fill(FlickTheme.surface)
                        }
                    }
                } else {
                    Rectangle().fill(FlickTheme.surface)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .clipped()

            LinearGradient(
                colors: [.clear, FlickTheme.background],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 80)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var contentBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isLoadingDetails {
                ProgressView()
                    .tint(FlickTheme.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
            } else if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(FlickTheme.textSecondary)
                    .multilineTextAlignment(.leading)
            } else if let details {
                Text(details.title)
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)

                if let tagline = details.tagline, !tagline.isEmpty {
                    Text(tagline)
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(FlickTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                FlowLayout(spacing: 8) {
                    metaPill(icon: "star.fill", text: Formatters.rating(details.voteAverage))
                    metaPill(icon: "calendar", text: Formatters.year(from: details.releaseDate))
                    metaPill(icon: "clock", text: Formatters.runtime(details.runtime))
                }

                Text(details.genres.map(\.name).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(FlickTheme.textSecondary)
                    .multilineTextAlignment(.leading)

                MovieLibraryActionsView(movie: movieForDetails(details))

                if trailerKey != nil {
                    Button("Watch trailer") { showTrailer = true }
                        .buttonStyle(.borderedProminent)
                        .tint(FlickTheme.accent)
                }

                section("Overview") {
                    Text(details.overview.isEmpty ? "No overview available." : details.overview)
                        .font(.body)
                        .foregroundStyle(FlickTheme.textSecondary)
                        .lineSpacing(5)
                        .multilineTextAlignment(.leading)
                }

                if isLoadingExtras {
                    ProgressView()
                        .tint(FlickTheme.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }

                if !cast.isEmpty {
                    section("Cast") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 16) {
                                ForEach(cast) { member in
                                    CastMemberCell(member: member)
                                }
                            }
                        }
                    }
                }

                if !similar.isEmpty {
                    section("Similar") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(similar) { item in
                                    NavigationLink(value: item) {
                                        similarCard(item)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 28)
    }

    private func movieForDetails(_ details: MovieDetails) -> Movie {
        Movie(
            id: details.id,
            title: details.title,
            overview: details.overview,
            posterPath: details.posterPath,
            backdropPath: details.backdropPath,
            releaseDate: details.releaseDate,
            voteAverage: details.voteAverage,
            genreIds: details.genres.map(\.id),
            popularity: movie.popularity,
            traktId: details.traktId ?? movie.traktId
        )
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func metaPill(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.caption)
            Text(text).font(.caption.weight(.semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(FlickTheme.surface, in: Capsule())
    }

    private func similarCard(_ item: Movie) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let url = ImageURLBuilder.poster(item.posterPath, size: "w342") {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        Rectangle().fill(FlickTheme.surface)
                    }
                }
                .frame(width: 120, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Text(item.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(width: 120, alignment: .leading)
        }
    }

    private func loadDetails() async {
        isLoadingDetails = true
        errorMessage = nil
        cast = []
        similar = []
        trailerKey = nil

        do {
            details = try await MovieCatalogService.shared.movieDetails(
                for: movieId,
                traktId: movie.traktId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoadingDetails = false
    }

    private func loadExtras() async {
        isLoadingExtras = true
        do {
            let catalog = MovieCatalogService.shared
            async let castTask = catalog.credits(movieId: movieId)
            async let similarTask = catalog.similarMovies(for: movie)
            async let videosTask = catalog.videos(movieId: movieId)
            cast = try await castTask
            similar = try await similarTask
            trailerKey = try await videosTask.first?.key
        } catch {
            // Детали уже на экране — cast/similar не критичны.
        }
        isLoadingExtras = false
    }
}

private struct CastMemberCell: View {
    let member: CastMember

    var body: some View {
        VStack(spacing: 6) {
            avatar
            Text(member.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 80, height: 32, alignment: .top)
            Text(member.character)
                .font(.caption2)
                .foregroundStyle(FlickTheme.textMuted)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 80, height: 30, alignment: .top)
        }
        .frame(width: 80, height: 148, alignment: .top)
    }

    @ViewBuilder
    private var avatar: some View {
        if let url = ImageURLBuilder.profile(member.profilePath) {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    Rectangle().fill(FlickTheme.surface)
                }
            }
            .frame(width: 72, height: 72)
            .clipShape(Circle())
        } else {
            Circle()
                .fill(FlickTheme.surface)
                .frame(width: 72, height: 72)
                .overlay(Text(String(member.name.prefix(1))).font(.title2))
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
