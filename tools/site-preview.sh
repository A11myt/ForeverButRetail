#!/usr/bin/env bash
# Renders the landing-page draft (docs/site/index.html) as desktop and phone screenshots with Playwright's Chromium.
#   tools/site-preview.sh <output-dir>
# Uses a local HTTP server (file:// would block the screenshot lookups in some browsers). Not shipped (.pkgmeta: tools).
set -euo pipefail
out="${1:?usage: tools/site-preview.sh <output-dir>}"
root="$(cd "$(dirname "$0")/.." && pwd)"
port="${SITE_PORT:-4199}"
# Pin to the version whose Chromium is installed (~/.cache/ms-playwright); override with PLAYWRIGHT_VERSION.
pw="${PLAYWRIGHT_VERSION:-1.65.2}"
mkdir -p "$out"
python3 -m http.server "$port" --bind 127.0.0.1 -d "$root/docs" >/dev/null 2>&1 &
server=$!
trap 'kill $server 2>/dev/null || true' EXIT
for _ in $(seq 50); do curl -sf "http://127.0.0.1:$port/site/" >/dev/null && break; sleep 0.1; done
url="http://127.0.0.1:$port/site/"
npx -y "playwright@$pw" screenshot --full-page --wait-for-timeout=500 --viewport-size=1280,800 "$url" "$out/site-desktop.png"
npx -y "playwright@$pw" screenshot --full-page --wait-for-timeout=500 --browser=chromium --device="Pixel 7" "$url" "$out/site-phone.png"
echo "Wrote $out/site-desktop.png and $out/site-phone.png"
