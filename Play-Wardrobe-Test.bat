@echo off
setlocal
cd /d "%~dp0"
set "WARDROBE_ENGINE=%~dp0engine\Godot_v4.7.2-stable_win64_console.exe"
if exist "%WARDROBE_ENGINE%" goto run
set "WARDROBE_ENGINE=D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
if exist "%WARDROBE_ENGINE%" goto run
set "WARDROBE_ENGINE=%~dp0engine\Godot_v4.3-stable_win64_console.exe"
if exist "%WARDROBE_ENGINE%" goto run
where godot >nul 2>&1
if errorlevel 1 goto missing
set "WARDROBE_ENGINE=godot"
:run
set "APPDATA=%~dp0_userdata\wardrobe-test\appdata"
set "LOCALAPPDATA=%~dp0_userdata\wardrobe-test\localappdata"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
"%WARDROBE_ENGINE%" --path "%~dp0." --rendering-method gl_compatibility "res://previews/wardrobe_trial.tscn" %*
if errorlevel 1 goto failed
exit /b 0
:missing
echo Godot was not found. Keep this launcher inside the game project.
pause
exit /b 1
:failed
echo The wardrobe test could not start. See the error above.
pause
exit /b 1
