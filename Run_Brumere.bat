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
call "%~dp0tools\patina\check_cache.bat" brume
if errorlevel 1 goto import
if not exist "%~dp0game\.godot\imported\brumere_outcrops.glb-*.scn" goto import
for /R "%~dp0game\worlds\brumere\nature" %%T in (*.jpg) do if not exist "%~dp0game\.godot\imported\%%~nxT-*.ctex" goto import
for %%T in ("%~dp0game\worlds\jing\materials\forest\*.jpg") do if not exist "%~dp0game\.godot\imported\%%~nxT-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\leaves.ogg-*.oggvorbisstr" goto import
if not exist "%~dp0game\.godot\imported\bark_willow_diff_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\rough_linen_diff_1k.jpg-*.ctex" goto import
for %%T in ("%~dp0game\worlds\brumere\prints\*.png") do if not exist "%~dp0game\.godot\imported\%%~nxT-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\vintage_suitcase_1k.gltf-*.scn" goto import
if not exist "%~dp0game\.godot\imported\wicker_basket_01_1k.gltf-*.scn" goto import
if not exist "%~dp0game\.godot\imported\wooden_crate_01_1k.gltf-*.scn" goto import
if not exist "%~dp0game\.godot\imported\Lantern_01_1k.gltf-*.scn" goto import
if not exist "%~dp0game\.godot\imported\ScatteredLeaves001_1K-PNG_Color.png-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\Scratches001_1K-JPG_Opacity.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\SurfaceImperfections001_1K-JPG_Opacity.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\Fingerprints001_1K-JPG_Opacity.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\rusty_metal_06_nor_gl_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\rusty_metal_06_arm_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\rusty_metal_06_diff_1k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\concrete_pavement_02_diff_2k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\concrete_pavement_02_disp_2k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\concrete_pavement_02_nor_gl_2k.jpg-*.ctex" goto import
if not exist "%~dp0game\.godot\imported\concrete_pavement_02_rough_2k.jpg-*.ctex" goto import
if exist "%~dp0game\.godot\imported\cobblestone_floor_09_nor_gl_2k.jpg-*.ctex" goto play
:import
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 (
  echo Import failed. Open game\project.godot in the Godot 4.8 editor.
  pause
  exit /b 1
)
:play
start "" "%GODOT%" --path "%~dp0game" res://worlds/brumere/brumere.tscn
