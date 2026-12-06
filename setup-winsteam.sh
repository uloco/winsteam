#!/bin/bash
# Builds a Sikarugir wrapper app containing Windows Steam, for playing
# Windows-only Steam games on macOS 14.6+.
#
# Usage: ./setup-winsteam.sh
# Optional overrides: APP_NAME, DEST_DIR, CACHE_DIR, ENGINE, TEMPLATE, NO_LAUNCH=1
set -euo pipefail

APP_NAME="${APP_NAME:-WinSteam}"
DEST_DIR="${DEST_DIR:-$HOME/Applications/Sikarugir}"
CACHE_DIR="${CACHE_DIR:-$HOME/Library/Application Support/Sikarugir}"
# Pinned to the versions this was verified with; newer ones are listed at
# https://sikarugir-app.github.io/Engines/EngineList.txt and
# https://sikarugir-app.github.io/Template/NewestVersion.txt
ENGINE="${ENGINE:-WS12WineSikarugir11.0_1}"
TEMPLATE="${TEMPLATE:-Template-1.0.29}"

ENGINE_URL="https://github.com/Sikarugir-App/Engines/releases/download/v1.0/$ENGINE.tar.xz"
TEMPLATE_URL="https://github.com/Sikarugir-App/Template/releases/download/v1.0/$TEMPLATE.tar.xz"
STEAM_URL="https://cdn.cloudflare.steamstatic.com/client/installer/SteamSetup.exe"

APP="$DEST_DIR/$APP_NAME.app"
PLIST="$APP/Contents/Info.plist"
SUPPORT="$APP/Contents/SharedSupport"
LAUNCHER="$APP/Contents/MacOS/Sikarugir"
DRIVE_C="$SUPPORT/prefix/drive_c"
STEAM_EXE="$DRIVE_C/Program Files (x86)/Steam/Steam.exe"

step() { printf '\n==> %s\n' "$*"; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

wait_for_wine_exit() {
  local i
  for i in $(seq 1 120); do
    pgrep -f "$APP/Contents/SharedSupport/wine" >/dev/null || return 0
    sleep 1
  done
  die "Wine did not exit in time"
}

[ "$(uname -s)" = "Darwin" ] || die "This only works on macOS"
[ -e "$APP" ] && die "$APP already exists; delete it or set APP_NAME to something else"

if [ "$(uname -m)" = "arm64" ] && ! pkgutil --pkg-info com.apple.pkg.RosettaUpdateAuto >/dev/null 2>&1; then
  step "Installing Rosetta 2"
  /usr/sbin/softwareupdate --install-rosetta --agree-to-license
fi

mkdir -p "$DEST_DIR" "$CACHE_DIR/Engines" "$CACHE_DIR/Template"

if [ ! -d "$CACHE_DIR/Template/$TEMPLATE.app" ]; then
  step "Downloading wrapper template $TEMPLATE"
  curl -fL --progress-bar -o "$CACHE_DIR/Template/$TEMPLATE.tar.xz" "$TEMPLATE_URL"
  tar -xf "$CACHE_DIR/Template/$TEMPLATE.tar.xz" -C "$CACHE_DIR/Template"
  rm "$CACHE_DIR/Template/$TEMPLATE.tar.xz"
fi

if [ ! -f "$CACHE_DIR/Engines/$ENGINE.tar.xz" ]; then
  step "Downloading Wine engine $ENGINE"
  curl -fL --progress-bar -o "$CACHE_DIR/Engines/$ENGINE.tar.xz.part" "$ENGINE_URL"
  mv "$CACHE_DIR/Engines/$ENGINE.tar.xz.part" "$CACHE_DIR/Engines/$ENGINE.tar.xz"
fi

step "Assembling $APP"
cp -R "$CACHE_DIR/Template/$TEMPLATE.app" "$APP"
tar -xf "$CACHE_DIR/Engines/$ENGINE.tar.xz" -C "$SUPPORT"
mv "$SUPPORT/wswine.bundle" "$SUPPORT/wine"
plutil -replace CFBundleName -string "$APP_NAME" "$PLIST"
plutil -replace CFBundleIdentifier -string "com.$(printf '%s' "$APP_NAME" | tr -cd '[:alnum:]').Sikarugir" "$PLIST"
# Otherwise Gatekeeper refuses to run the downloaded Wine binaries.
xattr -drs com.apple.quarantine "$APP" 2>/dev/null || true

step "Creating the Windows environment (takes a minute)"
"$LAUNCHER" WSS-wineprefixcreate
[ -d "$DRIVE_C/windows" ] || die "Wine prefix was not created"

step "Installing Windows Steam"
curl -fsSL -o "$DRIVE_C/SteamSetup.exe" "$STEAM_URL"
# The launcher is used instead of calling wine directly because it sets up
# the library paths the engine needs.
plutil -replace "Program Name and Path" -string "/SteamSetup.exe" "$PLIST"
plutil -replace "Program Flags" -string "/S" "$PLIST"
"$LAUNCHER"
for _ in $(seq 1 180); do
  [ -f "$STEAM_EXE" ] && break
  sleep 1
done
[ -f "$STEAM_EXE" ] || die "Steam did not install"
wait_for_wine_exit
rm -f "$DRIVE_C/SteamSetup.exe"

plutil -replace "Program Name and Path" -string "/Program Files (x86)/Steam/Steam.exe" "$PLIST"
plutil -replace "Program Flags" -string "" "$PLIST"

step "Done: $APP"
cat <<EOF
Open it to start Windows Steam. The first start updates Steam and can take
a minute or two before the sign-in window appears.

macOS may show an "App Update Required" notification about macOS 28.
That is the Rosetta deprecation warning and can be ignored.

Settings (renderer, Winetricks, ...): right-click the app, Show Package
Contents, then open Contents/Configure.app.
EOF

if [ -z "${NO_LAUNCH:-}" ]; then
  open "$APP"
fi
