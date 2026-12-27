@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%~dp0_userdata\boss-hall"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
call "%~dp0Play-Windows.bat" -- --boss-hall
