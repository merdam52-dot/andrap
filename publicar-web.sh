#!/usr/bin/env bash
# Gera a versão web sem threads, que funciona em hospedagem estática.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p web
"${GODOT:-godot}" --headless --path presa --export-release Web "$PWD/web/index.html"
mkdir -p web/licencas-audio
cp presa/assets/audio/presa/LICENCAS.md web/licencas-audio/
cp -r presa/assets/audio/presa/licencas/. web/licencas-audio/
