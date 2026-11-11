# One-time move from the old addon name ForeverComfort to ForeverButRetail (2026-11-10):
# - SavedVariables ForeverComfort.lua -> ForeverButRetail.lua (account and every character),
#   variables ForeverComfortDB/CharDB renamed; the old files stay as they are.
# - AddOns.txt: on/off state of the old addons is copied to the new names.
# - Old addon folders AddOns\ForeverComfort* are moved to _forever_\ForeverComfort-old (not deleted).
# Only with the game closed (WoW writes SavedVariables on exit and would overwrite them).
# Call: pwsh -File tools\migrate-rename.ps1 [-Force]   (-Force overwrites existing ForeverButRetail.lua)
param([switch]$Force)
. "$PSScriptRoot\Config.ps1"

$running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^Wow(T|B|Classic)?(-64)?$' }
if ($running) {
    throw "WoW läuft noch ($($running.ProcessName -join ', ')). Erst normal beenden, dann erneut ausführen."
}

$wtf = Join-Path $ForeverRoot "WTF\Account"
$moved = 0
Get-ChildItem $wtf -Recurse -Filter "ForeverComfort.lua" -File -ErrorAction SilentlyContinue | ForEach-Object {
    $target = Join-Path $_.DirectoryName "ForeverButRetail.lua"
    if ((Test-Path $target) -and -not $Force) {
        Write-Host "Übersprungen (existiert schon): $target"
        return
    }
    $text = Get-Content $_.FullName -Raw
    $text = $text -replace '\bForeverComfortCharDB\b', 'ForeverButRetailCharDB' -replace '\bForeverComfortDB\b', 'ForeverButRetailDB'
    Set-Content -Path $target -Value $text -NoNewline -Encoding utf8NoBOM
    $moved++
    Write-Host "SavedVariables übernommen: $target"
}

Get-ChildItem $wtf -Recurse -Filter "AddOns.txt" -File -ErrorAction SilentlyContinue | ForEach-Object {
    $lines = @(Get-Content $_.FullName)
    $new = $lines | Where-Object { $_ -match '^ForeverComfort(_\w+)?:' } | ForEach-Object { $_ -replace '^ForeverComfort', 'ForeverButRetail' }
    $existing = $lines | ForEach-Object { ($_ -split ':')[0] }
    $add = @($new | Where-Object { $existing -notcontains (($_ -split ':')[0]) })
    if ($add.Count -gt 0) {
        Add-Content -Path $_.FullName -Value $add
    }
}

$addOns = Join-Path $ForeverRoot "Interface\AddOns"
$backup = Join-Path $ForeverRoot "ForeverComfort-old"
Get-ChildItem $addOns -Directory -Filter "ForeverComfort*" -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^ForeverComfort(_\w+)?$' } | ForEach-Object {
        New-Item -ItemType Directory -Force $backup | Out-Null
        $dest = Join-Path $backup $_.Name
        if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
        Move-Item $_.FullName $dest
        Write-Host "Alter Addon-Ordner verschoben: $($_.Name) -> $backup"
    }

Write-Host "Fertig: $moved SavedVariables-Datei(en) übernommen. Jetzt tools\deploy.ps1 ausführen und Forever starten."
