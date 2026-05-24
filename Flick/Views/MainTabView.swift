import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            DiscoverView()
                .tabItem { Label("Лента", systemImage: "flame.fill") }

            SearchView()
                .tabItem { Label("Поиск", systemImage: "magnifyingglass") }

            MyLibraryView()
                .tabItem { Label("Моё", systemImage: "books.vertical.fill") }

            ForYouView()
                .tabItem { Label("Для тебя", systemImage: "sparkles") }

            ProfileView()
                .tabItem { Label("Профиль", systemImage: "person.circle") }
        }
        .tint(.white)
    }
}
