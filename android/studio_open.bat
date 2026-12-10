@echo off
REM Open RideX in a Studio build that supports AGP 9 / Gradle 9 (Flutter 3.50).
REM Prefer Android Studio 2025.2+ / 2026.x. Do NOT use Studio 2024.1 with this project.

set ROOT=%~dp0..
cd /d "%ROOT%"

where studio64 >nul 2>&1
if %ERRORLEVEL%==0 (
  start "" studio64 "%ROOT%"
  exit /b 0
)

REM Common install locations for winget / official installer
for %%P in (
  "%LOCALAPPDATA%\Programs\Android Studio\bin\studio64.exe"
  "%ProgramFiles%\Android\Android Studio\bin\studio64.exe"
  "%ProgramFiles%\Android\Android Studio1\bin\studio64.exe"
) do (
  if exist %%~P (
    start "" %%~P "%ROOT%"
    exit /b 0
  )
)

echo Android Studio 2026+ was not found.
echo Install with: winget install Google.AndroidStudio
echo Then open folder: %ROOT%
pause
exit /b 1
