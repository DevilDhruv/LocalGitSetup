@echo off
setlocal
title LocalGitSetup - Cross-Platform Git and GitHub Setup Assistant
where pwsh >nul 2>nul
if %ERRORLEVEL%==0 (
    pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0Run.ps1" %*
) else (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Run.ps1" %*
)
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [LocalGitSetup exited with code %ERRORLEVEL%]
    pause
)
endlocal
