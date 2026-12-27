@echo off
setlocal
set "YARD_PREVIEW=%~dp0previews\home_yard_v2\play.html"
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
 start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --new-window "%YARD_PREVIEW%"
 exit /b 0
)
start "" "%YARD_PREVIEW%"
