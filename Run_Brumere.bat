@echo off
setlocal
rem Launch the standalone Brumere world with Godot's default audio device.
set "GODOT=%~1"
if not defined GODOT if exist "%~dp0godot.exe" set "GODOT=%~dp0godot.exe"
if not defined GODOT for %%G in ("%~dp0Godot_v4.8*.exe") do if not exist "%%~fG\" set "GODOT=%%~fG"
if not defined GODOT for /f "delims=" %%G in ('where godot.exe 2^>nul') do set "GODOT=%%G"
if not defined GODOT if exist "D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT=D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not defined GODOT if exist "D:\Godot\godot.exe" set "GODOT=D:\Godot\godot.exe"
if not exist "%GODOT%" (
  echo Drag the Godot 4.8 executable onto Run_Brumere.bat.
  pause
  exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" goto import
if not exist "%~dp0game\.godot\imported\leaves.ogg-*.oggvorbisstr" goto import
if not exist "%~dp0game\.godot\imported\bark_willow_diff_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\rough_linen_diff_1k.jpg-*.ctex" goto import
if exist "%~dp0game\.godot\imported\broadsides.png-*.ctex" goto play
:import
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 (
  echo Import failed. Open game\project.godot in the Godot 4.8 editor.
  pause
  exit /b 1
)
:play
start "" "%GODOT%" --path "%~dp0game" res://worlds/brumere/brumere.tscn
