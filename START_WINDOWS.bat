@echo off
setlocal
cd /d "%~dp0"
chcp 65001 >NUL
if not exist "build\web\index.html" (
  echo First extract the entire ZIP, or run flutter build web.
  pause
  exit /b 1
)
if exist "runtime\windows-x64\python.exe" goto bundled
py -3 --version >NUL 2>&1
if errorlevel 1 goto fallback
py -3 server\server.py --port 8765 --open
goto done
:fallback
python --version >NUL 2>&1
if errorlevel 1 (
  echo Install Python 3.10 or newer and run this file again.
  pause
  exit /b 1
)
python server\server.py --port 8765 --open
goto done
:bundled
"runtime\windows-x64\python.exe" server\server.py --port 8765 --open
goto done
:done
if errorlevel 1 pause
