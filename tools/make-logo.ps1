# Draws the project logo for CurseForge/Wago/GitHub (self-made, no Blizzard art).
# Output: docs\logo.png (400x400). Call: pwsh -File tools\make-logo.ps1 [-Out <file>]
param(
    [string]$Out = ""
)

Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
if (-not $Out) { $Out = Join-Path $root "docs\logo.png" }

$SIZE = 400
$SCALE = 3                       # supersampling for smooth edges
$S = $SIZE * $SCALE
function U([double]$v) { [float]($v * $SCALE) }   # logo units (0..400) -> pixels

$bmp = New-Object System.Drawing.Bitmap $S, $S
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = "AntiAlias"
$g.TextRenderingHint = "AntiAliasGridFit"
$g.Clear([System.Drawing.Color]::Transparent)

function C([int]$r, [int]$gr, [int]$b, [int]$a = 255) { [System.Drawing.Color]::FromArgb($a, $r, $gr, $b) }

function New-Rounded([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = 2 * $r
    $p.AddArc((U $x), (U $y), (U $d), (U $d), 180, 90)
    $p.AddArc((U ($x + $w - $d)), (U $y), (U $d), (U $d), 270, 90)
    $p.AddArc((U ($x + $w - $d)), (U ($y + $h - $d)), (U $d), (U $d), 0, 90)
    $p.AddArc((U $x), (U ($y + $h - $d)), (U $d), (U $d), 90, 90)
    $p.CloseFigure()
    $p
}

function Fill-Vertical($path, [double]$top, [double]$bottom, $c1, $c2) {
    $rect = New-Object System.Drawing.RectangleF 0, (U $top), $S, (U ($bottom - $top))
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, $c1, $c2, 90
    $g.FillPath($brush, $path)
    $brush.Dispose()
}

# Background: dark rounded square with a gold metal frame.
$frame = New-Rounded 8 8 384 384 56
Fill-Vertical $frame 8 392 (C 246 214 120) (C 120 78 24)
$inner = New-Rounded 20 20 360 360 46
Fill-Vertical $inner 20 380 (C 26 34 58) (C 8 10 20)

# Soft blue glow in the middle (Retail).
$glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$glowPath.AddEllipse((U 30), (U 30), (U 340), (U 340))
$glow = New-Object System.Drawing.Drawing2D.PathGradientBrush $glowPath
$glow.CenterColor = C 70 140 230 150
$glow.SurroundColors = @(C 70 140 230 0)
$g.SetClip($inner)
$g.FillPath($glow, $glowPath)

# Monogram (no ring, no name – user wish 2026-11-11).
$g.ResetClip()
$family = New-Object System.Drawing.FontFamily "Georgia"
$format = New-Object System.Drawing.StringFormat
$format.Alignment = "Center"
$format.LineAlignment = "Center"
function Draw-Text([string]$text, [double]$size, [double]$cx, [double]$cy, $fill, $outline, [double]$outlineWidth, [string]$style = "Bold") {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $box = New-Object System.Drawing.RectangleF ((U $cx) - $S), ((U $cy) - (U $size)), (2 * $S), (U (2 * $size))
    $path.AddString($text, $family, [int][System.Drawing.FontStyle]::$style, (U $size), $box, $format)
    if ($outline) {
        $pen = New-Object System.Drawing.Pen $outline, (U $outlineWidth)
        $pen.LineJoin = "Round"
        $g.DrawPath($pen, $path)
    }
    $g.FillPath($fill, $path)
}
$shadowBrush = New-Object System.Drawing.SolidBrush (C 0 0 0 140)
Draw-Text "R" 300 200 224 $shadowBrush $null 0
$goldRect = New-Object System.Drawing.RectangleF 0, (U 70), $S, (U 270)
$gold = New-Object System.Drawing.Drawing2D.LinearGradientBrush $goldRect, (C 255 240 180), (C 214 150 50), 90
Draw-Text "R" 300 194 218 $gold (C 50 30 8) 10


# Downscale with high quality.
$final = New-Object System.Drawing.Bitmap $SIZE, $SIZE
$fg = [System.Drawing.Graphics]::FromImage($final)
$fg.InterpolationMode = "HighQualityBicubic"
$fg.SmoothingMode = "AntiAlias"
$fg.DrawImage($bmp, 0, 0, $SIZE, $SIZE)
$final.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$fg.Dispose(); $g.Dispose(); $final.Dispose(); $bmp.Dispose()
Write-Host "Logo: $Out"
