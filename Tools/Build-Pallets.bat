@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build-Pallets.ps1" %*
set "RC=%ERRORLEVEL%"
echo.
if "%RC%"=="0" (
  echo Pallet build finished. Check dist\modio for the zip files.
) else (
  echo Pallet build FAILED with exit code %RC%.
)
pause
exit /b %RC%
