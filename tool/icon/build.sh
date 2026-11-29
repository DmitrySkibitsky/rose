#!/usr/bin/env bash
# Renders the icon layers (assets/icon/icon.svg) to build/icon/rosebase-<size>.png, and what the
# app uses: its window icon (assets/app_icon.png) and the close-up in its header
# (assets/app_mark.png).
set -euo pipefail
cd "$(dirname "$0")/../.."

out=build/icon
mkdir -p "$out"
rsvg-convert -w 1024 -h 1024 assets/icon/icon.svg -o "$out/rosebase-1024.png"
# Smaller sizes are downscaled from the full one: rsvg-convert would sample the leopard's
# 1024 px raster without filtering.
for size in 512 256 128 64 48 32 24 16; do
  magick "$out/rosebase-1024.png" -filter Lanczos -resize "${size}x${size}" "$out/rosebase-$size.png"
done
cp "$out/rosebase-256.png" assets/app_icon.png
# The leopard's left ear and eye, in icon px: check it after importing another leopard.
magick assets/icon/leopard.png -crop 264x301+253+141 +repage assets/app_mark.png
echo "written $out/rosebase-{1024,512,256,128,64,48,32,24,16}.png, assets/app_icon.png, assets/app_mark.png"
