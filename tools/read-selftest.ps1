# Gibt einen Abschnitt aus den Forever-SavedVariables aus: standardmaessig den letzten Selbsttest
# (ForeverButRetailDB.selftest), mit -Key auch Client-Dumps: trainerDump, discovered (Journal), treeDump (Talents).
# Voraussetzung: ingame /reload oder Logout nach dem Test, damit WoW die Datei schreibt.
param(
    [string]$ForeverWtf = "",
    [string]$Key = "selftest"
)
. "$PSScriptRoot\Config.ps1"
if (-not $ForeverWtf) { $ForeverWtf = Join-Path $ForeverRoot "WTF\Account" }

$file = Get-ChildItem $ForeverWtf -Recurse -Filter "ForeverButRetail.lua" -ErrorAction SilentlyContinue |
    Where-Object { $_.Directory.Name -eq "SavedVariables" -and $_.Directory.Parent.Parent.Name -eq "Account" } |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $file) {
    throw "Keine ForeverButRetail.lua in den SavedVariables gefunden."
}
Write-Host "Datei: $($file.FullName) ($($file.LastWriteTime))"
$text = Get-Content $file.FullName -Raw
$start = $text.IndexOf("[`"$Key`"]")
if ($start -lt 0) {
    throw "Abschnitt $Key nicht gespeichert (ingame ausloesen, dann /reload)."
}
# Ab ["selftest"] bis zur passenden schließenden Klammer ausgeben.
$depth = 0
$end = $start
for ($i = $text.IndexOf('{', $start); $i -lt $text.Length; $i++) {
    if ($text[$i] -eq '{') { $depth++ }
    elseif ($text[$i] -eq '}') { $depth--; if ($depth -eq 0) { $end = $i; break } }
}
$text.Substring($start, $end - $start + 1)
