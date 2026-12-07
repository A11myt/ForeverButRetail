# Baut das Release-Paket: dist\ForeverButRetail-<Version>.zip mit der Basis (ForeverButRetail\) und allen
# Erweiterungen (ForeverButRetail_*\) – ohne Entwicklerdateien (docs, tools inkl. tools/sim, blizzard-ui, *.md, .luacheckrc, Git).
# Spieler entpacken die Zip einfach nach World of Warcraft\_forever_\Interface\AddOns.
# Aufruf: pwsh -File tools\package.ps1
param(
    [switch]$SkipLint
)

$root = Split-Path $PSScriptRoot -Parent
$dist = Join-Path $root "dist"

if (-not $SkipLint) {
    pwsh -File (Join-Path $PSScriptRoot "lint.ps1") -Quiet
    if ($LASTEXITCODE -ne 0) {
        throw "lint.ps1 hat Fehler gefunden – kein Paket gebaut."
    }
}

$toc = Get-Content (Join-Path $root "ForeverButRetail.toc") -Raw
$version = if ($toc -match '(?m)^## Version:\s*(\S+)') { $Matches[1] } else { "dev" }
$stage = Join-Path $dist "stage"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null

$excludeDirs = @("blizzard-ui", "docs", "tools", "dist", ".git", ".github", ".claude", ".vscode")
$excludeFiles = @("*.md", ".gitignore", ".gitattributes", ".pkgmeta", ".luacheckrc", "local.config", "*.ps1")

function Copy-Addon([string]$from, [string]$name, [string[]]$extraExcludeDirs) {
    $target = Join-Path $stage $name
    robocopy $from $target /E /NJH /NJS /NDL /NFL /NP /XD ($excludeDirs + $extraExcludeDirs) /XF $excludeFiles | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy fehlgeschlagen für $name" }
    Write-Host "  $name"
}

Write-Host "Paket ${version}:"
Copy-Addon $root "ForeverButRetail" @("Extensions")
Get-ChildItem (Join-Path $root "Extensions") -Directory | ForEach-Object {
    if (Test-Path (Join-Path $_.FullName ".wip")) {
        Write-Host "  übersprungen (in Arbeit): $($_.Name)"
    } else {
        Copy-Addon $_.FullName $_.Name @()
    }
}

# Every extension TOC must carry the same suite version (AGENTS.md "Version").
Get-ChildItem $stage -Recurse -Filter *.toc | ForEach-Object {
    $extToc = Get-Content $_.FullName -Raw
    if ($extToc -notmatch "(?m)^## Version:\s*$([regex]::Escape($version))\s*$") {
        throw "$($_.Name): Version weicht von $version ab."
    }
}

$zip = Join-Path $dist "ForeverButRetail-$version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zip
Remove-Item $stage -Recurse -Force
$size = [math]::Round((Get-Item $zip).Length / 1KB)
Write-Host "Fertig: $zip ($size KB)"
exit 0
