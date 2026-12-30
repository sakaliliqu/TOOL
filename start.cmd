@echo off
chcp 65001 >nul
setlocal
set PORT=8777
cd /d "%~dp0"

echo.
echo   冒险岛小助手 - 本地离线镜像
echo   地址: http://127.0.0.1:%PORT%/
echo   关闭此窗口即停止服务
echo.

start "" cmd /c "timeout /t 2 >nul & start "" http://127.0.0.1:%PORT%/"

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1" -Port %PORT%
