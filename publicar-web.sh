#!/usr/bin/env bash
# Gera a versão web sem threads, que funciona em hospedagem estática.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p web
"${GODOT:-godot}" --headless --path presa --export-release Web "$PWD/web/index.html"
