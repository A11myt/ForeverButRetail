#!/usr/bin/env bash
# Builds a 1080x1920 story image (Instagram/TikTok) from a screenshot with the template docs/brand/story.html.
#   tools/make-story.sh <screenshot.png|-> "<headline>" "<subline>" <out.png> ["<label top>"]
# "-" as screenshot renders the empty template with a placeholder. Not shipped (.pkgmeta: tools).
# Needs: Node with the playwright package (same lookup as tools/make-brand.sh).
set -euo pipefail
[ $# -ge 4 ] || { sed -n '2,5p' "$0" >&2; exit 2; }
shot=$1; title=$2; sub=$3; out=$4; tag=${5:-}
root=$(cd "$(dirname "$0")/.." && pwd)
pw_path=${PLAYWRIGHT_NODE_PATH:-}
if [ -z "$pw_path" ]; then
    for cand in "$root/node_modules" "$HOME/projects/kalas/node_modules" "$(npm root -g 2>/dev/null)"; do
        [ -d "$cand/playwright" ] && { pw_path=$cand; break; }
    done
fi
[ -n "$pw_path" ] || { echo "playwright nicht gefunden (PLAYWRIGHT_NODE_PATH setzen)" >&2; exit 1; }
if [ "$shot" != "-" ]; then
    [ -f "$shot" ] || { echo "Screenshot fehlt: $shot" >&2; exit 1; }
    shot=$(cd "$(dirname "$shot")" && pwd)/$(basename "$shot")
fi
mkdir -p "$(dirname "$out")"
NODE_PATH="$pw_path" node - "$root/docs/brand/story.html" "$shot" "$title" "$sub" "$tag" "$out" <<'JS'
const { chromium } = require('playwright');
const { pathToFileURL } = require('url');
const [tpl, shot, title, sub, tag, out] = process.argv.slice(2);
(async () => {
  const q = new URLSearchParams({ title, sub });
  if (tag) q.set('tag', tag);
  if (shot !== '-') q.set('shot', pathToFileURL(shot).href);
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
  await page.goto(pathToFileURL(tpl).href + '?' + q.toString());
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => Promise.all(Array.from(document.images).map(i => i.decode().catch(() => {}))));
  await page.screenshot({ path: out });
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
JS
echo "Fertig: $out"
