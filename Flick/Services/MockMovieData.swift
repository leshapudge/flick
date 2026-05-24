import Foundation

/// Offline demo catalog — no API key or payment required.
/// Posters load from TMDB CDN (public image URLs, no API call).
enum MockMovieData {
    static let catalog: [Movie] = [
        Movie(
            id: 1,
            title: "Inception",
            overview: "A thief who steals corporate secrets through dream-sharing technology is offered a chance to have his criminal record erased.",
            posterPath: "/9gk7adHYeDvHkCSEqAvQNLV5Uf.jpg",
            backdropPath: "/s3TBrRGB1iSv7hNSVjMDIXQNlhc.jpg",
            releaseDate: "2010-07-16",
            voteAverage: 8.4,
            genreIds: [28, 878, 53],
            popularity: 85
        ),
        Movie(
            id: 2,
            title: "The Dark Knight",
            overview: "Batman raises the stakes in his war on crime with the help of Lt. Gordon and District Attorney Harvey Dent.",
            posterPath: "/qJ2tWkWMWFh2B5q4eWpHxJKw.jpg",
            backdropPath: "/hkBaDkMFb2TX1Ymg4cwfH1mLJPG.jpg",
            releaseDate: "2008-07-18",
            voteAverage: 8.5,
            genreIds: [28, 80, 18],
            popularity: 90
        ),
        Movie(
            id: 3,
            title: "Interstellar",
            overview: "A team of explorers travel through a wormhole in space in an attempt to ensure humanity's survival.",
            posterPath: "/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg",
            backdropPath: "/rSPw7tgCH9c6NqICZef4kZjFOQ5.jpg",
            releaseDate: "2014-11-07",
            voteAverage: 8.5,
            genreIds: [18, 878],
            popularity: 88
        ),
        Movie(
            id: 4,
            title: "Parasite",
            overview: "Greed and class discrimination threaten the newly formed symbiotic relationship between the wealthy Park family and the destitute Kim clan.",
            posterPath: "/7IiTTgloJzvGI1EAYYYkZSlEVq.jpg",
            backdropPath: "/TU9NI1zR2X5rKFOeXnRarrxQmVY.jpg",
            releaseDate: "2019-11-08",
            voteAverage: 8.5,
            genreIds: [35, 18, 53],
            popularity: 82
        ),
        Movie(
            id: 5,
            title: "Spirited Away",
            overview: "A young girl wanders into a world ruled by gods, witches and spirits, where humans are changed into beasts.",
            posterPath: "/39wmItIWsg5sZMyRUHLkWBcuVg.jpg",
            backdropPath: "/Ab8mkf8eWj3Q4j1z7p4q5q5q5q5q5.jpg",
            releaseDate: "2001-07-20",
            voteAverage: 8.5,
            genreIds: [16, 14, 10751],
            popularity: 78
        ),
        Movie(
            id: 6,
            title: "Pulp Fiction",
            overview: "The lives of two mob hitmen, a boxer, a gangster and his wife intertwine in four tales of violence and redemption.",
            posterPath: "/d5iIlFn5s0ImszYzBPb8JPIfbXD.jpg",
            backdropPath: "/suaEOtk1N357snTc42fpOMq8m7.jpg",
            releaseDate: "1994-10-14",
            voteAverage: 8.5,
            genreIds: [80, 53],
            popularity: 75
        ),
        Movie(
            id: 7,
            title: "The Matrix",
            overview: "A computer hacker learns about the true nature of reality and his role in the war against its controllers.",
            posterPath: "/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg",
            backdropPath: "/bV9qTVHTVf0gkW0j7p7K0ULzYJ.jpg",
            releaseDate: "1999-03-31",
            voteAverage: 8.2,
            genreIds: [28, 878],
            popularity: 80
        ),
        Movie(
            id: 8,
            title: "La La Land",
            overview: "While navigating their careers in Los Angeles, a pianist and an actress fall in love while attempting to reconcile dreams and reality.",
            posterPath: "/uDO8zWDhf8qqm47Wqh3r94v9ZN.jpg",
            backdropPath: "/6i1gRJVBgZoiiipyt2PG1sB6Ann.jpg",
            releaseDate: "2016-12-09",
            voteAverage: 7.9,
            genreIds: [35, 18, 10749],
            popularity: 70
        ),
        Movie(
            id: 9,
            title: "Get Out",
            overview: "A young African-American visits his white girlfriend's parents for the weekend, where his simmering uneasiness about their reception turns into terror.",
            posterPath: "/tFXcEccSQMf3lfhfXKSU77VbII1.jpg",
            backdropPath: "/6fC69ptnMlBX3b1MW8B5qJ6XqJ6.jpg",
            releaseDate: "2017-02-24",
            voteAverage: 7.6,
            genreIds: [27, 53],
            popularity: 72
        ),
        Movie(
            id: 10,
            title: "Mad Max: Fury Road",
            overview: "In a post-apocalyptic wasteland, Max teams up with Furiosa to flee from a cult leader and his army.",
            posterPath: "/hA2ple9q4qnqtRp4e5q5q5q5q5q5.jpg",
            backdropPath: "/tbhdm8UJAb4ViCTsulYDF4ZVJx.jpg",
            releaseDate: "2015-05-15",
            voteAverage: 7.6,
            genreIds: [28, 12, 878],
            popularity: 77
        ),
        Movie(
            id: 11,
            title: "Everything Everywhere All at Once",
            overview: "An aging Chinese immigrant is swept up in an insane adventure in which she alone can save existence.",
            posterPath: "/w3LxiVYdWWRvEVdn5RYq6jIqkb1.jpg",
            backdropPath: "/54P8MeSS9Im88zSfpBz5q5q5q5q5.jpg",
            releaseDate: "2022-03-25",
            voteAverage: 7.8,
            genreIds: [28, 35, 878],
            popularity: 76
        ),
        Movie(
            id: 12,
            title: "The Grand Budapest Hotel",
            overview: "A writer encounters the owner of an aging high-class hotel, who tells him of his early years serving as a lobby boy.",
            posterPath: "/eWdyYQreja6JGCzqHWpW4k3tXy.jpg",
            backdropPath: "/5q5q5q5q5q5q5q5q5q5q5q5q5q5q.jpg",
            releaseDate: "2014-03-28",
            voteAverage: 8.0,
            genreIds: [35, 18],
            popularity: 68
        ),
    ]

    static var isActive: Bool {
        CatalogConfiguration.usesDemo
    }

    static func movie(id: Int) -> Movie? {
        catalog.first { $0.id == id }
    }

    static func popular(page: Int) -> [Movie] {
        pageSlice(page: page, from: catalog)
    }

    static func trending() -> [Movie] {
        Array(catalog.shuffled().prefix(8))
    }

    static func discover(page: Int, genreIds: [Int]) -> [Movie] {
        let filtered: [Movie]
        if genreIds.isEmpty {
            filtered = catalog
        } else {
            filtered = catalog.filter { !Set($0.genreIds).isDisjoint(with: genreIds) }
        }
        return pageSlice(page: page, from: filtered.isEmpty ? catalog : filtered)
    }

    static func similar(to id: Int) -> [Movie] {
        guard let source = movie(id: id) else { return Array(catalog.prefix(6)) }
        return catalog
            .filter { $0.id != id && !Set($0.genreIds).isDisjoint(with: source.genreIds) }
            .prefix(8)
            .map { $0 }
    }

    static func details(for id: Int) -> MovieDetails? {
        guard let m = movie(id: id) else { return nil }
        return MovieDetails(
            id: m.id,
            title: m.title,
            overview: m.overview,
            posterPath: m.posterPath,
            backdropPath: m.backdropPath,
            releaseDate: m.releaseDate,
            voteAverage: m.voteAverage,
            runtime: [102, 118, 142, 132, 125].randomElement(),
            tagline: "Demo mode — add a free TMDB key anytime for the full catalog.",
            genres: m.genreIds.compactMap { gid in
                GenreCatalog.all.first { $0.id == gid }
            }
        )
    }

    static func cast(for id: Int) -> [CastMember] {
        let names = [
            ("Alex Rivera", "Lead"),
            ("Jordan Lee", "Partner"),
            ("Sam Chen", "Rival"),
            ("Morgan Blake", "Mentor"),
        ]
        return names.enumerated().map { index, pair in
            CastMember(id: id * 100 + index, name: pair.0, character: pair.1, profilePath: nil)
        }
    }

    private static func pageSlice(page: Int, from movies: [Movie]) -> [Movie] {
        let pageSize = 6
        let start = max(0, (page - 1) * pageSize)
        guard start < movies.count else { return [] }
        return Array(movies.dropFirst(start).prefix(pageSize))
    }
}
