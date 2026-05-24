// Flick — native SwiftUI app (v2). Entry point for movie swipe feed.
import SwiftUI
import UIKit

@main
struct FlickApp: App {
    @State private var library = UserLibraryStore()

    init() {
        URLCache.shared = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024
        )
        Self.configureTabBarAppearance()
    }

    private static func configureTabBarAppearance() {
        let background = UIColor(red: 0.04, green: 0.04, blue: 0.06, alpha: 1)
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = background
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if library.onboardingComplete {
                    MainTabView()
                } else {
                    OnboardingView()
                }
            }
            .environment(library)
            .preferredColorScheme(.dark)
        }
    }
}
