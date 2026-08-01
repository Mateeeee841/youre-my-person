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

  # --- que archivo de audio va a usar la pagina -----------------------
  $NOMBRES  = @('intro','musica','theme','tema','greys','soundtrack')
  $FORMATOS = @('mp3','m4a','ogg','opus','wav','webm','aac','flac')
  $audios = @()
  foreach ($n in $NOMBRES) { foreach ($f in $FORMATOS) {
    $ruta = Join-Path $CARPETA "$n.$f"
    if (Test-Path -LiteralPath $ruta) { $audios += (Get-Item -LiteralPath $ruta) }
  }}

  Titulo "PUBLICAR  ->  $SITIO"

  if ($audios.Count -eq 0) {
    Write-Host "AVISO: no hay archivo de audio en la carpeta." -ForegroundColor Yellow
    Write-Host "       El sitio va a sonar con la pieza instrumental original." -ForegroundColor Yellow
  } else {
    $a = $audios[0]
    Write-Host "Musica del menu: " -NoNewline
    Write-Host $a.Name -ForegroundColor Green -NoNewline
    Write-Host ("  (" + [math]::Round($a.Length/1KB,1) + " KB)")

    if ($a.Name -cne $a.Name.ToLower()) {
      Write-Host "AVISO: el nombre tiene mayusculas. En GitHub las URLs" -ForegroundColor Yellow
      Write-Host "       distinguen mayusculas y no se va a encontrar." -ForegroundColor Yellow
    }
    if ($audios.Count -gt 1) {
      Write-Host ("AVISO: hay " + $audios.Count + " archivos de audio y la pagina toma UNO solo.") -ForegroundColor Yellow
      $audios | ForEach-Object { Write-Host ("         - " + $_.Name) -ForegroundColor Yellow }
    }

    # duracion real, si ffprobe esta disponible
    $ffprobe = (Get-Command ffprobe -ErrorAction SilentlyContinue)
    if ($ffprobe) {
      $dur = & ffprobe -v error -show_entries format=duration -of csv=p=0 $a.FullName
      if ($dur) {
        $seg = [math]::Round([double]$dur, 1)
        Write-Host ("Duracion       : " + $seg + " segundos")
        if ($seg -lt 45) {
          Write-Host "AVISO: dura muy poco para un tema de fondo. El bucle se va" -ForegroundColor Yellow
          Write-Host "       a reenganchar todo el tiempo y se nota mucho." -ForegroundColor Yellow
          Write-Host "       Puede ser un fragmento cortado o una nota de voz." -ForegroundColor Yellow
        }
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
