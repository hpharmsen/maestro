#!/bin/zsh
# Bumps the version, builds the app and installs it in /Applications, where the Dock icon points to.
# ./publish.sh [patch|minor|major|X.Y.Z], patch by default. Commits the bump, tags it and pushes both.
set -euo pipefail
cd "$(dirname "$0")"

plist=Support/Info.plist
bump=${1:-patch}
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' $plist)
parts=(${(s:.:)version})
case "$bump" in
    patch) next="${parts[1]}.${parts[2]}.$(( parts[3] + 1 ))" ;;
    minor) next="${parts[1]}.$(( parts[2] + 1 )).0" ;;
    major) next="$(( parts[1] + 1 )).0.0" ;;
    <0->.<0->.<0->) next=$bump ;;
    *) echo "error: unknown bump: $bump (patch, minor, major or X.Y.Z)" >&2; exit 1 ;;
esac
if git rev-parse -q --verify "refs/tags/$next" >/dev/null; then echo "error: tag $next exists" >&2; exit 1; fi
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $next" -c "Set :CFBundleVersion $next" $plist
# A failing build or install restores the version, so a retry does not bump twice.
trap 'git checkout -- $plist; echo "error: install failed, version restored to $version" >&2' ERR

scripts/build-app.sh
rsync -a --delete build/Maestro.app/ /Applications/Maestro.app/
# Makes Finder and the Dock pick up a changed icon.
touch /Applications/Maestro.app
# Only the installed app stays as a binary; the build copy goes to the Trash.
trash build/Maestro.app
trap - ERR

git commit -q -a -m "publish $next"
git tag -a "$next" -m "version $next"
git push origin main "$next"
echo "Installed /Applications/Maestro.app $next; restart Maestro to run the new version"
