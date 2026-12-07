# Kopiert die auslieferbaren Addon-Dateien in den Forever-AddOns-Ordner:
# - die Basis (Projekt-Wurzel, ohne Extensions/) nach AddOns\ForeverButRetail
# - jede Erweiterung Extensions\<Name> nach AddOns\<Name>
# Nötig, weil der Forever-Client einen per Junction verlinkten Addon-Ordner nicht erkennt.
# Aufruf: pwsh -File tools\deploy.ps1   (danach ingame /reload; bei neuen Dateien/Addons Neustart)
param(
    [string]$AddOns = "",
    [switch]$SkipLint
)
. "$PSScriptRoot\Config.ps1"
if (-not $AddOns) { $AddOns = Join-Path $ForeverRoot "Interface\AddOns" }

$source = Split-Path $PSScriptRoot -Parent

# Self-review first (AGENTS.md step 5): rule violations never reach the game.
if (-not $SkipLint) {
    pwsh -File (Join-Path $PSScriptRoot "lint.ps1") -Quiet
    if ($LASTEXITCODE -ne 0) {
        throw "lint.ps1 hat Fehler gefunden – nicht deployt (Notfall: -SkipLint)."
    }
}

function Copy-Addon([string]$from, [string]$name, [string[]]$extraExcludeDirs) {
    $target = Join-Path $AddOns $name
    $item = Get-Item $target -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType) {
        throw "$target ist ein Link ($($item.LinkType)). Erst mit 'cmd /c rmdir `"$target`"' entfernen."
    }
    # /MIR spiegelt und entfernt im Ziel gelöschte Dateien; Referenz- und Doku-Ordner bleiben draußen.
    $excludeDirs = @("blizzard-ui", "docs", "tools", "dist", ".git", ".github", ".claude", ".vscode") + $extraExcludeDirs
    robocopy $from $target /MIR /NJH /NJS /NDL /NP /XD $excludeDirs /XF *.md .gitignore .gitattributes .pkgmeta .luacheckrc | Out-Host
    if ($LASTEXITCODE -ge 8) {
        throw "robocopy fehlgeschlagen für $name (Exit-Code $LASTEXITCODE)"
    }
    Write-Host "Deploy: $name"
}

Copy-Addon $source "ForeverButRetail" @("Extensions")
# Extensions still being written (marker file .wip) are not deployed – a half-finished addon
# would load in the game.
Get-ChildItem (Join-Path $source "Extensions") -Directory | ForEach-Object {
    if (Test-Path (Join-Path $_.FullName ".wip")) {
        Write-Host "Übersprungen (in Arbeit): $($_.Name)"
    } else {
        Copy-Addon $_.FullName $_.Name @()
    }
}
exit 0
