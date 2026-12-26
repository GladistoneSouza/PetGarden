#!/bin/bash
# Refaz os modelos. Sem argumentos, todos; ou só alguns: ferramentas/esculpir.sh musgo foxy
# Precisa de python3 com numpy, scipy e scikit-image (ou PYTHON=/caminho), e de godot 4.8.
set -e
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
"${PYTHON:-python3}" sculpt/sculpt.py "$tmp" "$@"
"${GODOT_BIN:-godot}" --headless --path . --script res://sculpt/bake.gd -- "$tmp"
