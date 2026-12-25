#!/usr/bin/env python3
"""Lê as vidas de jeito.gd e diz se irmãos ficaram diferentes.

  for e in spore ember moss frost; do for s in 1 2 3 4 5 6; do echo $e $s; done; done |
    xargs -P 6 -L1 godot --headless --path . --script res://ferramentas/jeito.gd -- | grep ^DADO > vidas.txt
  python3 ferramentas/jeito.py vidas.txt

Distância entre duas listas de escolhas: 0 é igual, 1 é nada em comum.
"diferença" = distância ao irmão menos distância entre as duas metades da própria vida.
Perto de zero, não há jeito próprio, só sorteio. O intervalo sorteia as vidas de novo 5000 vezes.
"""
import json, random, statistics as st, sys

def dist(a, b):
    A, B = sum(a.values()) or 1, sum(b.values()) or 1
    return sum(abs(a.get(k, 0)/A-b.get(k, 0)/B) for k in set(a) | set(b))/2

random.seed(1)
for name in sys.argv[1:]:
    lives = [json.loads(l[5:]) for l in open(name) if l.startswith("DADO")]
    print(name.split("/")[-1]); every = []
    for who in sorted({d["id"] for d in lives}):
        X = [d["ideas"] for d in lives if d["id"] == who]
        own = [dist(*x) for x in X]
        kin = [st.mean(dist(x[i], y[j]) for y in X if y is not x for i in (0, 1) for j in (0, 1)) for x in X]
        gap = [k-o for k, o in zip(kin, own)]; every += gap
        b = sorted(st.mean(random.choices(gap, k=len(gap))) for _ in range(5000))
        print(f"  {who:6} {len(X)} vidas  consigo {st.mean(own):.2f}  irmão {st.mean(kin):.2f}  diferença {st.mean(gap):+.3f} ({b[125]:+.3f} a {b[4874]:+.3f})")
    b = sorted(st.mean(random.choices(every, k=len(every))) for _ in range(5000))
    print(f"  todas  {len(every)} vidas  diferença {st.mean(every):+.3f} ({b[125]:+.3f} a {b[4874]:+.3f})")
