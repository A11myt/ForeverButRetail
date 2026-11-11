# Screenshot des Monitors, auf dem WoW läuft (Standard: Monitor mit X=0), als PNG.
# Aufruf: pwsh -File tools\screenshot.ps1 -Out <pfad.png> [-Crop "x,y,w,h"]
param(
    [Parameter(Mandatory)] [string]$Out,
    [string]$Crop = ""
)

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$screen = [System.Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.Left -eq 0 } | Select-Object -First 1
if (-not $screen) { $screen = [System.Windows.Forms.Screen]::PrimaryScreen }
$bounds = $screen.Bounds
$bitmap = New-Object System.Drawing.Bitmap $bounds.Width, $bounds.Height
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.CopyFromScreen($bounds.Left, $bounds.Top, 0, 0, $bitmap.Size)
if ($Crop) {
    $c = $Crop.Split(',') | ForEach-Object { [int]$_ }
    $rect = New-Object System.Drawing.Rectangle $c[0], $c[1], $c[2], $c[3]
    $bitmap = $bitmap.Clone($rect, $bitmap.PixelFormat)
}
$bitmap.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
Write-Host "Gespeichert: $Out"
