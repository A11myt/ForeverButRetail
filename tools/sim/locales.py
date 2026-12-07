#!/usr/bin/env python3
"""Locale check for the add-on code (Linux counterpart of the locale part of tools/lint.ps1).

Errors (exit 1): a key the code uses (L["X"], label/tooltip/format = "X", select entries { v, "X" })
is missing in enUS or deDE, a key is defined twice for the same language, an option row
(toggle/slider/select/button) has no tooltip.
Warnings (printed only; exit 1 with --strict): keys only in enUS, keys nobody uses.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKIP = ("blizzard-ui", ".git", "tools", "docs", "dist")

DEFINE = re.compile(r'\bL\["([^"]+)"\]\s*=[^=]')
USE = re.compile(r'\bL\["([^"]+)"\](?!\s*=[^=])')
FIELD = re.compile(r'\b(label|tooltip|format)\s*=\s*"([^"]+)"')
SELECT = re.compile(r'\{\s*[^{},]+,\s*"([A-Z][A-Za-z0-9]*_[A-Za-z0-9_]+)"\s*\}')
LITERAL = re.compile(r'"([A-Za-z][A-Za-z0-9_]*)"')
DE_SWITCH = re.compile(r'GetLocale\(\)\s*[~=]=\s*"deDE"')
# Option rows inside "options = { ... }": one table per line in this code base.
OPTION_ROW = re.compile(r'^\s*\{\s*(?:type\s*=\s*"(\w+)"\s*,\s*)?(?:key\s*=|label\s*=)')
NEEDS_TOOLTIP = {None, "toggle", "slider", "select", "button"}


def lua_files():
    for path in sorted(ROOT.rglob("*.lua")):
        rel = path.relative_to(ROOT)
        if rel.parts[0] in SKIP:
            continue
        yield rel, path.read_text(encoding="utf-8").splitlines()


def main():
    strict = "--strict" in sys.argv
    en, de, used, literals, literal_where = {}, {}, {}, set(), {}
    errors, warnings = [], []
    for rel, lines in lua_files():
        rel_s = rel.as_posix()
        is_locale = rel.parts[0] == "Locales" or rel.name == "Locales.lua"
        side = "de" if rel_s == "Locales/deDE.lua" else "en"
        in_long_comment = False
        option_row = None  # (start line, type, text) of an option table spanning lines
        options_depth = 0  # > 0 inside "options = { ... }"
        for number, line in enumerate(lines, 1):
            where = f"{rel_s}:{number}"
            if "--[[" in line:
                in_long_comment = True
            if in_long_comment:
                if "]]" in line:
                    in_long_comment = False
                continue
            code = re.sub(r"--.*$", "", line)
            if not is_locale or rel.name == "Locales.lua":
                if DE_SWITCH.search(code):
                    side = "de"
            for key in DEFINE.findall(code):
                table = de if side == "de" else en
                if key in table:
                    errors.append(f"{where}: Locale-Key '{key}' doppelt (zuerst {table[key]})")
                table[key] = where
            if is_locale:
                continue
            for literal in LITERAL.findall(code):
                literals.add(literal)
                literal_where.setdefault(literal, where)
            for key in USE.findall(code):
                used.setdefault(key, where)
            for _, key in FIELD.findall(code):
                used.setdefault(key, where)
            for key in SELECT.findall(code):
                used.setdefault(key, where)
            # Option rows: collect the table text until its braces close.
            if options_depth <= 0:
                if not re.search(r"\boptions\s*=\s*\{", code):
                    continue
                options_depth = 0
                code = code[re.search(r"\boptions\s*=\s*\{", code).end():]
                options_depth = 1
            if option_row is None:
                match = OPTION_ROW.match(code)
                if match:
                    option_row = [where, match.group(1), "", 0]
            if option_row is not None:
                option_row[2] += code
                option_row[3] += code.count("{") - code.count("}")
                if option_row[3] <= 0:
                    start, kind, text, _ = option_row
                    if kind in NEEDS_TOOLTIP and "label" in text and not re.search(r"\btooltip\s*=", text):
                        errors.append(f"{start}: Option ohne Hilfetext (tooltip)")
                    option_row = None
            elif options_depth > 0:
                options_depth += code.count("{") - code.count("}")

    # Keys passed as plain strings (RegisterSlashCommand(..., "Help_X"), { "Options_Base", ... }, LocaleOr):
    # a literal with a known locale prefix that is no key at all is most likely a missing key.
    prefixes_known = {k.split("_", 1)[0] for k in en if "_" in k}
    for literal, where in sorted(literal_where.items()):
        prefix = literal.split("_", 1)[0]
        if ("_" in literal and not literal.endswith("_") and prefix in prefixes_known
                and not literal.isupper()  # event or constant names (LFG_LIST_…), not locale keys
                and literal not in en and literal not in de and literal not in used
                and not any(k.startswith(literal) for k in en)):  # "Prefix_Role" .. role
            errors.append(f"{where}: '{literal}' sieht aus wie ein Locale-Key, fehlt aber in enUS und deDE")
    for key, where in sorted(used.items()):
        if key not in en:
            errors.append(f"{where}: Locale-Key '{key}' fehlt in enUS")
        elif key not in de:
            errors.append(f"{where}: Locale-Key '{key}' fehlt in deDE")
    for key in sorted(en):
        if key not in de:
            warnings.append(f"{en[key]}: Locale-Key '{key}' nur in enUS")
    prefixes = [p for p in literals if p.endswith("_")]
    for key in sorted(en):
        if key in literals or key in used or any(key.startswith(p) for p in prefixes):
            continue
        warnings.append(f"{en[key]}: Locale-Key '{key}' wird nirgends benutzt")

    for message in errors:
        print("FEHLER   " + message)
    for message in warnings:
        print("WARNUNG  " + message)
    print(f"Locale-Prüfung: {len(en)} Keys enUS, {len(de)} deDE, {len(used)} benutzt, "
          f"{len(errors)} Fehler, {len(warnings)} Warnungen")
    return 1 if errors or (strict and warnings) else 0


if __name__ == "__main__":
    sys.exit(main())
