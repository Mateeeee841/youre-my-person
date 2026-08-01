@echo off
chcp 65001 >nul
cd /d "%~dp0"

echo.
echo ===============================================
echo   PUBLICAR EN https://mateeeee841.github.io/youre-my-person/
echo ===============================================
echo.

echo Cambios detectados:
git status --short
echo.

echo Archivos de audio (NO se suben nunca):
git status --short --ignored | findstr "^!!"
echo.

git add -A
git diff --cached --quiet
if %errorlevel%==0 (
  echo No hay nada nuevo para publicar. El sitio ya esta al dia.
  echo.
  pause
  exit /b 0
)

for /f "tokens=*" %%i in ('powershell -NoProfile -Command "Get-Date -Format \"yyyy-MM-dd HH:mm\""') do set FECHA=%%i
git commit -m "Actualizacion %FECHA%"
if errorlevel 1 goto error

echo.
echo Subiendo...
git push origin main
if errorlevel 1 goto error

echo.
echo ===============================================
echo   LISTO. En 1-2 minutos se ve el cambio en:
echo   https://mateeeee841.github.io/youre-my-person/
echo ===============================================
echo.
echo (si no ves el cambio, recarga con Ctrl+F5)
echo.
pause
exit /b 0

:error
echo.
echo *** Hubo un error. Copiale el mensaje de arriba a Claude. ***
echo.
pause
exit /b 1
