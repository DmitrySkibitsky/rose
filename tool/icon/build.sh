#!/usr/bin/env bash
# Renders rosebase's icon layers (apps/rosebase/assets/icon/icon.svg) to
# build/icon/rosebase-<size>.png, and what the app uses: its icon (apps/rosebase/assets/app_icon.png),
# on its windows and in its header, and the icons of its Windows executable and its macOS app.
set -euo pipefail
cd "$(dirname "$0")/../.."

assets=apps/rosebase/assets
out=build/icon
mkdir -p "$out"
rsvg-convert -w 1024 -h 1024 "$assets/icon/icon.svg" -o "$out/rosebase-1024.png"
# Smaller sizes are downscaled from the full one: rsvg-convert would sample the leopard's
# 1024 px raster without filtering.
for size in 512 256 128 64 48 32 24 16; do
  magick "$out/rosebase-1024.png" -filter Lanczos -resize "${size}x${size}" "$out/rosebase-$size.png"
done
cp "$out/rosebase-256.png" "$assets/app_icon.png"
ico=apps/rosebase/windows/runner/resources/app_icon.ico
magick "$out"/rosebase-{256,128,64,48,32,24,16}.png "$ico"
iconset=apps/rosebase/macos/Runner/Assets.xcassets/AppIcon.appiconset
for size in 1024 512 256 128 64 32 16; do
  cp "$out/rosebase-$size.png" "$iconset/app_icon_$size.png"
done
echo "written $out/rosebase-{1024,512,256,128,64,48,32,24,16}.png, $assets/app_icon.png, $ico, $iconset"
