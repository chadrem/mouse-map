#!/bin/bash
# Builds MouseMap.app and its installer and uninstaller packages into build/.
#
#   ./build.sh              build/MouseMap-X.Y.pkg and build/Uninstall-MouseMap.pkg
#   ./build.sh --notarize   the same, then notarized by Apple and stapled
#
# The version comes from Info.plist. With a "Developer ID Application" and a
# "Developer ID Installer" certificate in the keychain, the app and the
# packages are signed with them. Without, the app is signed ad hoc and the
# packages are unsigned: fine on the Mac that built them, not for sharing.
#
# --notarize needs both certificates and a notarytool keychain profile, named
# in NOTARY_PROFILE (xcrun notarytool store-credentials NAME).
set -euo pipefail
cd "$(dirname "$0")"

die() { echo "build.sh: $*" >&2; exit 1; }

NOTARIZE=0
case "${1:-}" in
    "") ;;
    --notarize) NOTARIZE=1 ;;
    *) die "usage: ./build.sh [--notarize]" ;;
esac

BUNDLE_ID=com.remesch.mousemap
MIN_MACOS=13.0
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)

BUILD=build
ROOT=$BUILD/root
APP=$ROOT/Applications/MouseMap.app
PKG=$BUILD/MouseMap-$VERSION.pkg
UNINSTALL_PKG=$BUILD/Uninstall-MouseMap.pkg

# The first identity in the keychain whose name starts with $1, or nothing.
identity() {
    security find-identity -v 2>/dev/null | sed -n "s/^ *[0-9]*) [0-9A-F]* \"\\($1[^\"]*\\)\".*/\\1/p" | head -1
}
APP_IDENTITY=$(identity "Developer ID Application: ")
INSTALLER_IDENTITY=$(identity "Developer ID Installer: ")
if [ "$NOTARIZE" = 1 ]; then
    [ -n "$APP_IDENTITY" ] && [ -n "$INSTALLER_IDENTITY" ] || die "--notarize needs both Developer ID certificates"
    [ -n "${NOTARY_PROFILE:-}" ] || die "--notarize needs NOTARY_PROFILE, a notarytool keychain profile"
fi

rm -rf "$BUILD"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ROOT/Library/LaunchAgents"

echo "== building MouseMap $VERSION (arm64 and x86_64)"
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos$MIN_MACOS" MouseMap.swift -o "$BUILD/MouseMap-$arch"
done
lipo -create "$BUILD/MouseMap-arm64" "$BUILD/MouseMap-x86_64" -output "$APP/Contents/MacOS/MouseMap"
cp Info.plist "$APP/Contents/Info.plist"
# The icon and the installer background are made from art/ by art/render.sh.
cp packaging/MouseMap.icns "$APP/Contents/Resources/"
cp "packaging/$BUNDLE_ID.plist" "$ROOT/Library/LaunchAgents/"
plutil -lint "$APP/Contents/Info.plist" "$ROOT/Library/LaunchAgents/$BUNDLE_ID.plist" >/dev/null

echo "== signing"
xattr -cr "$ROOT"
if [ -n "$APP_IDENTITY" ]; then
    # The hardened runtime and a secure timestamp: notarization needs both.
    codesign --force --options runtime --timestamp --sign "$APP_IDENTITY" "$APP"
else
    echo "   no Developer ID Application certificate: signing ad hoc"
    codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"

# Turns one component package ($1) into a product package ($4), the kind with
# welcome and conclusion pages and the icon as its background, from a distribution template ($2) and its
# pages ($3); signed when there is an installer certificate.
product() {
    local component=$1 template=$2 pages=$3 out=$4 work
    work=$BUILD/$(basename "$out" .pkg)-product
    mkdir -p "$work/resources"
    sed "s/@VERSION@/$VERSION/g" "$template" > "$work/Distribution.xml"
    for page in "$pages"/*.html; do
        sed "s/@VERSION@/$VERSION/g" "$page" > "$work/resources/$(basename "$page")"
    done
    cp packaging/background.png "$work/resources/"
    productbuild --quiet --distribution "$work/Distribution.xml" --resources "$work/resources" \
        --package-path "$(dirname "$component")" "$work/unsigned.pkg"
    if [ -n "$INSTALLER_IDENTITY" ]; then
        productsign --timestamp --sign "$INSTALLER_IDENTITY" "$work/unsigned.pkg" "$out" >/dev/null
    else
        echo "   no Developer ID Installer certificate: $(basename "$out") is unsigned"
        cp "$work/unsigned.pkg" "$out"
    fi
}

echo "== packaging"
# Not relocatable: otherwise Installer updates whichever copy of the app it
# finds on the disk (the one in build/, say) and leaves /Applications alone.
# Not version checked: installing an older version over a newer one works.
pkgbuild --quiet --analyze --root "$ROOT" "$BUILD/component.plist"
for key in BundleIsRelocatable BundleIsVersionChecked; do
    # Which keys --analyze writes depends on the macOS version.
    /usr/libexec/PlistBuddy -c "Set :0:$key false" "$BUILD/component.plist" 2>/dev/null ||
        /usr/libexec/PlistBuddy -c "Add :0:$key bool false" "$BUILD/component.plist"
done
mkdir -p "$BUILD/components/install" "$BUILD/components/uninstall"
COPYFILE_DISABLE=1 pkgbuild --quiet --root "$ROOT" --component-plist "$BUILD/component.plist" \
    --install-location / --ownership recommended --scripts packaging/scripts \
    --identifier "$BUNDLE_ID.pkg" --version "$VERSION" "$BUILD/components/install/app.pkg"
pkgbuild --quiet --nopayload --scripts packaging/uninstall/scripts \
    --identifier "$BUNDLE_ID.uninstall.pkg" --version "$VERSION" "$BUILD/components/uninstall/uninstall.pkg"
product "$BUILD/components/install/app.pkg" packaging/Distribution.xml.in packaging/resources "$PKG"
product "$BUILD/components/uninstall/uninstall.pkg" packaging/uninstall/Distribution.xml.in \
    packaging/uninstall/resources "$UNINSTALL_PKG"

if [ "$NOTARIZE" = 1 ]; then
    for pkg in "$PKG" "$UNINSTALL_PKG"; do
        echo "== notarizing $(basename "$pkg") (usually a few minutes)"
        xcrun notarytool submit "$pkg" --keychain-profile "$NOTARY_PROFILE" --wait
        xcrun stapler staple "$pkg"
        spctl -a -vv -t install "$pkg"
    done
fi

echo "== done"
ls -lh "$PKG" "$UNINSTALL_PKG"
