@echo off
rem Acha o executavel do Godot 4.7 neste PC e guarda o caminho em GODOT_EXE.
rem Usado por Jogar.bat e "Abrir no Godot.bat".
rem Ordem de busca:
rem   1. variavel de ambiente GODOT_EXE (se ja estiver definida e o arquivo existir)
rem   2. caminho guardado em godot-caminho.txt (na pasta do jogo), de uma busca ou escolha anterior
rem   3. Godot 4.7 instalado pelo winget
rem   4. Godot 4.7 dentro de Downloads, Desktop ou Documentos (tambem as do OneDrive), C:\Godot e Arquivos de Programas
rem   5. comando "godot" no PATH
rem   6. pergunta: a pessoa arrasta o .exe do Godot para a janela, e o caminho fica guardado

if defined GODOT_EXE if exist "%GODOT_EXE%" exit /b 0
set "GODOT_EXE="
set "GUARDADO=%~dp0..\godot-caminho.txt"

if exist "%GUARDADO%" for /f "usebackq delims=" %%F in ("%GUARDADO%") do if exist "%%~F" set "GODOT_EXE=%%~F"
if defined GODOT_EXE exit /b 0

for /f "delims=" %%F in ('dir /b /s /a-d "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot_v4.7*_win64.exe" 2^>nul') do set "GODOT_EXE=%%F"
if defined GODOT_EXE exit /b 0

for %%D in ("%USERPROFILE%\Downloads" "%OneDrive%\Downloads" "%USERPROFILE%\Desktop" "%OneDrive%\Desktop" "%USERPROFILE%\Documents" "%OneDrive%\Documents" "C:\Godot" "%ProgramFiles%\Godot") do if not defined GODOT_EXE if exist "%%~D\" for /f "delims=" %%F in ('dir /b /s /a-d "%%~D\Godot_v4.7*_win64.exe" 2^>nul') do set "GODOT_EXE=%%F"
if defined GODOT_EXE <nul set /p "=%GODOT_EXE%" >"%GUARDADO%"
if defined GODOT_EXE exit /b 0

for /f "delims=" %%F in ('where godot 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%F"
if defined GODOT_EXE exit /b 0

echo.
echo  Nao achei o Godot 4.7 neste PC.
echo.
echo  Se ele ja esta no computador: ARRASTE o arquivo dele (o .exe, com nome
echo  parecido com Godot_v4.7.2-stable_win64.exe) para esta janela, solte e aperte Enter.
echo.
echo  Se ainda nao tem, feche esta janela e instale com:
echo    winget install --id GodotEngine.GodotEngine --exact --version 4.7.2
echo.
set "ESCOLHA="
set /p "ESCOLHA=Arraste o Godot para ca: "
if not defined ESCOLHA (
  pause
  exit /b 1
)
set "ESCOLHA=%ESCOLHA:"=%"
set "VALIDO="
if exist "%ESCOLHA%" if /i "%ESCOLHA:~-4%"==".exe" set "VALIDO=1"
if not defined VALIDO (
  echo.
  echo  Isso nao parece o arquivo do Godot. Abra de novo e arraste o .exe dele.
  pause
  exit /b 1
)
set "GODOT_EXE=%ESCOLHA%"
<nul set /p "=%GODOT_EXE%" >"%GUARDADO%"
exit /b 0
