# Pack the five 30 fps Godot sequences without retiming or grading them.
param([string]$Encoder = 'ffmpeg')
$ErrorActionPreference = 'Stop'
$root = Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids'
$inputs = @()
foreach ($clip in 'rain','wade','wake','falls','tide') {
    $dir = Join-Path $root "motion/$clip"
    foreach ($n in 0..89) {
        $file = Get-Item -LiteralPath (Join-Path $dir "$n.jpg")
        if (!$file.Length) { throw "Empty frame $file" }
    }
    $inputs += @('-framerate','30','-i',(Join-Path $dir '%d.jpg'))
}
$out = Join-Path $root 'REDSHIFT-water.mp4'
$filters = (0..4 | ForEach-Object { "[$($_):v]trim=end_frame=90,setpts=PTS-STARTPTS[v$_]" }) -join ';'
$filters += ';[v0][v1][v2][v3][v4]concat=n=5:v=1:a=0[film]'
& $Encoder -hide_banner -loglevel error -y @inputs -filter_complex $filters -map '[film]' -an -c:v libx264 -crf 15 -pix_fmt yuv420p -movflags +faststart -threads 6 $out
if ($LASTEXITCODE -ne 0) { throw 'Water preview encoding failed' }
& $Encoder -hide_banner -loglevel error -xerror -i $out -f null -
if ($LASTEXITCODE -ne 0) { throw 'Water preview decoding failed' }
Get-Item -LiteralPath $out
