@echo off
cd /d "%~dp0"
set "APPDATA=%~dp0..\Changgeng-Opening\_userdata\village-left-preview"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"%~dp0engine\Godot_v4.3-stable_win64_console.exe" --path "%~dp0." --rendering-method gl_compatibility --script res://previews/village_left_preview.gd
if errorlevel 1 pause
