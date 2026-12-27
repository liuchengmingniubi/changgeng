@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%~dp0_userdata\full-test\appdata"
set "LOCALAPPDATA=%~dp0_userdata\full-test\localappdata"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
call "%~dp0Play-Windows.bat" %*
exit /b %ERRORLEVEL%
