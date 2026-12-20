#!/usr/bin/env bash
# Compila XiaoStatus.app (solo macOS). No instala nada, no toca LaunchAgents ni el servicio de xiao.
set -euo pipefail
cd "$(dirname "$0")/.."
# La versión vive solo en pyproject.toml (ver PUBLISHING.md).
VERSION="$(sed -n 's/^version = "\([0-9][0-9.]*\).*"$/\1/p' ../../pyproject.toml | head -1)"
[ -n "$VERSION" ] || { echo "No pude leer la versión de pyproject.toml" >&2; exit 1; }
swift build -c release --product XiaoStatus
APP="build/XiaoStatus.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/XiaoStatus" "$APP/Contents/MacOS/XiaoStatus"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>io.github.dacrypt.xiao.status</string>
  <key>CFBundleName</key><string>Xiao Estado</string>
  <key>CFBundleExecutable</key><string>XiaoStatus</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>MIT</string>
</dict></plist>
PLIST
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$VERSION" "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist"
# Firma ad hoc por defecto; CODESIGN_IDENTITY permite usar una identidad propia. No cambia ajustes de seguridad.
codesign --force --sign "${CODESIGN_IDENTITY:--}" "$APP"
codesign --verify --strict "$APP"
echo "Listo: $(pwd)/$APP"
