@echo off
rem Choucair Automation 2026 - start global. Requisito: solo Git.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1" %*
set "RC=%ERRORLEVEL%"
echo.%CMDCMDLINE% | find /i "/c" >nul
if not errorlevel 1 pause
exit /b %RC%
