# =====================================================================
#  PUBLICAR EL SITIO
#  Sube los cambios a GitHub Pages y espera hasta confirmar que el
#  link ya sirve los archivos nuevos, incluida la musica del menu.
#  No se ejecuta directo: lo llama publicar.bat
#
#  NOTA TECNICA: aca NO se usa $ErrorActionPreference='Stop' ni se
#  redirige la salida de git con 2>&1. En Windows PowerShell 5.1 git
#  escribe su progreso normal por stderr, y esa combinacion hacia que
#  el script se cortara solo antes de subir nada, cerrando la ventana
#  sin ningun mensaje.
# =====================================================================

param([switch]$auto)

$SITIO   = "https://mateeeee841.github.io/youre-my-person/"
$REPO    = "Mateeeee841/youre-my-person"
$CARPETA = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $CARPETA

function Titulo($t) {
  Write-Host ""
  Write-Host ("=" * 62) -ForegroundColor DarkGray
  Write-Host "  $t" -ForegroundColor Cyan
  Write-Host ("=" * 62) -ForegroundColor DarkGray
}

# El aviso final lo da publicar.bat leyendo este codigo de salida:
#   0 = subido con exito   |   1 = hubo un error
function Cerrar($codigo) {
  Write-Host ""
  exit $codigo
}

try {

  # ====================================================================
  #  MUSICA DEL MENU
  #  Busca CUALQUIER archivo de audio de la carpeta, se llame como se
  #  llame, y le corrige el nombre solo para que la pagina lo encuentre.
  #  Si no hay ninguno, NO publica: el sitio nunca queda sin musica.
  # ====================================================================
  $EXT_AUDIO = @('mp3','m4a','ogg','opus','wav','webm','aac','flac')
  $NOMBRE_OK = 'intro'          # el primer nombre que busca la pagina

  Titulo "PUBLICAR  ->  $SITIO"

  $todos = @(Get-ChildItem -LiteralPath $CARPETA -File | Where-Object {
    ($EXT_AUDIO -contains $_.Extension.TrimStart('.').ToLower()) -and
    ($_.Name -notlike '_sin-usar_*')
  })

  # --- sin musica: se frena aca ---------------------------------------
  if ($todos.Count -eq 0) {
    Write-Host ""
    Write-Host "NO HAY NINGUN ARCHIVO DE MUSICA EN LA CARPETA." -ForegroundColor Red
    Write-Host ""
    Write-Host "  No se publico nada, a proposito: el sitio no puede" -ForegroundColor Yellow
    Write-Host "  quedar sin musica." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Copia el archivo de audio a esta carpeta:" -ForegroundColor White
    Write-Host "    $CARPETA" -ForegroundColor Cyan
    Write-Host ""
    Write-Host ("  Formatos validos: " + ($EXT_AUDIO -join ', ')) -ForegroundColor White
    Write-Host "  El nombre no importa: yo se lo corrijo." -ForegroundColor White
    Cerrar 1
  }

  # --- si hay varios, gana el mas nuevo y los demas se apartan --------
  $elegido = $todos | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($todos.Count -gt 1) {
    Write-Host ("Hay " + $todos.Count + " archivos de audio. Uso el mas reciente:") -ForegroundColor Yellow
    foreach ($otro in ($todos | Where-Object { $_.FullName -ne $elegido.FullName })) {
      $apartado = "_sin-usar_" + $otro.Name
      Rename-Item -LiteralPath $otro.FullName -NewName $apartado -Force
      Write-Host ("  apartado : " + $otro.Name + "  ->  " + $apartado) -ForegroundColor DarkGray
    }
  }

  # --- corregir el nombre para que la pagina lo encuentre -------------
  $ext     = $elegido.Extension.TrimStart('.').ToLower()
  $destino = "$NOMBRE_OK.$ext"
  if ($elegido.Name -cne $destino) {
    # si ya existia otro intro.<ext>, se aparta primero
    $choque = Join-Path $CARPETA $destino
    if ((Test-Path -LiteralPath $choque) -and ($choque -ne $elegido.FullName)) {
      Rename-Item -LiteralPath $choque -NewName ("_sin-usar_" + $destino) -Force
    }
    Write-Host ("Nombre corregido: " + $elegido.Name + "  ->  " + $destino) -ForegroundColor Yellow
    Rename-Item -LiteralPath $elegido.FullName -NewName $destino -Force
    $elegido = Get-Item -LiteralPath (Join-Path $CARPETA $destino)
  }

  $audios = @($elegido)
  Write-Host "Musica del menu: " -NoNewline
  Write-Host $elegido.Name -ForegroundColor Green -NoNewline
  Write-Host ("  (" + [math]::Round($elegido.Length/1KB,1) + " KB)")

  # --- duracion real, si ffprobe esta disponible ----------------------
  if (Get-Command ffprobe -ErrorAction SilentlyContinue) {
    $dur = & ffprobe -v error -show_entries format=duration -of csv=p=0 $elegido.FullName
    if ($dur) {
      $seg = [math]::Round([double]$dur, 1)
      Write-Host ("Duracion       : " + $seg + " segundos")
      if ($seg -lt 45) {
        Write-Host "AVISO: dura poco para un tema de fondo. El bucle se va a" -ForegroundColor Yellow
        Write-Host "       reenganchar seguido y se nota." -ForegroundColor Yellow
      }
    }
  }

  # --- que cambio -----------------------------------------------------
  Write-Host ""
  Write-Host "Cambios a publicar:" -ForegroundColor White
  $cambios = git status --short
  if (-not $cambios) { Write-Host "  (ninguno)" -ForegroundColor DarkGray }
  else { $cambios | ForEach-Object { Write-Host "  $_" } }

  git add -A
  if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: git no pudo preparar los archivos." -ForegroundColor Red
    Cerrar 1
  }

  git diff --cached --quiet
  if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "El sitio ya esta al dia. No hay nada nuevo para subir." -ForegroundColor Green
    Cerrar 0
  }

  # --- subir ----------------------------------------------------------
  Write-Host ""
  Write-Host "Subiendo..." -ForegroundColor White
  $fecha = Get-Date -Format "yyyy-MM-dd HH:mm"
  git commit -m "Actualizacion $fecha"
  if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: fallo el commit. Mostrale esta pantalla a Claude." -ForegroundColor Red
    Cerrar 1
  }

  git push origin main
  if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: fallo la subida. Revisa la conexion a internet." -ForegroundColor Red
    Cerrar 1
  }
  Write-Host "Subido a GitHub." -ForegroundColor Green

  # --- esperar a que GitHub Pages lo publique --------------------------
  Write-Host ""
  Write-Host "Esperando a que GitHub Pages lo publique..." -ForegroundColor White
  $ok = $false
  for ($i = 1; $i -le 40; $i++) {
    Start-Sleep -Seconds 8
    $estado = "consultando"
    try {
      $json = gh api "repos/$REPO/pages/builds/latest" 2>$null
      if ($json) { $estado = ($json | ConvertFrom-Json).status }
    } catch { }

    Write-Host ("  [" + $i + "/40] " + $estado) -ForegroundColor DarkGray
    if ($estado -eq "errored") {
      Write-Host "GitHub Pages fallo al construir el sitio." -ForegroundColor Red
      break
    }
    if ($estado -eq "built") { $ok = $true; break }
  }

  if (-not $ok) {
    Write-Host ""
    Write-Host "Tarda mas de lo normal. Proba el link en un rato:" -ForegroundColor Yellow
    Write-Host "  $SITIO" -ForegroundColor Yellow
    Cerrar 1
  }

  # --- verificar que el link sirve los archivos de verdad --------------
  Write-Host ""
  Write-Host "Verificando el link..." -ForegroundColor White

  function Probar($archivo) {
    try {
      $r = Invoke-WebRequest -Uri ($SITIO + $archivo + "?v=" + (Get-Random)) -Method Head -UseBasicParsing -TimeoutSec 30
      return @{ ok = ($r.StatusCode -eq 200); bytes = [int64]$r.Headers.'Content-Length' }
    } catch { return @{ ok = $false; bytes = 0 } }
  }

  $rPag = Probar "index.html"
  if ($rPag.ok) { Write-Host "  pagina      : OK" -ForegroundColor Green }
  else          { Write-Host "  pagina      : FALLA" -ForegroundColor Red }

  $audioOk = $false
  $bytesSrv = 0
  if ($audios.Count -gt 0) {
    $nom = $audios[0].Name
    for ($j = 1; $j -le 6; $j++) {
      $rAud = Probar $nom
      if ($rAud.ok) { $audioOk = $true; $bytesSrv = $rAud.bytes; break }
      Start-Sleep -Seconds 5
    }
    if ($audioOk) {
      Write-Host ("  musica      : OK  (" + $nom + ", " + [math]::Round($bytesSrv/1KB,1) + " KB servidos)") -ForegroundColor Green
      if ($bytesSrv -ne $audios[0].Length) {
        Write-Host "  AVISO: el tamano servido no coincide con el local." -ForegroundColor Yellow
        Write-Host "         Puede ser cache de GitHub; reintenta en un minuto." -ForegroundColor Yellow
      }
    } else {
      Write-Host ("  musica      : NO SE ENCUENTRA (" + $nom + ")") -ForegroundColor Red
    }
  }

  # --- resultado -------------------------------------------------------
  Write-Host ""
  if ($rPag.ok -and $audioOk) {
    Titulo "LISTO - YA PODES ESCUCHAR LA CANCION EN EL LINK"
    Write-Host ""
    Write-Host "  $SITIO" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Abri el link y toca una vez en cualquier parte de la" -ForegroundColor White
    Write-Host "  pantalla que NO sea el Play: ahi entra la musica." -ForegroundColor White
    Write-Host ""
    Write-Host "  Si escuchas la version vieja, recarga con Ctrl+F5." -ForegroundColor DarkGray
  } elseif ($rPag.ok -and $audios.Count -eq 0) {
    Titulo "PUBLICADO (sin archivo de musica)"
    Write-Host "  $SITIO" -ForegroundColor Cyan
    Write-Host "  Suena la pieza instrumental original." -ForegroundColor White
  } else {
    Titulo "PUBLICADO, PERO LA MUSICA NO RESPONDE"
    Write-Host "  La pagina esta arriba pero el audio no se encuentra." -ForegroundColor Yellow
    Write-Host "  Causa mas comun: mayusculas en el nombre del archivo." -ForegroundColor Yellow
    Write-Host "  Mostrale esta pantalla a Claude." -ForegroundColor Yellow
  }

  if (-not $auto) {
    Write-Host ""
    $abrir = Read-Host "Abrir el link ahora? (S/N)"
    if ($abrir -match '^[sS]') { Start-Process $SITIO }
  }
  Cerrar 0

} catch {
  Write-Host ""
  Write-Host "ERROR INESPERADO:" -ForegroundColor Red
  Write-Host $_.Exception.Message -ForegroundColor Red
  Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
  Cerrar 1
}
