#!/usr/bin/env bash
# Gera o pacote Windows do teste sem alterar a configuração do jogo principal.
# Uso: GODOT=godot presa/prototipo_3p/empacotar.sh [saida.zip]
set -euo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
PRESA="$(dirname "$AQUI")"
SAIDA="$(realpath -m "${1:-$PRESA/build/presa-teste-terceira-pessoa.zip}")"
GODOT="${GODOT:-godot}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
P="$TMP/projeto"
mkdir -p "$P"

cd "$PRESA"
copiar() { cp -r --parents "$@" "$P/"; }
copiar prototipo_3p
rm -rf "$P/prototipo_3p/testes" "$P/prototipo_3p/pacote"
copiar scripts/{Personagem,Jogador,Infectado,Arte,Estilo,Audio,SomNarracao}.gd scripts/ato1/{Faca,Combate}.gd
copiar assets/fonts assets/shaders assets/icon.svg assets/icon.svg.import historia/sons-narracao.json
copiar assets/visual/{protagonista,faca,pistola,animacoes-pistola}* assets/visual/sombra.png*
copiar assets/visual/sombrios/personagens assets/visual/sombrios/integracao
copiar assets/audio/presa/ambientes/ambiente-posto.ogg* assets/audio/presa/musica/musica-{tensao,combate}.ogg* \
  assets/audio/presa/narracao/{vento,respiracao}.ogg* assets/audio/presa/efeitos

cat > "$P/project.godot" <<'CFG'
config_version=5

[application]
config/name="PRESA - Teste em terceira pessoa"
run/main_scene="res://prototipo_3p/Teste3P.tscn"
config/features=PackedStringArray("4.3", "GL Compatibility")
config/icon="res://assets/icon.svg"
boot_splash/bg_color=Color(0.03, 0.04, 0.05, 1)

[display]
window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/window_width_override=1280
window/size/window_height_override=720
window/size/mode=2
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
anti_aliasing/quality/msaa_3d=2
textures/default_filters/anisotropic_filtering_level=3
CFG

cat > "$P/export_presets.cfg" <<'CFG'
[preset.0]
name="Windows"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="historia/*.json"
exclude_filter=""
export_path=""

[preset.0.options]
binary_format/embed_pck=false
binary_format/architecture="x86_64"
application/modify_resources=false

[preset.1]
name="Linux"
platform="Linux"
runnable=true
export_filter="all_resources"
include_filter="historia/*.json"
exclude_filter=""
export_path=""

[preset.1.options]
binary_format/architecture="x86_64"
CFG

RAIZ="$TMP/zip/PRESA-teste-terceira-pessoa"
mkdir -p "$RAIZ/jogo" "$RAIZ/licencas/audio"
"$GODOT" --headless --path "$P" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$P" --export-release Windows "$RAIZ/jogo/PRESA-3P.exe"
if [ -n "${TESTE_LINUX:-}" ]; then
  mkdir -p "$TESTE_LINUX"
  "$GODOT" --headless --path "$P" --export-release Linux "$TESTE_LINUX/teste.x86_64"
fi
cp "$AQUI/pacote/JOGAR.bat" "$AQUI/pacote/LEIA-ME.txt" "$RAIZ/"
sed -i 's/\r*$/\r/' "$RAIZ/JOGAR.bat"
cp "$AQUI/LICENCAS.md" assets/visual/LICENSE-MakeHuman-CC0.md assets/fonts/OFL-*.txt "$RAIZ/licencas/"
cp assets/audio/presa/LICENCAS.md assets/audio/presa/licencas/* "$RAIZ/licencas/audio/"
mkdir -p "$(dirname "$SAIDA")"
rm -f "$SAIDA"
(cd "$TMP/zip" && zip -qr "$SAIDA" .)
echo "Pacote: $SAIDA"
