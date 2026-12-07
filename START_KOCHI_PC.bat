@echo off
setlocal
set "SCRIPT=%~dp0UnrealProject\KochiHomecomingUE5\Scripts\Start-KochiHomecoming.ps1"

if not exist "%SCRIPT%" (
    echo [ERROR] Could not find the Kochi Homecoming UE5 project script.
    echo Extract the complete pc-dev-bootstrap branch archive and run this file from its root folder.
    pause
    exit /b 1
)

powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
set "RESULT=%ERRORLEVEL%"

if not "%RESULT%"=="0" (
    echo.
    echo [FAILED] Kochi Homecoming PC setup returned exit code %RESULT%.
    pause
)

exit /b %RESULT%
