#!/usr/bin/env bash
# Fehlerprotokoll (/fbr report) aus den SavedVariables als Markdown – ohne Spiel.
#   tools/read-report.sh <WTF/Account/<Konto>/SavedVariables/ForeverButRetail.lua> [ausgabe.md]
# Die SavedVariables-Datei wird nur als Daten gelesen (leere Lua-Umgebung). Ohne Ausgabedatei: stdout.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ $# -lt 1 || ! -f "$1" ]]; then
    echo "Aufruf: $0 <ForeverButRetail.lua> [ausgabe.md]" >&2
    exit 2
fi
if [[ $# -ge 2 ]]; then
    lua5.1 "$ROOT/tools/testsession/errors.lua" "$1" > "$2"
    echo "Fehlerprotokoll: $2"
else
    lua5.1 "$ROOT/tools/testsession/errors.lua" "$1"
fi
