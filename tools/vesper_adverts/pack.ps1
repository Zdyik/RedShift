param([string]$Source = "qa/vesper/photo/stock", [string]$Destination = "game/assets/vesper/adverts")

# Repack original ImageGen contact sheets into the fixed pitches sampled by Godot.
# Run at the project root. Each input id corresponds to one entry in PROMPTS.md.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
New-Item -Force -ItemType Directory -Path $Destination | Out-Null
function Write-PrintAtlas {
    param($Name, $Ids, $Cols, $Rows, $SheetX, $SheetY, $Width, $Height, $Insets)
    if ($Ids.Count * $SheetX * $SheetY -ne $Cols * $Rows) {throw "Unexpected sheet count for $Name"}
    $atlas = [Drawing.Bitmap]::new($Cols*$Width, $Rows*$Height, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $gfx = [Drawing.Graphics]::FromImage($atlas)
    $gfx.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $gfx.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
    $i = 0
    try {
        foreach ($id in $Ids) {
            $sheet = [Drawing.Image]::FromFile((Resolve-Path (Join-Path $Source "$id.png")))
            try {
                for ($y = 0; $y -lt $SheetY; $y++) {
                    for ($x = 0; $x -lt $SheetX; $x++) {
                        # Trim the narrow transition where two photographs meet.
                        $l = [int]($sheet.Width*$x/$SheetX)+$Insets
                        $r = [int]($sheet.Width*($x+1)/$SheetX)-$Insets
                        $t = [int]($sheet.Height*$y/$SheetY)+$Insets
                        $b = [int]($sheet.Height*($y+1)/$SheetY)-$Insets
                        if ($Cuts.ContainsKey($id)) {
                            $t = $Cuts[$id][$y]+$Insets
                            $b = $Cuts[$id][$y+1]-$Insets
                            if ($id -eq "retake6" -and $y -eq 0) { $t += 32; $b -= 32 }
                        }
                        $target = [Drawing.Rectangle]::new(($i%$Cols)*$Width, [math]::Floor($i/$Cols)*$Height, $Width, $Height)
                        $inputRect = [Drawing.Rectangle]::new($l, $t, $r-$l, $b-$t)
                        $gfx.DrawImage($sheet, $target, $inputRect, [Drawing.GraphicsUnit]::Pixel)
                        $i++
                    }
                }
            } finally { $sheet.Dispose() }
        }
        $atlas.Save((Join-Path (Resolve-Path $Destination) "$Name.png"),[Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $gfx.Dispose()
        $atlas.Dispose()
    }
}
$Cuts = @{
    shop0 = @(0,313,626,945,1254)
    shop7 = @(0,324,653,983,1312)
    retake4 = @(0,322,650,948,1254)
    retake5 = @(0,320,628,942,1254)
    retake6 = @(0,390,653,975,1254)
}
Write-PrintAtlas wall @('glass','kiln','zenith','after','rain','brass','orbit','local') 6 4 3 1 512 1024 4
Write-PrintAtlas blades @('blade0','blade1','blade2','blade3') 6 2 3 1 384 1152 6
Write-PrintAtlas shops @('shop0','shop1','shop2','shop3','retake4','retake5','retake6','shop7') 4 8 1 4 1024 256 6
Write-PrintAtlas fins @('fin0','fin1','fin2','fin3','fin4','fin5','fin6','fin7') 8 4 4 1 256 1024 4
Write-PrintAtlas paper @('paper0','paper1') 3 4 2 3 640 320 5
