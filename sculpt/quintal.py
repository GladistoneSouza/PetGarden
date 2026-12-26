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
def ground_shade(m, high, low=.62):
    v, n, c, f = m; return v, n, np.c_[c[:, :3]*(low+(1-low)*smooth(0, high, v[:, 1]))[:, None], c[:, 3:]], f

# ------------------------------------------------------------------ carro
WHEELS = (1.150, -1.180)
def carro():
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
    v, n, c, f = s.mesh((-.98, .10, -1.98), (.98, 1.50, 1.98), .057)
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
    line(lambda P, N: dist_poly(xz(P), hood), lambda P: np.maximum(.62-P[:, 1], .90-P[:, 2]))
    hatch = [(-.690, 1.05), (-.665, .930), (-.560, .575), (.560, .575), (.665, .930), (.690, 1.05)]
    line(lambda P, N: dist_poly(P[:, :2], hatch), lambda P: np.maximum(P[:, 2]+1.45, P[:, 1]-.945))
    for z in (-.200, -.860): do(lambda P, N, z=z: np.maximum(round_poly([(z-.075, .800), (z+.075, .800), (z+.075, .842), (z-.075, .842)], .018)(zy(P)), .5-ax(P)), '#33353c', .45)
    # Lataria: prata, mais clara em cima e mais arroxeada embaixo, como o resto do jogo.
    v, n, c, f = tint(m, '#ffffff', .72)
    up = (.55*smooth(-.3, .95, n[:, 1])+.45*smooth(.30, 1.25, v[:, 1]))[:, None]
    c[:, :3] *= rgb('#767a90')*(1-up)+rgb('#b0bac6')*up; out.append((v, n, c, f))
    out += [roda(), espelho(), forro(lambda y, z: half(y, z)+flare(y, z))]
    m = join(out); x, y, z = np.abs(m[0]).max(0); print(f'   carro: meia largura {x:.3f}, altura {m[0][:, 1].max():.3f}, meio comprimento {z:.3f}')
    OUT['car'] = ground_shade(m, .34, .60)+({},)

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
