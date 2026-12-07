# Self-review checks for ForeverButRetail (see AGENTS.md, "Arbeitsweise für Agents" step 5).
# No Lua interpreter needed: text checks for the project's hard rules.
#   pwsh -File tools\lint.ps1            -> errors + warnings, exit code 1 on errors
#   pwsh -File tools\lint.ps1 -Quiet     -> errors only
param([switch]$Quiet)

$root = Split-Path -Parent $PSScriptRoot
$errors = [System.Collections.Generic.List[string]]::new()
$warnings = [System.Collections.Generic.List[string]]::new()

function Rel($path) { return $path.Substring($root.Length + 1) }

$luaFiles = Get-ChildItem -Path $root -Recurse -Include *.lua, *.toc, *.xml -File |
    Where-Object { $_.FullName -notmatch '\\(blizzard-ui|tools|\.git)\\' }

# Allowed globals (AGENTS.md "Code-Konventionen").
$allowedGlobals = @('ForeverButRetail', 'ForeverButRetailDB', 'ForeverButRetailCharDB')
$luaKeywords = @('and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'if', 'in',
    'local', 'nil', 'not', 'or', 'repeat', 'return', 'then', 'true', 'until', 'while', 'self')

$usedKeys = @{}
$enKeys = @{}
$deKeys = @{}
$literals = @{}

foreach ($file in $luaFiles) {
    $rel = Rel $file.FullName
    $lines = Get-Content -LiteralPath $file.FullName -Encoding UTF8
    if ($null -eq $lines) { continue }
    $lines = @($lines)

    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match "`t") { $errors.Add("${rel}:$($i + 1): Tab") }
    }
    if ($file.Extension -ne '.lua') { continue }

    # Invalid escapes in Lua strings ("Interface\Icons\x"): Lua 5.1 silently drops the backslash,
    # so the path breaks without an error. Comments are skipped.
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $code = $lines[$i] -replace '--.*$', ''
        foreach ($str in [regex]::Matches($code, '"(?:[^"\\]|\\.)*"')) {
            # Escapes pairwise from the left, so "\\M" (escaped backslash + M) is fine.
            $bad = [regex]::Matches($str.Value, '\\(.)') | Where-Object { $_.Groups[1].Value -cnotmatch '[\\"''abfnrtv0-9]' }
            if ($bad) {
                $errors.Add("${rel}:$($i + 1): ungültiges Escape in String $($str.Value) (Pfade brauchen \\)")
            }
        }
    }

    # Header
    $isExtension = $rel -like 'Extensions\*'
    $first = ($lines | Where-Object { $_.Trim() -ne '' } | Select-Object -First 1)
    if ($isExtension) {
        if ($first -ne 'local addonName = ...') { $errors.Add("${rel}:1: Kopf muss 'local addonName = ...' sein") }
        if (-not ($lines -match '^local ns = ForeverButRetail\s*$')) { $errors.Add("${rel}: 'local ns = ForeverButRetail' fehlt") }
    } elseif ($first -ne 'local addonName, ns = ...') {
        $errors.Add("${rel}:1: Kopf muss 'local addonName, ns = ...' sein")
    }

    # Names declared local anywhere in the file (rough, but enough to catch forgotten 'local').
    $text = $lines -join "`n"
    $declared = @{}
    foreach ($m in [regex]::Matches($text, '\blocal\s+function\s+([A-Za-z_]\w*)')) { $declared[$m.Groups[1].Value] = $true }
    foreach ($m in [regex]::Matches($text, '\blocal[ \t]+([A-Za-z_][\w \t,]*)')) {
        foreach ($n in ($m.Groups[1].Value -split ',')) { $declared[$n.Trim()] = $true }
    }
    foreach ($m in [regex]::Matches($text, '\bfunction\b[^(\n]*\(([^)]*)\)')) {
        foreach ($n in ($m.Groups[1].Value -split ',')) { $declared[$n.Trim()] = $true }
    }
    foreach ($m in [regex]::Matches($text, '\bfor[ \t]+([A-Za-z_][\w \t,]*?)[ \t]+(in|=)')) {
        foreach ($n in ($m.Groups[1].Value -split ',')) { $declared[$n.Trim()] = $true }
    }

    $inLongComment = $false
    $braceDepth = 0
    $localeSide = if ($rel -eq 'Locales\enUS.lua') { 'en' } elseif ($rel -eq 'Locales\deDE.lua') { 'de' } else { 'en' }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($line -match '--\[\[') { $inLongComment = $true }
        if ($inLongComment) { if ($line -match '\]\]') { $inLongComment = $false }; continue }
        $code = ($line -replace '--.*$', '')
        $code = ($code -replace '"(\\.|[^"\\])*"', '""') -replace "'(\\.|[^'\\])*'", "''"
        # Inside a table constructor "key = value" is a field, not a global.
        $depthBefore = $braceDepth
        $braceDepth += ([regex]::Matches($code, '\{')).Count - ([regex]::Matches($code, '\}')).Count

        # Global function definitions: "function Name(" without "." or ":".
        if ($code -match '^\s*function\s+([A-Za-z_]\w*)\s*\(') {
            $name = $Matches[1]
            if ($allowedGlobals -notcontains $name) { $errors.Add("${rel}:$($i + 1): globale Funktion '$name'") }
        }
        # Assignments to plain names that were never declared local.
        elseif ($depthBefore -le 0 -and $code -match '^\s*([A-Za-z_]\w*)\s*=[^=]') {
            $name = $Matches[1]
            if (-not $declared[$name] -and $allowedGlobals -notcontains $name -and $luaKeywords -notcontains $name -and
                $name -notmatch '^SLASH_') {
                $errors.Add("${rel}:$($i + 1): mögliche Globale '$name'")
            }
        }

        # Locale keys
        if ($rel -notlike 'Locales\*' -and $line -match 'GetLocale\(\)\s*[~=]=\s*"deDE"') { $localeSide = 'de' }
        foreach ($m in [regex]::Matches($line, '\bL\["([^"]+)"\]\s*=[^=]')) {
            $side = if ($localeSide -eq 'de') { $deKeys } else { $enKeys }
            $key = $m.Groups[1].Value
            if ($side[$key]) { $errors.Add("${rel}:$($i + 1): Locale-Key '$key' doppelt (zuerst $($side[$key]))") }
            $side[$key] = "${rel}:$($i + 1)"
        }
        # String literals of code files: a locale key nobody names (also not via a "Prefix_" .. x
        # concatenation) is unused.
        if ($rel -notlike 'Locales\*' -and $rel -notlike '*\Locales.lua') {
            foreach ($m in [regex]::Matches($line, '"([A-Za-z][A-Za-z0-9_]*)"')) { $literals[$m.Groups[1].Value] = $true }
        }
        foreach ($m in [regex]::Matches($line, '\bL\["([^"]+)"\](?!\s*=[^=])')) {
            $usedKeys[$m.Groups[1].Value] = "${rel}:$($i + 1)"
        }
        foreach ($m in [regex]::Matches($line, '\b(label|tooltip)\s*=\s*"([^"]+)"')) {
            $usedKeys[$m.Groups[2].Value] = "${rel}:$($i + 1)"
        }
        # Select entries { value, "Locale_Key" } (option "values" lists).
        foreach ($m in [regex]::Matches($line, '\{\s*[^{},]+,\s*"([A-Z][A-Za-z0-9]*_[A-Za-z0-9_]+)"\s*\}')) {
            $usedKeys[$m.Groups[1].Value] = "${rel}:$($i + 1)"
        }
    }
}

foreach ($key in $usedKeys.Keys) {
    if (-not $enKeys[$key]) { $errors.Add("$($usedKeys[$key]): Locale-Key '$key' fehlt in enUS") }
    elseif (-not $deKeys[$key]) { $warnings.Add("$($usedKeys[$key]): Locale-Key '$key' fehlt in deDE") }
}
foreach ($key in $enKeys.Keys) {
    if (-not $deKeys[$key]) { $warnings.Add("Locale-Key '$key' nur in enUS") }
}
$prefixes = @($literals.PSBase.Keys | Where-Object { $_.EndsWith('_') })
foreach ($key in $enKeys.Keys) {
    if ($literals[$key]) { continue }
    if ($prefixes | Where-Object { $key.StartsWith($_) }) { continue }
    $warnings.Add("$($enKeys[$key]): Locale-Key '$key' wird nirgends benutzt")
}

# TOC entries must point to existing files.
Get-ChildItem -Path $root -Recurse -Filter *.toc -File |
    Where-Object { $_.FullName -notmatch '\\(blizzard-ui|tools|\.git)\\' } | ForEach-Object {
        $toc = $_
        Get-Content -LiteralPath $toc.FullName | ForEach-Object {
            $entry = $_.Trim()
            if ($entry -ne '' -and -not $entry.StartsWith('#')) {
                if (-not (Test-Path -LiteralPath (Join-Path $toc.DirectoryName $entry))) {
                    $errors.Add("$(Rel $toc.FullName): Datei fehlt: $entry")
                }
            }
        }
    }

# Lua syntax (tools/lua-syntax.js, needs node; skipped with a hint when node is missing).
# Catches e.g. a straight quote closing a German string too early ("„Aktual." drücken").
if (Get-Command node -ErrorAction SilentlyContinue) {
    $syntaxOut = & node (Join-Path $PSScriptRoot 'lua-syntax.js') @($luaFiles | Where-Object { $_.Extension -eq '.lua' } | ForEach-Object { $_.FullName })
    foreach ($s in $syntaxOut) {
        if ($s) { $errors.Add("Syntax: " + $s.Replace("$root\", '')) }
    }
} else {
    $warnings.Add("node fehlt: Lua-Syntaxprüfung übersprungen")
}

foreach ($e in $errors) { Write-Host "FEHLER  $e" -ForegroundColor Red }
if (-not $Quiet) { foreach ($w in $warnings) { Write-Host "Hinweis $w" -ForegroundColor Yellow } }
Write-Host ("lint: {0} Fehler, {1} Hinweise, {2} Dateien" -f $errors.Count, $warnings.Count, $luaFiles.Count)
if ($errors.Count -gt 0) { exit 1 }
