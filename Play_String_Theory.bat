@echo off
setlocal
cd /d "%~dp0"

set "PY_EXE=%~dp0.venv\Scripts\python.exe"
if not exist "%PY_EXE%" (
    echo [ERROR] Virtual environment not found at "%PY_EXE%".
    pause
    exit /b 1
)

"%PY_EXE%" "%~dp0launch_game.py"
set "EXIT_CODE=%ERRORLEVEL%"
if not "%EXIT_CODE%"=="0" (
    echo.
    echo [ERROR] String Theory exited with code %EXIT_CODE%.
    pause
)
exit /b %EXIT_CODE%
