@echo off
title Sai Lounge POS
color 0A

echo.
echo ========================================
echo    Killing existing Node processes...
echo ========================================
taskkill /F /IM node.exe 2>nul
timeout /t 2 /nobreak >nul

echo.
echo ========================================
echo    Starting Backend Server...
echo ========================================
cd /d "C:\Users\Administrator\Desktop\2\final\backend"
start "Backend" cmd /k "node server.js"

echo Waiting for backend to start...
timeout /t 5 /nobreak >nul

echo.
echo ========================================
echo    Starting Frontend...
echo ========================================
cd /d "C:\Users\Administrator\Desktop\2\final\frontend"
start "Frontend" cmd /k "npm start"

echo Waiting for frontend to compile...
timeout /t 10 /nobreak >nul

echo.
echo ========================================
echo    Opening Browser...
echo ========================================
start http://localhost:3000

echo.
echo ========================================
echo  ✅ POS is starting!
echo ========================================
echo.
echo  Backend:  http://localhost:3001
echo  Frontend: http://localhost:3000
echo.
echo  If browser doesn't open, manually go to:
echo  http://localhost:3000
echo.
echo  To stop: Close all black windows
echo.
pause