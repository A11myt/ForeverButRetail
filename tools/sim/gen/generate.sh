#!/usr/bin/env bash
# Regenerates the simulator data from the Blizzard UI source (wow-ui-source, branch forever):
#   tools/sim/data/api.lua          committed: documented API (C_*, global functions, events, enums, widgets)
#   tools/sim/.cache/framexml.lua   local cache (gitignored): globals/templates/frames of the Forever UI
# Usage: tools/sim/gen/generate.sh [--pull] [--cache-only]
#   --pull        update blizzard-ui first (git pull)
#   --cache-only  only rebuild the local cache (run.sh/lint.sh do this automatically when it is missing)
set -euo pipefail
cd "$(dirname "$0")/../../.."
SIM=tools/sim
PULL=0
CACHE_ONLY=0
for arg in "$@"; do
    case "$arg" in
        --pull) PULL=1 ;;
        --cache-only) CACHE_ONLY=1 ;;
        *) echo "unknown option $arg" >&2; exit 2 ;;
    esac
done

if [ ! -d blizzard-ui ]; then
    echo "blizzard-ui fehlt: klone wow-ui-source (Branch forever) ..." >&2
    git clone --quiet --depth 1 -b forever https://github.com/Gethe/wow-ui-source blizzard-ui
elif [ "$PULL" = 1 ]; then
    git -C blizzard-ui pull --quiet
fi

BUILD="$(cat blizzard-ui/version.txt)"
if [ "$CACHE_ONLY" = 0 ]; then
    lua5.1 $SIM/gen/api_docs.lua "$BUILD" blizzard-ui/Interface/AddOns/Blizzard_APIDocumentationGenerated/*.lua \
        > $SIM/data/api.lua.tmp
    mv $SIM/data/api.lua.tmp $SIM/data/api.lua
    echo "data/api.lua neu erzeugt (Client $BUILD)" >&2
fi
mkdir -p $SIM/.cache
python3 $SIM/gen/framexml.py blizzard-ui > $SIM/.cache/framexml.lua.tmp
mv $SIM/.cache/framexml.lua.tmp $SIM/.cache/framexml.lua
echo ".cache/framexml.lua neu erzeugt (Client $BUILD)" >&2
