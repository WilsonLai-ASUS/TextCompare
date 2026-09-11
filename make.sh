#!/bin/bash
#
# Builds TextCompare.app (Release) and packages it into a signed-or-not
# .pkg installer that drops the app into /Applications.
#
# Usage:
#   ./make.sh                     # build + package, ad-hoc app signing, unsigned pkg
#   APP_SIGN_IDENTITY="Developer ID Application: ..." \
#   PKG_SIGN_IDENTITY="Developer ID Installer: ..." \
#     ./make.sh                   # proper Developer ID signing for distribution
#   APP_VERSION=1.1 ./make.sh     # override the version baked into the pkg filename
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

PROJECT="TextCompare.xcodeproj"
SCHEME="TextCompare"
CONFIGURATION="${CONFIGURATION:-Release}"
BUNDLE_ID="com.asus.textcompare"
INSTALL_LOCATION="/Applications"

BUILD_DIR="$SCRIPT_DIR/build"
DIST_DIR="$SCRIPT_DIR/dist"

# "-" (the default) ad-hoc signs, which is enough to run locally without an
# Apple Developer account. Gatekeeper will still flag an ad-hoc-signed app
# as being from an "unidentified developer" on another Mac — pass a real
# "Developer ID Application: ..." identity here if you need it to open
# cleanly on machines other than this one.
APP_SIGN_IDENTITY="${APP_SIGN_IDENTITY:--}"
# Left unset by default: pkgbuild produces an unsigned .pkg, which installs
# fine locally (right-click > Open, or Gatekeeper override) but Installer.app
# will warn about it if downloaded from elsewhere. Pass a "Developer ID
# Installer: ..." identity to sign it for real distribution.
PKG_SIGN_IDENTITY="${PKG_SIGN_IDENTITY:-}"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$1"; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$1" >&2; exit 1; }

command -v xcodebuild >/dev/null 2>&1 || die "xcodebuild not found (install Xcode / Command Line Tools)."
command -v pkgbuild   >/dev/null 2>&1 || die "pkgbuild not found (should ship with macOS)."

if [ -f project.yml ]; then
  if command -v xcodegen >/dev/null 2>&1; then
    log "Regenerating $PROJECT from project.yml"
    xcodegen generate
  elif [ ! -d "$PROJECT" ]; then
    die "xcodegen not found and $PROJECT doesn't exist yet. Install xcodegen (brew install xcodegen) or generate the project once."
  else
    log "xcodegen not found — reusing existing $PROJECT as-is"
  fi
fi

[ -d "$PROJECT" ] || die "$PROJECT not found."

log "Cleaning previous build/dist output"
rm -rf "$BUILD_DIR" "$DIST_DIR"
mkdir -p "$DIST_DIR"

log "Building $SCHEME ($CONFIGURATION)"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -derivedDataPath "$BUILD_DIR" \
  -destination 'platform=macOS' \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$APP_SIGN_IDENTITY" \
  DEVELOPMENT_TEAM="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=YES \
  clean build

APP_PATH="$BUILD_DIR/Build/Products/$CONFIGURATION/TextCompare.app"
[ -d "$APP_PATH" ] || die "Build succeeded but $APP_PATH is missing — check xcodebuild output above."

VERSION="${APP_VERSION:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Contents/Info.plist")}"
PKG_PATH="$DIST_DIR/TextCompare-$VERSION.pkg"

# pkgbuild components are "relocatable" by default: if Launch Services
# already knows about a bundle with this identifier anywhere on disk (e.g.
# a dev build you ran with `open`/Xcode), the installer silently installs
# *there* instead of at --install-location. Force a plain, non-relocatable
# install so it always lands in /Applications.
STAGE_DIR="$BUILD_DIR/pkg-root"
rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"
cp -R "$APP_PATH" "$STAGE_DIR/"

COMPONENT_PLIST="$BUILD_DIR/component.plist"
pkgbuild --analyze --root "$STAGE_DIR" "$COMPONENT_PLIST"
/usr/libexec/PlistBuddy -c "Set :0:BundleIsRelocatable false" "$COMPONENT_PLIST"

log "Packaging $APP_PATH -> $PKG_PATH (version $VERSION)"
PKGBUILD_ARGS=(
  --root "$STAGE_DIR"
  --component-plist "$COMPONENT_PLIST"
  --identifier "$BUNDLE_ID"
  --version "$VERSION"
  --install-location "$INSTALL_LOCATION"
)
if [ -n "$PKG_SIGN_IDENTITY" ]; then
  PKGBUILD_ARGS+=(--sign "$PKG_SIGN_IDENTITY")
fi
pkgbuild "${PKGBUILD_ARGS[@]}" "$PKG_PATH"

log "Done: $PKG_PATH"
