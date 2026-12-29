#!/bin/zsh
# Builds build/Maestro.app from the Swift package and signs it with the identity HP, or ad hoc without it.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)/Maestro"
APP=build/Maestro.app

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Fonts" "$APP/Contents/Resources/Web"
# rsync replaces files by rename, so a running copy of the app keeps working.
rsync -a "$BIN" "$APP/Contents/MacOS/Maestro"
rsync -a Support/Info.plist "$APP/Contents/Info.plist"
rsync -a Support/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
rsync -a --delete Support/Fonts/ "$APP/Contents/Resources/Fonts/"
rsync -a --delete Support/Web/ "$APP/Contents/Resources/Web/"
# With the self-signed identity HP the signature stays the same across builds, so macOS keeps the folder permissions;
# without it (another Mac) ad hoc, which macOS sees as a new app at every build.
identity=-
security find-identity -p codesigning | grep -q '"HP"' && identity=HP
codesign --force --sign "$identity" "$APP"
echo "Built $APP"
