import SwiftUI

struct ProfileView: View {
    @Environment(UserLibraryStore.self) private var library

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 72))
                            .foregroundStyle(FlickTheme.textSecondary)
                        Text("Твой профиль")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                        Text(phaseHint)
                            .font(.subheadline)
                            .foregroundStyle(FlickTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    HStack(spacing: 12) {
                        statCard(value: library.watchedIds.count, label: "Смотрел")
                        statCard(value: library.interestedIds.count, label: "Хочу")
                        statCard(value: library.favorites.count, label: "Избранное")
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Как пользоваться")
                            .font(.headline)
                            .foregroundStyle(.white)

                        helpRow(
                            icon: "flame.fill",
                            title: "Лента",
                            text: "Свайпай карточки или жми кнопки внизу: не моё, смотрел (с оценкой), хочу, избранное"
                        )
                        helpRow(
                            icon: "magnifyingglass",
                            title: "Поиск",
                            text: "Найди любой фильм, открой и добавь в коллекцию с оценкой"
                        )
                        helpRow(
                            icon: "books.vertical.fill",
                            title: "Моё",
                            text: "Все просмотренные с оценками — нажми на ползунок, чтобы изменить"
                        )
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FlickTheme.card, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.08)))

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Твой вкус")
                            .font(.headline)
                            .foregroundStyle(.white)

                        let top = RecommendationEngine.topGenres(from: library.genrePreferences)
                        if top.isEmpty {
                            Text("Свайпай и оценивай фильмы — профиль появится здесь")
                                .foregroundStyle(FlickTheme.textSecondary)
                        } else {
                            ForEach(top, id: \.key) { item in
                                HStack {
                                    Text(GenreCatalog.name(forKey: item.key))
                                        .font(.subheadline)
                                        .frame(width: 100, alignment: .leading)
                                    GeometryReader { geo in
                                        let width = max(8, min(geo.size.width, geo.size.width * CGFloat(item.score + 10) / 20))
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(item.score >= 0 ? FlickTheme.accent : FlickTheme.textMuted)
                                            .frame(width: width, height: 6)
                                    }
                                    .frame(height: 6)
                                    Text(item.score > 0 ? "+\(item.score)" : "\(item.score)")
                                        .font(.caption)
                                        .foregroundStyle(FlickTheme.textSecondary)
                                        .frame(width: 36, alignment: .trailing)
                                }
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FlickTheme.card, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.08)))
                }
                .padding(24)
            }
            .background(FlickTheme.background)
            .navigationTitle("Профиль")
        }
    }

    private var phaseHint: String {
        switch library.recommendationPhase {
        case .coldStart:
            return "Рекомендации учатся по твоим жанрам"
        case .learning:
            return "Лента уже подстраивается под тебя"
        case .personalized:
            return "Персональные рекомендации активны"
        }
    }

    private func helpRow(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(FlickTheme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(text)
                    .font(.caption)
                    .foregroundStyle(FlickTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func statCard(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title.weight(.heavy))
                .foregroundStyle(.white)
            Text(label)
                .font(.caption)
                .foregroundStyle(FlickTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(FlickTheme.card, in: RoundedRectangle(cornerRadius: 16))
    }
}
