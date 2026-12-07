# Static check of the GearAdvisor best-in-slot data (Extensions\ForeverButRetail_GearAdvisor\Data\BiS.lua).
# Reports coverage per class (entries, slots covered, how many have an item ID vs name-only) and flags
# unknown slot/source values or missing fields. No game needed – IDs themselves are verified in game later.
#   pwsh -File tools\check-bis.ps1
param([switch]$Quiet)

$root = Split-Path -Parent $PSScriptRoot
$file = Join-Path $root "Extensions\ForeverButRetail_GearAdvisor\Data\BiS.lua"
if (-not (Test-Path $file)) { throw "BiS.lua nicht gefunden: $file" }

$knownSlots = @('INVTYPE_HEAD','INVTYPE_NECK','INVTYPE_SHOULDER','INVTYPE_CLOAK','INVTYPE_CHEST','INVTYPE_ROBE',
    'INVTYPE_WRIST','INVTYPE_HAND','INVTYPE_WAIST','INVTYPE_LEGS','INVTYPE_FEET','INVTYPE_FINGER','INVTYPE_TRINKET',
    'INVTYPE_WEAPON','INVTYPE_2HWEAPON','INVTYPE_WEAPONMAINHAND','INVTYPE_WEAPONOFFHAND','INVTYPE_SHIELD',
    'INVTYPE_HOLDABLE','INVTYPE_RANGED','INVTYPE_RANGEDRIGHT','INVTYPE_THROWN','INVTYPE_RELIC')
$knownSources = @('quest','dungeon','crafted','boe','vendor','drop')

$lines = Get-Content -LiteralPath $file -Encoding UTF8
$class = $null
$entry = $null
$warnings = [System.Collections.Generic.List[string]]::new()
$stats = [ordered]@{}

function Flush() {
    if (-not $entry) { return }
    $text = $entry -join ' '
    $slot = if ($text -match 'slot\s*=\s*"([^"]+)"') { $Matches[1] } else { $null }
    $source = if ($text -match 'source\s*=\s*"([^"]+)"') { $Matches[1] } else { $null }
    $hasMin = $text -match 'min\s*='
    $hasName = $text -match 'name\s*=\s*{'
    $hasID = $text -match 'itemID\s*=\s*\d+'
    if (-not $class) { $script:entry = $null; return }
    $s = $stats[$class]
    $s.count++
    if ($hasID) { $s.withID++ } else { $s.nameOnly++ }
    if ($slot) { $s.slots[$slot] = $true }
    if (-not $slot) { $warnings.Add("[$class] Eintrag ohne slot: $text") }
    elseif ($knownSlots -notcontains $slot) { $warnings.Add("[$class] unbekannter slot '$slot'") }
    if (-not $source) { $warnings.Add("[$class] Eintrag ohne source: $slot") }
    elseif ($knownSources -notcontains $source) { $warnings.Add("[$class] unbekannte source '$source' ($slot)") }
    if (-not $hasMin) { $warnings.Add("[$class] Eintrag ohne min ($slot)") }
    if (-not $hasName) { $warnings.Add("[$class] Eintrag ohne name ($slot)") }
    $script:entry = $null
}

foreach ($line in $lines) {
    $t = $line.Trim()
    if ($t -match '^([A-Z][A-Z0-9_]*)\s*=\s*{') {
        Flush
        $class = $Matches[1]
        if (-not $stats.Contains($class)) { $stats[$class] = [ordered]@{ count=0; withID=0; nameOnly=0; slots=@{} } }
        continue
    }
    if ($t -match '^{\s*slot\s*=') { Flush; $entry = @($t); continue }
    if ($entry) {
        $entry += $t
        if ($t -match '}\s*,?\s*$') { Flush }
    }
}
Flush

Write-Host "BiS-Datencheck ($file):" -ForegroundColor Cyan
foreach ($c in $stats.Keys) {
    $s = $stats[$c]
    Write-Host ("  {0}: {1} Eintraege, {2} Slots, {3} mit ID / {4} nur Name" -f `
        $c, $s.count, $s.slots.Count, $s.withID, $s.nameOnly)
}
if (-not $Quiet) {
    foreach ($w in $warnings) { Write-Host "Hinweis $w" -ForegroundColor Yellow }
}
Write-Host ("check-bis: {0} Klassen, {1} Hinweise" -f $stats.Count, $warnings.Count)
if (($warnings | Where-Object { $_ -match 'unbekannt|ohne slot|ohne name' }).Count -gt 0) { exit 1 }
exit 0
