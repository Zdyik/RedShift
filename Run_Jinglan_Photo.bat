@echo off
setlocal
call "%~dp0Run_Jinglan.bat" "%~1" photo
exit /b %errorlevel%
