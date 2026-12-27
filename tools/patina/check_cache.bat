@echo off
setlocal
rem The two stages have matching basenames. Check each actual Godot import
rem path so an older finish alone does not make the new atlas look ready.
set "game=%~dp0..\..\game"
for %%T in (transit_vesper.jpg transit_jinglan.png transit_brumere.png) do if not exist "%game%\.godot\imported\%%T-*.ctex" exit /b 1
for %%D in (finishes patina) do for %%N in (0 1 2 3) do (
  call :texture "%game%\assets\%%D\%~1_%%N.png.import"
  if errorlevel 1 exit /b 1
)
exit /b 0

:texture
if not exist "%~1" exit /b 1
set "target="
for /f "usebackq tokens=1,* delims==" %%K in ("%~1") do if "%%K"=="path.bptc" set "target=%%~L"
if not defined target exit /b 1
if not exist "%game%\%target:res://=%" exit /b 1
exit /b 0
