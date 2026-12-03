@echo off
setlocal

set "PROJECT_DIR=%~dp0"
if "%PROJECT_DIR:~-1%"=="\" set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"

set "GODOT_EXE=C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    set "GODOT_EXE=C:\Users\Administrator\Downloads\Godot_v4.7.2-stable_win64.exe"
)

if not exist "%GODOT_EXE%" (
    echo [LOI] Khong tim thay Godot_v4.7.2-stable_win64.exe!
    echo Vui long kiem tra C:\Tools\Godot\ hoac C:\Users\Administrator\Downloads\
    pause
    exit /b 1
)

start "" "%GODOT_EXE%" --path "%PROJECT_DIR%" --windowed --resolution 1280x720 -- --iphone-test --perf-panel %*
endlocal
