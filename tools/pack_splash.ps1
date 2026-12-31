# One stream per pair for exact A/B seek, plus a new-surface-only reel.
param([string]$Encoder='ffmpeg', [string[]]$Only=@(), [switch]$ReelOnly, [switch]$GorgeOnly, [switch]$Waterline, [switch]$Rapids, [switch]$Underwater, [switch]$Fidelity, [switch]$Wet, [switch]$Impacts, [switch]$Response, [switch]$Breakup, [switch]$Materials, [switch]$Volume, [switch]$Motion)
$ErrorActionPreference='Stop'
$root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids3'
$clips=[ordered]@{
    entry='lake/entry'
    wake='jing/wake'
    pier='jing/pier'
    brook='jing/brook'
    lake='lake/shore'
    shore='brumere/shore'
    jetty='brumere/pier'
    piles='brumere/piles'
    harbor='vesper/harbor'
    wall='vesper/breakwater'
}
$filmName='REDSHIFT-splash.mp4'
$duration=120
$fps=30
if ($Volume -or $Motion) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater -or $Fidelity -or $Wet -or $Impacts -or $Response -or $Breakup -or $Materials -or ($Volume -and $Motion)) {throw 'Select one review at a time.'}
    $folder=if ($Motion) {'qa/liquids14'} else {'qa/liquids13'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) $folder
    $filmName=if ($Motion) {'REDSHIFT-motion.mp4'} else {'REDSHIFT-volume.mp4'}
    $fps=60
    $clips=[ordered]@{
        wall='vesper/wall'
        splash='brumere/splash'
        walk='brumere/walk'
        pile='brumere/pile'
        shore='brumere/shore'
        rock='jing/rock'
        wake='jing/wake'
        crest='vesper/crest'
    }
} elseif ($Materials) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater -or $Fidelity -or $Wet -or $Impacts -or $Response -or $Breakup) {throw 'Select the materials review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids12'
    $filmName='REDSHIFT-materials.mp4'
    $fps=60
    $clips=[ordered]@{
        lake='brumere/lake'
        jet='brumere/return'
        shallows='brumere/shallows'
        pier='brumere/pier'
        dive='brumere/dive'
        channel='jing/channel'
        brook='jing/brook'
        harbor='vesper/harbor'
        swell='vesper/swell'
        road='vesper/road'
        bead='vesper/bead'
    }
} elseif ($Breakup) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater -or $Fidelity -or $Wet -or $Impacts -or $Response) {throw 'Select the breakup review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids11'
    $filmName='REDSHIFT-breakup.mp4'
    $fps=60
    $clips=[ordered]@{
        gutter='vesper/gutter'
        lake='brumere/return'
        jet='vesper/jet'
        crest='vesper/crest'
        breaker='vesper/breaker'
        lip='brumere/lip'
        pile='brumere/pile'
        wake='jing/wake'
        whitewater='jing/whitewater'
    }
} elseif ($Response) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater -or $Fidelity -or $Wet -or $Impacts) {throw 'Select the water response review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids10'
    $filmName='REDSHIFT-response.mp4'
    $clips=[ordered]@{
        impact='brumere/impact'
        cross='brumere/cross'
        wind='brumere/wind'
        spray='brumere/spray'
        dive='brumere/dive'
        river='jing/river'
        fall='jing/fall'
        rock='jing/rock'
        port='vesper/port'
        wall='vesper/wall'
        rain='vesper/rain'
        canal='station/canal'
        cup='station/cup'
    }
} elseif ($Impacts) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater -or $Fidelity -or $Wet) {throw 'Select the impacts review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids9'
    $filmName='REDSHIFT-impact.mp4'
    $clips=[ordered]@{
        bow='brumere/bow'
        side='brumere/side'
        swash='brumere/swash'
        shoulder='gorge/shoulder'
        narrows='gorge/split'
        strike='jing/strike'
        fork='jing/split'
        breaker='vesper/breaker'
        wash='vesper/wash'
    }
} elseif ($Wet) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater -or $Fidelity) {throw 'Select the wet materials review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids8'
    $filmName='REDSHIFT-wet.mp4'
    $duration=90
    $clips=[ordered]@{
        stone='bed/stone'
        shingle='bed/shingle'
        gravel='jing/gravel'
        shore='jing/shore'
        spray='jing/spray'
        collar='brumere/collar'
        deck='brumere/deck'
        kerb='vesper/kerb'
        taxi='vesper/taxi'
        pane='vesper/pane'
    }
} elseif ($Fidelity) {
    if ($Waterline -or $Rapids -or $GorgeOnly -or $Underwater) {throw 'Select the 60 fps review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids7'
    $filmName='REDSHIFT-water-60.mp4'
    $fps=60
    $clips=[ordered]@{
        lake='brumere/lake'
        pier='brumere/pier'
        rapid='brumere/rapid'
        river='jing/river'
        wake='jing/wake'
        brook='jing/brook'
        harbor='vesper/harbor'
        wall='vesper/wall'
        window='dive/window'
        stone='dive/stone'
    }
} elseif ($Underwater) {
    if ($Waterline -or $Rapids -or $GorgeOnly) {throw 'Select the underwater review separately.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids6'
    $filmName='REDSHIFT-underwater.mp4'
    $duration=90
    $clips=[ordered]@{
        hull='jing/up'
        arch='jing/enter'
        riverbed='jing/bed'
        inlet='brumere/enter'
        shingle='brumere/bed'
        trestle='brumere/up'
        quay='vesper/enter'
        seabed='vesper/bed'
        neon='vesper/up'
    }
} elseif ($Rapids) {
    if ($Waterline -or $GorgeOnly) {throw 'Rapids selects the fifth review. Use it separately from Waterline and GorgeOnly.'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids5'
    $filmName='REDSHIFT-rapids.mp4'
    $clips=[ordered]@{
        run='spring/run'
        race='spring/race'
        brink='spring/brink'
        fall='spring/fall'
        reach='gorge/reach'
        stone='gorge/stone'
        ford='gorge/ford'
        pier='jing/pier'
        wake='jing/wake'
        river='jing/river'
    }
} elseif ($Waterline) {
    if ($GorgeOnly) {throw 'GorgeOnly belongs to the third review'}
    $root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids4'
    $filmName='REDSHIFT-waterline.mp4'
    $clips=[ordered]@{
        rock='brumere/stone'
        jetty='brumere/pier'
        shingle='brumere/shingle'
        rush='brumere/reeds'
        flats='brumere/shore'
        lake='lake/reeds'
        wade='lake/wade'
        hull='jing/hull'
        pier='jing/pier'
        brook='jing/bank'
        lily='jing/shore'
        canal='station/canal'
        pond='station/pond'
        reed='station/reed'
        crossing='station/crossing'
    }
}
$settings=@('-an','-c:v','libx264','-pix_fmt','yuv420p','-movflags','+faststart','-threads','6','-preset','fast')
if (!$Only.Count -and !$Waterline -and !$Rapids -and !$Underwater -and !$Fidelity -and !$Wet -and !$Impacts -and !$Response -and !$Breakup -and !$Materials -and !$Volume -and !$Motion) {
    $gorge=Join-Path $root 'REDSHIFT-gorge.mp4'
    & $Encoder -hide_banner -loglevel error -y -framerate 30 -i (Join-Path $root 'gorge/shore/%d.jpg') -framerate 30 -i (Join-Path $root 'gorge/entry/%d.jpg') -filter_complex '[0:v][1:v]concat=n=2:v=1:a=0[river]' -map '[river]' -frames:v 240 -crf 15 @settings $gorge
    if ($LASTEXITCODE) {throw 'Could not assemble river reel'}
    & $Encoder -hide_banner -loglevel error -xerror -i $gorge -f null -
    if ($LASTEXITCODE) {throw 'Could not decode river reel'}
    if ($GorgeOnly) {return}
}
$movie=@()
$filters=@()
$inputs=''
$i=0
foreach ($id in $clips.Keys) {
    if ($Only.Count -and $id -notin $Only) {continue}
    $area,$shot=$clips[$id].Split('/')
    $pair=@()
    foreach ($revision in 'before','after') {
        $dir=Join-Path $root "$area/$revision/$shot"
        foreach ($n in 0..($duration-1)) {
            $file=Get-Item -LiteralPath (Join-Path $dir "$n.jpg")
            if (!$file.Length) { throw "Empty frame $file" }
        }
        $frames=@('-framerate',$fps,'-i',(Join-Path $dir '%d.jpg'))
        $pair+=$frames
    }
    $movie+=$frames
    $filters+="[$($i):v]trim=end_frame=$duration,setpts=PTS-STARTPTS[v$i]"
    $inputs+="[v$i]"
    $i++
    if ($ReelOnly) { continue }
    $output=Join-Path $root "$id.mp4"
    & $Encoder -hide_banner -loglevel error -y @pair -filter_complex 'vstack=inputs=2' -frames:v $duration -crf 17 @settings $output
    if ($LASTEXITCODE) {throw "Could not encode $id"}
    Write-Output "Packed $id"
}
if ($Only.Count) {return}
if ($Underwater) {
    # The last shot uses the new control, so it has no matching old take.
    foreach ($n in 0..119) {
        $file=Get-Item -LiteralPath (Join-Path $root "lake/$n.jpg")
        if (!$file.Length) { throw "Empty frame $file" }
    }
    $movie+=@('-framerate',30,'-i',(Join-Path $root 'lake/%d.jpg'))
    $filters+="[$($i):v]trim=end_frame=120,setpts=PTS-STARTPTS[v$i]"
    $inputs+="[v$i]"
    $i++
}
$filters+="$($inputs)concat=n=$i`:v=1:a=0[film]"
$reel=Join-Path $root $filmName
& $Encoder -hide_banner -loglevel error -y @movie -filter_complex ($filters -join ';') -map '[film]' -crf 15 @settings $reel
if ($LASTEXITCODE) {throw 'Could not assemble reel'}
foreach ($item in (@($reel)+@($clips.Keys | ForEach-Object {Join-Path $root "$_.mp4"}))) {
    & $Encoder -hide_banner -loglevel error -xerror -i $item -f null -
    if ($LASTEXITCODE) {throw "Decode failure in $item"}
}
Get-Item -LiteralPath $reel
