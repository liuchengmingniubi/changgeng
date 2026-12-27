@echo off
setlocal
set "VILLAGE_ART=%~dp0previews\village_exterior\preview.html"
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
 start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --new-window "%VILLAGE_ART%"
 exit /b 0
)
start "" "%VILLAGE_ART%"
