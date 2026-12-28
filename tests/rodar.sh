#!/bin/bash
# Roda todos os testes, uma parte por processo, e soma o resultado.
#   tests/rodar.sh > tests/results.txt     na raiz do projeto; precisa de godot 4.8 (ou GODOT_BIN=/caminho)
# Cada parte usa um save novo. Termina com erro se algo falhar ou não chegar ao fim.
# Seis partes por vez, para não encher a memória; JUNTOS=12 roda todas de uma vez.
cd "$(dirname "$0")/.." || exit 1
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
parts=(base company spore ember moss frost app family_spore family_ember family_moss family_frost yard pandora companion domestic)
# As mais demoradas começam primeiro.
order=(moss spore family_moss family_spore ember frost family_ember family_frost company app base yard pandora domestic companion)
export tmp
printf '%s\n' "${order[@]}" | xargs -P "${JUNTOS:-6}" -I{} bash -c '
  mkdir "$tmp/{}"
  XDG_DATA_HOME="$tmp/{}" "${GODOT_BIN:-godot}" --headless --path . --script res://tests/test_pet.gd -- {} > "$tmp/{}.log" 2>&1
  echo $? > "$tmp/{}.fim"'
bad=0; total=0
for p in "${parts[@]}"; do
  log="$tmp/$p.log"
  echo "== $p"; cat "$log"
  [ "$(cat "$tmp/$p.fim" 2>/dev/null)" = 0 ] || bad=1
  n=$(sed -n 's/^CHECKS: \([0-9]*\); FAILURES: 0$/\1/p' "$log")
  if [ -z "$n" ] || grep -q "SCRIPT ERROR" "$log"; then bad=1; fi
  total=$((total+${n:-0}))
done
echo "TOTAL: $total; $([ $bad = 0 ] && echo 'tudo passou' || echo 'HOUVE FALHA')"
exit $bad
