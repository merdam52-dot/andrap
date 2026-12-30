@echo off
cd /d "%~dp0"
if not exist "jogo\PRESA-3P.exe" (
  echo Extraia todos os arquivos do ZIP antes de abrir o JOGAR.bat.
  pause
  exit /b 1
)
start "" "jogo\PRESA-3P.exe"
