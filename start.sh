#!/usr/bin/env bash
# Choucair Automation 2026 - start global (plug and play).
# Clona/actualiza los repos web y API, resuelve Java (solo Amazon Corretto 21; lo descarga si falta)
# y ejecuta ambas suites. Compatible con bash 3.2 (macOS). Requisito: solo Git.

VERSION="1.3.1"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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
  --env dev|qa       Ambiente de la suite API (por defecto dev)
  --solo-web         Ejecuta solo la suite web
  --solo-api         Ejecuta solo la suite API
  --owner <cuenta>   Cuenta de GitHub de la que se clonan los repos
                     (por defecto, el dueno del remoto origin de este repo)
  --no-open          No abrir los reportes al terminar
  --help             Muestra esta ayuda

Ejemplos:
  ./start.sh
  ./start.sh --tags @smoke
  ./start.sh --solo-api --env qa
  ./start.sh --headless --no-open
AYUDA
}

error_uso() { echo "Error: $1" >&2; echo "Use --help para ver las opciones." >&2; exit 2; }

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
    --headless) HEADLESS=1; shift ;;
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
  [ -n "$p" ] && [ -n "$fl" ] && API_DETAIL="$p aprobados / $fl fallidos"
}

read_web_detail() {
  local d="$1/target/site/serenity" t f e s
  set -- "$d"/SERENITY-JUNIT-*.xml
  [ -f "$1" ] && [ "$1" -nt "$MARK" ] || return 0
  t="$(sum_attr tests "$@")"; f="$(sum_attr failures "$@")"
  e="$(sum_attr errors "$@")"; s="$(sum_attr skipped "$@")"
  WEB_DETAIL="$((t - f - e - s)) aprobados / $((f + e)) fallidos"
}

run_api() {
  local dir="$WORKDIR/$API_REPO" start rc args
  if [ ! -x "$dir/gradlew" ] && [ ! -f "$dir/gradlew" ]; then API_RESULT="NO EJECUTADA"; API_RC=1; return; fi
  echo; echo "=== Suite API (Karate) - ambiente $ENVIRONMENT ==="
  args=(clean test --no-daemon "-Dkarate.env=$ENVIRONMENT")
  [ -n "$API_TAGS" ] && args+=("-Dkarate.options=--tags $API_TAGS")
  start=$SECONDS
  ( cd "$dir" && sh ./gradlew "${args[@]}" )
  rc=$?
  API_TIME="$((SECONDS - start)) s"; API_RC=$rc
  if [ $rc -eq 0 ]; then API_RESULT="APROBADA"; else API_RESULT="FALLIDA"; fi
  read_api_detail "$dir"
  [ "$dir/build/karate-reports/karate-summary.html" -nt "$MARK" ] && API_REPORT="file://$dir/build/karate-reports/karate-summary.html"
}

run_web() {
  local dir="$WORKDIR/$WEB_REPO" start rc args hl="false"
  if [ ! -f "$dir/gradlew" ]; then WEB_RESULT="NO EJECUTADA"; WEB_RC=1; return; fi
  echo; echo "=== Suite Web (Serenity + Screenplay) ==="
  if [ "$HEADLESS" = 1 ]; then hl="true"; fi
  if ! command -v google-chrome >/dev/null 2>&1 && ! command -v chromium >/dev/null 2>&1 \
     && ! command -v chromium-browser >/dev/null 2>&1 && [ ! -d "/Applications/Google Chrome.app" ]; then
    echo "Aviso: no se encontro Chrome; Selenium Manager descargara Chrome for Testing automaticamente."
  fi
  args=(clean test --no-daemon "-Dheadless.mode=$hl")
  [ -n "$WEB_TAGS" ] && args+=("-Dcucumber.filter.tags=$WEB_TAGS")
  start=$SECONDS
  ( cd "$dir" && sh ./gradlew "${args[@]}" )
  rc=$?
  WEB_TIME="$((SECONDS - start)) s"; WEB_RC=$rc
  if [ $rc -eq 0 ]; then WEB_RESULT="APROBADA"; else WEB_RESULT="FALLIDA"; fi
  read_web_detail "$dir"
  [ "$dir/target/site/serenity/index.html" -nt "$MARK" ] && WEB_REPORT="file://$dir/target/site/serenity/index.html"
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
trap 'rm -f "$MARK"' EXIT
FAIL=0
if [ "$ONLY_WEB" = 0 ]; then
  prepare_repo "$API_REPO" || { echo "Error: no se pudo preparar $API_REPO."; API_RC=1; }
fi
if [ "$ONLY_API" = 0 ]; then
  prepare_repo "$WEB_REPO" || { echo "Error: no se pudo preparar $WEB_REPO."; WEB_RC=1; }
fi

if ! resolve_java; then echo "Error: no se pudo obtener Amazon Corretto 21." >&2; exit 1; fi

if [ "$ONLY_WEB" = 0 ]; then
  if [ "$API_RC" = 0 ] && [ -d "$WORKDIR/$API_REPO" ]; then run_api; else API_RC=1; fi
fi
if [ "$ONLY_API" = 0 ]; then
  if [ "$WEB_RC" = 0 ] && [ -d "$WORKDIR/$WEB_REPO" ]; then run_web; else WEB_RC=1; fi
fi

echo
echo "================ RESUMEN ================"
printf '%-6s | %-13s | %-26s | %-8s | %s\n' "Suite" "Resultado" "Aprobados/Fallidos" "Tiempo" "Reporte"
if [ "$ONLY_WEB" = 0 ]; then
  printf '%-6s | %-13s | %-26s | %-8s | %s\n' "API" "$API_RESULT" "$API_DETAIL" "$API_TIME" "$API_REPORT"
  [ "$API_RC" = 0 ] || FAIL=1
fi
if [ "$ONLY_API" = 0 ]; then
  printf '%-6s | %-13s | %-26s | %-8s | %s\n' "Web" "$WEB_RESULT" "$WEB_DETAIL" "$WEB_TIME" "$WEB_REPORT"
  [ "$WEB_RC" = 0 ] || FAIL=1
fi
echo "Tiempo total: $((SECONDS - T0)) s"

if [ "$NO_OPEN" = 0 ]; then
  [ "$ONLY_WEB" = 0 ] && open_report "$API_REPORT"
  [ "$ONLY_API" = 0 ] && open_report "$WEB_REPORT"
fi

exit "$FAIL"
