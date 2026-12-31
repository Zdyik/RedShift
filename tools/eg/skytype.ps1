# Run with pwsh on Windows with the Traditional Chinese and Japanese fonts installed.
# Each of the four portrait plates has a clear gutter for the projected mip chain.
# White, red and cyan are masks for the shader, independent of display colour.
using namespace System.Drawing
using namespace System.Drawing.Drawing2D
using namespace System.Drawing.Imaging

param([string]$Output = "$PSScriptRoot/../../game/assets/vesper/adverts/skytype.png")
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$bitmap = [Bitmap]::new(2048,1536,[PixelFormat]::Format32bppArgb)
$canvas = [Graphics]::FromImage($bitmap)
$canvas.SmoothingMode = [SmoothingMode]::AntiAlias
$canvas.Clear([Color]::Transparent)
$ink = @([Brushes]::White,[Brushes]::Red,[Brushes]::Cyan)
$fonts = @{}
@{jp='Yu Gothic'; song='Noto Serif SC Black';
  mono='Consolas'; wide='Arial Black'; heavy='Impact'; narrow='Bahnschrift Condensed';
  roman='Times New Roman'}.GetEnumerator() | ForEach-Object {
    $fonts[$_.Key] = [FontFamily]::new($_.Value)
}

# Position by visible outline rather than line height. This also removes
# differences in Latin cap height and CJK vertical metrics across fonts.
function Write-PlateText($Text, $Font, $Mask, $X, $Y, $W, $H) {
    $path = [GraphicsPath]::new([FillMode]::Winding)
    $weight = [int]($Font -in 'mono','jp','narrow','roman')
    $path.AddString($Text,$fonts[$Font],$weight,240,[PointF]::Empty,[StringFormat]::GenericTypographic)
    $bounds = $path.GetBounds()
    if (!$bounds.Width -or !$bounds.Height) { throw "No outlines for $Text" }
    $matrix = [Matrix]::new()
    $matrix.Translate($X,$Y)
    $matrix.Scale($W/$bounds.Width,$H/$bounds.Height)
    $matrix.Translate(-$bounds.X,-$bounds.Y)
    $path.Transform($matrix)
    $canvas.FillPath($ink[$Mask],$path)
    $matrix.Dispose()
    $path.Dispose()
}

function Write-PlateColumn([string]$Text, $Font, $Mask, $X, $Y, $W, $Pitch) {
    for ($i=0; $i -lt $Text.Length; $i++) {
        if ($Text[$i] -ne ' ') {
            Write-PlateText $Text[$i] $Font $Mask $X ($Y+$i*$Pitch) $W ($Pitch*.84)
        }
    }
}

function Add-PlateBar($Mask, $X, $Y, $W, $H) {
    $canvas.FillRectangle($ink[$Mask],[single]$X,[single]$Y,[single]$W,[single]$H)
}

function Add-PlateTicks($X, $Y, $Rows, $Mask, $Step=12) {
    for ($i=0; $i -lt $Rows; $i++) {
        $w = if ($i%5 -eq 0) { 44 } else { 17 }
        Add-PlateBar $Mask $X ($Y+$Step*$i) $w 4
    }
}

function Add-PlateMarker($X, $Y, $Mask) {
    Add-PlateBar $Mask $X ($Y+11) 30 8
    Add-PlateBar $Mask ($X+11) $Y 8 30
}

try {
    # 0. Star Tide Biotech. A double helix flanks the main type.
    Write-PlateText 'GENE' wide 0 35 42 245 87
    Write-PlateText 'BIO / 07' mono 1 307 43 166 33
    Write-PlateText 'LABS  04' mono 2 307 92 166 33
    Add-PlateBar 2 35 159 438 4
    Write-PlateColumn 'STB' wide 0 136 207 239 345
    Write-PlateColumn 'HELIX' mono 1 405 210 66 84
    Write-PlateColumn 'R N A' mono 2 425 693 44 64
    Write-PlateColumn 'D N A' mono 1 427 1090 34 38
    Write-PlateColumn 'REGEN' wide 2 40 215 52 76
    Add-PlateMarker 50 664 1
    for ($i=0; $i -lt 22; $i++) {
        $w = 36*[Math]::Cos($i*.374)
        $y = 759+22*$i
        Add-PlateBar 2 (69-[Math]::Abs($w)) ($y+4) (2*[Math]::Abs($w)) 3
        $canvas.FillEllipse($ink[1], [single](62+$w), [single]$y, 13.0, 13.0)
        $canvas.FillEllipse($ink[0], [single](62-$w), [single]$y, 13.0, 13.0)
    }
    Write-PlateText 'B-12  /  VSP' mono 2 148 1240 218 28
    Write-PlateText 'CELL   THERAPY' narrow 1 35 1320 438 73
    Write-PlateText 'STAR TIDE     BIOLOGICS' narrow 0 35 1431 438 56

    # 1. Night Harbour exchange. Prices in the secondary type are
    # fictional. The animated financial display is handled separately.
    $canvas.TranslateTransform(512,0)
    Write-PlateText 'VSP   +08    /    X-27' mono 2 32 41 448 29
    Write-PlateText '+9.62%' heavy 0 32 99 448 188
    Write-PlateText 'VESPER  EXCHANGE' wide 1 32 311 448 33
    Add-PlateBar 1 32 365 448 9
    Write-PlateColumn 'VEX' heavy 0 32 415 206 315
    Write-PlateColumn 'GLOBAL' mono 2 282 412 50 76
    Write-PlateColumn 'OPEN' narrow 1 369 412 104 120
    Add-PlateBar 2 280 910 199 4
    Write-PlateText '24H' heavy 1 282 941 195 114
    Write-PlateText 'TRADING' narrow 0 282 1080 196 44
    Write-PlateText 'ILT    +18.6' mono 2 282 1170 196 29
    Write-PlateText 'SNR    -02.8' mono 1 282 1221 196 29
    Write-PlateText 'AXM   +06.4' mono 2 282 1271 196 29
    Add-PlateBar 2 32 1360 448 5
    Write-PlateText 'INDEX' wide 2 32 1398 295 60
    Write-PlateText '09' heavy 1 381 1395 98 89
    Write-PlateText 'FEED  /  LIVE' mono 0 32 1477 295 21

    # 2. AXM. Industrial inspection marks run alongside the stacked brand.
    $canvas.TranslateTransform(512,0)
    Write-PlateText '47/B' heavy 1 32 41 309 130
    Write-PlateText 'MK' wide 2 376 46 97 46
    Write-PlateText '03' mono 2 376 121 97 46
    Write-PlateText 'MOTION   SYSTEMS' mono 0 32 194 441 37
    Add-PlateTicks 32 290 54 2 16
    Add-PlateBar 1 32 259 442 9
    Write-PlateColumn 'TORQUE' mono 1 99 308 55 83
    Write-PlateColumn '900' heavy 2 98 849 58 97
    Write-PlateColumn 'AXM' wide 0 196 298 278 292
    Add-PlateBar 2 32 1165 442 4
    Write-PlateText 'CYBERNETICS' heavy 1 32 1205 442 64
    Write-PlateText 'NEURAL' wide 2 32 1322 270 62
    Write-PlateText 'LINK  /  V.08' mono 0 32 1432 270 49
    for ($i=0;$i -lt 4;$i++) {
        $x = 353+32*$i
        $canvas.FillPolygon($ink[1],[PointF[]]@(
            [PointF]::new($x,1322),[PointF]::new(($x+17),1322),
            [PointF]::new(($x-7),1481),[PointF]::new(($x-24),1481)))
    }

    # 3. MIRA. Serif headline set against a narrow column of katakana.
    $canvas.TranslateTransform(512,0)
    Add-PlateMarker 34 44 2
    Write-PlateText 'DREAM' wide 1 98 44 167 37
    Write-PlateText 'MN / 36' mono 2 328 46 150 32
    Write-PlateText 'MIRA' roman 0 30 120 452 137
    Write-PlateText 'S Y N T H E T I C     M U S E' narrow 2 34 289 442 31
    Write-PlateColumn 'アンドロイド' jp 1 40 374 74 97
    Write-PlateColumn '霧鏡' song 0 147 380 328 370
    Write-PlateColumn 'M N' mono 2 56 1005 45 81
    Write-PlateText 'RECALL' roman 1 149 1152 322 75
    Add-PlateBar 1 33 1272 443 5
    Write-PlateText 'MEMORY  LABS' roman 0 32 1314 443 81
    Write-PlateText 'NEURAL IMPRINT' narrow 2 32 1434 339 55
    Add-PlateMarker 430 1446 1

    $bitmap.Save([IO.Path]::GetFullPath($Output),[ImageFormat]::Png)
} finally {
    $canvas.Dispose()
    $bitmap.Dispose()
    foreach ($font in $fonts.Values) { $font.Dispose() }
}
