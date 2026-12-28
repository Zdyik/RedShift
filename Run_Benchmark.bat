@echo off
rem REDSHIFT Chapter 1 frame-time benchmark, 1080p, High preset. About three minutes.
rem Drag your Godot 4.8 executable onto this file, or put godot.exe in this folder or on PATH.
setlocal
set "GODOT=%~1"
if "%GODOT%"=="" if exist "%~dp0godot.exe" set "GODOT=%~dp0godot.exe"
if "%GODOT%"=="" for %%G in ("%~dp0Godot_v4.8*.exe") do set "GODOT=%%~G"
if "%GODOT%"=="" for /f "delims=" %%G in ('where godot 2^>nul') do set "GODOT=%%G"
if not defined GODOT if exist "D:\Godot\godot.exe" set "GODOT=D:\Godot\godot.exe"
if "%GODOT%"=="" (
  echo Godot was not found. Drag your Godot 4.8 executable onto Run_Benchmark.bat.
  pause
  exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" goto import
call "%~dp0tools\patina\check_cache.bat" relay
if errorlevel 1 goto import
if not exist "%~dp0game\.godot\imported\orbit.ogg-*.oggvorbisstr" goto import
for %%A in (campaign.png street_goods.png prop_print.png town_signs.webp visor.webp kestrel_scan.png redshift.svg cinder.png nereid.png sky.png sun.png vesper.png) do if not exist "%~dp0game\.godot\imported\%%A-*.ctex" goto import
for %%A in (bay hold crew hall passage engine control) do if not exist "%~dp0game\.godot\imported\%%A_kit.glb-*.scn" goto import
if not exist "%~dp0game\.godot\imported\relief_normal.webp-*.ctexarray" goto import
goto run
:import
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 exit /b 1
:run
"%GODOT%" --path "%~dp0game" --windowed --audio-driver Dummy --resolution 1920x1080 --script res://tests/ch01_bench.gd -- ch=1 q=2 test=relay only=orbit,road,approach,lock
if errorlevel 1 exit /b 1
"%GODOT%" --path "%~dp0game" --windowed --audio-driver Dummy --resolution 1920x1080 --script res://tests/ch01_bench.gd -- ch=1 q=2 test=relay docked=1 add=1 only=hangar,berth,wall,engine,mess,lift,noodles,platform,park
if errorlevel 1 exit /b 1
echo.
echo Results are in "%~dp0ch01_bench.csv"
pause
