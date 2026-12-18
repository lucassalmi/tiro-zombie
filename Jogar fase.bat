@echo off
setlocal
call "%~dp0tools\achar-godot.bat"
if errorlevel 1 exit /b 1
set /p FASE=Comecar em qual fase (1 a 7, 3b para o Abominacao ou 6b para o Rei dos Esporos)? 
start "" "%GODOT_EXE%" --path "%~dp0." -- --fase=%FASE%
