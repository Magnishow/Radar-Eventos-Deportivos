#!/bin/bash
# Publica el radar en GitHub Pages (igual que el optimizador de propuestas).
# Uso: ./publicar.sh [archivo.html]  (sin argumento usa index.html tal cual)
# El token de GitHub se lee del Llavero de macOS (ítem github-magnishow); nunca se guarda en disco.
set -euo pipefail
cd "$(dirname "$0")"

REPO="https://github.com/Magnishow/Radar-Eventos-Deportivos.git"
SITE="https://magnishow.github.io/Radar-Eventos-Deportivos/"

TOKEN=$(security find-generic-password -s github-magnishow -w 2>/dev/null) || {
  echo "Falta el token de GitHub en el Llavero (ítem github-magnishow, llavero Inicio de sesión)."
  exit 1
}

# Si viene la página publicada en Claude (sin <!doctype>), se le pone el esqueleto HTML que Claude agrega solo.
if [ $# -ge 1 ]; then
  python3 - "$1" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8").read()
if not s.lstrip().lower().startswith("<!doctype"):
    s = ('<!doctype html>\n<html lang="es">\n<head>\n<meta charset="utf-8">\n'
         '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">\n'
         + s.replace('<header class="hero">', '</head>\n<body>\n<header class="hero">', 1)
         + '\n</body>\n</html>\n')
    s = s.replace('* { box-sizing: border-box; }', '* { box-sizing: border-box; }\nbody { margin: 0; }\nimg { max-width: 100%; }', 1)
open("index.html", "w", encoding="utf-8").write(s)
PY
fi
touch .nojekyll   # sitio estático tal cual, sin procesar

git remote get-url origin >/dev/null 2>&1 || git remote add origin "$REPO"
git config user.name "Magnishow"
git config user.email "Magnishow@users.noreply.github.com"

git add -A
if git diff --cached --quiet && git rev-parse --verify -q origin/main >/dev/null; then
  echo "No hay cambios nuevos que publicar."
  exit 0
fi
git diff --cached --quiet || git commit -q -m "Actualiza radar ($(date '+%Y-%m-%d %H:%M'))" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"

AUTH=$(printf 'x-access-token:%s' "$TOKEN" | base64)
git -c http.https://github.com/.extraheader="AUTHORIZATION: basic $AUTH" push -q -u origin main

echo "Subido a GitHub. El sitio se actualiza en 1-2 minutos: $SITE"
