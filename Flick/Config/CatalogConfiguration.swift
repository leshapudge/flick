import Foundation

/// Источник фильмов. Приоритет: Trakt → TMDB → встроенное demo.
enum CatalogProvider: String {
    case trakt
    case tmdb
    case demo
}

enum CatalogConfiguration {
    /// Trakt: https://trakt.tv/oauth/applications
    static var traktClientID: String {
        CatalogSecrets.traktClientID.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// TMDB API Key (v3): https://www.themoviedb.org/settings/api
    static var tmdbAPIKey: String {
        CatalogSecrets.tmdbAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static var activeProvider: CatalogProvider {
        if !traktClientID.isEmpty { return .trakt }
        if !tmdbAPIKey.isEmpty { return .tmdb }
        return .demo
    }

    static var usesDemo: Bool { activeProvider == .demo }

    static var providerLabel: String {
        switch activeProvider {
        case .trakt: "Trakt"
        case .tmdb: "TMDB"
        case .demo: "Demo"
        }
    }
}
