@echo off
setlocal
set "MAP_ROUTES=%~dp0previews\map_routes\play.html"
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
 start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --new-window "%MAP_ROUTES%"
 exit /b 0
)
start "" "%MAP_ROUTES%"
