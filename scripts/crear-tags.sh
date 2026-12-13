#!/usr/bin/env bash
# Crea y publica los tags de versión de los tres repositorios del reto.
# Cada commit de main sigue el formato "MAYOR.MENOR.FIX Título: descripción";
# el script crea el tag anotado vMAYOR.MENOR.FIX sobre ese commit (los tags que ya existen se respetan).
# Uso: ./scripts/crear-tags.sh  (los repos web y API deben estar clonados como carpetas hermanas,
#      que es como los deja ./start.sh)
set -euo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
REPOS=(choucair-automation-2026 choucair-web-screenplay choucair-api-karate)

for repo in "${REPOS[@]}"; do
  dir="$BASE/$repo"
  if [ ! -d "$dir/.git" ]; then
    echo "[$repo] no encontrado en $BASE: se omite"
    continue
  fi
  git -C "$dir" fetch origin main --quiet
  creados=0
  while IFS= read -r line; do
    sha="${line%% *}"
    subject="${line#* }"
    version="${subject%% *}"
    tag="v$version"
    if git -C "$dir" rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
      continue
    fi
    git -C "$dir" tag -a "$tag" "$sha" -m "$subject"
    echo "[$repo] $tag -> ${sha:0:7} $subject"
    creados=$((creados + 1))
  done < <(git -C "$dir" log --reverse --format='%H %s' origin/main | grep -E '^[0-9a-f]+ [0-9]+\.[0-9]+\.[0-9]+ ')
  echo "[$repo] tags nuevos: $creados"
  git -C "$dir" push origin --tags
done
