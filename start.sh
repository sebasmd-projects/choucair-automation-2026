#!/usr/bin/env bash
# Choucair Automation 2026 - start global (plug and play).
# Clona/actualiza los repos web y API, resuelve Java (solo Amazon Corretto 21; lo descarga si falta)
# y ejecuta ambas suites. Compatible con bash 3.2 (macOS). Requisito: solo Git.

VERSION="1.4.0"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOGS="$ROOT/logs"
WORKDIR="$(dirname "$ROOT")"
WEB_REPO="choucair-web-screenplay"
API_REPO="choucair-api-karate"
DEFAULT_OWNER="sebasmd-projects"

# Locale UTF-8: con un locale POSIX/C, Gradle falla al borrar reportes con tildes en el nombre.
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
  *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) ;;
  *) if [ "$(uname -s)" = "Darwin" ]; then export LC_ALL=en_US.UTF-8; else export LC_ALL=C.UTF-8; fi ;;
esac

TAGS=""; WEB_TAGS=""; API_TAGS=""; HEADLESS=0; ENVIRONMENT="dev"
ONLY_WEB=0; ONLY_API=0; OWNER=""; NO_OPEN=0
DEFAULT_THREADS=3
MAX_THREADS=16
HEADLESS_SET=0
PARALLEL=""          # "", "true" o "false": vacio = decidir (preguntar o valor por defecto)
THREADS=""           # vacio = decidir
ASSUME_YES=0

ayuda() {
  cat <<'AYUDA'
Uso: ./start.sh [opciones]

Clona (o actualiza) los repositorios de pruebas como carpetas hermanas de este
repositorio y ejecuta las suites API (Karate) y Web (Serenity). Solo requiere Git:
Java (Amazon Corretto 21) se descarga solo si no hay un Corretto 21 instalado.

Opciones:
  --tags "<expr>"    Filtra ambas suites por tags (p. ej. "@smoke")
  --web-tags "<expr>" Tags solo para web (tiene prioridad sobre --tags)
  --api-tags "<expr>" Tags solo para API (tiene prioridad sobre --tags)
  --headless         Web con navegador oculto (automatico si no hay pantalla)
  --paralelo         Ejecuta API y web a la vez y los escenarios en paralelo
                     (alias --parallel); la salida va a logs/api.log y logs/web.log
  --secuencial       API y luego web, un escenario tras otro (1 hilo en cada suite)
  --hilos N          Hilos en paralelo, de 1 a 16 (alias --threads N): navegadores de
                     la web e hilos de Karate. Por defecto 3. Con N > 1 implica --paralelo
  --sin-preguntas    No hacer preguntas interactivas; usa los valores por defecto
                     (alias -y, --yes): secuencial, web 1 hilo y API 4 hilos
  --env dev|qa       Ambiente de la suite API (por defecto dev)
  --solo-web         Ejecuta solo la suite web
  --solo-api         Ejecuta solo la suite API
  --owner <cuenta>   Cuenta de GitHub de la que se clonan los repos
                     (por defecto, el dueno del remoto origin de este repo)
  --no-open          No abrir los reportes al terminar
  --help             Muestra esta ayuda

Preguntas interactivas (solo en una terminal, si el valor no se pasó por opción):
  ¿Ejecutar en modo headless (sin abrir el navegador)? [s/N]
  ¿Ejecutar en paralelo? [S/n]
  ¿Cuántos hilos? [3]

Ejemplos:
  ./start.sh
  ./start.sh --tags @smoke
  ./start.sh --solo-api --env qa
  ./start.sh --headless --no-open
  ./start.sh -y --headless --paralelo --hilos 3
  ./start.sh -y --tags @security
AYUDA
}

error_uso() { echo "Error: $1" >&2; echo "Use --help para ver las opciones." >&2; exit 2; }

# Valida un numero de hilos (entero de 1 a MAX_THREADS) y lo guarda en THREADS/PARALLEL.
set_threads() {
  case "$1" in
    ''|*[!0-9]*) error_uso "la cantidad de hilos debe ser un entero de 1 a $MAX_THREADS (recibido: '$1')" ;;
  esac
  if [ "$1" -lt 1 ] || [ "$1" -gt "$MAX_THREADS" ]; then
    error_uso "la cantidad de hilos debe estar entre 1 y $MAX_THREADS (recibido: '$1')"
  fi
  THREADS="$((10#$1))"
  if [ -z "$PARALLEL" ]; then
    if [ "$THREADS" -gt 1 ]; then PARALLEL="true"; else PARALLEL="false"; fi
  fi
}

while [ $# -gt 0 ]; do
  case "$1" in
    --tags|--web-tags|--api-tags|--env|--owner)
      [ $# -ge 2 ] || error_uso "la opcion $1 requiere un valor"
      case "$1" in
        --tags) TAGS="$2" ;;
        --web-tags) WEB_TAGS="$2" ;;
        --api-tags) API_TAGS="$2" ;;
        --env) ENVIRONMENT="$2" ;;
        --owner) OWNER="$2" ;;
      esac
      shift 2 ;;
    --headless) HEADLESS=1; HEADLESS_SET=1; shift ;;
    --paralelo|--parallel) PARALLEL="true"; shift ;;
    --secuencial) PARALLEL="false"; THREADS="1"; shift ;;
    --hilos|--threads)
      [ $# -ge 2 ] || error_uso "la opcion $1 requiere un numero entero de 1 a $MAX_THREADS"
      set_threads "$2"; shift 2 ;;
    --hilos=*|--threads=*) set_threads "${1#*=}"; shift ;;
    --sin-preguntas|-y|--yes) ASSUME_YES=1; shift ;;
    --solo-web) ONLY_WEB=1; shift ;;
    --solo-api) ONLY_API=1; shift ;;
    --no-open) NO_OPEN=1; shift ;;
    --help|-h) ayuda; exit 0 ;;
    *) error_uso "opcion desconocida: $1" ;;
  esac
done

case "$ENVIRONMENT" in dev|qa) ;; *) error_uso "--env debe ser dev o qa (recibido: $ENVIRONMENT)" ;; esac
[ "$ONLY_WEB" = 1 ] && [ "$ONLY_API" = 1 ] && error_uso "--solo-web y --solo-api son excluyentes"
[ -n "$WEB_TAGS" ] || WEB_TAGS="$TAGS"
[ -n "$API_TAGS" ] || API_TAGS="$TAGS"

echo "=============================================="
echo " Choucair Automation 2026 - start v$VERSION"
echo "=============================================="

command -v git >/dev/null 2>&1 || { echo "Error: Git no esta instalado. Instalelo desde https://git-scm.com y reintente." >&2; exit 1; }

OS="$(uname -s)"
ARCH="$(uname -m)"

HAS_DISPLAY=1
if [ "$OS" = "Linux" ] && [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then HAS_DISPLAY=0; fi
if [ "$HAS_DISPLAY" = 0 ]; then
  [ "$HEADLESS" = 1 ] || echo "Aviso: no se detecto pantalla; la suite web se ejecutara en modo headless."
  HEADLESS=1
  NO_OPEN=1
fi

# ---------------------------------------------------------------- Preguntas
# Devuelve "true" o "false" en ANSWER. $1 = pregunta, $2 = valor por defecto (true|false).
ask_yes_no() {
  local prompt="$1" default="$2" reply
  while true; do
    printf '%s ' "$prompt"
    read -r reply || reply=""
    case "$reply" in
      "") ANSWER="$default"; return 0 ;;
      [sS]|[sS][iI]|sí|Sí|sÍ|SÍ|[yY]|[yY][eE][sS]) ANSWER="true"; return 0 ;;
      [nN]|[nN][oO]) ANSWER="false"; return 0 ;;
      *) echo "  Responda s (sí) o n (no)." ;;
    esac
  done
}

# Devuelve el numero en ANSWER. $1 = pregunta, $2 = valor por defecto.
ask_threads() {
  local prompt="$1" default="$2" reply
  while true; do
    printf '%s ' "$prompt"
    read -r reply || reply=""
    [ -z "$reply" ] && reply="$default"
    case "$reply" in
      ''|*[!0-9]*) ;;
      *)
        if [ "$reply" -ge 1 ] && [ "$reply" -le "$MAX_THREADS" ]; then
          ANSWER="$((10#$reply))"; return 0
        fi ;;
    esac
    echo "  Escriba un entero de 1 a $MAX_THREADS."
  done
}

INTERACTIVE=0
if [ "$ASSUME_YES" = 0 ] && [ -t 0 ] && [ -t 1 ]; then INTERACTIVE=1; fi
if [ "$INTERACTIVE" = 1 ]; then
  if [ "$HEADLESS_SET" = 0 ] && [ "$HAS_DISPLAY" = 1 ] && [ "$ONLY_API" = 0 ]; then
    ask_yes_no "¿Ejecutar en modo headless (sin abrir el navegador)? [s/N]" "false"
    if [ "$ANSWER" = "true" ]; then HEADLESS=1; fi
  fi
  if [ -z "$PARALLEL" ]; then
    ask_yes_no "¿Ejecutar en paralelo? [S/n]" "true"
    PARALLEL="$ANSWER"
  fi
  if [ "$PARALLEL" = "true" ] && [ -z "$THREADS" ]; then
    ask_threads "¿Cuántos hilos? [$DEFAULT_THREADS]" "$DEFAULT_THREADS"
    THREADS="$ANSWER"
  fi
fi

# Valores finales. Sin preguntas ni opciones: secuencial, web 1 hilo y API con su valor
# por defecto (4 hilos; API_THREADS vacio = no se pasa -Dkarate.threads).
API_THREADS=""
if [ -z "$PARALLEL" ]; then
  PARALLEL="false"; THREADS="1"
elif [ "$PARALLEL" = "true" ]; then
  [ -n "$THREADS" ] || THREADS="$DEFAULT_THREADS"
  if [ "$THREADS" -le 1 ]; then PARALLEL="false"; THREADS="1"; API_THREADS="1"; else API_THREADS="$THREADS"; fi
else
  THREADS="1"; API_THREADS="1"
fi
# API y web simultaneas solo si hay paralelo y se ejecutan las dos suites.
CONCURRENT=0
if [ "$PARALLEL" = "true" ] && [ "$ONLY_WEB" = 0 ] && [ "$ONLY_API" = 0 ]; then CONCURRENT=1; fi

if [ "$HEADLESS" = 1 ]; then HEADLESS_TXT="Sí"; else HEADLESS_TXT="No"; fi
if [ "$PARALLEL" = "true" ]; then PARALLEL_TXT="Sí ($THREADS hilos)"; else PARALLEL_TXT="No"; fi
echo "Configuración: headless=$HEADLESS_TXT, paralelo=$PARALLEL_TXT"

# ---------------------------------------------------------------- Owner
resolve_owner() {
  local url o
  if [ -n "$OWNER" ]; then echo "$OWNER"; return; fi
  url="$(git -C "$ROOT" remote get-url origin 2>/dev/null)"
  o="$(printf '%s\n' "$url" | sed -n \
    -e 's#^https\{0,1\}://\([^/@]*@\)\{0,1\}github\.com/\([^/]*\)/.*#\2#p' \
    -e 's#^\(ssh://\)\{0,1\}git@github\.com[:/]\([^/]*\)/.*#\2#p')"
  if [ -n "$o" ]; then echo "$o"; else echo "$DEFAULT_OWNER"; fi
}
OWNER="$(resolve_owner)"
echo "Cuenta de GitHub para los repositorios: $OWNER"

# ---------------------------------------------------------------- Repos
prepare_repo() {
  local name="$1" dir="$WORKDIR/$1"
  if [ -d "$dir/.git" ]; then
    echo "Actualizando $name (git pull --ff-only)..."
    if ! git -C "$dir" pull --ff-only; then
      echo "Aviso: no se pudo actualizar $name; se usa la copia local."
    fi
    return 0
  elif [ -e "$dir" ]; then
    echo "Aviso: $dir existe pero no es un repositorio git; se usa tal cual."
    return 0
  fi
  echo "Clonando $name desde https://github.com/$OWNER/$name.git ..."
  git clone "https://github.com/$OWNER/$name.git" "$dir"
}

# ---------------------------------------------------------------- Java
# Los repos fijan un toolchain Java 21 de Amazon (Corretto): solo se acepta un JDK que ya
# sea Corretto 21; cualquier otro obligaria a Gradle a descargar uno por su cuenta.
java_ok() {
  "$1" -version 2>&1 | grep -q 'Corretto-21'
}

use_java_home() {
  [ -x "$1/bin/java" ] || return 1
  java_ok "$1/bin/java" || return 1
  export JAVA_HOME="$1"
  export PATH="$JAVA_HOME/bin:$PATH"
}

download_jdk() {
  local cache="$1" base arch osn url tmp archive home
  case "$ARCH" in
    x86_64|amd64) arch="x64" ;;
    aarch64|arm64) arch="aarch64" ;;
    *) echo "Error: arquitectura no soportada para la descarga automatica: $ARCH" >&2; return 1 ;;
  esac
  case "$OS" in
    Linux) osn="linux" ;;
    Darwin) osn="macos" ;;
    *) echo "Error: sistema no soportado: $OS (en Windows use start.bat)" >&2; return 1 ;;
  esac
  url="https://corretto.aws/downloads/latest/amazon-corretto-21-$arch-$osn-jdk.tar.gz"
  base="$(dirname "$cache")"
  mkdir -p "$base" || return 1
  tmp="$(mktemp -d "$base/tmp.XXXXXX")" || return 1
  archive="$tmp/jdk.tar.gz"
  echo "Descargando Amazon Corretto 21 ($osn/$arch), puede tardar unos minutos..."
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 3 -o "$archive" "$url" || { rm -rf "$tmp"; return 1; }
  elif command -v wget >/dev/null 2>&1; then
    wget -O "$archive" "$url" || { rm -rf "$tmp"; return 1; }
  else
    echo "Error: se necesita curl o wget para descargar Java." >&2; rm -rf "$tmp"; return 1
  fi
  echo "Extrayendo..."
  mkdir "$tmp/x" || { rm -rf "$tmp"; return 1; }
  tar -xzf "$archive" -C "$tmp/x" || { rm -rf "$tmp"; return 1; }
  home="$(find "$tmp/x" -maxdepth 4 -type f -name java -path '*/bin/java' 2>/dev/null | head -n 1)"
  if [ -z "$home" ]; then echo "Error: el archivo descargado no contiene un JDK." >&2; rm -rf "$tmp"; return 1; fi
  home="$(dirname "$(dirname "$home")")"
  rm -rf "$cache"
  mv "$home" "$cache" || { rm -rf "$tmp"; return 1; }
  rm -rf "$tmp"
  echo "Java instalado en $cache"
}

resolve_java() {
  local cache="$HOME/.choucair/jdk/corretto-21" jpath
  if [ -n "${JAVA_HOME:-}" ] && use_java_home "$JAVA_HOME"; then
    echo "Java: usando JAVA_HOME ($JAVA_HOME)"; return 0
  fi
  jpath="$(command -v java 2>/dev/null)"
  if [ -n "$jpath" ] && java_ok "$jpath"; then
    echo "Java: usando Corretto 21 del PATH"; return 0
  fi
  if use_java_home "$cache"; then echo "Java: usando cache $cache"; return 0; fi
  download_jdk "$cache" || return 1
  use_java_home "$cache" || { echo "Error: el JDK descargado no es utilizable." >&2; return 1; }
  echo "Java: usando $cache"
}

# ---------------------------------------------------------------- Resultados
API_RESULT="NO EJECUTADA"; API_DETAIL="-"; API_TIME="-"; API_REPORT="-"; API_RC=0
WEB_RESULT="NO EJECUTADA"; WEB_DETAIL="-"; WEB_TIME="-"; WEB_REPORT="-"; WEB_RC=0

sum_attr() { # $1 atributo, resto archivos xml
  local attr="$1" total=0 n f
  shift
  for f in "$@"; do
    n="$(sed -n "s/.*<testsuite[^>]* $attr=\"\([0-9]*\)\".*/\1/p" "$f" | head -n 1)"
    [ -n "$n" ] && total=$((total + n))
  done
  echo "$total"
}

read_api_detail() {
  local f="$1/build/karate-reports/karate-summary-json.txt" p fl
  [ -f "$f" ] && [ "$f" -nt "$MARK" ] || return 0
  p="$(grep -o '"scenariosPassed":[0-9]*' "$f" | head -n 1 | cut -d: -f2)"
  fl="$(grep -o '"scenariosfailed":[0-9]*' "$f" | head -n 1 | cut -d: -f2)"
  [ -n "$p" ] && [ -n "$fl" ] && API_DETAIL="$p aprobados / $fl fallidos (escenarios)"
}

read_web_detail() {
  local d="$1/target/site/serenity" t f e s
  set -- "$d"/SERENITY-JUNIT-*.xml
  [ -f "$1" ] && [ "$1" -nt "$MARK" ] || return 0
  t="$(sum_attr tests "$@")"; f="$(sum_attr failures "$@")"
  e="$(sum_attr errors "$@")"; s="$(sum_attr skipped "$@")"
  WEB_DETAIL="$((t - f - e - s)) aprobados / $((f + e)) fallidos (casos)"
}

# Argumentos de Gradle de cada suite (API_ARGS / WEB_ARGS).
build_api_args() {
  API_ARGS=(clean test --no-daemon "-Dkarate.env=$ENVIRONMENT")
  [ -n "$API_THREADS" ] && API_ARGS+=("-Dkarate.threads=$API_THREADS")
  [ -n "$API_TAGS" ] && API_ARGS+=("-Dkarate.options=--tags $API_TAGS")
  return 0
}

build_web_args() {
  local hl="false"
  if [ "$HEADLESS" = 1 ]; then hl="true"; fi
  if ! command -v google-chrome >/dev/null 2>&1 && ! command -v chromium >/dev/null 2>&1 \
     && ! command -v chromium-browser >/dev/null 2>&1 && [ ! -d "/Applications/Google Chrome.app" ]; then
    echo "Aviso: no se encontro Chrome; Selenium Manager descargara Chrome for Testing automaticamente."
  fi
  WEB_ARGS=(clean test --no-daemon "-Dheadless.mode=$hl" "-Dparallel.threads=$THREADS")
  [ -n "$WEB_TAGS" ] && WEB_ARGS+=("-Dcucumber.filter.tags=$WEB_TAGS")
  return 0
}

# Registra el resultado de una suite: $1 api|web, $2 codigo de salida, $3 segundos.
finish_suite() {
  local which="$1" rc="$2" secs="$3" dir res="FALLIDA"
  [ "$rc" -eq 0 ] && res="APROBADA"
  if [ "$which" = "api" ]; then
    dir="$WORKDIR/$API_REPO"
    API_RC=$rc; API_TIME="$secs s"; API_RESULT="$res"
    read_api_detail "$dir"
    [ "$dir/build/karate-reports/karate-summary.html" -nt "$MARK" ] && API_REPORT="file://$dir/build/karate-reports/karate-summary.html"
  else
    dir="$WORKDIR/$WEB_REPO"
    WEB_RC=$rc; WEB_TIME="$secs s"; WEB_RESULT="$res"
    read_web_detail "$dir"
    [ "$dir/target/site/serenity/index.html" -nt "$MARK" ] && WEB_REPORT="file://$dir/target/site/serenity/index.html"
  fi
  return 0
}

run_api() {
  local dir="$WORKDIR/$API_REPO" start rc
  if [ ! -f "$dir/gradlew" ]; then API_RESULT="NO EJECUTADA"; API_RC=1; return; fi
  echo; echo "=== Suite API (Karate) - ambiente $ENVIRONMENT ==="
  build_api_args
  start=$SECONDS
  ( cd "$dir" && sh ./gradlew "${API_ARGS[@]}" )
  rc=$?
  finish_suite api "$rc" "$((SECONDS - start))"
}

run_web() {
  local dir="$WORKDIR/$WEB_REPO" start rc
  if [ ! -f "$dir/gradlew" ]; then WEB_RESULT="NO EJECUTADA"; WEB_RC=1; return; fi
  echo; echo "=== Suite Web (Serenity + Screenplay) ==="
  build_web_args
  start=$SECONDS
  ( cd "$dir" && sh ./gradlew "${WEB_ARGS[@]}" )
  rc=$?
  finish_suite web "$rc" "$((SECONDS - start))"
}

# Lanza una suite en segundo plano con su salida en logs/. $1 api|web.
# Al terminar deja "<codigo> <segundos>" en $RCDIR/<suite>.rc.
launch_suite() {
  local which="$1" dir
  if [ "$which" = "api" ]; then dir="$WORKDIR/$API_REPO"; else dir="$WORKDIR/$WEB_REPO"; fi
  (
    s=$SECONDS
    cd "$dir" || { echo "1 0" > "$RCDIR/$which.rc"; exit 1; }
    if [ "$which" = "api" ]; then sh ./gradlew "${API_ARGS[@]}"; else sh ./gradlew "${WEB_ARGS[@]}"; fi
    echo "$? $((SECONDS - s))" > "$RCDIR/$which.rc"
  ) > "$LOGS/$which.log" 2>&1 &
  if [ "$which" = "api" ]; then API_PID=$!; else WEB_PID=$!; fi
}

stop_children() {
  local pid
  for pid in $API_PID $WEB_PID; do
    pkill -P "$pid" 2>/dev/null
    kill "$pid" 2>/dev/null
  done
}

run_concurrent() {
  local last=$SECONDS api_done=0 web_done=0 rc secs line
  mkdir -p "$LOGS"
  echo; echo "=== Ejecucion en paralelo: API (Karate, ${API_THREADS} hilos) y Web (Serenity, ${THREADS} navegadores) a la vez ==="
  build_api_args
  build_web_args
  RCDIR="$(mktemp -d "${TMPDIR:-/tmp}/choucair-rc.XXXXXX")"
  trap 'stop_children; rm -rf "$MARK" "$RCDIR"; exit 130' INT TERM
  launch_suite api
  launch_suite web
  echo "En curso: suite API  -> $LOGS/api.log"
  echo "En curso: suite Web  -> $LOGS/web.log"
  while [ "$api_done" = 0 ] || [ "$web_done" = 0 ]; do
    sleep 1
    if [ "$api_done" = 0 ] && ! kill -0 "$API_PID" 2>/dev/null; then
      api_done=1; wait "$API_PID" 2>/dev/null
      line="$(cat "$RCDIR/api.rc" 2>/dev/null)"; [ -n "$line" ] || line="1 0"
      rc="${line%% *}"; secs="${line##* }"
      finish_suite api "$rc" "$secs"
      echo "  Suite API terminada: $API_RESULT ($API_TIME)"
    fi
    if [ "$web_done" = 0 ] && ! kill -0 "$WEB_PID" 2>/dev/null; then
      web_done=1; wait "$WEB_PID" 2>/dev/null
      line="$(cat "$RCDIR/web.rc" 2>/dev/null)"; [ -n "$line" ] || line="1 0"
      rc="${line%% *}"; secs="${line##* }"
      finish_suite web "$rc" "$secs"
      echo "  Suite Web terminada: $WEB_RESULT ($WEB_TIME)"
    fi
    if [ $((SECONDS - last)) -ge 20 ] && { [ "$api_done" = 0 ] || [ "$web_done" = 0 ]; }; then
      last=$SECONDS
      line="  Siguen en curso:"
      [ "$api_done" = 0 ] && line="$line API"
      [ "$web_done" = 0 ] && line="$line Web"
      echo "$line ($((SECONDS - T0)) s)"
    fi
  done
  trap 'rm -rf "$MARK" "$RCDIR"' EXIT
  trap - INT TERM
}

open_report() {
  local url="$1" p
  [ "$url" = "-" ] && return 0
  p="${url#file://}"
  if [ "$OS" = "Darwin" ]; then open "$p" >/dev/null 2>&1
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$p" >/dev/null 2>&1 &
  fi
  return 0
}

# ---------------------------------------------------------------- Ejecucion
T0=$SECONDS
MARK="$(mktemp "${TMPDIR:-/tmp}/choucair-start.XXXXXX")"
RCDIR=""; API_PID=""; WEB_PID=""
trap 'rm -rf "$MARK" "$RCDIR"' EXIT
FAIL=0
if [ "$ONLY_WEB" = 0 ]; then
  prepare_repo "$API_REPO" || { echo "Error: no se pudo preparar $API_REPO."; API_RC=1; }
fi
if [ "$ONLY_API" = 0 ]; then
  prepare_repo "$WEB_REPO" || { echo "Error: no se pudo preparar $WEB_REPO."; WEB_RC=1; }
fi

if ! resolve_java; then echo "Error: no se pudo obtener Amazon Corretto 21." >&2; exit 1; fi

API_OK=0; WEB_OK=0
[ "$ONLY_WEB" = 0 ] && [ "$API_RC" = 0 ] && [ -f "$WORKDIR/$API_REPO/gradlew" ] && API_OK=1
[ "$ONLY_API" = 0 ] && [ "$WEB_RC" = 0 ] && [ -f "$WORKDIR/$WEB_REPO/gradlew" ] && WEB_OK=1
[ "$ONLY_WEB" = 0 ] && [ "$API_OK" = 0 ] && API_RC=1
[ "$ONLY_API" = 0 ] && [ "$WEB_OK" = 0 ] && WEB_RC=1

if [ "$CONCURRENT" = 1 ] && [ "$API_OK" = 1 ] && [ "$WEB_OK" = 1 ]; then
  run_concurrent
else
  [ "$API_OK" = 1 ] && run_api
  [ "$WEB_OK" = 1 ] && run_web
fi

echo
echo "================ RESUMEN ================"
printf '%-6s | %-13s | %-38s | %-8s | %s\n' "Suite" "Resultado" "Aprobados/Fallidos (unidad)" "Tiempo" "Reporte"
if [ "$ONLY_WEB" = 0 ]; then
  printf '%-6s | %-13s | %-38s | %-8s | %s\n' "API" "$API_RESULT" "$API_DETAIL" "$API_TIME" "$API_REPORT"
  [ "$API_RC" = 0 ] || FAIL=1
fi
if [ "$ONLY_API" = 0 ]; then
  printf '%-6s | %-13s | %-38s | %-8s | %s\n' "Web" "$WEB_RESULT" "$WEB_DETAIL" "$WEB_TIME" "$WEB_REPORT"
  [ "$WEB_RC" = 0 ] || FAIL=1
fi
echo "Tiempo total: $((SECONDS - T0)) s"
if [ "$CONCURRENT" = 1 ] && [ -f "$LOGS/api.log" ]; then
  echo "Logs de la ejecucion en paralelo:"
  echo "  API: $LOGS/api.log"
  echo "  Web: $LOGS/web.log"
  [ "$API_RESULT" = "FALLIDA" ] && { echo; echo "--- Ultimas lineas de logs/api.log ---"; tail -n 15 "$LOGS/api.log"; }
  [ "$WEB_RESULT" = "FALLIDA" ] && { echo; echo "--- Ultimas lineas de logs/web.log ---"; tail -n 15 "$LOGS/web.log"; }
fi

if [ "$NO_OPEN" = 0 ]; then
  [ "$ONLY_WEB" = 0 ] && open_report "$API_REPORT"
  [ "$ONLY_API" = 0 ] && open_report "$WEB_REPORT"
fi

exit "$FAIL"
