@echo off
rem Acha o executavel do Godot 4.7 neste PC e guarda o caminho em GODOT_EXE.
rem Usado por Jogar.bat e "Abrir no Godot.bat".
rem Ordem de busca:
rem   1. variavel de ambiente GODOT_EXE (se ja estiver definida e o arquivo existir)
rem   2. Godot 4.7 instalado pelo winget
rem   3. Godot 4.7 em qualquer lugar dentro da pasta Downloads
rem   4. comando "godot" no PATH

if defined GODOT_EXE if exist "%GODOT_EXE%" exit /b 0
set "GODOT_EXE="

for /f "delims=" %%F in ('dir /b /s /a-d "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot_v4.7*_win64.exe" 2^>nul') do set "GODOT_EXE=%%F"
if defined GODOT_EXE exit /b 0

for /f "delims=" %%F in ('dir /b /s /a-d "%USERPROFILE%\Downloads\Godot_v4.7*_win64.exe" 2^>nul') do set "GODOT_EXE=%%F"
if defined GODOT_EXE exit /b 0

for /f "delims=" %%F in ('where godot 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%F"
if defined GODOT_EXE exit /b 0

echo.
echo  Godot 4.7 nao foi encontrado neste PC.
echo  Instale com:  winget install --id GodotEngine.GodotEngine --exact --version 4.7.2
echo  ou baixe em https://godotengine.org e coloque na pasta Downloads.
echo.
pause
exit /b 1
