#!/usr/bin/env bash
# Linux counterpart of tools/package.ps1: builds dist/ForeverButRetail-<Version>.zip with the base add-on
# (ForeverButRetail/) and every extension (ForeverButRetail_*/), without developer files.
# Same exclusions as package.ps1/deploy.ps1. Extra checks (exit != 0 on any problem):
#   - every extension TOC carries the suite version of ForeverButRetail.toc (AGENTS.md "Version")
#   - every file listed in a TOC exists in the package (case-sensitive, so it also holds on macOS clients)
#   - .pkgmeta move-folders lists exactly the shipped extensions (CurseForge/Wago packager)
#   - .pkgmeta ignore covers every tracked developer file that this script leaves out
# Usage: tools/package.sh [--check]   (--check: run all checks, but delete the zip afterwards)
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(pwd)

keep_zip=1
case "${1:-}" in
    --check) keep_zip=0 ;;
    "") ;;
    *) echo "Usage: $0 [--check]" >&2; exit 2 ;;
esac

errors=0
fail() { echo "FEHLER: $*" >&2; errors=$((errors + 1)); }

toc_version() { sed -n 's/^## Version:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$1" | tr -d '\r' | head -n1; }

version=$(toc_version ForeverButRetail.toc)
version=${version:-dev}

exclude_dirs=(blizzard-ui docs tools dist .git .claude .vscode)
exclude_files=('*.md' .gitignore .gitattributes .pkgmeta .luacheckrc local.config '*.ps1' .wip)

dist="$root/dist"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

# copy_addon <source dir> <name> [extra excluded dir ...]
copy_addon() {
    local from=$1 name=$2; shift 2
    local args=() d f
    # Excluded directories at any depth (like robocopy /XD in package.ps1).
    for d in "${exclude_dirs[@]}" "$@"; do args+=(-type d -name "$d" -prune -o); done
    for f in "${exclude_files[@]}"; do args+=(-name "$f" -prune -o); done
    mkdir -p "$stage/$name"
    (cd "$from" && find . -mindepth 1 "${args[@]}" -type f -print0) |
        while IFS= read -r -d '' file; do
            mkdir -p "$stage/$name/$(dirname "$file")"
            cp -p "$from/$file" "$stage/$name/$file"
        done
    echo "  $name"
}

echo "Paket $version:"
copy_addon "$root" ForeverButRetail Extensions
shipped_ext=()
for dir in Extensions/*/; do
    name=$(basename "$dir")
    if [ -e "$dir/.wip" ]; then
        echo "  übersprungen (in Arbeit): $name"
        continue
    fi
    copy_addon "$root/Extensions/$name" "$name"
    shipped_ext+=("$name")
done

# --- TOC checks: version and listed files -------------------------------------------------------
while IFS= read -r -d '' toc; do
    addon_dir=$(dirname "$toc")
    rel=${toc#"$stage"/}
    v=$(toc_version "$toc")
    [ "$v" = "$version" ] || fail "$rel: Version '${v:-fehlt}' weicht von $version ab."
    while IFS= read -r line; do
        line=${line%$'\r'}
        line=${line#"${line%%[![:space:]]*}"}
        line=${line%"${line##*[![:space:]]}"}
        case "$line" in ""|"#"*) continue ;; esac
        path=${line//\\//}
        [ -f "$addon_dir/$path" ] || fail "$rel: Datei '$line' fehlt im Paket."
    done < "$toc"
done < <(find "$stage" -name '*.toc' -print0)

# --- .pkgmeta checks ----------------------------------------------------------------------------
pkg_moves=$(sed -n 's#^[[:space:]]*ForeverButRetail/Extensions/\([^:]*\):.*#\1#p' .pkgmeta | sort)
want_moves=$(printf '%s\n' "${shipped_ext[@]}" | sort)
if [ "$pkg_moves" != "$want_moves" ]; then
    fail ".pkgmeta move-folders passt nicht zu Extensions/ (ohne .wip):"
    diff <(echo "$want_moves") <(echo "$pkg_moves") | sed -n 's/^</  fehlt in .pkgmeta:/p; s/^>/  überzählig in .pkgmeta:/p' >&2 || true
fi

# Lines of the ignore block ("  - path"), without the leading dash.
mapfile -t pkg_ignore < <(awk '/^ignore:/{on=1; next} /^[^[:space:]-]/{on=0} on && /^[[:space:]]*-/{sub(/^[[:space:]]*-[[:space:]]*/, ""); print}' .pkgmeta | tr -d '\r')
ignored_by_pkgmeta() {
    local file=$1 entry
    for entry in "${pkg_ignore[@]}"; do
        entry=${entry%/}
        [ "$file" = "$entry" ] && return 0
        case "$file" in "$entry"/*) return 0 ;; esac
    done
    return 1
}
# Files the BigWigs packager may ship (or drops by itself) even though package.sh leaves them out.
pkgmeta_allowed=(README.md CHANGELOG.md LICENSE Media/LICENSES.md .pkgmeta .gitignore .gitattributes)
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    while IFS= read -r file; do
        case "$file" in
            Extensions/*/*)
                ext=${file#Extensions/}; ext=${ext%%/*}
                # Work-in-progress extensions are not shipped by either packager path.
                [ -e "Extensions/$ext/.wip" ] && continue
                in_stage="$stage/$ext/${file#Extensions/"$ext"/}" ;;
            *)  in_stage="$stage/ForeverButRetail/$file" ;;
        esac
        [ -f "$in_stage" ] && continue
        case " ${pkgmeta_allowed[*]} " in *" $file "*) continue ;; esac
        ignored_by_pkgmeta "$file" || fail ".pkgmeta ignore fehlt für Entwicklerdatei '$file' (würde auf CurseForge/Wago mit ausgeliefert)."
    done < <(git ls-files)
fi

if [ "$errors" -gt 0 ]; then
    echo "$errors Fehler – kein Paket gebaut." >&2
    exit 1
fi

mkdir -p "$dist"
zip_path="$dist/ForeverButRetail-$version.zip"
rm -f "$zip_path"
(cd "$stage" && zip -qrX "$zip_path" .)
if [ "$keep_zip" -eq 1 ]; then
    echo "Fertig: dist/$(basename "$zip_path") ($(( $(stat -c %s "$zip_path") / 1024 )) KB, $(unzip -Z1 "$zip_path" | grep -vc '/$') Dateien)"
else
    rm -f "$zip_path"
    echo "Paket-Prüfung ok ($version, ${#shipped_ext[@]} Erweiterungen)."
fi
