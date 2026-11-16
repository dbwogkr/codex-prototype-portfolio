@echo off
chcp 65001 >nul
cd /d "%~dp0"
where python >nul 2>nul
if not errorlevel 1 (
  python app.py
) else (
  where py >nul 2>nul
  if not errorlevel 1 (
    py -3 app.py
  ) else (
    echo Python 3.10 이상이 필요합니다. README.md의 설치 안내를 확인해 주세요.
  )
)
pause
