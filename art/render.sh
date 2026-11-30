#!/bin/bash
# Regenerates the files derived from the artwork in this folder:
#
#   icon.svg            ->  ../packaging/MouseMap.icns    the app icon
#                           ../packaging/background.png   installer and uninstaller windows
#   wordmark.svg        ->  logo.svg, logo-on-dark.svg    the README title, text as outlines
#   social-preview.svg  ->  social-preview.png            GitHub social preview (uploaded by hand)
#
# The results are committed, so build.sh doesn't need this. Run it after
# changing an SVG. Needs rsvg-convert (brew install librsvg).
set -euo pipefail
cd "$(dirname "$0")"

command -v rsvg-convert >/dev/null || { echo "render.sh: rsvg-convert not found (brew install librsvg)" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
iconset=$tmp/MouseMap.iconset
mkdir "$iconset"
for size in 16 32 128 256 512; do
    rsvg-convert -w "$size" -h "$size" icon.svg -o "$iconset/icon_${size}x${size}.png"
    rsvg-convert -w "$((size * 2))" -h "$((size * 2))" icon.svg -o "$iconset/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$iconset" -o ../packaging/MouseMap.icns

# 160 points square at 2x: Installer draws it unscaled in the bottom left corner.
rsvg-convert -w 320 -h 320 icon.svg -o ../packaging/background.png
sips -s dpiWidth 144 -s dpiHeight 144 ../packaging/background.png >/dev/null

# As outlines the name looks the same whatever fonts the reader has.
rsvg-convert -f svg wordmark.svg -o logo.svg
sed 's/#1F2328/#F0F6FC/' wordmark.svg | rsvg-convert -f svg -o logo-on-dark.svg

rsvg-convert -w 1280 -h 640 social-preview.svg -o social-preview.png
ls -lh ../packaging/MouseMap.icns ../packaging/background.png social-preview.png
