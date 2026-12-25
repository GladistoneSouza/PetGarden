#!/bin/bash
# Gera imagens do jogo sem monitor. Uso, na raiz do projeto:
#   ferramentas/ver.sh corpos.gd 1760 560
#   ferramentas/ver.sh telas.gd 540 1200
#   ferramentas/ver.sh filme.gd 480 850 filme.avi      (converta com ffmpeg)
# Precisa de godot 4.8 no PATH (ou GODOT_BIN=/caminho) e xvfb-run. As imagens vão para saida/.
set -e
cd "$(dirname "$0")/.."
export SAIDA="$PWD/saida" XDG_DATA_HOME="$(mktemp -d)"   # nunca mexe no save de verdade
mkdir -p "$SAIDA"; touch "$SAIDA/.gdignore"
extra=(); [ -n "$4" ] && extra=(--write-movie "$SAIDA/$4")
xvfb-run -a -s "-screen 0 ${2:-540}x${3:-1200}x24" "${GODOT_BIN:-godot}" --path . --resolution "${2:-540}x${3:-1200}" \
  --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 "${extra[@]}" --script "res://ferramentas/$1"
