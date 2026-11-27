@echo off
title Starting NTTF Library Admin Portal...
color 0b

echo =========================================================
echo    NTTF LIBRARY MANAGEMENT SYSTEM - ADMIN PORTAL
echo =========================================================
echo.

:: 1. Check if Python AI server is already running on port 5000
netstat -ano | findstr :5000 >nul 2>&1
if %errorlevel% == 0 (
    echo [*] Admin(AI).py Backend Server is ALREADY RUNNING on port 5000.
) else (
    echo [*] Launching Admin(AI).py Backend Server...
    start "NTTF Library AI Backend (Port 5000)" cmd /k "python \"%~dp0Admin\Admin(AI).py\""
    timeout /t 2 /nobreak >nul
)

:: 2. Launch Admin(UI).html in browser
echo [*] Opening Admin(UI).html...
start http://127.0.0.1:5501/Admin/Admin(UI).html

echo.
echo =========================================================
echo    [SUCCESS] Admin Portal and AI Backend are Active!
echo =========================================================
timeout /t 3 >nul
