@echo off
setlocal
set "NPC_GALLERY=%~dp0previews\npc_interiors\gallery.html"
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
 start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --new-window "%NPC_GALLERY%"
 exit /b 0
)
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" (
 start "" "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" --new-window "%NPC_GALLERY%"
 exit /b 0
)
start "" "%NPC_GALLERY%"
