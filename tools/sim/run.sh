#!/usr/bin/env bash
# Headless WoW simulator for ForeverButRetail: loads base + extensions like the client, plays the scenarios
# in tools/sim/scenarios and reports Lua errors, unknown API, taint/combat problems and failed checks.
# Exit code != 0 if any run fails.
#
#   tools/sim/run.sh              full matrix (all add-ons, /reload with saved data in deDE, every class,
#                                 every extension alone and every extension disabled, other UI add-ons as
#                                 dummies, simulator self-test)
#   tools/sim/run.sh --quick      only the full run
#   tools/sim/run.sh <sim args>   one run with these arguments, e.g. --scenario merchant --verbose --chat
set -uo pipefail
cd "$(dirname "$0")/../.."
SIM=tools/sim
if [ ! -f $SIM/.cache/framexml.lua ] || { [ -f blizzard-ui/version.txt ] && [ blizzard-ui/version.txt -nt $SIM/.cache/framexml.lua ]; }; then
    $SIM/gen/generate.sh --cache-only || exit 2
fi

FAIL=0
sim() {
    lua5.1 $SIM/sim.lua --strict "$@" || FAIL=1
}

if [ $# -gt 0 ] && [ "$1" != "--quick" ]; then
    sim "$@"
    exit $FAIL
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

sim --label "Alle Addons (enUS, Paladin, erster Login)" --save-sv "$TMP/sv.lua"
[ "${1:-}" = "--quick" ] && exit $FAIL

sim --label "Nach /reload (deDE, gespeicherte SavedVariables)" --locale deDE --sv "$TMP/sv.lua"
for class in WARRIOR HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID; do
    sim --label "Klasse $class" --class "$class"
done
for dir in Extensions/*/; do
    name="$(basename "$dir")"
    [ -f "$dir/.wip" ] && continue
    sim --label "Nur Basis + $name" --only "$name"
    sim --label "Alle ohne $name" --disable "$name"
done
# Other UI add-ons (Core/Compat.lua): empty dummies, only "is loaded" matters (scenario 01b_compat).
COMPAT=$SIM/fixtures/compat
sim --label "Mit ElvUI (Attrappe)" --extra $COMPAT/ElvUI
sim --label "Mit Bartender4 + Bagnon + TipTac (Attrappen)" --extra $COMPAT/Bartender4 --extra $COMPAT/Bagnon --extra $COMPAT/TipTac
# Minimap add-ons: SexyMap's dummy re-anchors the header buttons after login, none of our hooks may undo that.
sim --label "Mit SexyMap (Attrappe)" --extra $COMPAT/SexyMap
sim --label "Mit BasicMinimap (Attrappe)" --extra $COMPAT/BasicMinimap
# Popular add-ons that take over nothing we style (no part steps back); the Questie dummy also has its
# tracker frame, which TrackerAvoid must move clear of the right bars (scenario 01c_tracker).
sim --label "Mit Questie + Details! + WeakAuras (Attrappen)" --extra $COMPAT/Questie --extra $COMPAT/Details \
    --extra $COMPAT/WeakAuras

# Self-test of the simulator: the broken fixture add-on must produce each of these reports.
OUT="$(lua5.1 $SIM/sim.lua --extra $SIM/fixtures/ForeverButRetail_SimBroken --label "Selbsttest (absichtlich fehlerhaft)" 2>&1)"
STATUS=$?
MISSING=""
for expected in "setzt globale Variable LeakedGlobal" "überschreibt Blizzard-Global GameTooltip_Hide" \
    "GetBestMapForUnitTypo' (a nil value)" "ActionButton1:Hide() im Kampf" "ActionButton1:SetPoint() im Kampf" "ActionButton2:Hide() im Kampf" \
    "unknown event \"PLAYER_LOGIN_TYPO\"" "Datei aus der TOC fehlt"; do
    grep -qF "$expected" <<< "$OUT" || MISSING="$MISSING\n    - $expected"
done
if [ $STATUS -eq 0 ] || [ -n "$MISSING" ] || grep -q "NOT_A_REAL_EVENT" <<< "$OUT"; then
    echo "== Simulator-Selbsttest FEHLGESCHLAGEN (Exit $STATUS), nicht erkannt:$MISSING"
    FAIL=1
else
    echo "== Simulator-Selbsttest ok: alle absichtlichen Fehler erkannt"
fi

if [ $FAIL -eq 0 ]; then
    echo "SIMULATION OK"
else
    echo "SIMULATION FEHLGESCHLAGEN"
fi
exit $FAIL
