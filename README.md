# Flick — нативное iOS-приложение (SwiftUI)

Приложение для подбора фильмов в стиле Tinder: свайпы, TMDB, рекомендации по жанрам.

**Стек:** Swift 5, SwiftUI, iOS **26.5** (Xcode 26), `@Observable`, async/await, URLSession.

## Открыть в Xcode

```
Flick.xcodeproj
```

Папка с кодом: **`Flick/`** — все экраны и сервисы здесь.

> React Native / Expo файлы в корне (`app/`, `ios/`, `node_modules/`) — старый эксперимент, **не используй** для сборки. Нативное приложение только в `Flick.xcodeproj`.

## Настройка TMDB

1. Ключ: [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api)
2. Вставь в `Flick/Services/TMDBService.swift` → `TMDBConfiguration.apiKey`:

```swift
static let apiKey = "ваш_ключ"
```

## Запуск

1. Открой `Flick.xcodeproj` в Xcode 26
2. Схема **Flick** → симулятор iPhone
3. **⌘R**

## Экраны

| Вкладка | Описание |
|---------|----------|
| Discover | Свайп-лента + кнопки действий |
| For You | Подборки по вкусу и trending |
| Saved | Избранное |
| Profile | Статистика и taste profile |

## Архитектура

```
Flick/
  Config/          Secrets (API key)
  Models/
  Services/        TMDB, RecommendationEngine, UserLibraryStore
  Views/           SwiftUI экраны
  Theme/
  Utilities/
```

## Рекомендации

| Действие | Вес жанра |
|----------|-----------|
| Dislike | -3 |
| Interested | +2 |
| Watched | +1 |
| Favorite | +4 |
