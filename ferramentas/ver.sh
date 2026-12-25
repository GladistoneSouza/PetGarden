#!/bin/bash
# Gera imagens do jogo sem abrir janela na sua tela. Uso, na raiz do projeto:
#   ferramentas/ver.sh corpos.gd 1760 560
#   ferramentas/ver.sh telas.gd 540 1200
#   ferramentas/ver.sh filme.gd 480 850 filme.avi      (converta com ffmpeg)
# Precisa de godot 4.8 no PATH (ou GODOT_BIN=/caminho) e de xvfb-run; sem ele, usa o kwin
# numa tela virtual à parte da sessão aberta, com a placa de vídeo. As imagens vão para
# saida/. Para no primeiro erro de script, em vez de ficar esperando.
cd "$(dirname "$0")/.."
WIDE="${2:-540}"; TALL="${3:-1200}"
room="$(mktemp -d)"; chmod 700 "$room"
export SAIDA="$PWD/saida" XDG_DATA_HOME="$room/dados"   # nunca mexe no save de verdade
mkdir -p "$SAIDA" "$XDG_DATA_HOME"; touch "$SAIDA/.gdignore"
extra=(); [ -n "$4" ] && extra=(--write-movie "$SAIDA/$4")
game=("${GODOT_BIN:-godot}" --path . --resolution "${WIDE}x$TALL" --rendering-driver opengl3
  --audio-driver Dummy --fixed-fps 30 "${extra[@]}" --script "res://ferramentas/$1")
if command -v xvfb-run >/dev/null; then
  setsid xvfb-run -a -s "-screen 0 ${WIDE}x${TALL}x24" "${game[@]}" >"$room/log" 2>&1 &
else
  export XDG_CONFIG_HOME="$room/config" XDG_CACHE_HOME="$room/cache" XDG_RUNTIME_DIR="$room"
  unset DISPLAY WAYLAND_DISPLAY
  { echo '#!/bin/bash'; printf 'exec '; printf '%q ' "${game[@]}" --display-driver wayland; } >"$room/jogo"
  chmod +x "$room/jogo"
  setsid dbus-run-session -- kwin_wayland --virtual --width $((WIDE+200)) --height $((TALL+200)) \
    --no-lockscreen --socket petgarden --exit-with-session "$room/jogo" >"$room/log" 2>&1 &
fi
all=$!; bad=0
while kill -0 $all 2>/dev/null; do
  if grep -q "SCRIPT ERROR\|Parse Error" "$room/log"; then sleep 1; bad=1; kill -- -$all; break; fi
  sleep 0.5
done
wait $all 2>/dev/null
grep -v "portal\|dbus-daemon\|QThreadStorage\|^$" "$room/log"
rm -rf "$room"
exit $bad
