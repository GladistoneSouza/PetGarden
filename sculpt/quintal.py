"""Objetos do Quintal de Casa. Roda por sculpt.py: ferramentas/esculpir.sh carro sofa

Medidas em metros, dentro da caixa que o jogo usa para colidir (THINGS, em scripts/yard.gd).
O carro é um compacto genérico: sem marca, sem placa e sem modelo reconhecível.
O alfa da cor guarda o brilho: 0 fosco, 1 vidro (scripts/yard.gd, `glazed`).
"""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from sculpt import (Sculpt, V, rgb, smooth, raw, smax, smin, curve, OUT)

# ------------------------------------------------------------------ formas de caixa macia
def dist_poly(p, q):
    """Distância com sinal de pontos 2D a um polígono fechado (negativa por dentro)."""
    q = np.asarray(q, float); best = np.full(len(p), 1e9); odd = np.zeros(len(p), bool)
    for a, b in zip(q, np.roll(q, -1, 0)):
        e = b-a; w = p-a; t = np.clip(w@e/max(e@e, 1e-12), 0, 1); d = w-t[:, None]*e
        best = np.minimum(best, (d*d).sum(1))
        c = (a[1] <= p[:, 1]) != (b[1] <= p[:, 1])
        with np.errstate(divide='ignore', invalid='ignore'): x = a[0]+(p[:, 1]-a[1])*e[0]/e[1]
        odd ^= c & (p[:, 0] < x)
    return np.sqrt(best)*np.where(odd, -1, 1)
def dist_line(p, q, closed=False):
    q = np.asarray(q, float); best = np.full(len(p), 1e9)
    for a, b in list(zip(q[:-1], q[1:]))+([(q[-1], q[0])] if closed else []):
        e = b-a; w = p-a; t = np.clip(w@e/max(e@e, 1e-12), 0, 1); d = w-t[:, None]*e; best = np.minimum(best, (d*d).sum(1))
    return np.sqrt(best)
def soft_profile(q, blur, step=.012, pad=.30):
    """O contorno como campo suavizado: sem isso, a lataria ganha amassados onde a distância muda de lado."""
    q = np.asarray(q, float); lo = q.min(0)-pad; n = np.ceil((q.max(0)+pad-lo)/step).astype(int)+1
    g = np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*step for i in (0, 1)], indexing='ij'), -1)
    f = gaussian_filter(dist_poly(g.reshape(-1, 2), q).reshape(n), blur/step)
    return lambda p: map_coordinates(f, ((p-lo)/step).T, order=3, mode='nearest')
def round_poly(q, r): return lambda p: dist_poly(p, shrink(q, r))-r
def shrink(q, r):
    """Encolhe um polígono convexo, para o canto arredondado caber no contorno pedido."""
    q = np.asarray(q, float); c = q.mean(0); out = []
    for i in range(len(q)):
        a, b, e = q[i-1], q[i], q[(i+1) % len(q)]; u, v = (a-b)/np.linalg.norm(a-b), (e-b)/np.linalg.norm(e-b)
        s = abs(u[0]*v[1]-u[1]*v[0]); out.append(b+(u+v)*r/max(s, .2))
    return np.array(out)
def soft_box(q, half, r): e = np.abs(q)-np.array(half)+r; return np.linalg.norm(np.maximum(e, 0), axis=1)+np.minimum(e.max(1), 0)-r

# ------------------------------------------------------------------ recorte nítido
# A cor muda exatamente na linha pedida, qualquer que seja a malha: triângulo que cruza a linha é partido.
def split(m, g):
    """Parte a malha onde g muda de sinal. Volta (dentro, fora)."""
    v, n, c, f = m; s = g(v, n); neg = s < 0; k = neg[f].sum(1)
    inn, out = [f[k == 3]], [f[k == 0]]; new_v, new_n, new_c = [v], [n], [c]; base = len(v)
    for want, one, two in ((1, inn, out), (2, out, inn)):
        t = f[k == want]
        if not len(t): continue
        lone = np.argmax(neg[t] == (want == 1), 1); r = np.arange(len(t))
        a, b, e = t[r, lone], t[r, (lone+1) % 3], t[r, (lone+2) % 3]
        def cross(i, j):
            lo, hi = np.zeros(len(i)), np.ones(len(i)); si = s[i]
            for _ in range(7):
                mid = (lo+hi)/2; p = v[i]+(v[j]-v[i])*mid[:, None]; q = n[i]+(n[j]-n[i])*mid[:, None]
                same = (g(p, q) < 0) == (si < 0); lo = np.where(same, mid, lo); hi = np.where(same, hi, mid)
            w = ((lo+hi)/2)[:, None]; mix = lambda x: x[i]+(x[j]-x[i])*w; q = mix(n)
            new_v.append(mix(v)); new_n.append(q/np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9)); new_c.append(mix(c))
        cross(a, b); cross(a, e); p = base+np.arange(len(t)); q = p+len(t); base += 2*len(t)
        one.append(np.c_[a, p, q]); two += [np.c_[p, b, e], np.c_[p, e, q]]
    v, n, c = np.concatenate(new_v), np.concatenate(new_n), np.concatenate(new_c)
    return tidy(v, n, c, np.concatenate(inn)), tidy(v, n, c, np.concatenate(out))
def tidy(v, n, c, f):
    if len(f): f = f[np.linalg.norm(np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]]), axis=1) > 2e-7]
    used = np.unique(f); to = np.zeros(len(v), int); to[used] = np.arange(len(used)); return v[used], n[used], c[used], to[f] if len(f) else f.reshape(0, 3)
def join(ms):
    k = 0; F = []
    for m in ms: F.append(m[3]+k); k += len(m[0])
    return tuple(np.concatenate([m[i] for m in ms]) for i in range(3))+(np.concatenate(F),)
def tint(m, col, gloss, keep=1.0):
    """Cor chapada, guardando a sombra das dobras que já estava na malha (cor cinza)."""
    v, n, c, f = m; shade = 1-(1-c[:, :3]/np.maximum(c[:, :3].max(), 1e-6))*keep
    col = np.asarray(rgb(col)) if isinstance(col, str) else col; return v, n, np.c_[col*shade, np.full(len(v), gloss)], f
def paint_on(m, g, col, gloss, rest=None):
    a, b = split(m, g); return ([tint(a, col, gloss)] if len(a[3]) else []), b
def crease(m, g, wide, col, gloss, where):
    """Fresta fina: primeiro a malha ganha pontos em cima da linha (g = 0), depois a faixa em volta é pintada."""
    m = join(split(m, g)); return paint_on(m, lambda P, N: np.maximum(np.abs(g(P, N))-wide, where(P)), col, gloss)
def move(m, at): v, n, c, f = m; return v+np.array(at), n, c, f
def flip(m, axis=0):
    s = np.ones(3); s[axis] = -1; v, n, c, f = m; return v*s, n*s, c, f[:, ::-1]
def lathe(line, segs=40):
    """Peça de torno em volta de x. line: (raio, x); o lado de fora fica à esquerda de quem anda do eixo para a borda."""
    line = np.array(line, float); d = np.gradient(line, axis=0); a = np.arange(segs+1)*2*np.pi/segs; k = len(line)
    v = np.concatenate([np.c_[line[:, 1], line[:, 0]*np.sin(t), line[:, 0]*np.cos(t)] for t in a])
    m = np.c_[d[:, 0], -d[:, 1]]; m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    n = np.concatenate([np.c_[m[:, 0], m[:, 1]*np.sin(t), m[:, 1]*np.cos(t)] for t in a]); f = []
    for i in range(segs):
        for j in range(k-1): p = i*k+j; f += [(p, p+1, p+k), (p+1, p+k+1, p+k)]
    f = np.array(f); e = np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]]); f = f[np.linalg.norm(e, axis=1) > 1e-9]
    return v, n, np.ones((len(v), 3)), wind(v, n, f)
def wind(v, n, f):
    bad = np.sum(np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]])*n[f].sum(1), 1) > 0; f = f.copy(); f[bad] = f[bad][:, ::-1]; return f
def cord(pts, r, sides=6):
    """Cordão fechado: a costura das almofadas."""
    p = np.asarray(pts, float); t = np.roll(p, -1, 0)-np.roll(p, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    u = np.cross(t, V(.13, .97, .21)); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(t, u); k = len(p); v, n = [], []
    for i in range(sides): a = i*2*np.pi/sides; q = u*np.cos(a)+w*np.sin(a); v.append(p+q*r); n.append(q)
    f = [x for i in range(sides) for j in range(k) for x in ((i*k+j, i*k+(j+1) % k, (i+1) % sides*k+j), (i*k+(j+1) % k, (i+1) % sides*k+(j+1) % k, (i+1) % sides*k+j))]
    v, n = np.concatenate(v), np.concatenate(n); return v, n, np.ones((len(v), 3)), wind(v, n, np.array(f))
def pipe(pts, r, sides=8, cap=True):
    """Cano aberto ao longo de uma linha, de ponta redonda. r: um raio só, ou um por ponto."""
    p = np.asarray(pts, float); r = np.broadcast_to(np.asarray(r, float), len(p)).copy()
    if cap:
        a, b = (p[0]-p[1])/np.linalg.norm(p[0]-p[1]), (p[-1]-p[-2])/np.linalg.norm(p[-1]-p[-2])
        p = np.concatenate([[p[0]+a*r[0]*.55, p[0]+a*r[0]*.40], p, [p[-1]+b*r[-1]*.40, p[-1]+b*r[-1]*.55]]); r = np.concatenate([[r[0]*.05, r[0]*.72], r, [r[-1]*.72, r[-1]*.05]])
    t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); k = len(p)
    u = np.cross(t[0], V(.31, .17, .93) if abs(t[0][2]) < .8 else V(.93, .31, .17)); U = []
    for q in t: u = u-q*(u@q); u = u/np.linalg.norm(u); U.append(u)
    U = np.array(U); W = np.cross(t, U); lean = -np.gradient(r)/np.maximum(np.linalg.norm(np.gradient(p, axis=0), axis=1), 1e-6); v, n = [], []
    for i in range(sides):
        a = i*2*np.pi/sides; q = U*np.cos(a)+W*np.sin(a); v.append(p+q*r[:, None]); m = q+t*lean[:, None]; n.append(m/np.linalg.norm(m, axis=1, keepdims=True))
    f = [x for i in range(sides) for j in range(k-1) for x in ((i*k+j, i*k+j+1, (i+1) % sides*k+j), (i*k+j+1, (i+1) % sides*k+j+1, (i+1) % sides*k+j))]
    v, n = np.concatenate(v), np.concatenate(n); return v, n, np.ones((len(v), 3)), wind(v, n, np.array(f))
def stand(m):
    """Deita o eixo do torno de x para y: panela, balde, vasilha."""
    s = lambda a: np.c_[-a[:, 1], a[:, 0], a[:, 2]]; return s(m[0]), s(m[1]), m[2], m[3]
def pot(line, segs=28): return stand(lathe(line, segs))
def lump(f, lo, hi, step, ink=(.70, .78, .66)):
    s = Sculpt(); s.ink = ink; raw(s, f, '#ffffff'); return s.mesh(lo, hi, step)
def warm(m, low, high, gloss, tall=1.0):
    """Topo claro e base escura, guardando a sombra das dobras."""
    v, n, c, f = tint(m, '#ffffff', gloss); up = (.6*smooth(-.4, .9, n[:, 1])+.4*smooth(.1*tall, .9*tall, v[:, 1]))[:, None]
    c[:, :3] *= rgb(low)*(1-up)+rgb(high)*up; return v, n, c, f
def done(name, parts, high, low):
    m = join(parts); lo, hi = m[0].min(0), m[0].max(0); print(f'   {name}: {len(m[3])} triângulos, de {lo.round(3)} a {hi.round(3)}'); OUT[name] = ground_shade(m, high, low)+({},)
def ground_shade(m, high, low=.62):
    v, n, c, f = m; return v, n, np.c_[c[:, :3]*(low+(1-low)*smooth(0, high, v[:, 1]))[:, None], c[:, 3:]], f

# ------------------------------------------------------------------ carro
WHEELS = (1.150, -1.180)
def carro(): carroceria('car', '#767a90', '#b0bac6')
def carro_branco(): carroceria('car_white', '#a29cab', '#dcd8d0', True)
def carroceria(name, low_paint, high_paint, open_hood=False):
    side = curve([(1.70, .20), (1.835, .27), (1.862, .42), (1.835, .58), (1.735, .715), (1.47, .815), (1.13, .885), (.90, .935), (.66, 1.095), (.36, 1.290),
                  (.05, 1.375), (-.40, 1.405), (-.88, 1.385), (-1.20, 1.315), (-1.44, 1.130), (-1.655, .930), (-1.775, .800), (-1.825, .620), (-1.862, .42), (-1.835, .27), (-1.70, .20)], 5)
    half = lambda y, z: (.780-.030*smooth(.42, .20, y)-.022*smooth(.62, .95, y)-.150*np.clip((y-.93)/.45, 0, 1.2)**1.1
        -.150*np.clip((np.abs(z)-1.15)/.72, 0, 1.1)**2.2+.020*smooth(.52, .44, y)*smooth(1.42, 1.56, np.abs(z)))
    def flare(y, z): return sum(.024*smooth(.56, .35, np.hypot(z-w, y-.29))*smooth(.10, .32, y) for w in WHEELS)
    shape = soft_profile(side, .040)
    def body(P):
        x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]
        d = smax(shape(np.c_[z, y])-.006, (x-half(y, z)-flare(y, z))*.96, .125)
        return d
    s = Sculpt(); raw(s, body, '#ffffff')
    s.ink = (.62, .66, .60)
    v, n, c, f = s.mesh((-.98, .10, -1.98), (.98, 1.50, 1.98), .067 if open_hood else .057)
    under = (n[f][:, :, 1].mean(1) < -.80) & (v[f][:, :, 1].mean(1) < .30); m = tidy(v, n, c, f[~under]); out = []
    ax = lambda P: np.abs(P[:, 0]); zy = lambda P: P[:, [2, 1]]; xy = lambda P: np.c_[ax(P), P[:, 1]]; xz = lambda P: P[:, [0, 2]]
    def do(g, col, gloss):
        nonlocal m; got, m = paint_on(m, g, col, gloss); out.extend(got)
    # Caixa de roda e plástico preto: para-choques, soleira e friso.
    arch = lambda P, grow: np.min([np.maximum(np.hypot(P[:, 2]-w, P[:, 1]-.29)-.345-grow, .49-ax(P)) for w in WHEELS], 0)
    m = split(m, lambda P, N: arch(P, 0))[1]
    do(lambda P, N: arch(P, .020), '#33353c', .30)
    low = lambda P: P[:, 1]-(.285+.185*smooth(1.30, 1.42, np.abs(P[:, 2])))
    slot = round_poly([(-.1, .275), (.46, .275), (.42, .365), (-.1, .365)], .03)
    do(lambda P, N: np.maximum(slot(xy(P)), 1.2-P[:, 2]), '#17171c', .15)
    do(lambda P, N: low(P), '#3b3d45', .40)
    do(lambda P, N: np.maximum(round_poly([(.80, .505), (.80, .565), (-.83, .565), (-.83, .505)], .025)(zy(P)), .5-ax(P)), '#3b3d45', .40)
    # Vidros, cada um com a borracha em volta.
    front = round_poly([(-.70, .965), (.70, .965), (.565, 1.295), (-.565, 1.295)], .06); back = round_poly([(-.60, .985), (.60, .985), (.50, 1.285), (-.50, 1.285)], .06)
    door = round_poly([(.655, .945), (-.285, .945), (-.285, 1.290), (.250, 1.268)], .045); rear = round_poly([(-.375, .945), (-1.270, .965), (-1.015, 1.255), (-.375, 1.290)], .045)
    panes = [lambda P: np.maximum(front(P[:, :2]), .20-P[:, 2]), lambda P: np.maximum(back(P[:, :2]), P[:, 2]+1.02),
             lambda P: np.maximum(door(zy(P)), .46-ax(P)), lambda P: np.maximum(rear(zy(P)), .46-ax(P))]
    for g in panes: do(lambda P, N, g=g: g(P), '#40566b', 1.0)
    for g in panes: do(lambda P, N, g=g: g(P)-.024, '#24262d', .30)
    # Faróis com pisca, grade e lanternas.
    lamp = round_poly([(.385, .600), (.80, .590), (.80, .735), (.43, .715)], .035); tail = round_poly([(.545, .600), (.82, .600), (.82, .860), (.590, .860)], .035)
    do(lambda P, N: np.maximum(np.maximum(lamp(xy(P)), 1.42-P[:, 2]), .640-ax(P)), '#ff9f3a', .62)
    do(lambda P, N: np.maximum(lamp(xy(P)), 1.42-P[:, 2]), '#fff4dc', .70)
    do(lambda P, N: np.maximum(lamp(xy(P))-.018, 1.42-P[:, 2]), '#7d858e', .60)
    do(lambda P, N: np.maximum(round_poly([(-.32, .632), (.32, .632), (.29, .685), (-.29, .685)], .022)(P[:, :2]), 1.42-P[:, 2]), '#1f2026', .25)
    do(lambda P, N: np.maximum(np.maximum(tail(xy(P)), P[:, 2]+1.50), np.abs(P[:, 1]-.690)-.026), '#fff0dc', .62)
    do(lambda P, N: np.maximum(tail(xy(P)), P[:, 2]+1.50), '#e2333a', .62)
    # Frestas e maçanetas.
    def line(g, where):
        nonlocal m; got, m = crease(m, g, .0085, '#5d6470', .15, where); out.extend(got)
    side_of = lambda q: (lambda P, N, q=np.array(curve(q, 5) if len(q) > 2 else q)[::-1]: (P[:, 2]-np.interp(P[:, 1], q[:, 1], q[:, 0]))*.97)
    for q, low_y in (([(.690, .932), (.700, .60), (.640, .300)], .300), ([(-.330, .932), (-.330, .300)], .300), ([(-1.290, .945), (-1.130, .740), (-.950, .600)], .600)):
        line(side_of(q), lambda P, low_y=low_y: np.max([.55-ax(P), P[:, 1]-.932, low_y-P[:, 1]], 0))
    hood = curve([(-.668, .80), (-.665, .92), (-.640, 1.30), (-.560, 1.600), (-.30, 1.690), (0, 1.705), (.30, 1.690), (.560, 1.600), (.640, 1.30), (.665, .92), (.668, .80)], 4)
    if open_hood:
        lid, m = split(m, lambda P, N: np.maximum(np.maximum(dist_poly(xz(P), hood), .60-P[:, 1]), .93-P[:, 2]))
    else:
        line(lambda P, N: dist_poly(xz(P), hood), lambda P: np.maximum(.62-P[:, 1], .90-P[:, 2]))
    hatch = [(-.690, 1.05), (-.665, .930), (-.560, .575), (.560, .575), (.665, .930), (.690, 1.05)]
    line(lambda P, N: dist_poly(P[:, :2], hatch), lambda P: np.maximum(P[:, 2]+1.45, P[:, 1]-.945))
    for z in (-.200, -.860): do(lambda P, N, z=z: np.maximum(round_poly([(z-.075, .800), (z+.075, .800), (z+.075, .842), (z-.075, .842)], .018)(zy(P)), .5-ax(P)), '#33353c', .45)
    # Lataria: prata, mais clara em cima e mais arroxeada embaixo, como o resto do jogo.
    def paint(m):
        v, n, c, f = tint(m, '#ffffff', .72); up = (.55*smooth(-.3, .95, n[:, 1])+.45*smooth(.30, 1.25, v[:, 1]))[:, None]
        c[:, :3] *= rgb(low_paint)*(1-up)+rgb(high_paint)*up; return v, n, c, f
    out.append(paint(m))
    if open_hood: out += capo(paint(lid), hood, body)
    out += [roda(), espelho(), forro(lambda y, z: half(y, z)+flare(y, z))]
    m = join(out); x, y, z = np.abs(m[0]).max(0); print(f'   {name}: {len(m[3])} triângulos, meia largura {x:.3f}, altura {m[0][:, 1].max():.3f}, meio comprimento {z:.3f}')
    OUT[name] = ground_shade(m, .34, .60)+({},)

def capo(lid, hood, body):
    """O capô levantado, com avesso, vareta e o motor à mostra num cofre escuro."""
    hinge, turn = V(0, .925, .955), np.radians(-52); co, si = np.cos(turn), np.sin(turn)
    R = np.array([[1, 0, 0], [0, co, -si], [0, si, co]]); v, n, c, f = lid; out = []
    for off, side in ((0, 1), (.016, -1)):          # chapa com espessura: a de fora e o avesso
        w = (v-n*off-hinge)@R.T+hinge; q = (n*side)@R.T
        out.append((w, q, c if side > 0 else np.c_[np.tile(rgb('#dcd6cc'), (len(v), 1)), np.full(len(v), .15)], f if side > 0 else f[:, ::-1]))
    # Reforço em X no avesso.
    rib = lambda a, b: pipe([(np.array([x, np.interp(z, [.95, 1.70], [.900, .700]), z])-hinge)@R.T+hinge for x, z in (a, b)], .014, 5)
    out += [tint(rib(*q), '#c4beb4', .1) for q in (((-.50, 1.05), (.42, 1.58)), ((.50, 1.05), (-.42, 1.58)))]
    # Cofre: a borda do recorte desce até um fundo escuro.
    q = np.array(hood)[(np.array(hood)[:, 1] >= .93)]; q = np.concatenate([[[q[0][0], .93]], q, [[q[-1][0], .93]]]); lo, hi = np.full(len(q), .5), np.full(len(q), 1.1)
    for _ in range(18): mid = (lo+hi)/2; inside = body(np.c_[q[:, 0], mid, q[:, 1]]) < 0; lo = np.where(inside, mid, lo); hi = np.where(inside, hi, mid)
    k = len(q); top = np.c_[q[:, 0], lo, q[:, 1]]; low = np.c_[q[:, 0]*.97, np.full(k, .47), q[:, 1]]; mid = V(0, .47, 1.3); v = np.concatenate([top, low, [mid]])
    n = mid-v; n[:, 1] = .25; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); n[-1] = (0, 1, 0)
    f = np.array([t for i in range(k) for j in [(i+1) % k] for t in ((i, j, k+i), (j, k+j, k+i), (k+i, k+j, 2*k))]); out.append(tint((v, n, np.ones((len(v), 3)), wind(v, n, f)), '#2d2d35', .05))
    def block(at, half, r, col, gloss=.25):
        at, half = V(*at), V(*half); return warm(lump(lambda P: soft_box(P-at, half, r), at-half-.05, at+half+.05, .032), '#1f1f26', col, gloss, .9)
    out += [block((-.02, .640, 1.33), (.25, .085, .17), .035, '#6c727c'), block((.40, .640, 1.30), (.115, .080, .085), .02, '#3d4048'), block((-.42, .635, 1.38), (.085, .075, .10), .03, '#50545e'),
            block((.40, .728, 1.30), (.105, .016, .075), .010, '#d8543c'), block((-.42, .720, 1.38), (.045, .018, .045), .012, '#e9b63c'), block((-.02, .640, 1.585), (.42, .055, .025), .015, '#4a4e58')]
    out.append(tint(pipe(curve([(-.27, .66, 1.38), (-.33, .72, 1.28), (-.20, .75, 1.12), (.05, .74, 1.06)], 4), .026, 7), '#33353d', .2))
    out.append(tint(pipe([(.50, .74, 1.50), (.52, 1.255, 1.40)], .008, 5), '#8d929b', .4)); return out

def espelho():
    """Retrovisor: casca gorda, com o vidro virado para trás."""
    s = Sculpt(); s.ink = (.62, .66, .60)
    raw(s, lambda P: smin(soft_box(P-V(.800, .990, .575), (.074, .052, .044), .036), soft_box(P-V(.735, .950, .590), (.050, .020, .028), .014), .03), '#ffffff')
    m = s.mesh((.66, .90, .49), (.90, 1.07, .67), .023); q = round_poly([(.744, .955), (.858, .955), (.858, 1.026), (.744, 1.026)], .025)
    glass, m = paint_on(m, lambda P, N: np.maximum(q(P[:, :2]), P[:, 2]-.545), '#8fb0c8', 1.0)
    one = join(glass+[tint(m, '#33353c', .45)]); return join([one, flip(one)])

def forro(edge):
    """O fundo escuro das caixas de roda, encostado na borda do recorte."""
    a = np.linspace(-.28, np.pi+.28, 25); out = []
    for w in WHEELS:
        z, y = w+.345*np.cos(a), .29+.345*np.sin(a); rim = np.minimum(edge(np.maximum(y, .25), z), .80)-.004
        v = np.concatenate([np.c_[rim, y, z], np.c_[np.full(25, .47), y, z], [[.47, .29, w]]]); n = np.c_[np.zeros(25), -np.sin(a), -np.cos(a)]
        n = np.concatenate([n, n, [[1, 0, 0]]]); f = [t for i in range(24) for t in ((i, i+1, i+25), (i+1, i+26, i+25), (i+25, i+26, 50))]
        one = tint((v, n, np.ones((51, 3)), wind(v, n, np.array(f))), '#1b1b21', 0); out += [one, flip(one)]
    return join(out)

def roda():
    """Pneu gordo e calota de oito furos. As quatro já nos lugares."""
    tyre = lathe([(.150, .070), (.205, .082), (.225, .098), (.262, .098), (.283, .080), (.290, .045), (.290, -.045), (.283, -.080), (.240, -.095)], 22)
    disc = lathe([(.002, .066), (.030, .070), (.048, .066), (.058, .052), (.128, .064), (.158, .068), (.182, .084), (.200, .088), (.208, .080)], 32)
    def holes(P, N):
        r = np.hypot(P[:, 1], P[:, 2]); a = (np.arctan2(P[:, 1], P[:, 2])/(2*np.pi/8)) % 1-.5
        return np.hypot((r-.128)/.026, a*2*np.pi/8*r/.026)*.026-.026
    dark, rest = split(disc, holes); hub, rim = split(rest, lambda P, N: np.hypot(P[:, 1], P[:, 2])-.052)
    one = join([tint(tyre, '#2b2b33', .12), tint(dark, '#24252b', .10), tint(rim, '#c3c9d1', .60), tint(hub, '#8f97a2', .60)])
    return join([move(one if k > 0 else flip(one), (k*.672, .290, z)) for k in (1, -1) for z in WHEELS])

# ------------------------------------------------------------------ sofá
def sofa():
    """Dois lugares: tubo preto grosso e almofadas gordas, com costura."""
    r = .034; x0 = .700
    loop = curve([(.335, -.02), (.335, .20), (.335, .43), (.315, .525), (.235, .562), (.05, .572), (-.18, .572), (-.300, .562), (-.345, .500), (-.350, .30), (-.350, -.02)], 5)
    def tube(P, at, q, bevel=.014, r=r):
        e = np.c_[dist_line(P[:, [2, 1]], q), np.abs(P[:, 0]-at)]-r+bevel
        return np.linalg.norm(np.maximum(e, 0), axis=1)+np.minimum(e.max(1), 0)-bevel
    def frame(P):
        d = np.minimum(np.minimum(tube(P, x0, loop), tube(P, -x0, loop)), 9)
        d = smax(d, -P[:, 1], .012)
        for at, h in (((0, .215, .315), (.70, .036, .026)), ((0, .215, -.330), (.70, .036, .026)), ((0, .640, -.352), (.66, .026, .020)), ((x0, .215, 0), (.026, .036, .33)), ((-x0, .215, 0), (.026, .036, .33))):
            d = smin(d, soft_box(P-V(*at), h, .013), .016)
        for x in (-.34, .34): d = smin(d, soft_box(P-V(x, .43, -.352), (.022, .22, .016), .010), .012)
        return d
    def pillow(at, half, tilt, fat, seed):
        co, si = np.cos(tilt), np.sin(tilt); R = np.array([[1, 0, 0], [0, co, -si], [0, si, co]]); at = V(*at)
        def f(P):
            q = (P-at)@R; u, w = q[:, 0]/half[0], q[:, 2]/half[2]; c = np.clip(1-u*u, 0, 1)*np.clip(1-w*w, 0, 1)
            # Fofa no meio, com vincos que nascem nos cantos.
            a = np.arctan2(np.abs(w)-1.02, np.abs(u)-1.02); near = np.exp(-(np.hypot(np.abs(u)-1, np.abs(w)-1)/.42)**2)
            puff = fat*c**.75+.0050*near*np.cos(a*9+seed)-.006*np.exp(-((u-.18*np.cos(seed))**2+(w-.1)**2)/.10)
            return (soft_box(np.c_[q[:, 0], q[:, 1]*half[1]/(half[1]+np.maximum(puff, -.01)), q[:, 2]], half, min(half[1]*.80, .062)))*.9
        def seam(y):
            """O cordão, encostado na superfície."""
            t = np.linspace(0, 2*np.pi, 44, endpoint=False); e = 5.5; k = lambda x: np.sign(x)*np.abs(x)**(2/e)
            d = np.c_[k(np.cos(t))*half[0], np.full(44, y), k(np.sin(t))*half[2]]; out = d*V(1.2, 1, 1.2); inn = d*V(.5, 1, .5)
            lo, hi = np.zeros(44), np.ones(44)
            for _ in range(16): m = (lo+hi)/2; h = f((inn+(out-inn)*m[:, None])@R.T+at) < 0; lo = np.where(h, m, lo); hi = np.where(h, hi, m)
            return (inn+(out-inn)*lo[:, None])@R.T+at
        return f, seam
    soft = []
    for k in (-1, 1):
        soft.append((pillow((k*.330, .335, .010), (.326, .078, .315), 0.0, .030, k*1.0), (.040, -.044)))
        soft.append((pillow((k*.330, .590, -.255), (.318, .062, .200), np.pi/2-.17, .034, k*2.0+.5), (.032,)))
    whole = lambda P: np.min([frame(P)]+[p[0](P) for p, _ in soft], 0)
    def cook(f, lo, hi, step):
        s = Sculpt(); s.ink = (.72, .80, .66); raw(s, f, '#ffffff'); v, n, c, t = s.mesh(lo, hi, step)
        ao = np.ones(len(v))      # a sombra conta o sofá inteiro, e não só a peça
        for h, a in ((.03, .45), (.07, .35), (.15, .28)): ao -= a*np.clip(1-whole(v+n*h)/h, 0, 1)
        return v, n, 1-(1-np.clip(ao, .22, 1)[:, None])*np.array(s.ink), t
    out = [tint(cook(frame, (-.80, -.03, -.42), (.80, .72, .42), .0275), '#34343d', .40)]
    for (f, seam), rows in soft:
        c = seam(0).mean(0); q = seam(0); lo, hi = q.min(0)-.13, q.max(0)+.13
        v, n, sh, t = tint(cook(f, lo, hi, .030), '#ffffff', .22); up = (.65*smooth(-.4, .9, n[:, 1])+.35*smooth(.2, .8, v[:, 1]))[:, None]
        sh[:, :3] *= rgb('#d63642')*(1-up)+rgb('#ff6d60')*up; out.append((v, n, sh, t))
        for y in rows:
            p = seam(y); v, n, sh, t = tint(cord(p, .0095), '#b32a3a', .22); out.append((v, n, sh, t))
    m = join(out); x, y, z = np.abs(m[0]).max(0); print(f'   sofá: meia largura {x:.3f}, altura {m[0][:, 1].max():.3f}, meia profundidade {z:.3f}')
    OUT['sofa'] = ground_shade(m, .16, .72)+({},)

# ------------------------------------------------------------------ bicicleta
def bicicleta():
    """Aro grande, quadro preto e detalhes azuis. Sem marca. O encosto na parede é do jogo."""
    black, blue, steel = '#30323b', '#2fa6d8', '#a3a9b3'; R = .335; back, front = V(0, R, -.500), V(0, R, .500); out = []
    a = np.linspace(np.pi, 3*np.pi, 9); knob = lambda big, thin: lathe([(big+thin*np.cos(t), -thin*np.sin(t)) for t in a], 40)
    arc = lambda P, N: np.abs(np.abs(np.arctan2(P[:, 1], P[:, 2]))-np.pi/2)-1.02
    lit, plain = split(knob(.287, .0115), arc)
    wheel = [tint(knob(.313, .0215), '#2b2c34', .10), tint(lit, blue, .45), tint(plain, black, .35), tint(lathe([(.004, .034), (.020, .034), (.026, .022), (.026, -.022), (.020, -.034), (.004, -.034)], 12), steel, .5)]
    for i in range(12): t = i*np.pi/6; wheel.append(tint(pipe([(.018*(-1)**i, .02*np.sin(t), .02*np.cos(t)), (0, .282*np.sin(t), .282*np.cos(t))], .0045, 4, False), '#8b919c', .4))
    for hub in (back, front): out.append(move(join(wheel), hub))
    crank, seat, neck, head = V(0, .285, -.055), V(0, .700, -.215), V(0, .770, .300), V(0, .665, .338)
    rod = lambda q, r, col, sides=9: tint(pipe(q, r, sides), col, .45)
    out += [rod([crank, seat], .021, black), rod([crank, head], .027, black), rod([crank+(head-crank)*.30, crank+(head-crank)*.80], .0285, blue), rod([V(0, .660, -.200), V(0, .742, .305)], .021, black), rod([neck+V(0, .02, -.007), head-V(0, .03, -.011)], .029, black)]
    for x in (-1, 1):
        w = V(x*.045, 0, 0); out += [rod([back+w, crank+w*.6], .012, blue if x > 0 else black, 7), rod([back+w, seat+w*.4-V(0, .04, -.01)], .011, black, 7)]
        out += [rod(curve([front+w, front+w+V(0, .20, -.050), head+w-V(0, .02, -.010)], 3), .017, black, 8), rod([crank+V(x*.02, 0, 0), crank+V(x*.075, -.110*x, .115*x)], .012, steel, 6)]
        at = crank+V(x*.105, -.112*x, .117*x); out.append(warm(lump(lambda P: soft_box(P-at, (.040, .012, .032), .008), at-.07, at+.07, .024), '#1f2026', '#3a3c46', .2))
    out.append(rod([head-V(.05, .02, -.012), head-V(-.05, .02, -.012)], .018, black, 8))
    ring = lathe([(.012, .046), (.062, .046), (.082, .048), (.088, .042), (.082, .036), (.012, .036)], 24); out.append(tint(move(ring, crank), '#4a4d58', .45))
    out.append(tint(move(lathe([(.010, .046), (.040, .046), (.044, .040), (.010, .036)], 14), back), '#6d727d', .5))
    a = np.linspace(-np.pi/2, np.pi/2, 7); loop = [crank+V(.041, .084*np.sin(-t), .084*np.cos(t)) for t in a][::-1]+[back+V(.041, .042*np.sin(t+np.pi), .042*np.cos(t+np.pi)) for t in a[::-1]]
    out.append(tint(cord(loop, .006, 4), '#24252c', .3))
    # Selim, canote, mesa e guidão.
    out += [rod([seat, seat+V(0, .105, -.030)], .015, steel, 8), rod([neck, neck+V(0, .075, -.020), neck+V(0, .115, .035)], .018, black, 8)]
    def saddle(P):
        q = P-V(0, .838, -.255); wide = .028+.052*smooth(.06, -.10, q[:, 2]); return soft_box(np.c_[q[:, 0]*.075/wide, q[:, 1]-.10*q[:, 2]**2*4, q[:, 2]], (.075, .026, .135), .024)*.6
    out.append(warm(lump(saddle, (-.12, .77, -.43), (.12, .90, -.08), .021), '#25262e', '#4a4c58', .25))
    bar = neck+V(0, .118, .035); grip = lambda x: bar+V(x*.150, .012, -.018); tips = [bar+V(x*.198, .016, -.030) for x in (-1, 1)]
    out.append(rod(curve([tips[0], grip(-1), bar-V(.05, 0, 0), bar+V(.05, 0, 0), grip(1), tips[1]], 3), .013, black, 8))
    for x in (-1, 1): out.append(rod([grip(x)-V(x*.02, 0, 0), bar+V(x*.196, .016, -.030)], .019, blue, 8))
    done('bike', out, .10, .80)

# ------------------------------------------------------------------ poltrona
def poltrona():
    """Redonda e branca, como a da foto: encosto alto que abraça o assento e desce até a frente."""
    def tall(a): return .425+.305*smooth(.45, 2.25, np.abs(a))**.85                 # a: 0 na frente, pi atrás
    def polar(P): return np.hypot(P[:, 0]/.400, P[:, 2]/.380), np.arctan2(P[:, 0], P[:, 2])
    def shell(P):
        q, a = polar(P); y = P[:, 1]; out = .965-.045*smooth(.0, .55, y)+.035*smooth(.45, .70, y); wall = np.abs((q-out+.105)*.385)-.040
        top = (y-tall(a))*.92; base = np.maximum((q-out)*.385, y-.33); d = smin(smax(wall, top, .055), base, .03); return smax(d, -y, .02)
    def cushion(P):
        q, a = polar(P-V(0, 0, .020)); y = P[:, 1]; puff = .030*np.clip(1-(q/.74)**2, 0, 1); return smax((q-.735)*.385, np.abs(y-.375-puff*.5)-.060-puff*.5, .045)
    whole = lambda P: np.minimum(shell(P), cushion(P)); out = []
    for f, lo, hi, step, low, high in ((shell, (-.47, -.04, -.45), (.47, .80, .45), .034, '#b9a99a', '#f2e8d8'), (cushion, (-.36, .27, -.34), (.36, .50, .36), .032, '#a99a8c', '#e6dac8')):
        v, n, c, t = lump(f, lo, hi, step); ao = np.ones(len(v))
        for h, k in ((.03, .40), (.08, .35), (.16, .30)): ao -= k*np.clip(1-whole(v+n*h)/h, 0, 1)
        m = (v, n, 1-(1-np.clip(ao, .25, 1)[:, None])*np.array((.55, .66, .62)), t)
        if f is shell:              # costura acompanhando a borda de cima, por fora e por dentro
            g = lambda P, N: P[:, 1]-tall(polar(P)[1])+.060
            got, m = crease(m, g, .0055, '#b3a390', .10, lambda P: np.maximum(.52-polar(P)[0], .37-P[:, 1])); out += got
        out.append(warm(m, low, high, .30, .75))
    a = np.linspace(0, 2*np.pi, 40, endpoint=False); out.append(tint(cord(np.c_[np.sin(a)*.278, np.full(40, .412), np.cos(a)*.264+.020], .0075, 5), '#cdbda8', .2))
    done('armchair', out, .14, .70)

# ------------------------------------------------------------------ mesa
def mesa():
    """Madeira rústica embaixo da toalha de ondas. A toalha é outra malha, porque tem textura."""
    out = []; wood = lambda at, half: warm(lump(lambda P: soft_box(P-V(*at), half, .010), V(*at)-V(*half)-.03, V(*at)+V(*half)+.03, .036), '#4b2f28', '#9a6a45', .08)
    for x in (-.50, .50):
        for z in (-.245, .245): out.append(wood((x, .345, z), (.038, .345, .038)))
        out.append(wood((x, .200, 0), (.022, .034, .22)))
    out += [wood((0, .200, 0), (.49, .030, .026)), wood((0, .640, -.245), (.49, .040, .018)), wood((0, .640, .245), (.49, .040, .018))]
    # A panela velha, que na foto mora em cima da mesa.
    pan = pot([(.002, .010), (.105, .010), (.122, .022), (.128, .105), (.136, .112), (.137, .104), (.133, .020), (.120, .002)], 26); water = pot([(.002, .082), (.126, .082)], 26)
    at = V(.30, .742, .06); out += [move(tint(pan, '#b9b5b2', .45), at), move(tint(water, '#8fb9c4', .95), at)]
    done('table', out, .10, .72)
    # Toalha: um contorno redondo que sai do meio, dobra na quina e cai em pregas.
    N = 132; t = np.linspace(0, 1, N, endpoint=False); hx, hz, r = .575, .312, .045; per = 4*(hx+hz)-8*r+2*np.pi*r; s = t*per; base, nor = [], []
    for d in s:
        for L, c, a in ((2*(hz-r), None, 0), (np.pi*r/2, 1, 0), (2*(hx-r), None, 1), (np.pi*r/2, 1, 1), (2*(hz-r), None, 2), (np.pi*r/2, 1, 2), (2*(hx-r), None, 3), (np.pi*r/2, 1, 3)):
            if d <= L: break
            d -= L
        o = np.array([[1, 0], [0, 1], [-1, 0], [0, -1]]); w, u = o[a], o[(a+1) % 4]; reach = np.array([hx, hz])
        if c is None: q = w*reach+u*(d-(reach@np.abs(u)-r))*1.0; m = w*1.0
        else: g = d/r; m = w*np.cos(g)+u*np.sin(g); q = (w+u)*(reach-r)+m*r
        base.append(q); nor.append(m)
    base, nor = np.array(base), np.array(nor); corner = smooth(.10, .0, np.hypot(np.abs(base[:, 0])-hx, np.abs(base[:, 1])-hz))
    wave = .5+.5*np.sin(t*2*np.pi*13+1.2*np.sin(t*2*np.pi*3)); drop = .275+.050*corner+.012*np.sin(t*2*np.pi*4+1)
    rows = [np.c_[base[:, 0]*k, np.full(N, .738), base[:, 1]*k] for k in (.0, .45, .80, .97)]
    for k in (.0, .04, .12, .28, .50, .75, 1.0):
        push = .010+.024*np.sin(min(k/.12, 1)*np.pi/2)*.5+(.026*wave+.012*corner)*k**.8; q = base+nor*push[:, None]; rows.append(np.c_[q[:, 0], .738-.012*min(k/.04, 1)-(drop-.012)*k, q[:, 1]])
    G = np.array(rows); K = len(rows); dr = np.gradient(G, axis=0); dt = np.roll(G, -1, 1)-np.roll(G, 1, 1); n = np.cross(dt, dr); n[:3] = (0, 1, 0); n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    n *= np.sign((n*np.concatenate([np.tile([[[0, 1, 0]]], (4, N, 1)), np.tile(np.c_[nor[:, 0], np.full(N, .2), nor[:, 1]][None], (K-4, 1, 1))])).sum(2))[..., None]
    v, n = G.reshape(-1, 3), n.reshape(-1, 3); f = np.array([x for i in range(K-1) for j in range(N) for x in ((i*N+j, i*N+(j+1) % N, (i+1)*N+j), (i*N+(j+1) % N, (i+1)*N+(j+1) % N, (i+1)*N+j))])
    fold = np.concatenate([np.ones(4*N)]+[1-(1-wave)*.34*k for k in (.0, .04, .12, .28, .50, .75, 1.0)]); m = tidy(v, n, np.repeat(fold[:, None], 3, 1), wind(v, n, f)); v, n, c, f = m
    under = (v-n*.004, -n, c*.55, f[:, ::-1]); m = join([m, under]); print(f'   cloth: {len(m[3])} triângulos, de {m[0].min(0).round(3)} a {m[0].max(0).round(3)}'); OUT['cloth'] = m+({},)

# ------------------------------------------------------------------ miudezas da casa
def miudezas():
    body = pot([(.150, .322), (.163, .322), (.160, .280), (.150, .150), (.138, .012), (.128, .002), (.002, .002)]); lid = pot([(.002, .362), (.055, .362), (.062, .356), (.110, .356), (.118, .364), (.160, .364), (.172, .354), (.174, .326), (.166, .318)])
    band, body = split(body, lambda P, N: np.abs(P[:, 1]-.165)-.062); a = np.linspace(-.05, np.pi+.05, 13); arc = np.c_[np.cos(a)*.170, .270-np.sin(a)*.115, .055+np.sin(a)*.112]
    done('bucket', [warm(body, '#c8501f', '#f58a2c', .30, .35), warm(band, '#dc7a1e', '#ffb23e', .30, .35), warm(lid, '#4a2a24', '#7d4a37', .30, .4), tint(pipe(arc, .0065, 6), '#efe9df', .3)], .08, .70)
    bowl = pot([(.002, .030), (.108, .030), (.122, .040), (.136, .118), (.143, .126), (.150, .122), (.164, .020), (.166, .006), (.150, .001), (.002, .001)], 30); done('bowl', [tint(bowl, '#bcc1c9', .75), tint(pot([(.002, .100), (.133, .100)], 30), '#86c3dc', 1.0)], .05, .72)
    k = np.linspace(0, 1, 74); a = k*2*np.pi*1.6; r = (.30+.22*k)*.80; p = np.c_[np.cos(a)*r, .0225+.014*k, np.sin(a)*r*1.1]; go = np.clip(k-.86, 0, 1)/1.42; p[:, 0] += go*2.6; p[:, 2] -= go*1.2
    done('hose', [tint(pipe(p, .0215, 8), '#d8402f', .40), tint(pipe([p[-1], p[-1]+(p[-1]-p[-3])*1.1], .027, 8), '#e9b63c', .4)], .03, .74)

# ------------------------------------------------------------------ as duas plantas do desenho aprovado
def blade(at, way, up, size, wide, col, heart=.35, droop=.35):
    """Folha de duas faces, dobrada na nervura e caída na ponta."""
    way = way/np.linalg.norm(way); side = np.cross(up, way); side /= np.linalg.norm(side); up = np.cross(way, side); t = np.linspace(0, 1, 6)
    w = wide*np.array([.10, .92, 1.0, .74, .36, .02]) if heart > .2 else wide*np.array([.10, .70, 1.0, .92, .55, .02]); v = []
    for x, h in zip(t, w):
        back = -heart*.30*(x < .3)*(x > 0); mid = at+way*size*x-up*size*droop*x*x
        v += [mid+side*h*size+way*size*back+up*h*size*.35, mid, mid-side*h*size+way*size*back+up*h*size*.35]
    v = np.array(v); f = np.array([q for i in range(5) for j in (0, 1) for q in ((3*i+j, 3*i+j+1, 3*i+j+3), (3*i+j+1, 3*i+j+4, 3*i+j+3))]); e = np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]]); n = np.zeros_like(v)
    for i in range(3): np.add.at(n, f[:, i], e)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); n *= np.sign((n@up).sum()) or 1; n = n*.6+up*.4; n /= np.linalg.norm(n, axis=1, keepdims=True)
    c = np.tile(rgb(col), (18, 1))*np.repeat(np.array([.72, .88, 1, 1.03, 1.06, 1.08]), 3)[:, None]*np.tile([1.0, .84, 1.0], 6)[:, None]; m = (v, n, np.c_[c, np.ones(18)], wind(v, n, f))
    return join([m, (v-n*.0015, -n, m[2]*np.array([.70, .72, .70, 1]), m[3][:, ::-1])])
def solid(m, col, low=.8):
    v, n, c, f = m; return v, n, np.c_[np.tile(rgb(col), (len(v), 1))*(low+(1-low)*smooth(-.6, .8, n[:, 1]))[:, None], np.ones(len(v))], f
def plantas():
    """O vaso pendurado e a trepadeira florida. x sai da parede; o ponto zero é onde encosta nela."""
    rs = np.random.RandomState(8); greens = ('#6ea83a', '#7fb944', '#5d9534', '#8cc650')
    out = [solid(pot([(.010, .105), (.128, .108), (.140, .118), (.158, .122), (.164, .108), (.160, .082), (.148, .078), (.118, -.105), (.108, -.118), (.002, -.118)], 24), '#c26a45', .62)]; out = [move(out[0], (.175, 0, 0))]
    out += [solid(pipe([(.02, .30, 0), (.10, .34, 0), (.172, .30, 0)], .009, 6), '#4a3a36'), solid(pipe([(.020, .30, 0), (.020, -.02, 0)], .009, 6), '#4a3a36')]
    for k in (-1, 1): out.append(solid(pipe([(.172, .30, 0), (.175+.02, .115, k*.150)], .005, 5), '#4a3a36'))
    core = V(.175, .11, 0)
    for i in range(20):
        a = i*2.399; r = .045+.10*np.sqrt(i/20); d = V(np.sin(a), 0, np.cos(a)); at = core+d*r*.7+V(0, .05+.10*(1-i/20)+rs.uniform(-.02, .02), 0); at[0] = max(at[0], .06)
        out.append(blade(at, d*(.55+.5*i/20)+V(.10, .55-.7*i/20, 0), V(0, 1, 0)+d*.2, rs.uniform(.13, .17), .42, greens[i % 4]))
    for k, (z, reach) in enumerate(((.10, .62), (-.05, .80), (.15, .40), (-.13, .50))):
        q = curve([core+V(.02, .03, z*.5), core+V(.10, .02, z), core+V(.12+.02*k, -.20, z*1.15), core+V(.09, -.20-reach*.55, z*1.3), core+V(.07, -.20-reach, z*1.1+.03)], 5); out.append(solid(pipe(q, .006, 5), '#5f8a35'))
        for j in range(3, len(q), 2 if reach > .45 else 3):
            w = (-1)**(j//2+k); out.append(blade(q[j], V(.35, -.75, w*.75), V(1, .25, w*.2), rs.uniform(.11, .15)*(1-.25*j/len(q)), .42, greens[(j+k) % 4], droop=.15))
    done('pothos', out, -9, 1)
    out = []; reds = ('#ee5a44', '#f4745a')
    for i in range(74):
        z = np.clip(rs.normal(0, .30), -.66, .66); h = rs.uniform(-.42, .13)*(1-.75*(abs(z)/.75)**1.5); over = smooth(-.02, .12, h); x = .10-.16*over*rs.rand()+.035*rs.rand(); d = V(1-over*.8, rs.uniform(-.55, .15)+over*.8, rs.uniform(-.8, .8))
        out.append(blade(V(x, h, z), d, V(.45, 1, 0), rs.uniform(.13, .19), .34, ('#4f8f36', '#5fa23e', '#6fb046', '#437e31')[i % 4], heart=.0, droop=.25))
    for i, (h, z) in enumerate(((.10, -.10), (-.03, .20), (.06, .36), (-.14, -.02), (-.20, .27), (-.10, -.30), (-.31, .08))):
        at = V(.215-.03*(h > .03), h, z); out.append(solid(pipe([at+V(.02, 0, 0), at+V(.085, .02, .01)], .008, 5), '#f7c948'))
        for j in range(5): a = j*2*np.pi/5+i; d = V(.42, np.sin(a), np.cos(a)); out.append(blade(at, d, V(1, 0, 0)-d*.3, .082, .52, reds[i % 2], heart=0, droop=.30))
    for z0, z1 in ((-.45, .10), (-.05, .42)): out.append(solid(pipe(curve([(.02, .10, z0), (.09, .02, z0*.6), (.09, -.18, z1*.5), (.07, -.34, z1*.4)], 4), .010, 5), '#6b5138'))
    done('hibiscus', out, -9, 1)
