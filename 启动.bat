@echo off
rem ============================================================
rem  KoreAgent Next - one click launcher (Windows)
rem  Usage: double click this file.
rem  First run will create backend\.venv and install Python deps.
rem ============================================================
chcp 65001 >nul 2>nul
setlocal
cd /d "%~dp0"

set "PYTHONUTF8=1"
set "PYTHONIOENCODING=utf-8"
set "KORENEXT_HOST=127.0.0.1"
rem 端口可用参数覆盖：启动.bat 9000
set "KORENEXT_PORT=8765"
if not "%~1"=="" set "KORENEXT_PORT=%~1"
set "KORENEXT_WEB_DIR=%~dp0desktop\dist"

if not exist "desktop\dist\index.html" goto :no_web
if not exist "backend\.venv\Scripts\python.exe" goto :setup
goto :run

:setup
echo [1/2] First run: creating Python environment...
set "UV=uv"
where uv >nul 2>nul
if errorlevel 1 set "UV=%USERPROFILE%\.local\bin\uv.exe"
if not exist "%UV%" if /i not "%UV%"=="uv" goto :no_uv
pushd backend
"%UV%" venv --python 3.12
if errorlevel 1 goto :setup_failed
"%UV%" pip install -r requirements.txt
if errorlevel 1 goto :setup_failed
popd
echo [2/2] Python environment ready.

:run
echo.
echo   KoreAgent Next is starting...
echo   Open your browser at:  http://127.0.0.1:%KORENEXT_PORT%
echo   Press Ctrl+C in this window to stop the server.
echo.
rem 设了 KORENEXT_NO_BROWSER 就不自动开浏览器（用于后台/开机自启）
if not defined KORENEXT_NO_BROWSER start "" cmd /c "timeout /t 3 >nul & start "" http://127.0.0.1:%KORENEXT_PORT%"
cd backend
".venv\Scripts\python.exe" -m kore_next.server
echo.
echo   Server stopped.
pause
exit /b 0

:setup_failed
popd
echo.
echo   [ERROR] Failed to install Python dependencies.
echo   Please copy the messages above and send them for help.
pause
exit /b 1

:no_web
echo.
echo   [ERROR] Frontend build not found: desktop\dist\index.html
echo   Build it once with:
echo       cd desktop
echo       npm ci --ignore-scripts --registry=https://registry.npmmirror.com
echo       npx vite build
pause
exit /b 1

:no_uv
echo.
echo   [ERROR] "uv" not found. Install it first:
echo       powershell -c "irm https://astral.sh/uv/install.ps1 ^| iex"
pause
exit /b 1