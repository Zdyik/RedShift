@echo off
rem REDSHIFT Chapter 1 frame-time benchmark, 1080p, High preset. About three minutes.
rem Drag your Godot 4.8 executable onto this file, or put godot.exe in this folder or on PATH.
setlocal
set "GODOT=%~1"
if "%GODOT%"=="" if exist "%~dp0godot.exe" set "GODOT=%~dp0godot.exe"
if "%GODOT%"=="" for %%G in ("%~dp0Godot_v4.8*.exe") do set "GODOT=%%~G"
if "%GODOT%"=="" for /f "delims=" %%G in ('where godot 2^>nul') do set "GODOT=%%G"
if "%GODOT%"=="" (
  echo Godot was not found. Drag your Godot 4.8 executable onto Run_Benchmark.bat.
  pause
  exit /b 1
)
for %%G in ("%~dp0game\.godot\imported\town_signs.webp-*.ctex") do if exist "%%G" goto run
"%GODOT%" --headless --path "%~dp0game" --import
:run
"%GODOT%" --path "%~dp0game" --windowed --audio-driver Dummy --resolution 1920x1080 --script res://tests/ch01_bench.gd -- ch=1 q=2 test=relay only=orbit,road,approach,lock
if errorlevel 1 exit /b 1
"%GODOT%" --path "%~dp0game" --windowed --audio-driver Dummy --resolution 1920x1080 --script res://tests/ch01_bench.gd -- ch=1 q=2 test=relay docked=1 add=1 only=hangar,berth,wall,engine,mess,lift,noodles,platform,park
if errorlevel 1 exit /b 1
echo.
echo Results are in "%~dp0ch01_bench.csv"
pause
