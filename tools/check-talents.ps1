# Prueft die Talent-Pfade (Extensions/ForeverButRetail_Talents/Data/<Klasse>.lua) gegen den Baum-Dump
# aus den SavedVariables (treeDump): Zauber-ID vorhanden, Rang <= Maximum, Reihe freigeschaltet
# (5 Punkte je Reihe im selben Baum), Summe 51. Aufruf: pwsh -File tools\check-talents.ps1 [-Class MAGE]
param(
    [string]$Class = ""
)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$dump = (& pwsh -File (Join-Path $PSScriptRoot "read-selftest.ps1") -Key treeDump 2>&1) -join "`n"
$classes = [regex]::Matches($dump, '\n\["([A-Z]+)"\] = \{') | ForEach-Object { $_.Groups[1].Value }
$failed = $false
foreach ($cls in $classes) {
    if ($Class -and $cls -ne $Class) { continue }
    $file = Join-Path $root ("Extensions\ForeverButRetail_Talents\Data\" + (Get-Culture).TextInfo.ToTitleCase($cls.ToLower()) + ".lua")
    if (-not (Test-Path $file)) { Write-Host "$cls - kein Pfad (Data-Datei fehlt)"; continue }
    $start = $dump.IndexOf("[`"$cls`"] = {")
    $next = $classes | Where-Object { $_ -ne $cls } | ForEach-Object { $dump.IndexOf("[`"$_`"] = {", $start + 5) } |
        Where-Object { $_ -gt $start } | Sort-Object | Select-Object -First 1
    if (-not $next) { $next = $dump.Length }
    $block = $dump.Substring($start, $next - $start)
    $nodes = [regex]::Matches($block, '\{\s*((?:\["[a-z]+"\] = [^\n]*\n\s*)+)\}') | ForEach-Object {
        $n = @{}
        [regex]::Matches($_.Groups[1].Value, '\["([a-z]+)"\] = "?([^",\n]*)"?,') | ForEach-Object { $n[$_.Groups[1].Value] = $_.Groups[2].Value }
        if ($n.spell) { [pscustomobject]$n }
    }
    $topY = ($nodes | ForEach-Object { [int]$_.y } | Measure-Object -Minimum).Minimum
    $bySpell = @{}
    foreach ($n in $nodes) { $bySpell[$n.spell] = $n }
    $text = Get-Content $file -Raw
    foreach ($p in [regex]::Matches($text, 'key = "([A-Z]+)",\s*path = \{(.*?)\n        \},', 'Singleline')) {
        $rank = @{}; $inGroup = @{}; $total = 0; $errs = @()
        foreach ($m in [regex]::Matches($p.Groups[2].Value, '\{ (\d+), (\d+) \}')) {
            $sp = $m.Groups[1].Value; $to = [int]$m.Groups[2].Value; $n = $bySpell[$sp]
            if (-not $n) { $errs += "unbekannt $sp"; continue }
            if ($to -gt [int]$n.max) { $errs += "$sp Rang $to > $($n.max)" }
            $cur = [int]$rank[$sp]
            if ($to -le $cur) { $errs += "$sp steigt nicht" }
            $row = [math]::Floor(([int]$n.y - $topY) / 600 + 0.5)
            $have = [int]$inGroup[$n.group]
            if ($have -lt 5 * $row) { $errs += "$sp ($($n.name)) Reihe $($row + 1) braucht $(5 * $row), hat $have" }
            $rank[$sp] = $to; $inGroup[$n.group] = $have + $to - $cur; $total += $to - $cur
        }
        if ($total -ne 51) { $errs += "Summe $total statt 51" }
        $split = ($inGroup.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name):$($_.Value)" }) -join " "
        $state = if ($errs) { $failed = $true; $errs -join "; " } else { "OK" }
        Write-Host "$cls $($p.Groups[1].Value): $split  $state"
    }
}
if ($failed) { exit 1 }
