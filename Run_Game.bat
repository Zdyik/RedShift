@echo off
setlocal
rem Launch the playable chapter with Godot's default audio device.
set "GODOT=%~1"
if not defined GODOT if exist "%~dp0godot.exe" set "GODOT=%~dp0godot.exe"
if not defined GODOT for %%G in ("%~dp0Godot_v4.8*.exe") do if not exist "%%~fG\" set "GODOT=%%~fG"
if not defined GODOT for /f "delims=" %%G in ('where godot.exe 2^>nul') do set "GODOT=%%G"
if not defined GODOT if exist "D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT=D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
  echo Drag the Godot 4.8 executable onto Run_Game.bat.
  pause
  exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" goto import
for %%A in (visor.webp kestrel_scan.png) do if not exist "%~dp0game\.godot\imported\%%A-*.ctex" goto import
call "%~dp0tools\patina\check_cache.bat" relay
if errorlevel 1 goto import
if not exist "%~dp0game\.godot\imported\bay_kit.glb-*.scn" goto import
for %%G in ("%~dp0game\.godot\imported\orbit.ogg-*.oggvorbisstr") do if exist "%%G" goto play
:import
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 (
  echo Import failed. Open game\project.godot in the Godot 4.8 editor.
  pause
  exit /b 1
)
:play
start "" "%GODOT%" --path "%~dp0game"
