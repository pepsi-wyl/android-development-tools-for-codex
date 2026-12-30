@echo off
setlocal
where.exe node.exe >nul 2>&1
if errorlevel 1 (
  echo Node.js 22 or newer is required. Install it from https://nodejs.org/ and restart Codex. 1>&2
  if "%~1"=="" pause
  exit /b 1
)
node.exe "%~dp0scripts\setup-windows.cjs" %*
set "result=%errorlevel%"
if "%~1"=="" pause
exit /b %result%
