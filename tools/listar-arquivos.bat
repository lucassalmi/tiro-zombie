@echo off
rem Grava em %1 a lista (tamanho, data e caminho) dos arquivos do jogo. O Jogar.bat compara essa lista com a do
rem ultimo preparo. O robocopy com /L so lista, nao copia nada (a pasta "nao-existe" nunca e criada), e mostra
rem a data em hora universal, que nao muda com o horario de verao.
set "OPCOES=/L /FP /NDL /NJH /NJS /NC /NP /BYTES /TS /R:0 /W:0"
set "ROBO=%SystemRoot%\System32\robocopy.exe"
set "JOGO=%~dp0.."
> "%~1" (
  "%ROBO%" "%JOGO%\scripts" "%JOGO%\.godot\nao-existe" /E %OPCOES%
  "%ROBO%" "%JOGO%\scenes" "%JOGO%\.godot\nao-existe" /E %OPCOES%
  "%ROBO%" "%JOGO%\assets" "%JOGO%\.godot\nao-existe" /E %OPCOES%
  "%ROBO%" "%JOGO%" "%JOGO%\.godot\nao-existe" project.godot %OPCOES%
)
rem O codigo de saida do robocopy nao e erro aqui.
exit /b 0
