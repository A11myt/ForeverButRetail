# Guided screenshot session for the shotlist (tools/shotlist.tsv -> docs/screenshots/<file>).
# Per motif: shows how to set up the scene, waits for Enter, counts down (switch back to WoW), then captures the
# WoW monitor with tools\screenshot.ps1. Only takes screenshots – it never sends keys to the game (Blizzard ToS).
# Afterwards crop the images (target width <= 1600 px) and check on Linux with tools/shots-check.sh.
#   pwsh -File tools\shot-session.ps1 [-Only 02,04] [-Delay 5] [-OutDir docs\screenshots] [-Overwrite]
param(
    [string[]]$Only = @(),
    [int]$Delay = 5,
    [string]$OutDir = "",
    [switch]$Overwrite
)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
if (-not $OutDir) { $OutDir = Join-Path $root "docs\screenshots" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
# Absolute path: screenshot.ps1 saves via .NET, which does not follow the PowerShell location.
$OutDir = (Resolve-Path $OutDir).Path

$shots = Get-Content (Join-Path $PSScriptRoot "shotlist.tsv") -Encoding UTF8 |
    Where-Object { $_ -and -not $_.StartsWith("#") } |
    ForEach-Object { $c = $_ -split "`t"; [pscustomobject]@{ File = $c[0]; Motif = $c[1]; Setup = $c[2] } }
# pwsh -File passes "02,04" as one string; "8" means "08".
$Only = @($Only | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ } |
    ForEach-Object { $_.PadLeft(2, "0") })
if ($Only.Count -gt 0) {
    $shots = @($shots | Where-Object { $Only -contains $_.File.Substring(0, 2) })
    if ($shots.Count -eq 0) { throw "No motif matches -Only $($Only -join ',') (see tools\shotlist.tsv)." }
}

function Invoke-Capture([string]$name) {
    $out = Join-Path $OutDir $name
    if ((Test-Path $out) -and -not $Overwrite) {
        if ((Read-Host "  $name exists – overwrite? (y/N)") -ne "y") { return }
    }
    for ($i = $Delay; $i -gt 0; $i--) { Write-Host -NoNewline "  $i… "; Start-Sleep -Seconds 1 }
    Write-Host ""
    & (Join-Path $PSScriptRoot "screenshot.ps1") -Out $out
}

Write-Host "Screenshot session: $($shots.Count) motifs -> $OutDir"
Write-Host "Tip: test character, names hidden (Esc - Options - Interface - Names), UI scale as usual."
foreach ($shot in $shots) {
    Write-Host ""
    Write-Host "[$($shot.File)] $($shot.Motif)" -ForegroundColor Yellow
    Write-Host "  Setup: $($shot.Setup)"
    $answer = Read-Host "  Enter = capture in $Delay s, s = skip, q = quit"
    if ($answer -eq "q") { break }
    if ($answer -eq "s") { continue }
    if ($shot.File -eq "01-bars.png") {
        Write-Host "  First the 'before' shot (/fbr disable bars)."
        Invoke-Capture "01-bars-before.png"
        Read-Host "  Now /fbr enable bars, then Enter" | Out-Null
    }
    Invoke-Capture $shot.File
}
Write-Host ""
Write-Host "Done. Crop to the window (docs/marketing/media-kit.md, column 'Ausschnitt'), width <= 1600 px."
Write-Host "01-bars.png: put 01-bars-before.png left and the after shot right, then delete 01-bars-before.png."
