# Run at the project root. Sources are the original square 3x3 sheets.
param([string]$Source = 'qa/patina/source')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dest = New-Item -ItemType Directory 'game/assets/patina' -Force
$tiles = New-Item -ItemType Directory 'qa/patina/tiles' -Force
$format = [Drawing.Imaging.PixelFormat]::Format24bppRgb
$png = [Drawing.Imaging.ImageFormat]::Png
$pages = foreach ($key in 'vesper','jing','relay','brume') {
    foreach ($sheet in 0..3) { "${key}_$sheet" }
}
# Check all inputs before replacing a single runtime page.
foreach ($page in $pages) {
    $src = [Drawing.Image]::FromFile((Resolve-Path "$Source/$page.png"))
    try {
        if ($src.Width -ne 1254 -or $src.Height -ne 1254) { throw "Check cuts on new artwork for $page" }
    } finally { $src.Dispose() }
}
foreach ($page in $pages) {
    $src = [Drawing.Image]::FromFile((Resolve-Path "$Source/$page.png"))
    $atlas = [Drawing.Bitmap]::new(1152,1152,$format)
    $canvas = [Drawing.Graphics]::FromImage($atlas)
    try {
        foreach ($i in 0..8) {
            $x = $i % 3
            $y = [int][Math]::Floor($i/3)
            # Crop the slightly irregular printed intersections and resample
            # each plate separately, avoiding neighbouring pixels at seams.
            $inset = if ($page -in ('jing_0','brume_1','relay_1')) { 6 } else { 10 }
            $span = 418-2*$inset
            $cut = [Drawing.Rectangle]::new(($x*418+$inset),($y*418+$inset),$span,$span)
            $tile = [Drawing.Bitmap]::new(384,384,$format)
            $g = [Drawing.Graphics]::FromImage($tile)
            try {
                $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
                $g.DrawImage($src,[Drawing.Rectangle]::new(0,0,384,384),$cut,[Drawing.GraphicsUnit]::Pixel)
                $tile.Save((Join-Path $tiles.FullName "${page}_$i.png"),$png)
                $canvas.DrawImageUnscaled($tile,($x*384),($y*384))
            } finally { $g.Dispose(); $tile.Dispose() }
        }
        $atlas.Save((Join-Path $dest.FullName "$page.png"),$png)
    } finally { $src.Dispose(); $canvas.Dispose(); $atlas.Dispose() }
}
$hashes = Get-ChildItem $tiles.FullName -Filter '*.png' | Get-FileHash | Group-Object Hash
if ($hashes.Count -ne 144) { throw "Expected exactly 144 distinct tiles" }
Write-Output "Packed 144 unique tiles into 16 pages."
