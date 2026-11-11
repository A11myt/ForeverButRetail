# Local paths for the dev tools (dot-sourced: . "$PSScriptRoot\Config.ps1").
# The WoW folder is machine specific and not part of the repository: set it once in
# tools\local.config (git-ignored), e.g.
#     WowRoot=D:\Games\World of Warcraft
# or with the environment variable FOREVERBUTRETAIL_WOW. Default: the standard install folder.

function Get-WowRoot {
    if ($env:FOREVERBUTRETAIL_WOW) { return $env:FOREVERBUTRETAIL_WOW }
    $config = Join-Path $PSScriptRoot "local.config"
    if (Test-Path $config) {
        foreach ($line in Get-Content $config) {
            if ($line -match '^\s*WowRoot\s*=\s*(.+?)\s*$') { return $Matches[1] }
        }
    }
    return "C:\Program Files (x86)\World of Warcraft"
}

$WowRoot = Get-WowRoot
$ForeverRoot = Join-Path $WowRoot "_forever_"
$RetailRoot = Join-Path $WowRoot "_retail_"
