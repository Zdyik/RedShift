# Build a light, synchronized comparison reel from the eight vertically
# stacked pairs produced by pack_splash.ps1 -Motion. No new game capture.
param([string]$Encoder='ffmpeg',[string]$Font="$env:WINDIR/Fonts/msyh.ttc")
$ErrorActionPreference='Stop'
$root=Join-Path (Split-Path -Parent $PSScriptRoot) 'qa/liquids14'
$fontPath=(Resolve-Path -LiteralPath $Font).Path.Replace('\','/').Replace(':','\:')
$views=[ordered]@{
    wall='维斯珀  ·  海浪撞堤'
    splash='布鲁梅尔  ·  水冠断裂   /   0.5×'
    walk='布鲁梅尔  ·  涉水入湖'
    pile='布鲁梅尔  ·  桥桩回流'
    shore='布鲁梅尔  ·  浅岸退浪'
    rock='镜岚  ·  急流撞石'
    wake='镜岚  ·  行船尾浪'
    crest='维斯珀  ·  交叉浪'
}
$sources=@()
$sequence=''
$steps=@()
$labels=@()
$i=0
foreach($name in $views.Keys){
    $sources+=@('-threads',2,'-i',(Join-Path $root "$name.mp4"))
    $steps+="[$($i):v]setpts=PTS-STARTPTS[s$i]"
    $sequence+="[s$i]"
    $title=('{0:00}   /   {1}' -f ($i+1),$views[$name])
    $labels+="drawtext=fontfile='$fontPath':text='$title':fontcolor=0xc0d8de:fontsize=24:x=(w-tw)/2:y=19:enable='between(n,$($i*120),$($i*120+119))'"
    $i++
}
$steps+="$($sequence)concat=n=$($i):v=1:a=0,scale=960:1080:flags=lanczos,split=2[a][b]"
$steps+='[a]crop=960:540:0:0[old]'
$steps+='[b]crop=960:540:0:540[new]'
$labels+="drawtext=fontfile='$fontPath':text='改前':fontcolor=white:fontsize=26:x=26:y=17"
$labels+="drawtext=fontfile='$fontPath':text='改后':fontcolor=0x95e6d5:fontsize=26:x=w-tw-26:y=17"
$steps+="[old][new]hstack=inputs=2,pad=1920:600:0:60:color=0x0b181e,drawbox=x=959:y=60:w=2:h=540:c=0x0b181e:t=fill,$($labels -join ',')[out]"
$target=Join-Path $root 'REDSHIFT-comparison.mp4'
& $Encoder -hide_banner -loglevel error -y @sources -filter_complex ($steps -join ';') -map '[out]' -an -c:v libx264 -threads 6 -preset fast -pix_fmt yuv420p -crf 19 -movflags +faststart $target
if ($LASTEXITCODE) {throw 'Failed to render comparison.'}
& $Encoder -hide_banner -xerror -loglevel error -i $target -f null -
if ($LASTEXITCODE) {throw 'Failed to decode comparison.'}
Get-Item -LiteralPath $target
