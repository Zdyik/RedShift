# Output a silent in-engine reel plus one stacked A/B file per matched shot.
# A/B shares a single video clock. Rows 0..899 are the prior revision.
param([string]$Encoder = 'ffmpeg')
$ErrorActionPreference = 'Stop'
$root = Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids2'
$clips = @(
    @('drain','vesper/before/drain','vesper/after/drain',90),
    @('pier','jing/before/pier','jing/after/pier',90),
    @('pair','prior/pair','new/pair',120),
    @('step','prior/step','new/step',120),
    @('wake','jing/before/wake','jing/after/wake',90),
    @('brook','jing/before/brook','jing/after/brook',90),
    @('rain','vesper/before/motion','vesper/after/motion',90),
    @('tide',$null,'brumere/after/motion',90)
)
$settings = @('-an','-c:v','libx264','-pix_fmt','yuv420p','-movflags','+faststart','-preset','fast','-threads','6')
$movie = @()
$filters = @()
$sources = ''
for ($i=0; $i -lt $clips.Count; $i++) {
    $id,$prior,$next,$count = $clips[$i]
    $rate = if ($id -eq 'tide') { 60 } else { 30 }
    foreach ($dir in @($prior,$next)) {
        if (!$dir) { continue }
        foreach ($n in 0..($count-1)) {
            $file = Get-Item -LiteralPath (Join-Path $root "$dir/$n.jpg")
            if (!$file.Length) { throw "Empty input $file" }
        }
    }
    $inputFrames = @('-framerate',$rate,'-i',(Join-Path $root "$next/%d.jpg"))
    $movie += $inputFrames
    $filters += "[$($i):v]trim=end_frame=$count,setpts=PTS-STARTPTS,fps=30[v$i]"
    $sources += "[v$i]"
    if (!$prior) { continue }
    $output = Join-Path $root "$id.mp4"
    $reference = Join-Path $root "$prior/%d.jpg"
    & $Encoder -hide_banner -loglevel error -y -framerate 30 -i $reference @inputFrames -filter_complex 'vstack=inputs=2' -frames:v $count -crf 17 @settings $output
    if ($LASTEXITCODE -ne 0) { throw "Could not encode $id" }
    Write-Output "Packed $id"
}
$filters += "$($sources)concat=n=$($clips.Count):v=1:a=0[film]"
$reel = Join-Path $root 'REDSHIFT-flow.mp4'
& $Encoder -hide_banner -loglevel error -y @movie -filter_complex ($filters -join ';') -map '[film]' -crf 15 @settings $reel
if ($LASTEXITCODE -ne 0) { throw 'Could not assemble reel' }
& $Encoder -hide_banner -loglevel error -xerror -i $reel -f null -
if ($LASTEXITCODE -ne 0) { throw 'Could not decode reel' }
Get-Item -LiteralPath $reel
