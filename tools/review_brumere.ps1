# From the project root, run .\tools\review_brumere.ps1 to remeasure.
# Add -Capture to recapture form/after, leaving craft/ untouched.
param(
    [switch]$Capture,
    [string]$Godot = "D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe",
    [string]$Python = "python"
)
$ErrorActionPreference = "Stop"
$priorPath = $env:PYTHONPATH
$priorEncoding = $env:PYTHONUTF8
Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $report = "qa/evidence/brumere/form"
    $env:PYTHONUTF8 = "1"
    if (Test-Path -LiteralPath "qa/evidence/vector/lib/cv2") {
        # Prefer the existing project-local station audit environment for its
        # matching Python minor version. Leave other interpreters unchanged.
        $suffix = & $Python -c "import sys; print(sys.implementation.cache_tag.replace('cpython-', 'cp'))"
        if (Test-Path "qa/evidence/vector/lib/numpy/_core/*.$suffix-*.pyd") {
            $env:PYTHONPATH = (Resolve-Path -LiteralPath "qa/evidence/vector/lib").Path + [IO.Path]::PathSeparator + $priorPath
        }
    }
    & $Python tools/test_brumere_forms.py
    if ($LASTEXITCODE -ne 0) { throw "Check Python, NumPy, OpenCV and the detector tests." }
    if ($Capture) {
        if (!(Test-Path -LiteralPath $Godot -PathType Leaf)) { $Godot = (Get-Command godot -CommandType Application).Source }
        New-Item -ItemType Directory -Force -Path $report | Out-Null
        & $Godot --headless --path game --import
        if ($LASTEXITCODE -ne 0) { throw "Godot import failed." }
        foreach ($job in "streetlife","optics","craft","camera:high","views","camera:medium","camera:low") {
            $test, $tier = $job.Split(":")
            $logName = if ($tier) { $tier } else { $test }
            $log = Join-Path $report "$logName.log"
            $options = @("form")
            if ($tier) { $options += "quality=$tier" }
            Write-Output "Rendering $job"
            & $Godot --path game --audio-driver Dummy --resolution 1600x900 --quit-after 5200 -s "res://tests/brumere_$test.gd" -- @options *> $log
            if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|FAIL |Missing depth|timed out' -Quiet)) {
                throw "Check Godot output in $log"
            }
        }
    }
    & $Python tools/brumere_forms.py
    if ($LASTEXITCODE -ne 0) { throw "Brumere audit failed." }
    Write-Output (Resolve-Path -LiteralPath "$report/index.html").Path
}
finally {
    $env:PYTHONPATH = $priorPath
    $env:PYTHONUTF8 = $priorEncoding
    Pop-Location
}
