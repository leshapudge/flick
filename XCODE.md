# Открыть Flick в Xcode

1. Полностью **закрой Xcode** (⌘Q)
2. Открой:

```
Flick.xcodeproj
```

## Что должно быть в навигаторе

- `Config`
- `Models`
- `Services`
- `Views` (Feed, Library, Search…)
- `FlickApp.swift`

## Запуск

1. `Flick/Config/CatalogSecrets.swift` → `tmdbAPIKey = "…"`
2. Симулятор iPhone
3. **Product → Clean Build Folder** (⇧⌘K)
4. **Run** (⌘R)

Первый экран — **онбординг жанров**.
