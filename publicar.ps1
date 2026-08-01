# =====================================================================
#  PUBLICAR EL SITIO
#  Sube los cambios a GitHub Pages y espera hasta confirmar que el
#  link ya sirve los archivos nuevos, incluida la musica del menu.
#  No se ejecuta directo: lo llama publicar.bat
# =====================================================================

$ErrorActionPreference = 'Stop'
$SITIO  = "https://mateeeee841.github.io/youre-my-person/"
$REPO   = "Mateeeee841/youre-my-person"
$CARPETA = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $CARPETA

function Titulo($t) {
  Write-Host ""
  Write-Host ("=" * 62) -ForegroundColor DarkGray
  Write-Host "  $t" -ForegroundColor Cyan
  Write-Host ("=" * 62) -ForegroundColor DarkGray
}

# --- que archivo de audio va a usar la pagina -------------------------
$NOMBRES  = @('intro','musica','theme','tema','greys','soundtrack')
$FORMATOS = @('mp3','m4a','ogg','opus','wav','webm','aac','flac')
$audios = @()
foreach ($n in $NOMBRES) { foreach ($f in $FORMATOS) {
  $ruta = Join-Path $CARPETA "$n.$f"
  if (Test-Path -LiteralPath $ruta) { $audios += (Get-Item -LiteralPath $ruta) }
}}

Titulo "PUBLICAR  ->  $SITIO"

# --- avisos sobre el audio -------------------------------------------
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
    Write-Host "       Renombralo todo en minusculas." -ForegroundColor Yellow
  }
  if ($audios.Count -gt 1) {
    Write-Host ("AVISO: hay " + $audios.Count + " archivos de audio. La pagina toma UNO") -ForegroundColor Yellow
    Write-Host "       y cual gana es impredecible. Deja solo el que quieras:" -ForegroundColor Yellow
    $audios | ForEach-Object { Write-Host ("         - " + $_.Name) -ForegroundColor Yellow }
  }
  if ($a.Length -lt 300KB) {
    Write-Host "AVISO: pesa muy poco para ser una cancion completa." -ForegroundColor Yellow
    Write-Host "       Fijate que no sea un fragmento cortado." -ForegroundColor Yellow
  }
}

# --- que cambio -------------------------------------------------------
Write-Host ""
Write-Host "Cambios a publicar:" -ForegroundColor White
$cambios = git status --short
if (-not $cambios) {
  Write-Host "  (ninguno)" -ForegroundColor DarkGray
} else {
  $cambios | ForEach-Object { Write-Host "  $_" }
}

git add -A | Out-Null
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
  Write-Host ""
  Write-Host "El sitio ya esta al dia. No hay nada nuevo para subir." -ForegroundColor Green
  Write-Host ""
  Read-Host "Enter para cerrar" | Out-Null
  exit 0
}

# --- subir ------------------------------------------------------------
Write-Host ""
Write-Host "Subiendo..." -ForegroundColor White
$fecha = Get-Date -Format "yyyy-MM-dd HH:mm"
git commit -m "Actualizacion $fecha" 2>&1 | Out-Null
git push origin main 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
  Write-Host "ERROR al subir. Copiale el mensaje de arriba a Claude." -ForegroundColor Red
  Read-Host "Enter para cerrar" | Out-Null
  exit 1
}
Write-Host "Subido a GitHub." -ForegroundColor Green

# --- esperar a que GitHub Pages lo publique ---------------------------
Write-Host ""
Write-Host "Esperando a que GitHub Pages lo publique..." -ForegroundColor White
$ok = $false
for ($i = 1; $i -le 40; $i++) {
  Start-Sleep -Seconds 8
  $estado = ""
  try {
    $b = gh api "repos/$REPO/pages/builds/latest" 2>$null | ConvertFrom-Json
    $estado = $b.status
  } catch { $estado = "consultando" }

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
  Read-Host "Enter para cerrar" | Out-Null
  exit 1
}

# --- verificar que el link sirve los archivos de verdad ---------------
Write-Host ""
Write-Host "Verificando el link..." -ForegroundColor White

function Probar($archivo) {
  try {
    $r = Invoke-WebRequest -Uri ($SITIO + $archivo + "?v=" + (Get-Random)) -Method Head -UseBasicParsing -TimeoutSec 30
    return @{ ok = ($r.StatusCode -eq 200); bytes = [int64]$r.Headers.'Content-Length' }
  } catch { return @{ ok = $false; bytes = 0 } }
}

$rPag = Probar "index.html"
Write-Host ("  pagina      : " + $(if ($rPag.ok) { "OK" } else { "FALLA" })) -ForegroundColor $(if ($rPag.ok) { "Green" } else { "Red" })

$audioOk = $false
if ($audios.Count -gt 0) {
  $nom = $audios[0].Name
  for ($j = 1; $j -le 6; $j++) {
    $rAud = Probar $nom
    if ($rAud.ok) { $audioOk = $true; break }
    Start-Sleep -Seconds 5
  }
  if ($audioOk) {
    Write-Host ("  musica      : OK  (" + $nom + ", " + [math]::Round($rAud.bytes/1KB,1) + " KB servidos)") -ForegroundColor Green
  } else {
    Write-Host ("  musica      : NO SE ENCUENTRA (" + $nom + ")") -ForegroundColor Red
  }
}

# --- resultado --------------------------------------------------------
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

Write-Host ""
$abrir = Read-Host "Abrir el link ahora? (S/N)"
if ($abrir -match '^[sS]') { Start-Process $SITIO }
