# Flick — нативное iOS-приложение (SwiftUI)

Приложение для подбора фильмов в стиле Tinder: свайпы, TMDB, рекомендации по жанрам.

**Стек:** Swift 5, SwiftUI, iOS 26+, `@Observable`, async/await, URLSession.

## Открыть в Xcode

```
Flick.xcodeproj
```

Исходники — в папке **`Flick/`**.

## Настройка TMDB

1. Получи ключ: [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api)
2. Открой `Flick/Config/CatalogSecrets.swift` и вставь ключ:

```swift
static let tmdbAPIKey = "ваш_ключ"
```

Файл `CatalogSecrets.swift` в `.gitignore` — ключ не попадёт в Git.

## Запуск

1. Открой `Flick.xcodeproj` в Xcode
2. Схема **Flick** → симулятор iPhone
3. **⌘R**

## Экраны

| Вкладка | Описание |
|---------|----------|
| Лента | Свайп-лента + кнопки действий |
| Поиск | Поиск фильмов в TMDB |
| Моё | Смотрел / Хочу / Избранное |
| Для тебя | Персональные подборки |
| Профиль | Статистика и вкус |

## Архитектура

```
Flick/
  Config/          CatalogConfiguration, CatalogSecrets
  Models/
  Services/        TMDB, RecommendationEngine, UserLibraryStore
  Views/           SwiftUI экраны
  Theme/
  Utilities/
```

## GitHub

```bash
git add .
git commit -m "описание"
git push
```
