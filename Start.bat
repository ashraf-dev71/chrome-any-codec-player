@echo off
title Chrome Any-Codec Player
cd /d "%~dp0"
echo.
echo   Chrome Any-Codec Player starting...
echo   Keep this window open while watching.
echo   Close this window to stop the player.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Player.ps1" %*
echo.
echo   Player stopped.
pause
