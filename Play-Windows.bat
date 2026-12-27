@echo off
setlocal
cd /d "%~dp0"
set "GAME_ENGINE=%~dp0engine\Godot_v4.7.2-stable_win64_console.exe"
if exist "%GAME_ENGINE%" goto run
set "GAME_ENGINE=D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
if exist "%GAME_ENGINE%" goto run
set "GAME_ENGINE=%~dp0engine\Godot_v4.3-stable_win64_console.exe"
if not exist "%GAME_ENGINE%" goto missing
:run
"%GAME_ENGINE%" --headless --editor --path "%~dp0." --import --quit
if errorlevel 1 goto failed
"%GAME_ENGINE%" --path "%~dp0." --rendering-method gl_compatibility %*
if errorlevel 1 goto failed
exit /b 0
:missing
echo Engine not found. Extract the full v0.1 package first.
pause
exit /b 1
:failed
echo Startup failed. Please send a screenshot of this window.
pause
exit /b 1
