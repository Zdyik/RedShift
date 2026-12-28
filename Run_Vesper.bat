@echo off
setlocal
rem Launch the standalone Vesper surface without advancing Chapter 1.
set "GODOT=%~1"
if not defined GODOT if exist "%~dp0godot.exe" set "GODOT=%~dp0godot.exe"
if not defined GODOT for %%G in ("%~dp0Godot_v4.8*.exe") do if not exist "%%~fG\" set "GODOT=%%~fG"
if not defined GODOT for /f "delims=" %%G in ('where godot.exe 2^>nul') do set "GODOT=%%G"
if not defined GODOT if exist "D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT=D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not defined GODOT if exist "D:\Godot\godot.exe" set "GODOT=D:\Godot\godot.exe"
if not exist "%GODOT%" (
  echo Drag the Godot 4.8 executable onto Run_Vesper.bat.
  pause
  exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" goto import
call "%~dp0tools\patina\check_cache.bat" vesper
if errorlevel 1 goto import
for %%A in (canopy cabinets windows luminaire ceramic carving) do if not exist "%~dp0game\.godot\imported\%%A.png-*.ctex" goto import
for %%A in (wall blades shops fins paper) do if not exist "%~dp0game\.godot\imported\%%A.png-*.ctex" goto import
goto play
:import
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 (
  echo Import failed. Open game\project.godot in the Godot 4.8 editor.
  pause
  exit /b 1
)
:play
start "" "%GODOT%" --path "%~dp0game" res://scenes/vesper.tscn
