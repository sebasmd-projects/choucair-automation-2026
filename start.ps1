# Choucair Automation 2026 - start global (plug and play) para Windows PowerShell 5.1+ y pwsh.
# Clona/actualiza los repos web y API, resuelve Java (solo Amazon Corretto 21; lo descarga si falta)
# y ejecuta ambas suites. Requisito: solo Git.
# Acepta -Tags/-Headless/-Paralelo/-Hilos/... y tambien la forma --tags/--headless/--paralelo/--hilos/...
# (la que reenvia start.bat).

[CmdletBinding()]
param(
    [string]$Tags = '',
    [string]$WebTags = '',
    [string]$ApiTags = '',
    [switch]$Headless,
    [switch]$Paralelo,
    [switch]$Secuencial,
    [int]$Hilos = 0,
    [switch]$SinPreguntas,
    [Alias('Env')][string]$EnvName = 'dev',
    [switch]$SoloWeb,
    [switch]$SoloApi,
    [string]$Owner = '',
    [switch]$NoOpen,
    [switch]$Help,
    [Parameter(ValueFromRemainingArguments = $true)]$Rest
)

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$Version = '1.4.0'
$DefaultThreads = 3
$MaxThreads = 16
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$LogsDir = Join-Path $Root 'logs'
$WorkDir = Split-Path -Parent $Root
$WebRepo = 'choucair-web-screenplay'
$ApiRepo = 'choucair-api-karate'
$DefaultOwner = 'sebasmd-projects'

function Show-Help {
    @'
Uso: start.bat [opciones]   (o: ./start.sh en Linux/macOS)

Clona (o actualiza) los repositorios de pruebas como carpetas hermanas de este
repositorio y ejecuta las suites API (Karate) y Web (Serenity). Solo requiere Git:
Java (Amazon Corretto 21) se descarga solo si no hay un Corretto 21 instalado.

Opciones:
  --tags "<expr>"      Filtra ambas suites por tags (p. ej. "@smoke")
  --web-tags "<expr>"  Tags solo para web (tiene prioridad sobre --tags)
  --api-tags "<expr>"  Tags solo para API (tiene prioridad sobre --tags)
  --headless           Web con navegador oculto
  --paralelo           Ejecuta API y web a la vez y los escenarios en paralelo (alias --parallel);
                       la salida va a logs\api.log y logs\web.log
  --secuencial         API y luego web, un escenario tras otro (1 hilo en cada suite)
  --hilos N            Hilos en paralelo, de 1 a 16 (alias --threads N): navegadores de la web
                       e hilos de Karate. Por defecto 3. Con N > 1 implica --paralelo
  --sin-preguntas      No hacer preguntas interactivas; usa los valores por defecto
                       (alias -y, --yes): secuencial, web 1 hilo y API 4 hilos
  --env dev|qa         Ambiente de la suite API (por defecto dev)
  --solo-web           Ejecuta solo la suite web
  --solo-api           Ejecuta solo la suite API
  --owner <cuenta>     Cuenta de GitHub de la que se clonan los repos
                       (por defecto, el dueno del remoto origin de este repo)
  --no-open            No abrir los reportes al terminar
  --help               Muestra esta ayuda

Preguntas interactivas (solo en una consola, si el valor no se pasó por opción):
  ¿Ejecutar en modo headless (sin abrir el navegador)? [s/N]
  ¿Ejecutar en paralelo? [S/n]
  ¿Cuántos hilos? [3]

Ejemplos:
  start.bat
  start.bat --tags @smoke
  start.bat --solo-api --env qa
  start.bat --headless --no-open
  start.bat -y --headless --paralelo --hilos 3
  start.bat -y --tags @security
'@
}

function Fail-Usage([string]$msg) {
    [Console]::Error.WriteLine("Error: $msg")
    [Console]::Error.WriteLine('Use --help para ver las opciones.')
    exit 2
}

# Estado de las opciones de ejecucion: $null = decidir (preguntar o valor por defecto).
$ParallelChoice = $null
$ThreadsChoice = $null
$HeadlessChosen = [bool]$Headless
$AssumeYes = [bool]$SinPreguntas

function Set-ThreadsOption([string]$Value) {
    $n = 0
    if (-not [int]::TryParse($Value, [ref]$n) -or $n -lt 1 -or $n -gt $MaxThreads) {
        Fail-Usage "la cantidad de hilos debe ser un entero de 1 a $MaxThreads (recibido: '$Value')"
    }
    $script:ThreadsChoice = $n
    if ($null -eq $script:ParallelChoice) { $script:ParallelChoice = ($n -gt 1) }
}

if ($Paralelo) { $ParallelChoice = $true }
if ($Secuencial) { $ParallelChoice = $false; $ThreadsChoice = 1 }
if ($PSBoundParameters.ContainsKey('Hilos')) { Set-ThreadsOption ([string]$Hilos) }

# Forma --opcion (start.bat / uso estilo bash)
$i = 0
$restList = @()
if ($null -ne $Rest) { $restList = @($Rest) }
while ($i -lt $restList.Count) {
    $a = [string]$restList[$i]
    $needsValue = @('--tags', '--web-tags', '--api-tags', '--env', '--owner')
    if ($needsValue -contains $a) {
        if ($i + 1 -ge $restList.Count) { Fail-Usage "la opcion $a requiere un valor" }
        $v = [string]$restList[$i + 1]
        switch ($a) {
            '--tags' { $Tags = $v }
            '--web-tags' { $WebTags = $v }
            '--api-tags' { $ApiTags = $v }
            '--env' { $EnvName = $v }
            '--owner' { $Owner = $v }
        }
        $i += 2
        continue
    }
    if ($a -match '^--(hilos|threads)=(.*)$') { Set-ThreadsOption $Matches[2]; $i++; continue }
    if (@('--hilos', '--threads') -contains $a) {
        if ($i + 1 -ge $restList.Count) { Fail-Usage "la opcion $a requiere un numero entero de 1 a $MaxThreads" }
        Set-ThreadsOption ([string]$restList[$i + 1])
        $i += 2
        continue
    }
    switch ($a) {
        '--headless' { $Headless = [switch]$true; $HeadlessChosen = $true }
        '--paralelo' { $ParallelChoice = $true }
        '--parallel' { $ParallelChoice = $true }
        '--secuencial' { $ParallelChoice = $false; $ThreadsChoice = 1 }
        '--sin-preguntas' { $AssumeYes = $true }
        '-y' { $AssumeYes = $true }
        '--yes' { $AssumeYes = $true }
        '--solo-web' { $SoloWeb = [switch]$true }
        '--solo-api' { $SoloApi = [switch]$true }
        '--no-open' { $NoOpen = [switch]$true }
        '--help' { $Help = [switch]$true }
        '-h' { $Help = [switch]$true }
        default { Fail-Usage "opcion desconocida: $a" }
    }
    $i++
}

if ($Help) { Show-Help; exit 0 }
if (@('dev', 'qa') -notcontains $EnvName) { Fail-Usage "--env debe ser dev o qa (recibido: $EnvName)" }
if ($SoloWeb -and $SoloApi) { Fail-Usage '--solo-web y --solo-api son excluyentes' }
if (-not $WebTags) { $WebTags = $Tags }
if (-not $ApiTags) { $ApiTags = $Tags }

Write-Host '=============================================='
Write-Host " Choucair Automation 2026 - start v$Version"
Write-Host '=============================================='

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    [Console]::Error.WriteLine('Error: Git no esta instalado. Instalelo desde https://git-scm.com y reintente.')
    exit 1
}

# Deteccion de SO (en 5.1 no existe $IsWindows: es Windows)
$onWindows = $true; $onMac = $false; $onLinux = $false
if (Get-Variable -Name IsWindows -ErrorAction SilentlyContinue) {
    $onWindows = [bool]$IsWindows; $onMac = [bool]$IsMacOS; $onLinux = [bool]$IsLinux
}

# Locale UTF-8 (Linux/macOS): con un locale POSIX/C, Gradle falla al borrar reportes con tildes.
if (-not $onWindows) {
    $loc = $env:LC_ALL
    if (-not $loc) { $loc = $env:LC_CTYPE }
    if (-not $loc) { $loc = $env:LANG }
    if ("$loc" -notmatch '(?i)utf-?8') {
        if ($IsMacOS) { $env:LC_ALL = 'en_US.UTF-8' } else { $env:LC_ALL = 'C.UTF-8' }
    }
}
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { Write-Verbose 'TLS 1.2 no configurable' }

$hasDisplay = $true
if ($onLinux -and -not $env:DISPLAY -and -not $env:WAYLAND_DISPLAY) { $hasDisplay = $false }
if (-not $hasDisplay) {
    if (-not $Headless) { Write-Host 'Aviso: no se detecto pantalla; la suite web se ejecutara en modo headless.' }
    $Headless = [switch]$true
    $NoOpen = [switch]$true
}

# ---------------------------------------------------------------- Preguntas
function Read-YesNo([string]$Prompt, [bool]$Default) {
    while ($true) {
        $reply = Read-Host $Prompt
        if ($null -eq $reply) { $reply = '' }
        $reply = $reply.Trim().ToLowerInvariant()
        if ($reply -eq '') { return $Default }
        if (@('s', 'si', 'sí', 'y', 'yes') -contains $reply) { return $true }
        if (@('n', 'no') -contains $reply) { return $false }
        Write-Host '  Responda s (sí) o n (no).'
    }
}

function Read-Threads([string]$Prompt, [int]$Default) {
    while ($true) {
        $reply = Read-Host $Prompt
        if ($null -eq $reply) { $reply = '' }
        $reply = $reply.Trim()
        if ($reply -eq '') { return $Default }
        $n = 0
        if ([int]::TryParse($reply, [ref]$n) -and $n -ge 1 -and $n -le $MaxThreads) { return $n }
        Write-Host "  Escriba un entero de 1 a $MaxThreads."
    }
}

$Interactive = $false
if (-not $AssumeYes) {
    try {
        $Interactive = (-not [Console]::IsInputRedirected) -and (-not [Console]::IsOutputRedirected)
    } catch {
        $Interactive = $false
    }
}
if ($Interactive) {
    if (-not $HeadlessChosen -and $hasDisplay -and -not $SoloApi) {
        $Headless = [switch](Read-YesNo '¿Ejecutar en modo headless (sin abrir el navegador)? [s/N]' $false)
    }
    if ($null -eq $ParallelChoice) {
        $ParallelChoice = Read-YesNo '¿Ejecutar en paralelo? [S/n]' $true
    }
    if ($ParallelChoice -and $null -eq $ThreadsChoice) {
        $ThreadsChoice = Read-Threads "¿Cuántos hilos? [$DefaultThreads]" $DefaultThreads
    }
}

# Valores finales. Sin preguntas ni opciones: secuencial, web 1 hilo y API con su valor
# por defecto (4 hilos; $ApiThreads = 0 significa no pasar -Dkarate.threads).
$ApiThreads = 0
if ($null -eq $ParallelChoice) {
    $ParallelChoice = $false; $ThreadsChoice = 1
} elseif ($ParallelChoice) {
    if ($null -eq $ThreadsChoice) { $ThreadsChoice = $DefaultThreads }
    if ($ThreadsChoice -le 1) { $ParallelChoice = $false; $ThreadsChoice = 1; $ApiThreads = 1 } else { $ApiThreads = $ThreadsChoice }
} else {
    $ThreadsChoice = 1; $ApiThreads = 1
}
# API y web simultaneas solo si hay paralelo y se ejecutan las dos suites.
$Concurrent = ($ParallelChoice -and -not $SoloWeb -and -not $SoloApi)

if ($Headless) { $headlessTxt = 'Sí' } else { $headlessTxt = 'No' }
if ($ParallelChoice) { $parallelTxt = "Sí ($ThreadsChoice hilos)" } else { $parallelTxt = 'No' }
Write-Host "Configuración: headless=$headlessTxt, paralelo=$parallelTxt"

# ---------------------------------------------------------------- Owner
function Resolve-Owner {
    if ($Owner) { return $Owner }
    $url = (& git -C $Root remote get-url origin 2>$null)
    if ($url) {
        $m = [regex]::Match([string]$url, '^https?://([^/@]*@)?github\.com/([^/]+)/')
        if ($m.Success) { return $m.Groups[2].Value }
        $m = [regex]::Match([string]$url, '^(ssh://)?git@github\.com[:/]([^/]+)/')
        if ($m.Success) { return $m.Groups[2].Value }
    }
    return $DefaultOwner
}
$Owner = Resolve-Owner
Write-Host "Cuenta de GitHub para los repositorios: $Owner"

# ---------------------------------------------------------------- Repos
function Prepare-Repo([string]$name) {
    $dir = Join-Path $WorkDir $name
    if (Test-Path (Join-Path $dir '.git')) {
        Write-Host "Actualizando $name (git pull --ff-only)..."
        & git -C $dir pull --ff-only
        if ($LASTEXITCODE -ne 0) { Write-Host "Aviso: no se pudo actualizar $name; se usa la copia local." }
        return $true
    }
    if (Test-Path $dir) {
        Write-Host "Aviso: $dir existe pero no es un repositorio git; se usa tal cual."
        return $true
    }
    Write-Host "Clonando $name desde https://github.com/$Owner/$name.git ..."
    & git clone "https://github.com/$Owner/$name.git" $dir
    return ($LASTEXITCODE -eq 0)
}

# ---------------------------------------------------------------- Java
# Los repos fijan un toolchain Java 21 de Amazon (Corretto): solo se acepta un JDK que ya
# sea Corretto 21; cualquier otro obligaria a Gradle a descargar uno por su cuenta.
function Test-Corretto21([string]$javaExe) {
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $javaExe
        $psi.Arguments = '-version'
        $psi.RedirectStandardError = $true
        $psi.RedirectStandardOutput = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $text = $p.StandardError.ReadToEnd() + $p.StandardOutput.ReadToEnd()
        $p.WaitForExit()
        return ($text -match 'Corretto-21')
    } catch { return $false }
}

$javaName = 'java'
if ($onWindows) { $javaName = 'java.exe' }
$pathSep = [IO.Path]::PathSeparator

function Use-JavaHome([string]$home_) {
    if (-not $home_) { return $false }
    $exe = Join-Path (Join-Path $home_ 'bin') $javaName
    if (-not (Test-Path $exe)) { return $false }
    if (-not (Test-Corretto21 $exe)) { return $false }
    $env:JAVA_HOME = $home_
    $env:PATH = (Join-Path $home_ 'bin') + $pathSep + $env:PATH
    return $true
}

function Get-Jdk([string]$cache) {
    $arch = 'x64'
    $machine = ''
    if ($onWindows) { $machine = $env:PROCESSOR_ARCHITECTURE } else { $machine = (& uname -m) }
    if ($machine -match 'arm64|aarch64') { $arch = 'aarch64' }
    if ($onWindows) {
        if ($arch -ne 'x64') { Write-Host 'Aviso: Corretto portable para Windows ARM no disponible; se descarga x64.'; $arch = 'x64' }
        $url = 'https://corretto.aws/downloads/latest/amazon-corretto-21-x64-windows-jdk.zip'
        $ext = 'zip'
    } else {
        $osn = 'linux'
        if ($onMac) { $osn = 'macos' }
        $url = "https://corretto.aws/downloads/latest/amazon-corretto-21-$arch-$osn-jdk.tar.gz"
        $ext = 'tar.gz'
    }
    $base = Split-Path -Parent $cache
    New-Item -ItemType Directory -Force -Path $base | Out-Null
    $tmp = Join-Path $base ('tmp.' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        $archive = Join-Path $tmp "jdk.$ext"
        Write-Host 'Descargando Amazon Corretto 21, puede tardar unos minutos...'
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $archive
        Write-Host 'Extrayendo...'
        $x = Join-Path $tmp 'x'
        New-Item -ItemType Directory -Force -Path $x | Out-Null
        if ($ext -eq 'zip') {
            Expand-Archive -LiteralPath $archive -DestinationPath $x -Force
        } else {
            & tar -xzf $archive -C $x
            if ($LASTEXITCODE -ne 0) { throw 'tar fallo' }
        }
        $found = Get-ChildItem -Path $x -Recurse -Depth 4 -Filter $javaName -File | Where-Object { $_.Directory.Name -eq 'bin' } | Select-Object -First 1
        if (-not $found) { throw 'el archivo descargado no contiene un JDK' }
        $jdkHome = $found.Directory.Parent.FullName
        if (Test-Path $cache) { Remove-Item -Recurse -Force $cache }
        Move-Item -LiteralPath $jdkHome -Destination $cache
        Write-Host "Java instalado en $cache"
        return $true
    } catch {
        [Console]::Error.WriteLine("Error descargando Java: $($_.Exception.Message)")
        return $false
    } finally {
        if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
    }
}

function Resolve-Java {
    $userHome = [Environment]::GetFolderPath('UserProfile')
    if (-not $userHome) { $userHome = $HOME }
    $cache = Join-Path (Join-Path (Join-Path $userHome '.choucair') 'jdk') 'corretto-21'
    if ($env:JAVA_HOME -and (Use-JavaHome $env:JAVA_HOME)) { Write-Host "Java: usando JAVA_HOME ($env:JAVA_HOME)"; return $true }
    $cmd = Get-Command $javaName -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) {
        if (Test-Corretto21 $cmd.Source) { Write-Host 'Java: usando Corretto 21 del PATH'; return $true }
    }
    if (Use-JavaHome $cache) { Write-Host "Java: usando cache $cache"; return $true }
    if (-not (Get-Jdk $cache)) { return $false }
    if (-not (Use-JavaHome $cache)) { [Console]::Error.WriteLine('Error: el JDK descargado no es utilizable.'); return $false }
    Write-Host "Java: usando $cache"
    return $true
}

# ---------------------------------------------------------------- Suites
$res = @{
    api = @{ Result = 'NO EJECUTADA'; Detail = '-'; Time = '-'; Report = '-'; Rc = 0 }
    web = @{ Result = 'NO EJECUTADA'; Detail = '-'; Time = '-'; Report = '-'; Rc = 0 }
}

function Invoke-Gradle([string]$dir, [string[]]$gradleArgs) {
    Push-Location $dir
    try {
        if ($onWindows) {
            & (Join-Path $dir 'gradlew.bat') @gradleArgs | Out-Host
        } else {
            & sh (Join-Path $dir 'gradlew') @gradleArgs | Out-Host
        }
        return $LASTEXITCODE
    } finally { Pop-Location }
}

function Get-FileUrl([string]$path) {
    $full = (Resolve-Path -LiteralPath $path).ProviderPath.Replace('\', '/').Replace(' ', '%20')
    if ($full.StartsWith('/')) { return 'file://' + $full }
    return 'file:///' + $full
}

function Get-ApiArgs {
    $a = @('clean', 'test', '--no-daemon', "-Dkarate.env=$EnvName")
    if ($ApiThreads -gt 0) { $a += "-Dkarate.threads=$ApiThreads" }
    if ($ApiTags) { $a += "-Dkarate.options=--tags $ApiTags" }
    return $a
}

function Get-WebArgs {
    $hl = 'false'
    if ($Headless) { $hl = 'true' }
    $chrome = $false
    if ($onWindows) {
        $cands = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")
        foreach ($c in $cands) { if ($c -and (Test-Path $c)) { $chrome = $true } }
    } elseif ($onMac) {
        $chrome = Test-Path '/Applications/Google Chrome.app'
    } else {
        foreach ($c in @('google-chrome', 'chromium', 'chromium-browser')) { if (Get-Command $c -ErrorAction SilentlyContinue) { $chrome = $true } }
    }
    if (-not $chrome) { Write-Host 'Aviso: no se encontro Chrome; Selenium Manager descargara Chrome for Testing automaticamente.' }
    $a = @('clean', 'test', '--no-daemon', "-Dheadless.mode=$hl", "-Dparallel.threads=$ThreadsChoice")
    if ($WebTags) { $a += "-Dcucumber.filter.tags=$WebTags" }
    return $a
}

# Registra el resultado de la suite API.
function Complete-Api([int]$rc, [int]$seconds) {
    $dir = Join-Path $WorkDir $ApiRepo
    $r = $res.api
    $r.Rc = $rc
    $r.Time = '{0} s' -f $seconds
    if ($rc -eq 0) { $r.Result = 'APROBADA' } else { $r.Result = 'FALLIDA' }
    $json = Join-Path $dir 'build/karate-reports/karate-summary-json.txt'
    if ((Test-Path $json) -and ((Get-Item $json).LastWriteTime -ge $startTime)) {
        try {
            $s = Get-Content -Raw -LiteralPath $json | ConvertFrom-Json
            $r.Detail = '{0} aprobados / {1} fallidos (escenarios)' -f $s.scenariosPassed, $s.scenariosfailed
        } catch { Write-Verbose 'no se pudo leer el resumen karate' }
    }
    $html = Join-Path $dir 'build/karate-reports/karate-summary.html'
    if ((Test-Path $html) -and ((Get-Item $html).LastWriteTime -ge $startTime)) { $r.Report = Get-FileUrl $html }
}

# Registra el resultado de la suite web (cuenta casos de SERENITY-JUNIT-*.xml).
function Complete-Web([int]$rc, [int]$seconds) {
    $dir = Join-Path $WorkDir $WebRepo
    $r = $res.web
    $r.Rc = $rc
    $r.Time = '{0} s' -f $seconds
    if ($rc -eq 0) { $r.Result = 'APROBADA' } else { $r.Result = 'FALLIDA' }
    $files = Get-ChildItem -Path (Join-Path $dir 'target/site/serenity') -Filter 'SERENITY-JUNIT-*.xml' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $startTime }
    if ($files) {
        $t = 0; $f = 0; $e = 0; $sk = 0
        foreach ($file in $files) {
            try {
                $x = [xml](Get-Content -Raw -Encoding UTF8 -LiteralPath $file.FullName)
                $t += [int]$x.testsuite.tests; $f += [int]$x.testsuite.failures
                $e += [int]$x.testsuite.errors; $sk += [int]$x.testsuite.skipped
            } catch { Write-Verbose 'xml ilegible' }
        }
        $r.Detail = '{0} aprobados / {1} fallidos (casos)' -f ($t - $f - $e - $sk), ($f + $e)
    }
    $html = Join-Path $dir 'target/site/serenity/index.html'
    if ((Test-Path $html) -and ((Get-Item $html).LastWriteTime -ge $startTime)) { $r.Report = Get-FileUrl $html }
}

function Invoke-Api {
    $dir = Join-Path $WorkDir $ApiRepo
    Write-Host ''; Write-Host "=== Suite API (Karate) - ambiente $EnvName ==="
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $rc = Invoke-Gradle $dir (Get-ApiArgs)
    $sw.Stop()
    Complete-Api $rc ([int]$sw.Elapsed.TotalSeconds)
}

function Invoke-Web {
    $dir = Join-Path $WorkDir $WebRepo
    Write-Host ''; Write-Host '=== Suite Web (Serenity + Screenplay) ==='
    $a = Get-WebArgs
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $rc = Invoke-Gradle $dir $a
    $sw.Stop()
    Complete-Web $rc ([int]$sw.Elapsed.TotalSeconds)
}

# ---- Ejecucion simultanea (API y web a la vez, cada una con su log) ----
function ConvertTo-ArgLine([string[]]$items) {
    $parts = @()
    foreach ($it in $items) {
        if ($it -match '[\s"]') { $parts += ('"' + ($it -replace '"', '\"') + '"') } else { $parts += $it }
    }
    return ($parts -join ' ')
}

# Lanza gradlew en segundo plano (en Windows via cmd.exe /c) con stdout y stderr en archivos distintos.
function Start-SuiteProcess([string]$dir, [string[]]$gradleArgs, [string]$log) {
    $argLine = ConvertTo-ArgLine $gradleArgs
    if ($onWindows) {
        $file = 'cmd.exe'
        $line = '/c ""' + (Join-Path $dir 'gradlew.bat') + '" ' + $argLine + '"'
    } else {
        $file = 'sh'
        $line = '"' + (Join-Path $dir 'gradlew') + '" ' + $argLine
    }
    $p = Start-Process -FilePath $file -ArgumentList $line -WorkingDirectory $dir -NoNewWindow -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError ($log + '.err')
    # En Windows PowerShell 5.1 ExitCode queda vacio si no se accede a Handle tras iniciar el proceso.
    $null = $p.Handle
    return $p
}

# Agrega el contenido de stderr al log principal y borra el archivo temporal.
function Merge-ErrLog([string]$log) {
    $err = $log + '.err'
    if (-not (Test-Path -LiteralPath $err)) { return }
    try {
        $bytes = [IO.File]::ReadAllBytes($err)
        if ($bytes.Length -gt 0) {
            $fs = [IO.File]::Open($log, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
            try { $fs.Write($bytes, 0, $bytes.Length) } finally { $fs.Close() }
        }
        Remove-Item -LiteralPath $err -Force -ErrorAction SilentlyContinue
    } catch { Write-Verbose 'no se pudo unir stderr al log' }
}

function Invoke-Concurrent {
    New-Item -ItemType Directory -Force -Path $LogsDir | Out-Null
    $apiLog = Join-Path $LogsDir 'api.log'
    $webLog = Join-Path $LogsDir 'web.log'
    Write-Host ''
    Write-Host "=== Ejecucion en paralelo: API (Karate, $ThreadsChoice hilos) y Web (Serenity, $ThreadsChoice navegadores) a la vez ==="
    $apiArgs = Get-ApiArgs
    $webArgs = Get-WebArgs
    $swApi = [Diagnostics.Stopwatch]::StartNew()
    $apiProc = Start-SuiteProcess (Join-Path $WorkDir $ApiRepo) $apiArgs $apiLog
    $swWeb = [Diagnostics.Stopwatch]::StartNew()
    $webProc = Start-SuiteProcess (Join-Path $WorkDir $WebRepo) $webArgs $webLog
    Write-Host "En curso: suite API  -> $apiLog"
    Write-Host "En curso: suite Web  -> $webLog"
    $apiDone = $false; $webDone = $false
    $last = $total.Elapsed.TotalSeconds
    while (-not ($apiDone -and $webDone)) {
        Start-Sleep -Seconds 1
        if (-not $apiDone -and $apiProc.HasExited) {
            $apiDone = $true
            $apiProc.WaitForExit()
            $swApi.Stop()
            Merge-ErrLog $apiLog
            Complete-Api ([int]$apiProc.ExitCode) ([int]$swApi.Elapsed.TotalSeconds)
            Write-Host ('  Suite API terminada: {0} ({1})' -f $res.api.Result, $res.api.Time)
        }
        if (-not $webDone -and $webProc.HasExited) {
            $webDone = $true
            $webProc.WaitForExit()
            $swWeb.Stop()
            Merge-ErrLog $webLog
            Complete-Web ([int]$webProc.ExitCode) ([int]$swWeb.Elapsed.TotalSeconds)
            Write-Host ('  Suite Web terminada: {0} ({1})' -f $res.web.Result, $res.web.Time)
        }
        if (($total.Elapsed.TotalSeconds - $last) -ge 20 -and -not ($apiDone -and $webDone)) {
            $last = $total.Elapsed.TotalSeconds
            $pend = @()
            if (-not $apiDone) { $pend += 'API' }
            if (-not $webDone) { $pend += 'Web' }
            Write-Host ('  Siguen en curso: {0} ({1} s)' -f ($pend -join ' '), [int]$total.Elapsed.TotalSeconds)
        }
    }
}

function Open-Report([string]$url) {
    if ($url -eq '-') { return }
    try {
        $p = [Uri]::UnescapeDataString($url -replace '^file:///?', '')
        if ($onWindows) { $p = $p.Replace('/', '\') } else { $p = '/' + $p.TrimStart('/') }
        if ($onWindows) { Start-Process $p }
        elseif ($onMac) { & open $p }
        elseif (Get-Command xdg-open -ErrorAction SilentlyContinue) { Start-Process xdg-open -ArgumentList $p }
    } catch { Write-Verbose 'no se pudo abrir el reporte' }
}

# ---------------------------------------------------------------- Ejecucion
$total = [Diagnostics.Stopwatch]::StartNew()
$startTime = Get-Date
if (-not $SoloWeb) {
    if (-not (Prepare-Repo $ApiRepo)) { Write-Host "Error: no se pudo preparar $ApiRepo."; $res.api.Rc = 1 }
}
if (-not $SoloApi) {
    if (-not (Prepare-Repo $WebRepo)) { Write-Host "Error: no se pudo preparar $WebRepo."; $res.web.Rc = 1 }
}

if (-not (Resolve-Java)) { [Console]::Error.WriteLine('Error: no se pudo obtener Amazon Corretto 21.'); exit 1 }

$apiOk = (-not $SoloWeb) -and ($res.api.Rc -eq 0) -and (Test-Path (Join-Path $WorkDir $ApiRepo))
$webOk = (-not $SoloApi) -and ($res.web.Rc -eq 0) -and (Test-Path (Join-Path $WorkDir $WebRepo))
if (-not $SoloWeb -and -not $apiOk) { $res.api.Rc = 1 }
if (-not $SoloApi -and -not $webOk) { $res.web.Rc = 1 }
if ($Concurrent -and $apiOk -and $webOk) {
    Invoke-Concurrent
} else {
    if ($apiOk) { Invoke-Api }
    if ($webOk) { Invoke-Web }
}
$total.Stop()

Write-Host ''
Write-Host '================ RESUMEN ================'
$fmt = '{0,-6} | {1,-13} | {2,-38} | {3,-8} | {4}'
Write-Host ($fmt -f 'Suite', 'Resultado', 'Aprobados/Fallidos (unidad)', 'Tiempo', 'Reporte')
$fail = 0
if (-not $SoloWeb) {
    $r = $res.api
    Write-Host ($fmt -f 'API', $r.Result, $r.Detail, $r.Time, $r.Report)
    if ($r.Rc -ne 0) { $fail = 1 }
}
if (-not $SoloApi) {
    $r = $res.web
    Write-Host ($fmt -f 'Web', $r.Result, $r.Detail, $r.Time, $r.Report)
    if ($r.Rc -ne 0) { $fail = 1 }
}
Write-Host ('Tiempo total: {0} s' -f [int]$total.Elapsed.TotalSeconds)
if ($Concurrent -and (Test-Path (Join-Path $LogsDir 'api.log'))) {
    Write-Host 'Logs de la ejecucion en paralelo:'
    Write-Host ('  API: ' + (Join-Path $LogsDir 'api.log'))
    Write-Host ('  Web: ' + (Join-Path $LogsDir 'web.log'))
    foreach ($k in @('api', 'web')) {
        if ($res[$k].Result -eq 'FALLIDA') {
            Write-Host ''
            Write-Host "--- Ultimas lineas de logs\$k.log ---"
            Get-Content -LiteralPath (Join-Path $LogsDir "$k.log") -Tail 15 | Out-Host
        }
    }
}

if (-not $NoOpen) {
    if (-not $SoloWeb) { Open-Report $res.api.Report }
    if (-not $SoloApi) { Open-Report $res.web.Report }
}
exit $fail
