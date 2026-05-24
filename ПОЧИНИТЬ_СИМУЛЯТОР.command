#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUNDLE_ID="lesha.Flick"
SIMULATOR_NAME="iPhone 17 Pro"

echo "→ Закрываю Simulator…"
killall Simulator 2>/dev/null || true
xcrun simctl shutdown all 2>/dev/null || true

echo "→ Ищу симулятор: ${SIMULATOR_NAME} (iOS 26.5)…"
DEVICE_ID="$(xcrun simctl list devices available | grep "${SIMULATOR_NAME}" | grep "26.5" | head -1 | sed -E 's/.*\(([A-F0-9-]+)\).*/\1/')"

if [[ -z "${DEVICE_ID}" ]]; then
  echo "Не найден ${SIMULATOR_NAME} на iOS 26.5. Открой Xcode → Settings → Platforms и установи runtime."
  exit 1
fi

echo "→ Сбрасываю симулятор ${DEVICE_ID}…"
xcrun simctl erase "${DEVICE_ID}"

echo "→ Чищу DerivedData для Flick…"
rm -rf ~/Library/Developer/Xcode/DerivedData/Flick-*

echo "→ Собираю приложение…"
xcodebuild \
  -project "${PROJECT_DIR}/Flick.xcodeproj" \
  -scheme Flick \
  -destination "platform=iOS Simulator,id=${DEVICE_ID}" \
  -derivedDataPath "${PROJECT_DIR}/.DerivedData" \
  build

APP_PATH="${PROJECT_DIR}/.DerivedData/Build/Products/Debug-iphonesimulator/Flick.app"

echo "→ Запускаю Simulator…"
open -a Simulator
xcrun simctl boot "${DEVICE_ID}" 2>/dev/null || true
xcrun simctl bootstatus "${DEVICE_ID}" -b

echo "→ Устанавливаю и запускаю Flick…"
xcrun simctl install "${DEVICE_ID}" "${APP_PATH}"
xcrun simctl launch "${DEVICE_ID}" "${BUNDLE_ID}"

echo ""
echo "✓ Flick запущен на симуляторе."
echo "  Теперь открой Flick.xcodeproj в Xcode и нажми Run — должно работать."
echo ""
read -r -p "Нажми Enter…"
