@echo off
setlocal
call "%~dp0tools\achar-godot.bat"
if errorlevel 1 exit /b 1
start "" "%GODOT_EXE%" -e --path "%~dp0."
