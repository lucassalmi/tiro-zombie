@echo off
setlocal
call "%~dp0tools\achar-godot.bat"
if errorlevel 1 exit /b 1

rem A pasta .godot (modelos e sons convertidos, lista das classes do codigo) nao vai para o GitHub, e o
rem Godot nao a atualiza quando o jogo e aberto direto. Por isso o jogo e preparado antes na copia nova e
rem tambem quando os arquivos mudaram (versao nova copiada por cima da pasta antiga). A marca do preparo
rem guarda a lista dos arquivos daquele momento; se a lista de agora for igual, o jogo abre direto.
set "PRONTO=%~dp0.godot\jogo-preparado"
set "PREPARAR=1"
rem Cada abertura faz a lista de agora numa pasta so dela: o mkdir so da certo para uma de cada vez, entao
rem duas aberturas juntas nao disputam o mesmo arquivo.
set "MINHA="
if exist "%PRONTO%" for /l %%N in (1,1,50) do if not defined MINHA (mkdir "%~dp0.godot\agora-%%N" 2>nul && set "MINHA=%~dp0.godot\agora-%%N")
if defined MINHA (
  call "%~dp0tools\listar-arquivos.bat" "%MINHA%\lista"
  "%SystemRoot%\System32\fc.exe" /b "%PRONTO%" "%MINHA%\lista" >nul 2>&1 && set "PREPARAR="
  rmdir /s /q "%MINHA%"
)
if defined PREPARAR (
  echo.
  echo  Preparando o jogo ^(na primeira vez e depois de atualizar^). Espere, nao feche esta janela.
  echo.
  if exist "%PRONTO%" del "%PRONTO%"
  rem De vez em quando o proprio Godot cai no meio do primeiro preparo; tentar de novo continua de onde parou.
  rem Uma queda do Godot da codigo negativo, que o "if errorlevel 1" sozinho deixa passar.
  set "FEITO="
  for /l %%T in (1,1,3) do if not defined FEITO (
    if not %%T==1 echo  O preparo parou no meio. Tentando de novo, espere...
    start "" /wait "%GODOT_EXE%" --headless --import --path "%~dp0."
    if errorlevel 0 if not errorlevel 1 set "FEITO=1"
  )
  if not defined FEITO (
    echo.
    echo  Nao consegui preparar o jogo. Tente abrir pelo "Abrir no Godot.bat".
    pause
    exit /b 1
  )
  rem A lista e feita depois do preparo, que pode criar arquivos .uid e .import.
  call "%~dp0tools\listar-arquivos.bat" "%PRONTO%"
)

start "" "%GODOT_EXE%" --path "%~dp0."
