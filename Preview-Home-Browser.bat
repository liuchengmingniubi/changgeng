@echo off
setlocal
set "HOME_PREVIEW=%~dp0previews\home_reference\play.html"
if not exist "%HOME_PREVIEW%" (
 echo Preview file not found.
 pause
 exit /b 1
)
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
 start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --new-window "%HOME_PREVIEW%"
 exit /b 0
)
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" (
 start "" "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" --new-window "%HOME_PREVIEW%"
 exit /b 0
)
start "" "%HOME_PREVIEW%"
