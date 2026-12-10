@echo off
REM Digital Chit Fund — AI Backend Startup
REM Run this from the ai\ directory, or double-click it.

cd /d "%~dp0"
echo Starting Digital Chit Fund AI Backend on http://127.0.0.1:8000 ...
python -m uvicorn api.main:app --host 127.0.0.1 --port 8000 --reload
pause
