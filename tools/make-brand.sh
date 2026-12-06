#!/usr/bin/env bash
# Renders the brand SVGs (docs/brand/*.svg) to PNG with headless Chromium and builds the in-game icon.
#   docs/brand/logo.png    512x512  (store icon, README)
#   docs/brand/banner.png  1280x320 (README header, store banner)
#   docs/brand/social-card.png 1200x630 (Open Graph/Discord preview of the landing page)
#   Media/Icon.tga         64x64, 32-bit uncompressed (TOC IconTexture)
# Needs: Node with the playwright package (PLAYWRIGHT_NODE_PATH or a node_modules that has it), ImageMagick.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
brand="$root/docs/brand"
pw_path=${PLAYWRIGHT_NODE_PATH:-}
if [ -z "$pw_path" ]; then
    for cand in "$root/node_modules" "$HOME/projects/kalas/node_modules" "$(npm root -g 2>/dev/null)"; do
        [ -d "$cand/playwright" ] && { pw_path=$cand; break; }
    done
fi
[ -n "$pw_path" ] || { echo "playwright nicht gefunden (PLAYWRIGHT_NODE_PATH setzen)" >&2; exit 1; }
command -v magick >/dev/null || { echo "ImageMagick (magick) fehlt" >&2; exit 1; }

NODE_PATH="$pw_path" node - "$brand" <<'JS'
const { chromium } = require('playwright');
const path = require('path');
const dir = process.argv[2];
(async () => {
  const browser = await chromium.launch();
  const jobs = [['logo.svg', 'logo.png', 256, 256, 2, true], ['banner.svg', 'banner.png', 1280, 320, 1, false],
                ['social-card.svg', 'social-card.png', 1200, 630, 1, false]];
  for (const [src, out, w, h, scale, transparent] of jobs) {
    const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: scale });
    await page.goto('file://' + path.join(dir, src));
    await page.screenshot({ path: path.join(dir, out), omitBackground: transparent });
  }
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
JS

# WoW reads uncompressed 32-bit TGA (power-of-two size, alpha kept, origin bottom-left like the other Media/ files).
magick "$brand/logo.png" -resize 64x64 -define tga:compression=none -compress none "PNG32:$brand/.icon64.png"
magick "$brand/.icon64.png" -compress none "$root/Media/Icon.tga"
rm -f "$brand/.icon64.png"
echo "Fertig: docs/brand/logo.png, banner.png, social-card.png, Media/Icon.tga"
