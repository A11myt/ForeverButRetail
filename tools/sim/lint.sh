#!/usr/bin/env bash
# luacheck over the add-on code (config: .luacheckrc, WoW globals from the generated simulator data).
# Exit code != 0 on warnings or errors. Extra arguments go to luacheck (e.g. a single file).
set -uo pipefail
cd "$(dirname "$0")/../.."
if [ ! -f tools/sim/.cache/framexml.lua ]; then
    tools/sim/gen/generate.sh --cache-only || exit 2
fi
if [ $# -gt 0 ]; then
    luacheck --formatter plain "$@"
else
    luacheck --formatter plain .
fi
