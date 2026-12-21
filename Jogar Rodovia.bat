@echo off
setlocal
call "%~dp0tools\achar-godot.bat"
if errorlevel 1 exit /b 1

echo Preparando a Rodovia 209...
start "" /b /wait "%GODOT_EXE%" --headless --path "%~dp0." --import
if errorlevel 1 (
    echo O Godot nao conseguiu importar os arquivos da rodovia.
    pause
    exit /b 1
)
start "" "%GODOT_EXE%" --path "%~dp0." res://scenes/rodovia.tscn
