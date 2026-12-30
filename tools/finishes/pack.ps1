Add-Type -AssemblyName System.Drawing
$ErrorActionPreference='Stop'
$dest = New-Item -Type Directory game/assets/finishes -Force
foreach ($id in @('vesper_0','vesper_1','vesper_2','vesper_3','jing_0','jing_1','jing_2','jing_3','relay_0','relay_1','relay_2','relay_3','brume_0','brume_1','brume_2','brume_3','luminaire','canopy','ceramic','carving')){
    $pic = [Drawing.Image]::FromFile((Resolve-Path "qa/finishes/stock/$id.png"))
    $tile = [Drawing.Bitmap]::new(1024,1024,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $gfx = [Drawing.Graphics]::FromImage($tile)
    $gfx.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $gfx.PixelOffsetMode=[Drawing.Drawing2D.PixelOffsetMode]::Half
    $wrap = [Drawing.Imaging.ImageAttributes]::new()
    $wrap.SetWrapMode([Drawing.Drawing2D.WrapMode]::Tile)
    $gfx.DrawImage($pic,[Drawing.Rectangle]::new(0,0,1024,1024),0,0,$pic.Width,$pic.Height,[Drawing.GraphicsUnit]::Pixel,$wrap)
    $tile.Save((Join-Path $dest.FullName "$id.png"),[Drawing.Imaging.ImageFormat]::Png)
    $gfx.Dispose()
    $tile.Dispose()
    $wrap.Dispose()
    $pic.Dispose()
}
# Each source contains four rooms, in reading order. Clamp away the cut
# between photos before packing the 4 x 3 parallax sheets.
foreach ($name in @("cabinets","windows")) {
    $sources = if ($name -eq "cabinets") {@("room_0","room_1","room_2")} else {@("room_3","room_4","duct")}
    $tile = [Drawing.Bitmap]::new(2048,1536,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $gfx = [Drawing.Graphics]::FromImage($tile)
    $gfx.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $gfx.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
    for ($row=0; $row -lt 3; $row++) {
        $pic = [Drawing.Image]::FromFile((Resolve-Path ("qa/finishes/stock/"+$sources[$row]+".png")))
        for ($i=0; $i -lt 4; $i++) {
            $from = [Drawing.Rectangle]::new(9+($i%2)*627,15+[math]::Floor($i/2)*627,609,597)
            $to = [Drawing.Rectangle]::new($i*512,$row*512,512,512)
            $gfx.DrawImage($pic,$to,$from,[Drawing.GraphicsUnit]::Pixel)
        }
        $pic.Dispose()
    }
    $tile.Save((Join-Path $dest.FullName "$name.png"),[Drawing.Imaging.ImageFormat]::Png)
    $gfx.Dispose()
    $tile.Dispose()
}
