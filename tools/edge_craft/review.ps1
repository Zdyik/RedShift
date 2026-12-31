# One capture at a time. Do not terminate other sessions. Run this from the workspace.
[CmdletBinding()]
param(
    [string]$Godot = "godot",
    [ValidateSet("before","after")][string]$Stage = "after",
    [ValidateSet("jing","brumere","vesper","station")][string[]]$Scenes = @("jing","brumere","vesper","station")
)
$ErrorActionPreference = "Stop"
$repo = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$project = Join-Path $repo "game"
$review = Join-Path $repo "qa/evidence/edge_craft"
New-Item -ItemType Directory -Force -Path $review | Out-Null
$engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
foreach ($scene in $Scenes) {
    $busy = Get-Process -Name "Godot*" -ErrorAction SilentlyContinue
    if ($busy) { throw "Close the running Godot instance first. PID $($busy.Id -join ', ')" }
    $station = $scene -eq "station"
    $test = if ($station) { "ch01_wear" } else { "$($scene)_trim" }
    $log = Join-Path $review "$($test)_$Stage.log"
    $size = if ($station) { "1600x960" } else { "1600x900" }
    $fps = if ($station) { 60 } else { 30 }
    $options = if ($station) {
        @("test=districts","ch=1","q=2","docked=1","manual_dialog=1","capture_set=edge_$Stage")
    } elseif ($scene -eq "jing") { @("photo","edges") } else { @("review","edges") }
    $mark = if ($station) { "DISTRICTS OK" } else { "$($scene.ToUpperInvariant()) TRIM OK" }
    $started = Get-Date
    & $engine --path $project --resolution $size --fixed-fps $fps --disable-vsync --audio-driver Dummy --quit-after 6000 --script "res://tests/$test.gd" -- @options "tag=$Stage" *> $log
    if ($LASTEXITCODE -ne 0 -or !(Select-String -SimpleMatch -Path $log -Pattern $mark -Quiet) -or
        (Select-String -Path $log -Pattern "(^| )ERROR:|^FAIL " -Quiet)) { throw "Capture failed. Check $log" }
    $lines = Get-Content $log
    $shots = if ($station) { $lines -like 'OK PHOTO *' } elseif ($scene -eq 'vesper') { $lines -like 'WALL *' } else { $lines -like 'TRIM *' }
    $minimum = @{jing=14; brumere=8; vesper=11; station=23}
    if ($shots.Count -lt $minimum[$scene]) { throw "Missing views. Check $log" }
    foreach ($line in $shots) {
        $key = ($line -split ' ')[1]
        $file = Join-Path $review "$Stage/$key.png"
        if ($station) { $file = Join-Path $review "../surfaces/edge_$Stage/$(($line -split ' ')[2]).jpg" }
        if ((Get-Item -LiteralPath $file).LastWriteTime -lt $started) { throw "Stale frame $file" }
    }
    Write-Output "$scene $($shots.Count) captures OK"
}
$log = Join-Path $review "edge_profiles.log"
& $engine --headless --path $project --script res://tests/edge_profiles.gd *> $log
if ($LASTEXITCODE -ne 0 -or !(Select-String -SimpleMatch -Path $log -Pattern "EDGE PROFILES failures 0" -Quiet)) { throw "Profile check failed. Check $log" }
foreach ($page in "index.html","profiles.html") {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $page) -Destination $review
}
