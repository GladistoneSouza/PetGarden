#!/bin/bash
# Roda todos os testes, uma parte por processo, e soma o resultado.
#   tests/rodar.sh            na raiz do projeto; precisa de godot 4.8 (ou GODOT_BIN=/caminho)
# Cada parte usa um save novo. Termina com erro se algo falhar ou não chegar ao fim.
cd "$(dirname "$0")/.." || exit 1
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
parts=(base company spore ember moss frost app family_spore family_ember family_moss family_frost); pids=()
for p in "${parts[@]}"; do
  mkdir "$tmp/$p"
  XDG_DATA_HOME="$tmp/$p" "${GODOT_BIN:-godot}" --headless --path . --script res://tests/test_pet.gd -- "$p" > "$tmp/$p.log" 2>&1 &
  pids+=($!)
done
bad=0; total=0
for i in "${!parts[@]}"; do
  wait "${pids[$i]}" || bad=1
  log="$tmp/${parts[$i]}.log"
  echo "== ${parts[$i]}"; cat "$log"
  n=$(sed -n 's/^CHECKS: \([0-9]*\); FAILURES: 0$/\1/p' "$log")
  if [ -z "$n" ] || grep -q "SCRIPT ERROR" "$log"; then bad=1; fi
  total=$((total+${n:-0}))
done
echo "TOTAL: $total; $([ $bad = 0 ] && echo 'tudo passou' || echo 'HOUVE FALHA')"
exit $bad
