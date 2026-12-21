@echo off
setlocal
call "%~dp0tools\achar-godot.bat"
if errorlevel 1 exit /b 1

rem A pasta .godot (modelos e sons convertidos, lista das classes do codigo) nao vai para o GitHub, e o
rem Godot nao a cria quando o jogo e aberto direto. Numa copia nova, o jogo e preparado antes, uma vez so.
set "PRONTO=%~dp0.godot\jogo-preparado"
if not exist "%PRONTO%" (
  echo.
  echo  Preparando o jogo pela primeira vez. Espere, nao feche esta janela.
  echo.
  start "" /wait "%GODOT_EXE%" --headless --import --path "%~dp0."
  if errorlevel 1 (
    echo.
    echo  Nao consegui preparar o jogo. Tente abrir pelo "Abrir no Godot.bat".
    pause
    exit /b 1
  )
  type nul > "%PRONTO%"
)

start "" "%GODOT_EXE%" --path "%~dp0."
