@echo off
setlocal
set "WORLD=res://worlds/jing/jinglan.tscn"
if /i "%~2"=="photo" set "WORLD=res://worlds/jing/jinglan_photo.tscn"
rem Launch the standalone Jinglan world with Godot's default audio device.
set "GODOT=%~1"
if not defined GODOT if exist "%~dp0godot.exe" set "GODOT=%~dp0godot.exe"
if not defined GODOT for %%G in ("%~dp0Godot_v4.8*.exe") do if not exist "%%~fG\" set "GODOT=%%~fG"
if not defined GODOT for /f "delims=" %%G in ('where godot.exe 2^>nul') do set "GODOT=%%G"
if not defined GODOT if exist "D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT=D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not defined GODOT if exist "D:\Godot\godot.exe" set "GODOT=D:\Godot\godot.exe"
if not exist "%GODOT%" (
  echo Drag the Godot 4.8 executable onto Run_Jinglan.bat.
  pause
  exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" goto import
call "%~dp0tools\patina\check_cache.bat" jing
if errorlevel 1 goto import
if not exist "%~dp0game\.godot\imported\leaves.ogg-*.oggvorbisstr" goto import
if not exist "%~dp0game\.godot\imported\mossy_rock_diff_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\mossy_rock_nor_gl_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\mossy_rock_rough_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\anchor.svg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\wind.svg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\compass.svg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\feather.svg-*.ctex" goto import
rem Both cameras use the same assets. Refresh older installations as well.
for /r "%~dp0game\worlds\jing\materials" %%F in (*.hdr *.jpg) do if not exist "%~dp0game\.godot\imported\%%~nxF-*.ctex" goto import
for /r "%~dp0game\worlds\jing\materials" %%F in (*.gltf) do if not exist "%~dp0game\.godot\imported\%%~nxF-*.scn" goto import
if exist "%~dp0game\.godot\imported\concrete_diff_1k.jpg-*.ctex" goto play
:import
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 (
  echo Import failed. Open game\project.godot in the Godot 4.8 editor.
  pause
  exit /b 1
)
:play
start "" "%GODOT%" --path "%~dp0game" %WORLD%
