# Открыть Flick в Xcode 26

## Важно

Полностью **закрой Xcode** (⌘Q), затем открой:

```
/Users/lesha/Documents/XCODE/Flick/Flick.xcodeproj
```

Не открывай:
- `ios/Flick.xcodeproj` — старый React Native
- `_LegacySwift/` — шаблон Hello World

## Что должно быть в навигаторе

После переоткрытия в группе **Flick** видны папки:

- `Models`
- `Services`
- `Views` (Feed, Detail, Onboarding…)
- `FlickApp.swift`

Версия проекта: **2.0** (см. General → Version).

## Запуск

1. `Flick/Services/TMDBService.swift` → `TMDBConfiguration.apiKey = "…"`
2. Симулятор iPhone 17 (iOS 26.5)
3. **Product → Clean Build Folder** (⇧⌘K)
4. **Run** (⌘R)

Первый экран — **onboarding жанров**, не «Hello, world».
