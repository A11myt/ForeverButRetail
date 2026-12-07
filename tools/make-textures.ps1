# Erzeugt die eigenen Button-Texturen im Retail-Stil (selbst gezeichnet, keine Blizzard-Grafik).
# Ausgabe: Media\Buttons\*.tga (für WoW) und optional PNG-Vorschauen.
# Aufruf: pwsh -File tools\make-textures.ps1 [-PreviewDir <Ordner>]
param(
    [string]$PreviewDir = ""
)

Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
$outDir = Join-Path $root "Media\Buttons"
New-Item -ItemType Directory -Force $outDir | Out-Null

$SIZE = 64          # Endgröße (Zweierpotenz für WoW)
$SCALE = 4          # Supersampling für glatte Kanten
$S = $SIZE * $SCALE

# Geometrie in 64er-Einheiten: Rahmen 4 px breit, Icon-Fenster 56 px. Lua nutzt dasselbe Verhältnis (4/56).
$OUTER = @{ Inset = 0.5; Radius = 8 }
$INNER = @{ Inset = 3.2; Radius = 6 }
$WINDOW = @{ Inset = 4; Radius = 5.2 }

function New-RoundedPath([double]$inset, [double]$radius) {
    $x = $inset * $SCALE; $w = $S - 2 * $x; $r = $radius * $SCALE; $d = 2 * $r
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc($x, $x, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $x, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $x + $w - $d, $d, $d, 0, 90)
    $p.AddArc($x, $x + $w - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function New-Canvas {
    $bmp = New-Object System.Drawing.Bitmap $S, $S, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    return @{ Bitmap = $bmp; Graphics = $g }
}

function Color([int]$a, [int]$r, [int]$g, [int]$b) { [System.Drawing.Color]::FromArgb($a, $r, $g, $b) }

function Fill-Gradient($g, $path, $top, $bottom) {
    $rect = New-Object System.Drawing.RectangleF 0, 0, $S, $S
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, $top, $bottom, 90
    $g.FillPath($brush, $path)
    $brush.Dispose()
}

# Schneidet das Icon-Fenster transparent aus.
function Clear-Window($g) {
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $brush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::Transparent)
    $g.FillPath($brush, (New-RoundedPath $WINDOW.Inset $WINDOW.Radius))
    $brush.Dispose()
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
}

# Metallrahmen: Verlauf hell→dunkel, Lichtkante oben, dunkle Außen- und Innenkante.
function Draw-Frame($g, $top, $bottom, [int]$bevelAlpha) {
    $outer = New-RoundedPath $OUTER.Inset $OUTER.Radius
    Fill-Gradient $g $outer $top $bottom
    if ($bevelAlpha -gt 0) {
        # Lichtkante über die volle Höhe, oben hell, unten unsichtbar (keine harte Kante in der Mitte).
        $rect = New-Object System.Drawing.RectangleF 0, 0, $S, $S
        $bevelBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, (Color $bevelAlpha 255 255 255), (Color 0 255 255 255), 90
        $pen = New-Object System.Drawing.Pen $bevelBrush, (0.8 * $SCALE)
        $g.DrawPath($pen, (New-RoundedPath 1.3 7))
        $pen.Dispose(); $bevelBrush.Dispose()
    }
    $outline = New-Object System.Drawing.Pen (Color 230 0 0 0), (0.9 * $SCALE)
    $g.DrawPath($outline, $outer)
    $outline.Dispose()
    $innerBrush = New-Object System.Drawing.SolidBrush (Color 255 8 8 8)
    $g.FillPath($innerBrush, (New-RoundedPath $INNER.Inset $INNER.Radius))
    $innerBrush.Dispose()
    Clear-Window $g
}

# Leuchtender Rand + Glühen nach innen (für ADD-Blending: Schwarz/Transparent = kein Effekt).
function Draw-Glow($g, [int]$r, [int]$gr, [int]$b, [int]$rimAlpha, [int]$innerAlpha, [int]$fillAlpha) {
    $rim = New-Object System.Drawing.SolidBrush (Color $rimAlpha $r $gr $b)
    $g.FillPath($rim, (New-RoundedPath $OUTER.Inset $OUTER.Radius))
    $rim.Dispose()
    Clear-Window $g
    # Weiches Glühen nach innen: PathGradient von Rand (farbig) zur Mitte (transparent), keine Stufen.
    $windowPath = New-RoundedPath $WINDOW.Inset $WINDOW.Radius
    $glow = New-Object System.Drawing.Drawing2D.PathGradientBrush $windowPath
    $glow.CenterColor = Color $fillAlpha $r $gr $b
    $glow.SurroundColors = [System.Drawing.Color[]]@(Color $innerAlpha $r $gr $b)
    $blend = New-Object System.Drawing.Drawing2D.Blend 3
    $blend.Factors = [single[]]@(0, 1, 1)
    $blend.Positions = [single[]]@(0, 0.22, 1)
    $glow.Blend = $blend
    $g.FillPath($glow, $windowPath)
    $glow.Dispose()
}

function Draw-Slot($g) {
    $slotPath = New-RoundedPath $INNER.Inset $INNER.Radius
    Fill-Gradient $g $slotPath (Color 240 30 30 32) (Color 240 10 10 12)
    $shadow = New-Object System.Drawing.Pen (Color 160 0 0 0), (2 * $SCALE)
    $g.DrawPath($shadow, (New-RoundedPath ($WINDOW.Inset + 1) $WINDOW.Radius))
    $shadow.Dispose()
}

function Draw-Pushed($g) {
    Draw-Frame $g (Color 255 46 46 48) (Color 255 14 14 16) 0
    $dim = New-Object System.Drawing.SolidBrush (Color 90 0 0 0)
    $g.FillPath($dim, (New-RoundedPath $WINDOW.Inset $WINDOW.Radius))
    $dim.Dispose()
}

# Schreibt ein 32-bit TGA (unkomprimiert, Ursprung oben links).
function Save-Tga($bitmap, [string]$path) {
    $rect = New-Object System.Drawing.Rectangle 0, 0, $bitmap.Width, $bitmap.Height
    $data = $bitmap.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bytes = New-Object byte[] ($data.Stride * $bitmap.Height)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length)
    $bitmap.UnlockBits($data)
    $header = [byte[]](0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        ($bitmap.Width -band 0xFF), ($bitmap.Width -shr 8), ($bitmap.Height -band 0xFF), ($bitmap.Height -shr 8), 32, 0x28)
    $stream = [System.IO.File]::Create($path)
    $stream.Write($header, 0, $header.Length)
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Close()
}

function Export($canvas, [string]$name) {
    $canvas.Graphics.Dispose()
    $small = New-Object System.Drawing.Bitmap $SIZE, $SIZE, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($small)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.DrawImage($canvas.Bitmap, 0, 0, $SIZE, $SIZE)
    $g.Dispose()
    Save-Tga $small (Join-Path $outDir "$name.tga")
    if ($PreviewDir) {
        New-Item -ItemType Directory -Force $PreviewDir | Out-Null
        $canvas.Bitmap.Save((Join-Path $PreviewDir "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    }
    $small.Dispose(); $canvas.Bitmap.Dispose()
    Write-Host "  $name.tga"
}

Write-Host "Erzeuge Texturen in $outDir"
$c = New-Canvas; Draw-Frame $c.Graphics (Color 255 92 92 98) (Color 255 26 26 30) 90; Export $c "Frame"
$c = New-Canvas; Draw-Slot $c.Graphics; Export $c "Slot"
$c = New-Canvas; Draw-Glow $c.Graphics 255 255 255 150 150 18; Export $c "Highlight"
$c = New-Canvas; Draw-Glow $c.Graphics 255 205 40 230 170 0; Export $c "Checked"
$c = New-Canvas; Draw-Pushed $c.Graphics; Export $c "Pushed"

# Status bar fills (Media\Bars): whole file = one fill, so a StatusBar can use it directly (Retail
# fills sit on shared sheets, which a StatusBar cannot crop). Vertical gradient, thin light top edge,
# slightly darker bottom edge – flat like Retail, no classic highlight band.
$barDir = Join-Path $root "Media\Bars"
New-Item -ItemType Directory -Force $barDir | Out-Null

function Export-Bar([string]$name, $top, $bottom) {
    $w, $h = 128, 16
    $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) {
        $t = $y / ($h - 1)
        $r = [int]($top[0] + ($bottom[0] - $top[0]) * $t)
        $gC = [int]($top[1] + ($bottom[1] - $top[1]) * $t)
        $b = [int]($top[2] + ($bottom[2] - $top[2]) * $t)
        if ($y -eq 0) { $r = [Math]::Min(255, $r + 45); $gC = [Math]::Min(255, $gC + 45); $b = [Math]::Min(255, $b + 45) }
        if ($y -eq $h - 1) { $r = [int]($r * 0.7); $gC = [int]($gC * 0.7); $b = [int]($b * 0.7) }
        for ($x = 0; $x -lt $w; $x++) { $bmp.SetPixel($x, $y, (Color 255 $r $gC $b)) }
    }
    Save-Tga $bmp (Join-Path $barDir "$name.tga")
    if ($PreviewDir) {
        New-Item -ItemType Directory -Force $PreviewDir | Out-Null
        $bmp.Save((Join-Path $PreviewDir "Bar-$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    }
    $bmp.Dispose()
    Write-Host "  Bars\$name.tga"
}

Export-Bar "Health" @(40, 215, 40) @(10, 120, 20)
Export-Bar "Experience" @(170, 95, 235) @(85, 35, 150)
Export-Bar "Rested" @(70, 160, 255) @(25, 75, 170)
Export-Bar "Mana" @(30, 125, 255) @(5, 45, 170)
Export-Bar "Rage" @(225, 35, 35) @(120, 5, 5)
Export-Bar "Energy" @(255, 220, 45) @(175, 125, 0)
Export-Bar "Focus" @(255, 145, 65) @(160, 70, 20)

# Map pin ring (Media\Pins\Ring.tga): white anti-aliased ring with a soft dark outer edge, tinted in
# game with SetVertexColor (Gather: marks remembered nodes on the minimap around Blizzard's icons).
$pinDir = Join-Path $root "Media\Pins"
New-Item -ItemType Directory -Force $pinDir | Out-Null
$size = 64
$ring = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($ring)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)
$shadow = New-Object System.Drawing.Pen ((Color 70 0 0 0)), 5
$g.DrawEllipse($shadow, 7, 7, $size - 14, $size - 14)
$pen = New-Object System.Drawing.Pen ((Color 255 255 255 255)), 3
$g.DrawEllipse($pen, 7, 7, $size - 14, $size - 14)
$g.Dispose()
Save-Tga $ring (Join-Path $pinDir "Ring.tga")
if ($PreviewDir) { $ring.Save((Join-Path $PreviewDir "Pin-Ring.png"), [System.Drawing.Imaging.ImageFormat]::Png) }
$ring.Dispose()
Write-Host "  Pins\Ring.tga"

# Waypoint arrow (Media\Waypoint\Arrow.tga + Glow.tga): own HD chevron arrow pointing up, 128 px,
# drawn 4x supersampled. The Retail tutorial arrow (npe_arrowup) is missing in the Forever client
# (rendered invisible, 2026-11-30), the client nav arrow is only 22x18 – so we draw our own.
$wpDir = Join-Path $root "Media\Waypoint"
New-Item -ItemType Directory -Force $wpDir | Out-Null
$WP = 128
$WS = $WP * 4
function New-ArrowPath([double]$k) {
    # Chevron in 128er-Einheiten, skaliert mit $k (Supersampling).
    $pts = @(
        (New-Object System.Drawing.PointF (64 * $k), (10 * $k)),
        (New-Object System.Drawing.PointF (110 * $k), (100 * $k)),
        (New-Object System.Drawing.PointF (64 * $k), (78 * $k)),
        (New-Object System.Drawing.PointF (18 * $k), (100 * $k))
    )
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddPolygon([System.Drawing.PointF[]]$pts)
    return $p
}
function Export-Waypoint($bigBmp, [string]$name) {
    $small = New-Object System.Drawing.Bitmap $WP, $WP, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $sg = [System.Drawing.Graphics]::FromImage($small)
    $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $sg.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $sg.DrawImage($bigBmp, 0, 0, $WP, $WP)
    $sg.Dispose()
    Save-Tga $small (Join-Path $wpDir "$name.tga")
    if ($PreviewDir) { $small.Save((Join-Path $PreviewDir "Waypoint-$name.png"), [System.Drawing.Imaging.ImageFormat]::Png) }
    $small.Dispose()
    Write-Host "  Waypoint\$name.tga"
}
$k = 4
# Arrow: dark outline, gold gradient body, light edge highlight on the left flank.
$bmp = New-Object System.Drawing.Bitmap $WS, $WS, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)
$path = New-ArrowPath $k
$outline = New-Object System.Drawing.Pen ((Color 230 20 12 0)), (7 * $k)
$outline.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
$g.DrawPath($outline, $path)
$brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF 0, (10 * $k)), (New-Object System.Drawing.PointF 0, (100 * $k)), (Color 255 255 238 150), (Color 255 214 128 10)
$g.FillPath($brush, $path)
$hl = New-Object System.Drawing.Pen ((Color 150 255 255 235)), (2.5 * $k)
$hl.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$hl.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($hl, (64 * $k), (18 * $k), (27 * $k), (92 * $k))
$g.Dispose()
Export-Waypoint $bmp "Arrow"
$bmp.Dispose()
# Glow: soft white halo of the same shape (tinted + additive in game).
$bmp = New-Object System.Drawing.Bitmap $WS, $WS, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)
$path = New-ArrowPath $k
foreach ($w in 30, 24, 18, 12, 7) {
    $pen = New-Object System.Drawing.Pen ((Color 40 255 255 255)), ($w * $k)
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $g.DrawPath($pen, $path)
}
$g.FillPath((New-Object System.Drawing.SolidBrush (Color 90 255 255 255)), $path)
$g.Dispose()
Export-Waypoint $bmp "Glow"
$bmp.Dispose()
