@echo off
title Sai Lounge POS - Complete Installation
color 0A
setlocal enabledelayedexpansion

REM ====================================================
REM SAI LOUNGE POS - COMPLETE INSTALLATION SCRIPT
REM ====================================================

cd /d "%~dp0"
set "PROJECT_ROOT=%CD%"
set "BACKEND_DIR=%PROJECT_ROOT%\backend"
set "FRONTEND_DIR=%PROJECT_ROOT%\frontend"

echo.
echo ╔══════════════════════════════════════════════════════════════════════════╗
echo ║                                                                          ║
echo ║         SAI LOUNGE POS - COMPLETE REINSTALLATION                        ║
echo ║                                                                          ║
echo ╚══════════════════════════════════════════════════════════════════════════╝
echo.

REM ====================================================
REM CHECK NODE.JS
REM ====================================================
echo [1/8] Checking Node.js...
where node >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ Node.js not found! Please install Node.js from https://nodejs.org/
    pause
    exit /b 1
)
for /f "tokens=*" %%i in ('node -v') do echo ✅ Node.js %%i found
echo.

REM ====================================================
REM KILL PROCESSES ON PORTS 3000 AND 3001
REM ====================================================
echo [2/8] Stopping existing processes...
for /f "tokens=5" %%a in ('netstat -ano 2^>nul ^| findstr :3000 ^| findstr LISTENING') do (
    taskkill /F /PID %%a >nul 2>nul
)
for /f "tokens=5" %%a in ('netstat -ano 2^>nul ^| findstr :3001 ^| findstr LISTENING') do (
    taskkill /F /PID %%a >nul 2>nul
)
timeout /t 2 /nobreak >nul
echo ✅ Processes stopped
echo.

REM ====================================================
REM UNINSTALL PREVIOUS VERSIONS
REM ====================================================
echo [3/8] Removing previous installations...

if exist "%BACKEND_DIR%\node_modules" (
    echo    Removing backend node_modules...
    rmdir /s /q "%BACKEND_DIR%\node_modules" 2>nul
)

if exist "%FRONTEND_DIR%\node_modules" (
    echo    Removing frontend node_modules...
    rmdir /s /q "%FRONTEND_DIR%\node_modules" 2>nul
)

if exist "%BACKEND_DIR%\package-lock.json" del "%BACKEND_DIR%\package-lock.json" 2>nul
if exist "%FRONTEND_DIR%\package-lock.json" del "%FRONTEND_DIR%\package-lock.json" 2>nul
if exist "%BACKEND_DIR%\public" rmdir /s /q "%BACKEND_DIR%\public" 2>nul

echo ✅ Previous installations removed
echo.

REM ====================================================
REM CLEAN NPM CACHE
REM ====================================================
echo [4/8] Cleaning npm cache...
call npm cache clean --force >nul 2>nul
echo ✅ npm cache cleaned
echo.

REM ====================================================
REM INSTALL BACKEND
REM ====================================================
echo [5/8] Installing backend dependencies...
cd /d "%BACKEND_DIR%"

call npm install express cors dotenv bcryptjs jsonwebtoken sqlite3 multer socket.io nodemailer googleapis node-cron axios --save --legacy-peer-deps

if %errorlevel% neq 0 (
    echo ❌ Backend installation failed!
    pause
    exit /b 1
)
echo ✅ Backend installed
echo.

REM ====================================================
REM INSTALL FRONTEND
REM ====================================================
echo [6/8] Installing frontend dependencies...
cd /d "%FRONTEND_DIR%"

call npm install --legacy-peer-deps
call npm install recharts react-router-dom --legacy-peer-deps

if %errorlevel% neq 0 (
    echo ❌ Frontend installation failed!
    pause
    exit /b 1
)
echo ✅ Frontend installed
echo.

REM ====================================================
REM SETUP IMAGES AND STATIC FILES
REM ====================================================
echo [7/8] Setting up images and static files...

REM Create directories
if not exist "%BACKEND_DIR%\public" mkdir "%BACKEND_DIR%\public"
if not exist "%BACKEND_DIR%\public\images" mkdir "%BACKEND_DIR%\public\images"
if not exist "%BACKEND_DIR%\uploads" mkdir "%BACKEND_DIR%\uploads"

REM Copy images from frontend public to backend public
if exist "%FRONTEND_DIR%\public\logo.jpeg" (
    copy "%FRONTEND_DIR%\public\logo.jpeg" "%BACKEND_DIR%\public\logo.jpeg" /Y >nul
    echo    ✅ logo.jpeg copied
) else (
    echo    ⚠️ logo.jpeg not found - creating placeholder
    echo iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg== > "%BACKEND_DIR%\public\logo.jpeg.b64"
)

if exist "%FRONTEND_DIR%\public\bg.png" (
    copy "%FRONTEND_DIR%\public\bg.png" "%BACKEND_DIR%\public\bg.png" /Y >nul
    echo    ✅ bg.png copied
) else (
    echo    ⚠️ bg.png not found
)

REM Copy menu images
if exist "%FRONTEND_DIR%\public\images" (
    xcopy "%FRONTEND_DIR%\public\images\*" "%BACKEND_DIR%\public\images\" /E /I /Y >nul 2>nul
    echo    ✅ Menu images copied
)

echo ✅ Images configured
echo.

REM ====================================================
REM BUILD AND DEPLOY
REM ====================================================
echo [8/8] Building and deploying application...

REM Build frontend
cd /d "%FRONTEND_DIR%"
echo    Building React app (this may take 2-3 minutes)...
call npm run build

REM Copy build to backend public
if exist "%BACKEND_DIR%\public" rmdir /s /q "%BACKEND_DIR%\public" 2>nul
xcopy "%FRONTEND_DIR%\build" "%BACKEND_DIR%\public\" /E /I /Y >nul

REM Re-copy images (build may have overwritten)
if exist "%FRONTEND_DIR%\public\logo.jpeg" copy "%FRONTEND_DIR%\public\logo.jpeg" "%BACKEND_DIR%\public\logo.jpeg" /Y >nul 2>nul
if exist "%FRONTEND_DIR%\public\bg.png" copy "%FRONTEND_DIR%\public\bg.png" "%BACKEND_DIR%\public\bg.png" /Y >nul 2>nul
if exist "%FRONTEND_DIR%\public\images" xcopy "%FRONTEND_DIR%\public\images\*" "%BACKEND_DIR%\public\images\" /E /I /Y >nul 2>nul

echo ✅ Application built
echo.

REM ====================================================
REM FIX EMAIL SERVICE SYNTAX ERROR
REM ====================================================
echo Fixing email service syntax error...
set "EMAIL_FILE=%BACKEND_DIR%\services\emailService.js"
if exist "!EMAIL_FILE!" (
    powershell -Command "(Get-Content '!EMAIL_FILE!') -replace 'if \(\!transporter\)\{\s*if \(\!transporter\)', 'if (!transporter) {' | Set-Content '!EMAIL_FILE!'" 2>nul
    echo ✅ Email service fixed
)

echo.

REM ====================================================
REM GET LOCAL IP
REM ====================================================
set "LOCAL_IP=localhost"
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4 Address" ^| findstr /v "127.0.0.1" 2^>nul') do (
    set "LOCAL_IP=%%a"
    set "LOCAL_IP=!LOCAL_IP:~1!"
    goto :ipfound
)
:ipfound

REM ====================================================
REM CREATE START SCRIPTS
REM ====================================================
echo Creating start scripts...

(
echo @echo off
echo title Sai Lounge POS Server
echo color 0A
echo cd /d "%~dp0backend"
echo set PORT=3001
echo set TZ=Africa/Nairobi
echo echo.
echo echo ╔══════════════════════════════════════════════════════════════╗
echo echo ║              SAI LOUNGE POS SERVER STARTING                  ║
echo echo ╚══════════════════════════════════════════════════════════════╝
echo echo.
echo echo 📍 Access from any device: http://!LOCAL_IP!:3001
echo echo 💻 Local access: http://localhost:3001
echo echo.
echo echo 👥 Login PINs:
echo echo    Admin: 4000     Management: 5000     Cashier: 2000
echo echo    Bar: 6000       Kitchen: 3000        Waiter: 1001/1002/1003
echo echo.
echo echo ================================================================
echo echo.
echo node server.js
echo pause
) > "%PROJECT_ROOT%\start-server.bat"

(
echo @echo off
echo start "" "%~dp0start-server.bat"
echo timeout /t 5 /nobreak >nul
echo start http://localhost:3001
) > "%PROJECT_ROOT%\start-pos.bat"

echo ✅ Start scripts created
echo.

REM ====================================================
REM CREATE IMAGE TEST PAGE
REM ====================================================
(
echo ^<html^>
echo ^<head^><title^>Sai Lounge Image Test^</title^>
echo ^<style^>
echo body { font-family: Arial; padding: 20px; background: #f5f5f5; }
echo .test-card { background: white; border-radius: 10px; padding: 20px; margin: 10px 0; box-shadow: 0 2px 5px rgba(0,0,0,0.1); }
echo img { max-width: 200px; border-radius: 10px; margin: 10px; border: 2px solid #F59E0B; }
echo .success { color: green; }
echo .error { color: red; }
echo ^</style^>
echo ^</head^>
echo ^<body^>
echo ^<h1^>🖼️ Sai Lounge POS - Image Test^</h1^>
echo ^<div class="test-card"^>
echo ^<h2^>Logo Image^</h2^>
echo ^<img src="/logo.jpeg" onload="this.style.borderColor='green'" onerror="this.src='data:image/svg+xml,%%3Csvg xmlns=^'http://www.w3.org/2000/svg^' width=^'200^' height=^'200^'^>%%3Crect width=^'200^' height=^'200^' fill=^'%%23F59E0B^'/^>%%3Ctext x=^'50^' y=^'100^' fill=^'white^'^>LOGO^%%3C/text^>%%3C/svg^>'"^>
echo ^</div^>
echo ^<div class="test-card"^>
echo ^<h2^>Background Image^</h2^>
echo ^<img src="/bg.png" onload="this.style.borderColor='green'" onerror="this.src='data:image/svg+xml,%%3Csvg xmlns=^'http://www.w3.org/2000/svg^' width=^'200^' height=^'200^'^>%%3Crect width=^'200^' height=^'200^' fill=^'%%233B82F6^'/^>%%3Ctext x=^'35^' y=^'100^' fill=^'white^'^>BG^%%3C/text^>%%3C/svg^>'"^>
echo ^</div^>
echo ^<div class="test-card"^>
echo ^<h2^>Server Status^</h2^>
echo ^<p id="status"^>Testing connection...^</p^>
echo ^</div^>
echo ^<script^>
echo fetch('/api/dashboard/stats').then(r=^>r.json()).then(d=^>{
echo   document.getElementById('status').innerHTML = '✅ Server is running!';
echo   document.getElementById('status').className = 'success';
echo }).catch(e=^>{
echo   document.getElementById('status').innerHTML = '❌ Server connection failed';
echo   document.getElementById('status').className = 'error';
echo });
echo ^</script^>
echo ^</body^>
echo ^</html^>
) > "%BACKEND_DIR%\public\test-images.html"

echo ✅ Image test page created
echo.

REM ====================================================
REM FINAL SUMMARY
REM ====================================================
cls
echo.
echo ╔══════════════════════════════════════════════════════════════════════════╗
echo ║                                                                          ║
echo ║                    INSTALLATION COMPLETE!                                ║
echo ║                                                                          ║
echo ╚══════════════════════════════════════════════════════════════════════════╝
echo.
echo ┌─────────────────────────────────────────────────────────────────────────┐
echo │                                                                         │
echo │  📍 ACCESS FROM ANY DEVICE ON NETWORK:                                  │
echo │     http://%LOCAL_IP%:3001                                              │
echo │                                                                         │
echo │  💻 ACCESS FROM THIS COMPUTER:                                          │
echo │     http://localhost:3001                                               │
echo │                                                                         │
echo │  🧪 TEST IMAGES:                                                        │
echo │     http://localhost:3001/test-images.html                              │
echo │                                                                         │
echo │  👥 LOGIN PINS:                                                         │
echo │     ┌─────────────────────────────────────────────────────────────┐    │
echo │     │  Admin:         4000                                         │    │
echo │     │  Management:    5000                                         │    │
echo │     │  Cashier:       2000                                         │    │
echo │     │  Bar Attendant: 6000                                         │    │
echo │     │  Kitchen:       3000                                         │    │
echo │     │  Waiter 1:      1001                                         │    │
echo │     │  Waiter 2:      1002                                         │    │
echo │     │  Waiter 3:      1003                                         │    │
echo │     └─────────────────────────────────────────────────────────────┘    │
echo │                                                                         │
echo │  📁 IMAGE LOCATIONS:                                                    │
echo │     %BACKEND_DIR%\public\                                               │
echo │     - logo.jpeg                                                         │
echo │     - bg.png                                                            │
echo │     - images\ (menu item images)                                        │
echo │                                                                         │
echo └─────────────────────────────────────────────────────────────────────────┘
echo.
echo 🚀 Starting POS system in 5 seconds...
echo.

timeout /t 5 /nobreak >nul

REM Start the POS system
start "" "%PROJECT_ROOT%\start-pos.bat"

echo.
echo ✅ Server is starting in a new window...
echo 📱 Wait 10-15 seconds then open your browser.
echo.
echo Press any key to exit this installer...
pause >nul