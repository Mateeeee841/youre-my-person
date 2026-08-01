@echo off
chcp 65001 >nul
title Publicar - You're my person

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

if not exist "%PS%" (
  echo.
  echo  ############################################################
  echo  #  ERROR: no se encontro PowerShell en el sistema.         #
  echo  #  Mostrale esta pantalla a Claude.                        #
  echo  ############################################################
  echo.
  pause
  exit /b 1
)

if not exist "%~dp0publicar.ps1" (
  echo.
  echo  ############################################################
  echo  #  ERROR: falta el archivo publicar.ps1                    #
  echo  #  Tiene que estar en la misma carpeta que este .bat       #
  echo  ############################################################
  echo.
  pause
  exit /b 1
)

"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0publicar.ps1"
set CODIGO=%errorlevel%

echo.
if "%CODIGO%"=="0" (
  echo  ############################################################
  echo  #                                                          #
  echo  #        SUBIDO CON EXITO - YA ESTA EN EL LINK             #
  echo  #                                                          #
  echo  #   https://mateeeee841.github.io/youre-my-person/         #
  echo  #                                                          #
  echo  ############################################################
) else (
  echo  ############################################################
  echo  #                                                          #
  echo  #                 HUBO UN ERROR                            #
  echo  #                                                          #
  echo  #   NO se publico. Mira los mensajes de arriba en rojo.    #
  echo  #   Si no entendes, mostrale esta pantalla a Claude.       #
  echo  #                                                          #
  echo  ############################################################
)
echo.
echo  (esta ventana no se cierra sola: cerrala vos cuando termines)
echo.
pause
exit /b %CODIGO%
