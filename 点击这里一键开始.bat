@echo off
setlocal DisableDelayedExpansion
if /i "%~1"=="--check" set "BYYXT_DIAGNOSTIC=1"
chcp 65001 >nul
title byyxt-autoplay
pushd "%~dp0" || exit /b 1

set "BYYXT_SHORTCUT_DIR=%~dp0"
set "BYYXT_SHORTCUT_NAME=%~n0"
set "BYYXT_SHORTCUT_TARGET=%~f0"
set "BYYXT_MENU_ARGS="
if not "%~1"=="" goto ready
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $desktop=[Environment]::GetFolderPath('DesktopDirectory'); if (-not $desktop) { exit 1 }; $link=Join-Path $desktop ($env:BYYXT_SHORTCUT_NAME+'.lnk'); $shell=New-Object -ComObject WScript.Shell; $shortcut=$shell.CreateShortcut($link); if ((Test-Path -LiteralPath $link) -and $shortcut.Description -ne 'byyxt-autoplay' -and $shortcut.IconLocation -notlike '*\tools\launch.ico,*') { exit 0 }; $shortcut.Description='byyxt-autoplay'; $shortcut.TargetPath=$env:BYYXT_SHORTCUT_TARGET; $shortcut.WorkingDirectory=$env:BYYXT_SHORTCUT_DIR; $shortcut.IconLocation=(Join-Path $env:BYYXT_SHORTCUT_DIR 'tools\course-launch.ico')+',0'; $shortcut.Save()"
if errorlevel 1 echo Desktop shortcut creation failed. Starting anyway.
echo.
echo   1  16x playback (muted)
echo   2  Normal playback
echo   3  Change course address
echo.
choice /c 123 /n /t 8 /d 1 /m "Select an option (auto-start in 8 seconds):"
if errorlevel 255 goto choose_failed
if errorlevel 3 set "BYYXT_MENU_ARGS=--choose-target --rate 16 --mute"
if errorlevel 1 if not errorlevel 2 set "BYYXT_MENU_ARGS=--rate 16 --mute"
if not errorlevel 1 goto cancelled
:ready
echo ============================================
echo   byyxt-autoplay
echo ============================================
echo.

set "LOCAL_NODE=%~dp0runtime\node"
if exist "%LOCAL_NODE%\node.exe" set "PATH=%LOCAL_NODE%;%PATH%"

set "NODE_OK=0"
where node >nul 2>nul
if not errorlevel 1 (
  node -e "process.exit(Number(process.versions.node.split('.')[0])>=20?0:1)" >nul 2>nul
  if not errorlevel 1 set "NODE_OK=1"
)
if "%NODE_OK%"=="1" goto :node_done

echo Node.js is missing or too old (v20 or newer required).
echo Downloading a portable Node.js into this folder...
echo About 30MB, no administrator rights needed. Please wait.
echo.
if exist "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" (
  "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -File "%~dp0tools\install-node.ps1" -Root "%~dp0."
) else (
  powershell -NoProfile -File "%~dp0tools\install-node.ps1" -Root "%~dp0."
)
set "PATH=%~dp0runtime\node;%PATH%"
node -e "process.exit(Number(process.versions.node.split('.')[0])>=20?0:1)" >nul 2>nul
if errorlevel 1 (
  echo.
  echo [ERROR] Automatic download failed. Please install manually:
  echo   https://nodejs.org/  choose an LTS version, v20 or newer
  echo Then double-click this file again.
  echo.
  if not defined BYYXT_DIAGNOSTIC pause
  popd
  exit /b 1
)
echo Node.js ready.
echo.

:node_done
echo Starting...
echo First run downloads dependencies (internet required).
echo Keep this window open until it finishes.
echo.
node start.js %BYYXT_MENU_ARGS% %*
set "RUN_STATUS=%ERRORLEVEL%"

echo.
echo ============================================
echo   Exit code: %RUN_STATUS%
echo   Data folder: %LOCALAPPDATA%\byyxt-autoplay
echo ============================================
if not defined BYYXT_DIAGNOSTIC pause
popd
exit /b %RUN_STATUS%

:choose_failed
pause
popd
exit /b 1

:cancelled
popd
exit /b 0
