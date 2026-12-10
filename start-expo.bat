@echo off
title Digital Chit Fund - Expo Server
cd /d "%~dp0digital-chit-fund-expo"
echo ========================================================
echo    Starting Digital Chit Fund App for Expo Go
echo ========================================================
echo [1/2] Setting up USB link for phone...
adb reverse tcp:8081 tcp:8081 >nul 2>&1
echo [2/2] Starting Expo (clearing cache)...
echo.
echo TIP: Scan QR code with Expo Go, or press 'a' to open on phone!
echo.
npx expo start -c
pause
