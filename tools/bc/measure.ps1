# Read only. Fixed screen rectangles in the original 16:9 JPEGs.
Add-Type -AssemblyName System.Drawing
$evidence = Join-Path $PSScriptRoot '../../qa/evidence'
function Measure-ReviewPatch([string]$source, [string]$file, $left, $top, $right, $bottom) {
    foreach ($batch in @($source,'bc')) {
        $path = (Resolve-Path -LiteralPath (Join-Path $evidence "$batch/$file.jpg")).Path
        $pic = [System.Drawing.Bitmap]::new($path)
        try {
            $count = $sum = $squared = $black = $bright = 0.0
            for ($y=[Math]::Floor($top*$pic.Height); $y -lt $bottom*$pic.Height; $y+=2) {
                for ($x=[Math]::Floor($left*$pic.Width); $x -lt $right*$pic.Width; $x+=2) {
                    $rgb = $pic.GetPixel($x,$y)
                    $v = [Math]::Round(.2126*$rgb.R + .7152*$rgb.G + .0722*$rgb.B)
                    $count++
                    $sum += $v
                    $squared += $v*$v
                    if ($v -le 16) { $black++ }
                    if ($v -ge 230) { $bright++ }
                }
            }
            $mean = $sum / $count
            [pscustomobject]@{
                View = $file
                Batch = $batch
                Mean = [Math]::Round($mean,1)
                SD = [Math]::Round([Math]::Sqrt([Math]::Max(0.,$squared/$count-$mean*$mean)),1)
                DarkPct = [Math]::Round(100*$black/$count,1)
                BrightPct = [Math]::Round(100*$bright/$count,1)
            }
        } finally { $pic.Dispose() }
    }
}
Measure-ReviewPatch sweep vesper/market_entrance .037 .195 .189 .308
Measure-ReviewPatch sweep vesper/afterglow_entrance .037 .195 .189 .308
Measure-ReviewPatch sweep jing/capital_entry_night .295 .052 .725 .176
Measure-ReviewPatch bc/before ship/ship_med_cabinet .435 .217 .52 .315
Measure-ReviewPatch bc/before station/D0_stop_06_reverse .37 .425 .74 .545
Measure-ReviewPatch bc/before station/D0_stop_07_reverse .14 .48 .265 .594
Measure-ReviewPatch bc/before station/M2_stop_04_bare .522 .282 .565 .423
Measure-ReviewPatch bc/before station/M2_stop_05_bare .522 .282 .565 .423
Measure-ReviewPatch bc/before flight/pulse_0740 .054 .827 .185 .945
