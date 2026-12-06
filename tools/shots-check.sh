#!/usr/bin/env bash
# Checks docs/screenshots against the shotlist (tools/shotlist.tsv): missing files, not PNG, wider than 1600 px.
#   tools/shots-check.sh [--stories <dir>]   --stories also builds 1080x1920 story images (tools/make-story.sh)
# Exit 0 = all present and ok, 1 = something missing or wrong. Not shipped (.pkgmeta: tools).
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
dir="$root/docs/screenshots"
stories=""
[ "${1:-}" = "--stories" ] && stories=${2:?usage: tools/shots-check.sh --stories <dir>}
command -v magick >/dev/null || { echo "ImageMagick (magick) fehlt" >&2; exit 1; }
missing=0; bad=0; ok=0
while IFS=$'\t' read -r file motif _; do
    case "$file" in ''|'#'*) continue ;; esac
    path="$dir/$file"
    if [ ! -f "$path" ]; then
        echo "fehlt   $file  ($motif)"; missing=$((missing + 1)); continue
    fi
    read -r fmt width height < <(magick identify -format '%m %w %h\n' "$path" 2>/dev/null | head -1) || fmt=""
    if [ "$fmt" != "PNG" ]; then
        echo "kaputt  $file  (kein PNG)"; bad=$((bad + 1)); continue
    fi
    if [ "$width" -gt 1600 ]; then
        echo "zu breit $file  (${width}x${height}, max. 1600 – zuschneiden)"; bad=$((bad + 1)); continue
    fi
    echo "ok      $file  (${width}x${height})"; ok=$((ok + 1))
    if [ -n "$stories" ]; then
        "$root/tools/make-story.sh" "$path" "$motif" "ForeverButRetail · WoW Forever add-on" \
            "$stories/story-${file%.png}.png" >/dev/null
    fi
done < "$root/tools/shotlist.tsv"
[ -f "$dir/01-bars-before.png" ] && echo "Hinweis: 01-bars-before.png noch zusammensetzen und löschen"
echo "Screenshots: $ok ok, $missing fehlen, $bad fehlerhaft"
[ "$missing" -eq 0 ] && [ "$bad" -eq 0 ]
