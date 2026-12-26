"""Escultor das criaturas: formas somadas suavemente viram malhas lisas e pintadas.

Uso:  python3 sculpt.py saida/          (precisa de numpy, scipy e scikit-image)
      godot --headless --path .. --script <pasta>/bake.gd -- saida/
Cada parte sai nas coordenadas do próprio pivô de animação (veja pet_model.gd).
"""
import json, sys
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

def rgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)])/255.0
def V(*a): return np.array(a, float)
def unit(v): v = np.asarray(v, float); return v/np.linalg.norm(v)
def smooth(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)

def rot(x=0, y=0, z=0):
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return (np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
            @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]))

class Sculpt:
    ink = (.55, .72, .50)          # quanto cada canal escurece nas dobras
    def __init__(self): self.shapes, self.paints, self.bumps = [], [], []
    def blob(self, c, r, col, k=.08, R=None):
        c, r = np.array(c, float), np.array(r, float)
        def f(P):
            q = P-c
            if R is not None: q = q @ R
            a = np.linalg.norm(q/r, axis=1); b = np.linalg.norm(q/r**2, axis=1)
            return a*(a-1)/np.maximum(b, 1e-6)
        self.shapes.append((f, rgb(col), k)); return self
    def limb(self, pts, rad, col, k=.06, cols=None):
        pts = [np.array(p, float) for p in pts]
        for i in range(len(pts)-1):
            a, b, r1, r2 = pts[i], pts[i+1], rad[i], rad[i+1]
            def f(P, a=a, b=b, r1=r1, r2=r2):
                ab = b-a; t = np.clip(((P-a)@ab)/(ab@ab), 0, 1)
                return np.linalg.norm(P-(a+t[:, None]*ab), axis=1)-(r1+(r2-r1)*t)
            self.shapes.append((f, rgb(cols[i] if cols else col), k if i == 0 else min(k, .04)))
        return self
    def leaf(self, base, tip, w, th, face, col, k=.025, cup=0.0):
        """Folha pontuda de base a tip; face aponta para onde ela 'olha'."""
        base, tip = np.array(base, float), np.array(tip, float)
        L = np.linalg.norm(tip-base); y = (tip-base)/L
        z = unit(np.array(face, float)-y*np.dot(face, y)); x = np.cross(y, z)
        def f(P):
            q = P-base; u, t, s = q@x, (q@y)/L, q@z
            tt = np.clip(t, .001, .999)
            prof = (tt**.55)*((1-tt)**.75)*1.95
            ww, hh = np.maximum(w*prof, .004), np.maximum(th*(.35+.65*prof), .004)
            s = s-cup*(u/w)**2*w + .10*L*np.sin(tt*3.14)*(cup > 0)
            g = (np.sqrt((u/ww)**2+(s/hh)**2)-1)*np.minimum(ww, hh)
            return np.maximum(g, np.maximum(-t, t-1)*L)
        self.shapes.append((f, rgb(col), k)); return self
    def paint(self, mask, col, amount=1.0): self.paints.append((mask, rgb(col), amount)); return self
    def scales(self, step, depth, mask, seed=1):
        rs = np.random.RandomState(seed); g = np.arange(-1.6, 1.6, step)
        G = np.stack(np.meshgrid(g, g, g, indexing='ij'), -1).reshape(-1, 3)+rs.uniform(-.28, .28, (len(g)**3, 3))*step
        tree = cKDTree(G)
        self.bumps.append(lambda P: depth*np.clip(1-tree.query(P)[0]/(step*.62), 0, 1)**.7*mask(P)); return self
    def groove(self, fn): self.bumps.append(fn); return self
    def eval(self, P, want=False):
        d = col = None
        for f, c, k in self.shapes:
            e = f(P)
            if d is None:
                d = e; col = np.repeat(c[None], len(P), 0) if want else None; continue
            h = np.clip(.5+.5*(d-e)/k, 0, 1)
            d = d*(1-h)+e*h-k*h*(1-h)
            if want: h2 = np.clip(.5+.5*(d*0+(h-.5)*2.2), 0, 1); col = col*(1-h2[:, None])+c*h2[:, None]
        for b in self.bumps:
            near = np.abs(d) < .12
            if near.any(): d = d.copy(); d[near] -= b(P[near])
        return (d, col) if want else d
    def normal(self, P, e=.006):
        g = np.stack([self.eval(P+e*np.eye(3)[i])-self.eval(P-e*np.eye(3)[i]) for i in range(3)], 1)
        return g/np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    def surface(self, a, b):
        """Primeiro ponto da superfície indo de a até b."""
        t = np.linspace(0, 1, 600)[:, None]; P = np.array(a)*(1-t)+np.array(b)*t
        i = np.argmax(self.eval(P) < 0); return P[i]
    def air(self, P): return self.eval(P)      # folga em volta, para a sombra das dobras
    def field(self, ax):
        G = np.stack(np.meshgrid(*ax, indexing='ij'), -1); P = G.reshape(-1, 3)
        return np.concatenate([self.eval(P[i:i+200000]) for i in range(0, len(P), 200000)]).reshape(G.shape[:3])
    def mesh(self, lo, hi, step):
        d = self.field([np.arange(l, h+step, step) for l, h in zip(lo, hi)])
        v, f, _, _ = marching_cubes(d, 0, spacing=(step,)*3); v = v+np.array(lo)
        n = self.normal(v); v = v-n*np.clip(self.eval(v), -step, step)[:, None]
        n = self.normal(v); _, c = self.eval(v, True)
        for m, col, am in self.paints:
            w = np.clip(m(v, n)*am, 0, 1)[:, None]; c = c*(1-w)+col*w
        ao = np.ones(len(v))
        for h, s in ((.05, .5), (.12, .35), (.24, .2)):
            ao -= s*np.clip(1-self.air(v+n*h)/h, 0, 1)
        ao = np.clip(ao, .35, 1)[:, None]
        # Sombra levemente quente/arroxeada, em vez de cinza.
        c = c*(1-(1-ao)*np.array(self.ink))
        a, b, e = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
        if np.mean(np.sum(np.cross(b-a, e-a)*n[f[:, 0]], 1)) > 0: f = f[:, ::-1]   # Godot: horário
        return v, n, np.clip(c, 0, 1), f

OUT = {}
def part(name, s, lo, hi, step, **meta):
    v, n, c, f = s.mesh(lo, hi, step)
    OUT[name] = (v, n, c, f, meta); print(f'{name:14s} {len(v):6d} v {len(f):6d} t')

def cheeks(s, x, y, z, col, r=.12, am=.75):
    for k in (-1, 1): s.paint(lambda P, N, k=k: np.exp(-(np.linalg.norm((P-V(k*x, y, z))*V(1, 1.35, .8), axis=1)/r)**3), col, am)
def dots(s, pts, r, col):
    for p in pts: s.paint(lambda P, N, p=np.array(p, float): smooth(r, r*.7, np.linalg.norm(P-p, axis=1)), col)

# ------------------------------------------------------------------ runas e desenhos finos
# Fitas coladas na superfície: nítidas em qualquer resolução da malha. As runas saem
# em peças próprias (<peça>_rune), com material que brilha separado da pele.
def front(u, v): return (u, v, 1.6), (u, v, -.25)
def top(u, v): return (u, 1.6, v), (u, -.3, v)
def side(k): return lambda u, v: ((k*1.7, v, u), (0, v, u))
def around(cx, cz, r):
    def f(u, v): a = u/r; return (cx+2*np.sin(a), v, cz+2*np.cos(a)), (cx, v, cz)
    return f

def project(s, view, uv, lift):
    A, B = (np.array(x, float) for x in zip(*[view(*p) for p in uv]))
    n = 140; t = np.linspace(0, 1, n)[None, :, None]
    P = A[:, None]*(1-t)+B[:, None]*t
    inside = s.eval(P.reshape(-1, 3)).reshape(len(A), n) < 0
    ok = inside.any(1); i = np.maximum(inside.argmax(1), 1)
    lo, hi = (i-1)/(n-1), i/(n-1)
    for _ in range(9):
        m = (lo+hi)/2; d = s.eval(A+(B-A)*m[:, None]); hi = np.where(d < 0, m, hi); lo = np.where(d < 0, lo, m)
    Q = A+(B-A)*hi[:, None]; N = s.normal(Q)
    return Q+N*np.broadcast_to(lift, len(Q))[:, None], N, ok

def curve(pts, n=7):
    p = np.array(pts, float); p = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); out = []
    for i in range(1, len(p)-2):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5*(2*p[i]+(p[i+1]-p[i-1])*t+(2*p[i-1]-5*p[i]+4*p[i+1]-p[i+2])*t*t+(3*p[i]-p[i-1]-3*p[i+1]+p[i+2])*t**3))
    return np.array(out+[p[-2]])

def ribbon(s, view, pts, w=.016, col='#ffffff', lift=.006, taper=True, step=.018):
    p = np.array(pts, float); closed = np.allclose(p[0], p[-1]); q = []
    for a, b in zip(p[:-1], p[1:]):
        k = max(1, int(np.ceil(np.linalg.norm(b-a)/step))); q += [a+(b-a)*i/k for i in range(k)]
    q = np.array(q+[p[-1]]); d = np.diff(q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True)
    din = np.vstack([d[-1] if closed else d[0], d]); dout = np.vstack([d, d[0] if closed else d[-1]])
    n1 = np.c_[-din[:, 1], din[:, 0]]; n2 = np.c_[-dout[:, 1], dout[:, 0]]; m = n1+n2
    m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), .3)
    m /= np.maximum(np.sum(m*n1, 1, keepdims=True), .45)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    ww = np.full(len(q), w)
    if taper and not closed: ww = w*np.clip(np.minimum(L, L[-1]-L)/(w*3.2)+.12, 0, 1)
    uv = np.concatenate([q+m*ww[:, None], q, q-m*ww[:, None]]); c = len(q)
    v, n, ok = project(s, view, uv, np.repeat([lift*.4, lift, lift*.4], c)); f = []
    for i in range(c-1):
        for r in (0, 1): a = r*c+i; f += [(a, a+1, a+c), (a+1, a+c+1, a+c)]
    return finish(v, n, np.repeat(rgb(col)[None], len(v), 0), np.array(f), ok)

def patch(s, view, x0, x1, up, low, col, lift=.007, nx=26, ny=7):
    """Preenche a área entre duas curvas: boca aberta, língua, dentes, narinas."""
    uv = [(x, low(x)+(up(x)-low(x))*j/ny) for x in np.linspace(x0, x1, nx) for j in range(ny+1)]
    v, n, ok = project(s, view, uv, lift); f = []
    for i in range(nx-1):
        for j in range(ny): a = i*(ny+1)+j; f += [(a, a+1, a+ny+1), (a+1, a+ny+2, a+ny+1)]
    return finish(v, n, np.repeat(rgb(col)[None], len(v), 0), np.array(f), ok)
def oval(s, x, y, rx, ry, col, lift=.007, view=front):
    h = lambda k: lambda u: y+k*ry*np.sqrt(max(0, 1-((u-x)/rx)**2))
    return patch(s, view, x-rx, x+rx, h(1), h(-1), col, lift, 12, 4)
def fang(s, x, y, w, l, lift=.014): return patch(s, front, x-w, x+w, lambda u: y, lambda u: y-l*(1-abs(u-x)/w), '#fffaf0', lift, 9, 3)

def finish(v, n, c, f, ok):
    f = f[ok[f].all(1)]; a, b, e = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    out = np.sum(np.cross(b-a, e-a)*n[f[:, 0]], 1) > 0
    f[out] = f[out][:, ::-1]; return v, n, c, f
def sheet(name, pieces, **meta):
    V_, N, C, F, k = [], [], [], [], 0
    for v, n, c, f in pieces: V_.append(v); N.append(n); C.append(c); F.append(f+k); k += len(v)
    OUT[name] = (np.concatenate(V_), np.concatenate(N), np.concatenate(C), np.concatenate(F), meta)
def both(pts): return [[(k*x, y) for x, y in pts] for k in (1, -1)]
def diamond(x, y, a, b): return [(x, y+b), (x+a, y), (x, y-b), (x-a, y), (x, y+b)]

def eyes(head, x, y, line, r=(.20, .18), am=.55):
    p = head.surface((x, y, 1.2), (x, y, 0)); n = head.normal(p[None])[0]
    for s in (1, -1):
        head.paint(lambda P, N, e=p*V(s, 1, 1): np.exp(-(np.linalg.norm((P-e)/V(r[0], r[1], .24), axis=1))**4), line, am)
    return dict(eye=p.tolist(), eye_normal=n.tolist())
def plates(s, points, width, depth, mask):
    """Placas encaixadas: sulco nas divisas entre pontos vizinhos."""
    tree = cKDTree(np.array(points, float))
    def f(P):
        d = tree.query(P, k=2)[0]; e = d[:, 1]-d[:, 0]
        return -depth*smooth(width, 0, e)*mask(P)
    return s.groove(f)
def spikes(s, items, col, tip, w=.085, th=.07):
    """Espinhos do dorso, com a ponta de outra cor."""
    for b, t in items:
        b, t = np.array(b, float), np.array(t, float); s.leaf(b, t, w, th, (1, 0, 0), col, .03)
        L = np.linalg.norm(t-b)
        s.paint(lambda P, N, t=t, L=L: smooth(L*.62, L*.18, np.linalg.norm(P-t, axis=1)), tip)

# ================================================================== FILHOTES
def face(prefix, head, eye_x, eye_y, mouth_y, line, width=.085, dip=.030, nose=True):
    """Âncoras dos olhos, contorno sombreado e a boquinha acompanhando a superfície."""
    meta = {}
    p = head.surface((eye_x, eye_y, 1.2), (eye_x, eye_y, 0)); n = head.normal(p[None])[0]
    meta['eye'] = p.tolist(); meta['eye_normal'] = n.tolist()
    for s in (1, -1):
        e = p*V(s, 1, 1)
        head.paint(lambda P, N, e=e: .55*np.exp(-(np.linalg.norm((P-e)*V(1, .85, .8), axis=1)/.215)**4), line)
    m = Sculpt(); xs = np.linspace(-1, 1, 13)
    ys = mouth_y-dip*(1-(2*np.abs(xs)-1)**2)       # boquinha de gato
    pts = [head.surface((x*width, y, 1.3), (x*width, y, 0))+V(0, 0, .002) for x, y in zip(xs, ys)]
    m.limb(pts, [.0095+.004*(1-abs(x)) for x in xs], line, .01)
    if nose:
        for s in (-1, 1):
            q = head.surface((s*.042, mouth_y+.085, 1.3), (s*.042, mouth_y+.085, 0)); m.blob(q, (.016, .012, .010), line, .005)
    P = np.array(pts)
    lo = np.minimum(P.min(0), q if nose else P.min(0))-.09; hi = np.maximum(P.max(0), q if nose else P.max(0))+.09
    part(prefix+'_mouth', m, lo, hi, .0075)
    return meta


# ------------------------------------------------------------------ filhote: Mochi
def filhote_mochi():
    lilac, cool, pale, crest, line = '#b48be0', '#7d86d6', '#efe2fb', '#cda4f2', '#5d3b83'
    b = Sculpt()
    b.blob((0, .46, -.22), (.62, .37, .72), lilac, .1).blob((0, .60, -.30), (.50, .34, .55), lilac, .12)
    b.blob((0, .40, .28), (.40, .28, .34), lilac, .16).limb([(0, .48, .30), (0, .62, .56)], [.27, .25], lilac, .14)
    for s in (-1, 1): b.blob((s*.46, .34, .30), (.20, .16, .22), lilac, .12).blob((s*.40, .30, -.68), (.20, .15, .22), lilac, .12)
    b.scales(.135, .030, lambda P: smooth(.36, .52, P[:, 1])*smooth(.52, .25, P[:, 2]))
    b.paint(lambda P, N: smooth(.15, -.85, P[:, 2])*.9, cool)
    b.paint(lambda P, N: smooth(.34, .20, P[:, 1])*smooth(.35, -.2, N[:, 1]), pale)
    b.paint(lambda P, N: smooth(.62, .92, P[:, 1])*smooth(.3, .9, N[:, 1])*.5, '#d9c4f7')
    part('spore0_body', b, (-.85, -.02, -1.1), (.85, 1.25, .95), .026)
    h = Sculpt()
    h.blob((0, .12, .06), (.56, .47, .50), lilac, .1).blob((0, -.09, .34), (.31, .20, .25), crest, .16)
    for s in (-1, 1): h.blob((s*.30, -.07, .22), (.24, .21, .24), lilac, .14)
    for row, (n, y, z, L, back) in enumerate([(4, .54, .16, .30, .75), (5, .50, -.06, .38, 1.05), (6, .34, -.26, .44, 1.5)]):
        for i in range(n):
            f = (i-(n-1)/2)/((n-1)/2); a = f*1.02
            base = V(np.sin(a)*(.38+.07*row), y-.17*abs(f)**2-.10, z-.05*abs(f))
            d = unit(V(np.sin(a)*.95, 1.0-.35*row*.6, -back*.75))
            h.leaf(base, base+d*L*(1-.22*abs(f)), .19, .075, (0, .6, 1), crest if (i+row) % 2 else '#bd92ea', .02, .2)
    h.paint(lambda P, N: smooth(.15, -.45, P[:, 2])*.55, cool)
    h.paint(lambda P, N: smooth(.02, -.18, P[:, 1])*smooth(.12, .40, P[:, 2]), pale, .8)
    cheeks(h, .37, -.11, .42, '#ff8fc4'); dots(h, [(s*x, y, z) for s in (-1, 1) for x, y, z in ((.12, .36, .47), (.20, .40, .42), (.04, .41, .47))], .026, '#fff0ff')
    m = face('spore0', h, .285, .08, -.105, line)
    part('spore0_head', h, (-.90, -.42, -1.0), (.90, 1.10, .78), .024, **m)
    a = Sculpt()
    a.limb([(-.04, .02, 0), (.20, -.03, .05), (.44, -.08, .0), (.70, -.13, -.18), (.90, -.17, -.40)], [.16, .165, .15, .115, .05], lilac, .06)
    a.blob((.46, -.10, -.08), (.36, .085, .22), lilac, .10, rot(y=.62))
    a.scales(.10, .020, lambda P: smooth(-.10, -.02, P[:, 1])*smooth(.12, .3, P[:, 0]), 3)
    a.paint(lambda P, N: smooth(.25, .95, P[:, 0]), cool); a.paint(lambda P, N: smooth(-.1, -.75, N[:, 1]), pale)
    part('spore0_arm', a, (-.24, -.34, -.60), (1.05, .24, .32), .022)
    l = Sculpt(); l.limb([(-.02, .02, .02), (.14, -.05, -.08), (.30, -.10, -.28), (.40, -.13, -.44)], [.15, .15, .125, .06], cool, .06)
    l.blob((.24, -.10, -.22), (.17, .07, .24), cool, .08, rot(y=-.55)); l.paint(lambda P, N: smooth(-.1, -.75, N[:, 1]), pale)
    part('spore0_leg', l, (-.22, -.30, -.60), (.56, .22, .24), .022)
    t = Sculpt(); t.limb([(0, .02, .12), (0, .02, -.10), (0, .05, -.30), (0, .12, -.46)], [.19, .15, .10, .045], cool, .06)
    part('spore0_tail', t, (-.26, -.24, -.60), (.26, .28, .36), .022)
    # Casco novo: baixo, redondo, placas rasas e ainda sem cogumelos crescidos.
    c = Sculpt(); C = V(0, .60, -.30); R = V(.60, .47, .66)
    def dome(P):
        q = (P-C)/R; a = np.linalg.norm(q, axis=1); d = a*(a-1)/np.maximum(np.linalg.norm(q/R, axis=1), 1e-6)
        return np.maximum(d, .56-P[:, 1])
    raw(c, dome, '#e8609c')
    pts = [C+V(0, R[1], 0)]+[C+R*V(np.sin(a)*.66, .75, np.cos(a)*.66) for a in np.arange(6)*np.pi/3]
    plates(c, pts, .10, .022, lambda P: smooth(.62, .70, P[:, 1]))
    for i in range(14):
        a = i/14*2*np.pi; c.blob(C+V(np.sin(a)*R[0]*1.02, -.02, np.cos(a)*R[2]*1.02), (.125, .070, .125), '#ffeccb', .03, rot(y=a))
    for p, r in zip(pts, (.13, .10, .085, .10, .085, .10, .085)): c.paint(lambda P, N, p=p, r=r: smooth(r, r*.75, np.linalg.norm(P-p, axis=1)), '#ffeccb')
    part('spore0_shell', c, (-.86, .48, -1.14), (.86, 1.16, .54), .024)

# ------------------------------------------------------------------ filhote: Brasa
def filhote_brasa():
    body, deep, pale, horn, line = '#ff8a4c', '#c93a3f', '#ffe3ae', '#6b3a4c', '#7a2a2a'
    b = Sculpt()
    b.blob((0, .50, -.12), (.41, .36, .44), body, .1).blob((0, .60, .10), (.34, .36, .31), body, .14)
    b.limb([(0, .72, .08), (0, .96, .20)], [.25, .23], body, .12)
    for s in (-1, 1): b.blob((s*.24, .40, -.34), (.21, .23, .23), body, .1).blob((s*.24, .46, .22), (.17, .20, .18), body, .1)
    for i, (y, z) in enumerate([(.90, -.12), (.83, -.30), (.72, -.45), (.58, -.55)]):
        b.leaf((0, y-.08, z+.06), (0, y+.17-.02*i, z-.16), .085, .07, (1, 0, 0), deep, .03)
    b.groove(lambda P: .016*np.cos(P[:, 1]*48)*smooth(.24, .10, np.abs(P[:, 0]))*smooth(.12, .26, P[:, 2])*.7)
    b.scales(.10, .014, lambda P: smooth(.10, -.15, P[:, 2])*smooth(.35, .5, P[:, 1]), 5)
    b.paint(lambda P, N: smooth(.05, -.55, P[:, 2])*.55, deep)
    b.paint(lambda P, N: smooth(.31, .14, np.sqrt(P[:, 0]**2+((P[:, 1]-.52)*.35)**2))*smooth(.02, .24, P[:, 2]), '#ffd79a')
    part('ember0_body', b, (-.56, .04, -.82), (.56, 1.24, .56), .023)
    h = Sculpt()
    h.blob((0, .08, .02), (.57, .46, .48), body, .1).blob((0, -.12, .36), (.29, .18, .24), body, .15)
    for s in (-1, 1):
        h.blob((s*.32, -.08, .20), (.23, .20, .23), body, .13)
        h.blob((s*.27, .30, .36), (.15, .05, .08), body, .07, rot(z=s*.30))
        h.limb([(s*.27, .40, -.10), (s*.37, .60, -.16), (s*.43, .77, -.28), (s*.41, .90, -.44)], [.105, .085, .058, .015], horn, .03, [horn, '#8a5160', '#e8b48a'])
        h.leaf((s*.46, .10, -.06), (s*.90, .26, -.24), .15, .035, (0, .1, 1), deep, .04, .2)
        h.leaf((s*.46, -.02, -.06), (s*.80, -.04, -.22), .11, .03, (0, .1, 1), '#e2524a', .04, .2)
    for i, (y, z) in enumerate([(.50, .10), (.50, -.10), (.40, -.30), (.20, -.42)]):
        h.leaf((0, y-.08, z+.05), (0, y+.18*np.cos(i*.45), z-.10-.10*i), .085, .07, (1, 0, 0), deep, .03)
    h.paint(lambda P, N: smooth(.15, -.40, P[:, 2])*.40*(P[:, 1] < .5), deep)
    h.paint(lambda P, N: smooth(-.02, -.16, P[:, 1])*smooth(.10, .36, P[:, 2]), pale, .9)
    h.paint(lambda P, N: smooth(.26, .40, P[:, 1])*smooth(.10, .30, P[:, 2])*smooth(.22, .05, np.abs(P[:, 0])), '#ffb26b', .8)
    cheeks(h, .39, -.10, .38, '#ff5a5a')
    m = face('ember0', h, .285, .05, -.135, line, .10, .028)
    part('ember0_head', h, (-1.0, -.40, -.92), (1.0, 1.0, .70), .024, **m)
    l = Sculpt()
    l.limb([(0, .03, -.02), (.02, -.14, .0), (.02, -.25, .03)], [.155, .135, .125], body, .05).blob((.02, -.27, .08), (.145, .075, .17), body, .06)
    for t in (-1, 0, 1): l.blob((.02+t*.085, -.285, .20), (.052, .050, .065), body, .025).limb([(.02+t*.088, -.285, .245), (.02+t*.092, -.31, .295)], [.028, .008], '#4a2b33', .008)
    l.paint(lambda P, N: smooth(-.10, -.30, P[:, 1])*.45, deep)
    part('ember0_leg', l, (-.24, -.40, -.24), (.28, .24, .38), .018)
    t = Sculpt(); t.limb([(0, .02, .14), (0, -.03, -.10), (0, .02, -.32), (0, .17, -.52), (0, .38, -.63), (0, .54, -.66)], [.21, .18, .14, .105, .075, .045], body, .06)
    for i, (y, z) in enumerate([(.17, -.12), (.18, -.32), (.30, -.50)]): t.leaf((0, y-.08, z+.05), (0, y+.12, z-.02-.02*i), .06, .05, (1, 0, 0), deep, .02)
    t.paint(lambda P, N: smooth(-.2, -.62, P[:, 2])*.7, deep); t.paint(lambda P, N: smooth(-.2, -.8, N[:, 1])*.8, pale)
    part('ember0_tail', t, (-.28, -.28, -.80), (.28, .64, .40), .021)

# ------------------------------------------------------------------ filhote: Musgo
def filhote_musgo():
    body, deep, pale, bark, line = '#9ed06a', '#3f9a58', '#f7f3c4', '#7a5a42', '#3d5a2c'
    leafs = ['#5db45c', '#79c45f', '#48a35c']
    b = Sculpt()
    b.blob((0, .48, -.12), (.40, .34, .45), body, .1).blob((0, .55, .12), (.32, .33, .29), body, .14).limb([(0, .68, .08), (0, .92, .18)], [.24, .22], body, .12)
    for s in (-1, 1): b.blob((s*.23, .40, -.34), (.20, .22, .23), body, .1)
    for row, (z, y, n, L) in enumerate([(-.50, .52, 5, .24), (-.32, .70, 5, .27), (-.12, .80, 5, .27)]):
        for i in range(n):
            f = (i-(n-1)/2)/((n-1)/2); a = f*1.25
            base = V(np.sin(a)*.36, y-.26*(1-np.cos(a))-.03, z+.10); out = unit(V(np.sin(a), np.cos(a), -.25))
            b.leaf(base+out*.025, base+unit(out*.75+V(0, -.05, -1))*L*1.25, .14, .045, out, leafs[(i+row) % 3], .012, .1)
    for row, (n, y, L) in enumerate([(13, .66, .25), (12, .77, .24)]):
        for i in range(n):
            a = (i+.5*row)/n*2*np.pi; out = V(np.sin(a), 0, np.cos(a))
            base = V(0, y, .15)+out*V(.20, 0, .19)
            b.leaf(base+out*.02, base+unit(out*1.0+V(0, -.95, 0))*L*1.15, .10, .042, out+V(0, .4, 0), leafs[(i+row) % 3] if row == 0 else ['#cfe98d', '#b9df7c'][i % 2], .010, .1)
    b.paint(lambda P, N: smooth(.60, .45, P[:, 1])*smooth(.12, .26, P[:, 2])*smooth(.26, .18, np.abs(P[:, 0])), pale)
    b.paint(lambda P, N: smooth(.1, -.5, P[:, 2])*.35, deep)
    part('moss0_body', b, (-.70, .04, -1.0), (.70, 1.18, .70), .0215)
    h = Sculpt()
    h.blob((0, .08, .02), (.55, .45, .47), body, .1).blob((0, -.12, .34), (.27, .17, .23), pale, .14)
    for s in (-1, 1):
        h.blob((s*.31, -.08, .20), (.23, .20, .23), body, .13)
        h.limb([(s*.13, .45, -.06), (s*.19, .66, -.10), (s*.30, .80, -.12)], [.042, .034, .018], bark, .02).limb([(s*.18, .62, -.09), (s*.09, .76, -.07)], [.028, .014], bark, .015)
        h.leaf((s*.30, .78, -.12), (s*.45, .90, -.10), .055, .02, (0, .3, 1), '#8ad46a', .01)
        for j, (y, z, L) in enumerate([(-.02, .10, .24), (-.16, .10, .25), (-.27, .12, .20), (.12, .02, .20)]):
            h.leaf((s*.46, y, z), (s*(.52+L*.95), y-L*.55, z-.08), .10, .045, (s*.4, .3, 1), leafs[j % 3], .012, .1)
    for i, x in enumerate((-.20, -.07, .07, .20)):
        h.leaf((x*.8, .55, .12), (x*1.55, .36, .56-.05*abs(i-1.5)), .115, .05, (0, .8, .6), leafs[i % 3], .010, .1)
    h.paint(lambda P, N: smooth(.1, -.40, P[:, 2])*.40*(P[:, 1] < .5), deep)
    h.paint(lambda P, N: smooth(.06, -.12, P[:, 1])*smooth(.12, .36, P[:, 2])*smooth(.40, .28, np.abs(P[:, 0])), pale, .9)
    cheeks(h, .38, -.10, .37, '#ff9d7a'); dots(h, [(s*x, y, .47) for s in (-1, 1) for x, y in ((.30, -.13), (.35, -.10), (.33, -.16))], .016, '#8a6a3a')
    m = face('moss0', h, .28, .05, -.125, line, .08, .026)
    part('moss0_head', h, (-.82, -.54, -.62), (.82, 1.0, .72), .0235, **m)
    e = Sculpt(); e.leaf((0, -.06, 0), (0, .86, -.02), .23, .055, (0, 0, 1), '#58b05f', .03, .22)
    e.leaf((0, .02, .035), (0, .70, .045), .14, .035, (0, 0, 1), '#d6f2a0', .02, .1)
    e.paint(lambda P, N: smooth(.014, .006, np.abs(P[:, 0]))*(N[:, 2] > .2), '#6fb95c')
    e.paint(lambda P, N: smooth(.62, .86, P[:, 1])*.7, '#ffd98a')
    part('moss0_ear', e, (-.32, -.12, -.20), (.32, .92, .24), .0185)
    l = Sculpt(); l.limb([(0, .03, -.02), (.02, -.14, .0), (.02, -.25, .02)], [.15, .13, .125], body, .05).blob((.02, -.27, .07), (.14, .075, .16), bark, .06)
    for t in (-1, 0, 1): l.blob((.02+t*.082, -.285, .19), (.052, .050, .062), bark, .025)
    l.paint(lambda P, N: smooth(-.12, -.22, P[:, 1]+.015*np.sin(P[:, 0]*60)), bark)
    part('moss0_leg', l, (-.24, -.40, -.24), (.28, .24, .34), .018)
    t = Sculpt(); t.limb([(0, .02, .12), (0, .04, -.12), (0, .14, -.30)], [.15, .12, .08], body, .05)
    for i, (a, L) in enumerate([(-.75, .42), (.75, .42), (-.38, .54), (.38, .54), (0, .62)]):
        base = V(0, .12, -.27); t.leaf(base, base+unit(V(np.sin(a)*.8, .95, -.55))*L, .13, .035, (0, .5, -1), leafs[i % 3], .02, .2)
    part('moss0_tail', t, (-.42, -.18, -.72), (.42, .78, .30), .021)

# ------------------------------------------------------------------ filhote: Foxy
class Frost(Sculpt): ink = (.80, .60, .22)
def filhote_foxy():
    """Bola de neve com orelhas: corpo compacto guarda calor."""
    fur, shade, ice, line = '#c9d4eb', '#98afe0', '#8fc0f5', '#26365e'
    b = Frost()
    b.blob((0, .48, -.12), (.40, .35, .43), fur, .1).blob((0, .58, .10), (.34, .34, .31), fur, .14).limb([(0, .70, .08), (0, .94, .18)], [.25, .23], fur, .12)
    for s in (-1, 1): b.blob((s*.24, .40, -.32), (.21, .23, .23), fur, .1)
    for row, (y, n) in enumerate([(.62, 5), (.76, 7)]):
        for i in range(n):
            f = (i-(n-1)/2)/((n-1)/2); a = f*1.05; out = V(np.sin(a), 0, np.cos(a)); base = V(0, y+.05, .10)+out*V(.24, 0, .25); b.leaf(base, base+unit(out*.75+V(0, -1, 0))*.24, .13, .075, out, fur, .035, .1)
    b.paint(lambda P, N: smooth(.45, .10, P[:, 1])*.4, shade)
    part('frost0_body', b, (-.58, .04, -.72), (.58, 1.22, .66), .024)
    h = Frost(); h.blob((0, .08, .02), (.56, .45, .48), fur, .1).blob((0, -.12, .36), (.22, .15, .22), fur, .14).blob((0, -.065, .575), (.040, .030, .028), line, .012)
    for s in (-1, 1):
        h.blob((s*.31, -.08, .20), (.23, .20, .23), fur, .13)
        for y, X, Y in ((-.02, .70, -.06), (-.14, .66, -.24)): h.leaf((s*.42, y, .08), (s*X, Y, .0), .12, .06, (s*.4, .2, 1), fur, .035, .1)
        h.limb([(s*.13, .46, .06), (s*.16, .58, .03)], [.050, .020], ice, .012)
    for x, L in ((-.06, .13), (.02, .18), (.08, .12)): h.leaf((x, .46, .14), (x*2, .46+L, .14), .06, .045, (0, .2, 1), fur, .02)
    h.paint(lambda P, N: smooth(.05, -.4, P[:, 2])*.35*(P[:, 1] < .5), shade); cheeks(h, .38, -.10, .38, '#ff9fc0', .10, .55)
    m = face('frost0', h, .285, .05, -.150, line, .07, .022, False)
    part('frost0_head', h, (-.78, -.42, -.56), (.78, .74, .72), .024, **m)
    e = Frost(); e.leaf((0, -.14, 0), (0, .46, -.02), .22, .075, (0, 0, 1), fur, .03, .3).leaf((0, -.05, .055), (0, .33, .050), .13, .035, (0, 0, 1), '#8ea6dc', .02, .2)
    part('frost0_ear', e, (-.28, -.20, -.18), (.28, .52, .24), .019)
    l = Frost(); l.limb([(0, .03, -.02), (.01, -.14, .0), (.01, -.25, .02)], [.150, .130, .125], fur, .05).blob((.01, -.275, .07), (.155, .070, .165), fur, .06)
    for t in (-1, 0, 1): l.blob((.01+t*.090, -.285, .19), (.056, .050, .060), fur, .022)
    l.paint(lambda P, N: smooth(-.10, -.30, P[:, 1])*.45, shade); part('frost0_leg', l, (-.24, -.40, -.22), (.28, .24, .32), .019)
    t = Frost(); t.limb([(0, .02, .10), (0, .03, -.16), (0, .18, -.40), (0, .42, -.46), (0, .60, -.36)], [.12, .17, .21, .15, .04], fur, .06)
    for x, y, z in ((-.10, .66, -.52), (.10, .62, -.58), (0, .50, -.70)): t.leaf((x*.6, .28, -.44), (x, y, z), .14, .09, (1, 0, 0), fur, .05)
    t.paint(lambda P, N: smooth(.35, .62, P[:, 1])*.6, shade); part('frost0_tail', t, (-.30, -.24, -.78), (.30, .74, .28), .023)

# ================================================================== ADOLESCENTES
# ------------------------------------------------------------------ Mochi: tartaruga dracônica das águas
def mochi():
    lilac, cool, pale, crest, line = '#ab86e6', '#8a78dc', '#f3e6f4', '#c79bf0', '#4a2d78'
    b = Sculpt()
    b.blob((0, .44, -.24), (.60, .34, .70), lilac, .1).blob((0, .40, .28), (.40, .29, .34), lilac, .16).limb([(0, .46, .30), (0, .62, .56)], [.28, .25], lilac, .14)
    for s in (-1, 1): b.blob((s*.46, .34, .30), (.20, .16, .22), lilac, .12).blob((s*.40, .30, -.68), (.20, .15, .22), lilac, .12)
    b.groove(lambda P: -.012*smooth(.72, .97, np.cos((P[:, 1]*.8-P[:, 2]*.55)*42))*smooth(.34, .26, np.abs(P[:, 0]))*smooth(.44, .36, P[:, 1]-.25*smooth(.2, .6, P[:, 2]))*smooth(.0, .3, P[:, 2]))
    b.paint(lambda P, N: smooth(.15, -.85, P[:, 2])*.7, cool)
    b.paint(lambda P, N: np.maximum(smooth(.34, .24, P[:, 1])*smooth(.35, -.2, N[:, 1]), smooth(.31, .22, np.abs(P[:, 0]))*smooth(.30, .55, N[:, 2])*(P[:, 2] > .2)), pale)
    part('spore_body', b, (-.80, -.02, -1.1), (.80, .95, .95), .027)
    # Casco: cúpula de placas, manchas creme e borda recortada.
    c = Sculpt(); C = V(0, .52, -.30); R = V(.70, .62, .76)
    def dome(P):
        q = (P-C)/R; a = np.linalg.norm(q, axis=1); d = a*(a-1)/np.maximum(np.linalg.norm(q/R, axis=1), 1e-6)
        return np.maximum(d, .48-P[:, 1])
    raw(c, dome, '#e0307f')
    pts = [C+V(0, R[1], 0)]+[C+R*V(np.sin(a)*.62, .78, np.cos(a)*.62) for a in np.arange(6)*np.pi/3]+[C+R*V(np.sin(a)*.95, .30, np.cos(a)*.95) for a in (np.arange(12)+.5)*np.pi/6]
    plates(c, pts, .085, .036, lambda P: smooth(.56, .62, P[:, 1]))
    # Anéis de crescimento, como em casco de tartaruga: acompanham a borda de cada placa.
    tree = cKDTree(np.array(pts))
    def aneis(P):
        d = tree.query(P, k=2)[0]; e = d[:, 1]-d[:, 0]; k = e/.075
        return -.008*np.exp(-((k-np.round(k))/.20)**2)*smooth(.10, .14, e)*smooth(.60, .66, P[:, 1])
    c.groove(aneis)
    for i in range(18):
        a = i/18*2*np.pi; c.blob(C+V(np.sin(a)*R[0]*1.02, -.03, np.cos(a)*R[2]*1.02), (.135, .080, .135), '#ffeccb', .025, rot(y=a))
    c.paint(lambda P, N: smooth(.76, .58, P[:, 1])*smooth(.55, .60, P[:, 1])*.35, '#8d1f78')
    c.paint(lambda P, N: smooth(.9, 1.15, P[:, 1])*.30, '#ff6aa8')
    for p, r in ((pts[0], .15), (pts[1], .145), (pts[3], .15), (pts[5], .13), (pts[4], .10), (pts[2], .115), (pts[6], .145)):
        c.paint(lambda P, N, p=p, r=r: smooth(r, r*.80, np.linalg.norm(P-p, axis=1)), '#ffeccb'); p is pts[0] or c.blob(np.array(p)-unit((np.array(p)-C)/R**2)*.055, (r*.8, r*.8, r*.8), '#ffeccb', .05)
    part('spore_shell', c, (-.98, .36, -1.22), (.98, 1.30, .62), .024)
    ring = around(0, -.30, .72); per = 2*np.pi*.72; z = []; n = 12
    for i in range(n+1): z.append((.72*.62+(per-2*.72*.62)*i/n, .665 if i % 2 else .775))
    # Marca grande no alto: hexágono e seis raios.
    hexa = [(np.sin(a)*.235, -.30+np.cos(a)*.250) for a in np.arange(7)*np.pi/3+np.pi/6]
    raios = [[(np.sin(a)*.29, -.30+np.cos(a)*.305), (np.sin(a)*.345, -.30+np.cos(a)*.365)] for a in np.arange(6)*np.pi/3+np.pi/6]
    R_ = [ribbon(c, top, hexa, .016)]+[ribbon(c, top, r, .020) for r in raios]
    R_ += [ribbon(c, ring, z, .024)]+[ribbon(c, ring, diamond(.72*.62+(per-2*.72*.62)*i/n, .655 if i % 2 == 0 else .79, .040, .052), .014) for i in range(1, n)]
    sheet('spore_shell_rune', R_)
    h = Sculpt()
    h.blob((0, .12, .06), (.55, .47, .50), lilac, .1).blob((0, -.10, .36), (.31, .20, .24), pale, .16).blob((0, .02, .50), (.13, .09, .10), lilac, .10)
    for s in (-1, 1):
        h.blob((s*.30, -.09, .22), (.24, .20, .24), lilac, .14)
        # Galhadas de coral, de pontas arredondadas.
        if s == 1:
            g = Sculpt().limb([(.24, .42, -.04), (.33, .64, -.08), (.43, .82, -.10), (.42, 1.03, -.08)], [.118, .100, .085, .070], crest, .07)
            g.limb([(.30, .60, -.07), (.17, .80, -.12)], [.070, .056], crest, .06).limb([(.40, .78, -.10), (.60, .86, -.12), (.64, .97, -.11)], [.066, .055, .045], crest, .06)
            g.paint(lambda P, N: smooth(.55, 1.05, P[:, 1])*.5, '#e6b6fa').paint(lambda P, N: smooth(.60, .44, P[:, 1]), lilac)
            part('spore_horn', g, (.0, .28, -.30), (.78, 1.16, .12), .022)
            sheet('spore_horn_rune', [ribbon(g, front, [(.245, .50), (.325, .60), (.300, .68), (.405, .76), (.395, .87), (.435, .98)], .0145)])
        # Orelhas-barbatana.
        for (x, y, z, w) in ((.92, .20, -.14, .11), (1.0, -.05, -.16, .11), (.86, -.30, -.10, .10)): h.leaf((s*.44, -.06, .04), (s*x, y, z), w, .040, (0, .1, 1), crest, .05)
    for i, (y, z) in enumerate([(.56, -.08), (.44, -.28), (.24, -.40)]): h.leaf((0, y-.08, z+.05), (0, y+.18-.05*i, z-.14-.03*i), .09, .075, (1, 0, 0), crest, .04)
    h.paint(lambda P, N: smooth(.15, -.45, P[:, 2])*.45*(P[:, 1] < .5), cool)
    h.paint(lambda P, N: smooth(.60, 1.05, P[:, 1])*.5, '#e6b6fa')
    h.paint(lambda P, N: smooth(.56, .80, np.abs(P[:, 0]))*(P[:, 1] < .4)*.75, '#ffb9e2')
    h.paint(lambda P, N: smooth(-.03, -.17, P[:, 1])*smooth(.12, .36, P[:, 2]), pale, .9)
    cheeks(h, .39, -.09, .40, '#ff8fc4', .11, .6)
    m = eyes(h, .285, .085, line, (.19, .20), .5)
    part('spore_head', h, (-1.10, -.45, -.72), (1.10, 1.16, .80), .025, **m)
    U = lambda x: -.095-.012*np.cos(x/.15*np.pi); D = lambda x: -.095-.115*np.sqrt(max(0, 1-(x/.15)**2))
    sheet('spore_mouth', [patch(h, front, -.15, .15, U, D, '#7a2348'), patch(h, front, -.085, .085, lambda x: -.150-.4*x*x, lambda x: D(x)+.012, '#f07a86', .012, 18, 4),
        ribbon(h, front, [(x, U(x)) for x in np.linspace(-.18, .18, 25)], .0085, line, .013), fang(h, -.095, -.098, .020, .040), fang(h, .095, -.098, .020, .040)]
        +[oval(h, s*.045, .045, .013, .010, line) for s in (-1, 1)])
    st = [diamond(0, .375, .078, .092)]+both([(.105, .455), (.165, .385), (.125, .315)])
    sheet('spore_head_rune', [ribbon(h, front, p, .0145) for p in st])
    a = Sculpt()
    a.limb([(-.04, .02, 0), (.20, -.03, .05), (.44, -.08, .0), (.70, -.13, -.18), (.90, -.17, -.38)], [.17, .165, .13, .09, .045], lilac, .06)
    a.blob((.54, -.10, -.08), (.42, .075, .25), lilac, .10, rot(y=.55))
    for x, z, r in ((.16, .06, .075), (.27, .10, .06), (.27, -.02, .065), (.18, -.07, .055), (.37, .06, .05), (.36, -.06, .045)): a.blob((x, .115-.30*x, z), (r, .035, r), crest, .012)
    a.paint(lambda P, N: smooth(.35, 1.0, P[:, 0])*.7, cool); a.paint(lambda P, N: smooth(-.1, -.75, N[:, 1]), pale)
    part('spore_arm', a, (-.24, -.34, -.62), (1.10, .24, .36), .023)
    st = [curve([(.44, .115), (.62, .04), (.76, -.08), (.86, -.22)]), [(.56, -.20), (.70, -.27), (.78, -.18), (.68, -.10), (.61, -.145), (.68, -.185)], [(.50, -.14), (.42, -.075)]]
    sheet('spore_arm_rune', [ribbon(a, top, p, .0145) for p in st])
    l = Sculpt(); l.limb([(-.02, .02, .02), (.14, -.05, -.08), (.30, -.10, -.28), (.42, -.13, -.46)], [.15, .14, .10, .05], lilac, .06)
    l.blob((.26, -.10, -.24), (.18, .065, .27), lilac, .08, rot(y=-.55)); l.paint(lambda P, N: smooth(-.1, -.75, N[:, 1]), pale); l.paint(lambda P, N: smooth(-.1, -.5, P[:, 2])*.6, cool)
    part('spore_leg', l, (-.22, -.30, -.62), (.60, .22, .24), .023)
    sheet('spore_leg_rune', [ribbon(l, top, p, .012) for p in ([(.32, -.12), (.40, -.24), (.41, -.36)], [(.20, -.22), (.27, -.33), (.32, -.27), (.26, -.21)])])
    # Cauda que sobe em folhas, como alga.
    t = Sculpt(); t.limb([(0, .02, .14), (0, -.02, -.16), (0, .10, -.40), (0, .34, -.52), (0, .56, -.56)], [.20, .17, .135, .10, .06], lilac, .06)
    for bz, by, tz, ty, w in ((-.50, .38, -.88, 1.02, .19), (-.44, .30, -.44, .80, .13), (-.38, .20, -.30, .56, .10), (-.46, .24, -.80, .56, .12)): t.leaf((0, by, bz), (0, ty, tz), w, .065, (1, 0, 0), crest, .05)
    t.paint(lambda P, N: smooth(.55, .95, P[:, 1])*.7, '#e6b6fa'); t.paint(lambda P, N: smooth(-.1, -.7, N[:, 1])*smooth(.5, .2, P[:, 1]), pale)
    part('spore_tail', t, (-.26, -.26, -1.0), (.26, 1.08, .38), .023)
    st = [[(-.52, .40), (-.55, .50), (-.62, .57)], diamond(-.655, .665, .040, .062), [(-.69, .76), (-.76, .82), (-.79, .92)]]
    sheet('spore_tail_rune', [ribbon(t, side(k), p, .0135) for k in (1, -1) for p in st])

# ------------------------------------------------------------------ Brasa: dragão das brasas
def brasa():
    body, deep, dark, pale, horn, line, hot = '#f06a2c', '#b8322c', '#86222c', '#ffc271', '#4d3639', '#5a1a20', '#ffa632'
    claw = '#3a2a30'
    b = Sculpt()
    b.blob((0, .50, -.12), (.41, .36, .45), body, .1).blob((0, .60, .10), (.36, .37, .32), body, .14).limb([(0, .72, .08), (0, .96, .20)], [.25, .23], body, .12)
    for s in (-1, 1):
        b.blob((s*.25, .40, -.34), (.22, .24, .24), body, .1).blob((s*.24, .46, .22), (.18, .21, .19), body, .1)
        b.leaf((s*.30, .80, .06), (s*.44, .38, .20), .20, .085, (s*1.0, .1, .25), dark, .025, .1)      # ombreira de placa
    # Placas sobrepostas nas costas.
    for row, (z, y, n) in enumerate([(-.46, .55, 5), (-.32, .70, 5), (-.16, .80, 5), (.0, .88, 5)]):
        for i in range(n):
            f = (i-(n-1)/2)/((n-1)/2); a = f*1.3; out = unit(V(np.sin(a), np.cos(a), -.15))
            base = V(np.sin(a)*.34, y-.27*(1-np.cos(a))-.03, z+.10)
            b.leaf(base+out*.02, base+unit(out*.40+V(0, -.12, -1))*.27, .135, .05, out, deep if (i+row) % 2 else dark, .012, .1)
    spikes(b, [((0, y-.06, z+.07), (0, y+.24-.02*i, z-.17)) for i, (y, z) in enumerate([(.95, -.02), (.88, -.20), (.78, -.37), (.62, -.50)])], deep, hot, .095)
    b.paint(lambda P, N: smooth(.25, .19, np.abs(P[:, 0])+.12*smooth(.7, 1.0, P[:, 1]))*smooth(.05, .24, P[:, 2]), pale)
    part('ember_body', b, (-.62, .04, -.90), (.62, 1.24, .60), .0225)
    sheet('ember_chest', [ribbon(b, front, [(x, y+.30*abs(x)) for x in np.linspace(-.19, .19, 21)], .0085, '#d98f45', .004) for y in np.arange(.30, .80, .085)])
    sheet('ember_body_rune', [ribbon(b, side(k), p, .0175, taper=False) for k in (1, -1) for p in ([(.10, .69), (.18, .69), (.18, .60), (.12, .60), (.12, .645)], [(.18, .60), (.135, .53), (.20, .50), (.165, .44)])])
    h = Sculpt()
    h.blob((0, .08, .02), (.55, .45, .47), body, .1).blob((0, -.13, .36), (.32, .165, .27), body, .13).blob((0, -.03, .52), (.17, .10, .13), body, .08)
    for s in (-1, 1):
        h.blob((s*.32, -.09, .20), (.23, .19, .23), body, .13)
        if s == 1:
            w = Sculpt().limb([(.12, .245, .470), (.27, .290, .43), (.43, .275, .26)], [.026, .040, .022], deep, .04); part('ember_brow', w, (.04, .16, .16), (.50, .38, .56), .014)
            g = Sculpt().limb([(.26, .36, -.06), (.45, .50, -.08), (.61, .68, -.08), (.63, .88, -.05), (.53, 1.04, -.02)], [.135, .125, .100, .062, .012], horn, .03)
            G = np.random.RandomState(4).uniform((.0, .2, -.3), (.9, 1.1, .2), (260, 3)); plates(g, G, .022, .016, lambda P: np.ones(len(P)))
            part('ember_horn', g, (.08, .18, -.26), (.80, 1.10, .14), .021)
            sheet('ember_horn_rune', [ribbon(g, front, q, .0165) for q in ([(.40, .48), (.48, .555), (.53, .52), (.57, .64), (.63, .67), (.61, .80), (.585, .90)], diamond(.485, .475, .030, .034))])
        for (x, y, z, w) in ((.86, .24, -.22, .12), (.92, .02, -.24, .12), (.78, -.18, -.18, .10)):
            h.leaf((s*.42, .02, .0), (s*x, y, z), w, .036, (0, .1, 1), body, .04, .15); t_ = V(s*x, y, z); h.paint(lambda P, N, t_=t_: smooth(.24, .08, np.linalg.norm(P-t_, axis=1)), hot)
        for (x, y, z, X, Y, Z) in ((.40, .24, .10, .60, .30, -.02), (.44, -.12, .16, .62, -.28, .02), (.30, -.24, .16, .42, -.44, .06)): h.leaf((s*x, y, z), (s*X, Y, Z), .075, .045, (s, .2, .6), deep, .02)
    # Placas da testa e crista de labaredas.
    for x, y, z, L in ((0, .34, .38, .24), (-.15, .38, .30, .22), (.15, .38, .30, .22), (0, .46, .20, .26)): h.leaf((x, y-.12, z+.06), (x*1.3, y+L*.55, z-.10), .115, .05, (0, .55, 1), dark if x == 0 else deep, .015, .1)
    spikes(h, [((x, y-.08, z+.05), (x*1.7, y+L, z-.12-.06*i)) for i, (x, y, z, L) in enumerate([(0, .52, .14, .34), (-.11, .50, .06, .24), (.11, .50, .06, .24), (0, .52, -.08, .32), (0, .40, -.28, .26), (0, .20, -.40, .20)])], deep, hot, .10, .075)
    h.scales(.115, .016, lambda P: smooth(.30, .10, P[:, 2])*smooth(-.2, .05, P[:, 1])*smooth(.55, .5, np.abs(P[:, 0]))*smooth(.5, .42, P[:, 1]), 5)
    h.paint(lambda P, N: smooth(.18, -.25, P[:, 2])*.55*smooth(.40, .30, P[:, 1])*(np.abs(P[:, 0]) < .56), deep)
    h.paint(lambda P, N: smooth(-.10, -.20, P[:, 1])*smooth(.10, .32, P[:, 2])*smooth(.44, .36, np.abs(P[:, 0])), pale, .95)
    m = eyes(h, .275, .075, line, (.20, .15), .75)
    part('ember_head', h, (-1.02, -.50, -.86), (1.02, 1.12, .76), .024, **m)
    M = lambda x: -.150+.028*np.cos(x/.23*np.pi*1.2)*(-1)+.10*(x/.24)**2+.012*x/.24
    sheet('ember_mouth', [ribbon(h, front, [(x, M(x)) for x in np.linspace(-.25, .25, 31)], .0095, line, .010), fang(h, .125, M(.125), .024, .055)]+[oval(h, s*.075, .005, .020, .013, line) for s in (-1, 1)])
    st = [[(0, .27), (0, .35), (.055, .41), (0, .47), (-.055, .41), (-.015, .375)]]
    sheet('ember_head_rune', [ribbon(h, front, p, .0125) for p in st])
    l = Sculpt()
    l.limb([(0, .03, -.02), (.02, -.14, .0), (.02, -.25, .03)], [.165, .145, .13], body, .05).blob((.02, -.27, .08), (.155, .075, .18), body, .06)
    for t in (-1, 0, 1): l.blob((.02+t*.092, -.28, .20), (.056, .055, .068), body, .022).limb([(.02+t*.095, -.275, .245), (.02+t*.10, -.315, .315)], [.034, .008], claw, .008)
    l.leaf((.10, .05, .04), (.16, -.21, .10), .10, .05, (1, .1, .5), deep, .02).leaf((.0, .02, .13), (.02, -.20, .17), .10, .045, (0, .1, 1), '#d8502c', .02)
    l.scales(.075, .012, lambda P: smooth(-.24, -.18, P[:, 1]), 6)
    part('ember_leg', l, (-.24, -.40, -.24), (.30, .24, .40), .018)
    t = Sculpt(); T = [(0, .02, .14), (0, -.03, -.12), (0, .0, -.36), (0, .13, -.58), (0, .34, -.70), (0, .54, -.68)]
    t.limb(T, [.22, .185, .145, .11, .078, .045], body, .06)
    for i in range(8):
        u = .5+i*.52; k = int(u); a, c = V(*T[k]), V(*T[k+1]); p = a+(c-a)*(u-k); d = unit(c-a); up = unit(np.cross(d, V(1, 0, 0))); up = up if up[1]-up[2]*1.2 > 0 else -up; r = .19-.018*i
        for s in (-1, 1): t.leaf(p+V(s*r*.55, 0, 0)+up*r*.45, p+V(s*r*1.0, 0, 0)+up*r*.25+d*.19, .10-.005*i, .04, V(s, 0, 0)+up*.5, deep if i % 2 else dark, .012)
        spikes(t, [(p+up*r*.6, p+up*(r+.13)+d*.09)], deep, hot, .062, .05)
    t.paint(lambda P, N: smooth(-.2, -.8, N[:, 1])*.9*(P[:, 1] < .3), pale)
    part('ember_tail', t, (-.32, -.28, -.98), (.32, .70, .40), .021)
    sheet('ember_tail_rune', [ribbon(t, side(k), p, .012, taper=False) for k in (1, -1) for p in ([(-.40, .06), (-.46, .00), (-.52, .06), (-.47, .11), (-.55, .16)],)])

# ------------------------------------------------------------------ Musgo: cervo-dragão da floresta
def musgo():
    body, moss, deep, cream, bark, line, bone = '#7fae48', '#a9c24a', '#3f7a3c', '#f4e9c8', '#7a5a42', '#2c3a22', '#e9d9b0'
    leafs = ['#5c9a42', '#74ad4b', '#477f3a']; gold = '#e6c34f'
    b = Sculpt()
    b.blob((0, .48, -.12), (.38, .32, .46), body, .1).blob((0, .55, .12), (.31, .33, .29), body, .14).limb([(0, .68, .08), (0, .94, .18)], [.23, .20], body, .12)
    for s in (-1, 1): b.blob((s*.23, .40, -.34), (.20, .22, .23), body, .1)
    for row, (z, y, n, L) in enumerate([(-.50, .52, 5, .26), (-.34, .68, 5, .30), (-.16, .78, 5, .32), (.02, .84, 4, .32)]):
        for i in range(n):
            f = (i-(n-1)/2)/((n-1)/2); a = f*1.3; out = unit(V(np.sin(a), np.cos(a), -.2)); base = V(np.sin(a)*.35, y-.26*(1-np.cos(a))-.03, z+.10)
            b.leaf(base+out*.03, base+unit(out*.5+V(0, -.06, -1))*L*1.15, .145, .045, out, leafs[(i+row) % 3], .010, .1)
    for y, z, L in ((.98, -.03, .26), (.90, -.20, .24), (.78, -.37, .21)):
        b.leaf((0, y-.10, z+.08), (0, y+L*.7, z-L*.8), .10, .05, (1, 0, 0), '#8fc050', .015)
    for s in (-1, 1):       # espinhos de osso
        for p, q in (((.22, .86, .16), (.40, .96, .16)), ((.27, .70, .22), (.45, .76, .28)), ((.20, .86, -.18), (.30, 1.03, -.30))): b.limb([V(s, 1, 1)*V(*p), V(s, 1, 1)*V(*q)], [.050, .008], bone, .012)
        b.blob((s*.25, .60, .22), (.12, .13, .10), moss, .05)
    for row, (y, n, L) in enumerate([(.44, 3, .20), (.55, 5, .22), (.67, 5, .23), (.79, 5, .23), (.90, 5, .20)]):     # peito em camadas
        for i in range(n):
            f = (i-(n-1)/2)/2; a = f*.85; out = V(np.sin(a), 0, np.cos(a)); base = V(0, y+.02, .13)+out*V(.23, 0, .27-.03*row)
            b.leaf(base, base+unit(out*.45+V(0, -1, 0))*L, .085, .035, out, cream if (i+row) % 2 else '#eadcb4', .010, .1)
    b.scales(.05, .012, lambda P: smooth(.20, .28, np.abs(P[:, 0]))*smooth(-.05, .1, P[:, 2]), 8)
    b.paint(lambda P, N: smooth(-.3, -.8, N[:, 1])*.8, cream)
    part('moss_body', b, (-.66, .04, -1.0), (.66, 1.24, .74), .0215)
    st = [curve([(.02, .74), (-.12, .72), (-.26, .66), (-.38, .58)])]+[curve(p) for p in ([(-.12, .72), (-.17, .78), (-.25, .78)], [(-.20, .69), (-.24, .62), (-.21, .57)], [(-.28, .65), (-.34, .69), (-.42, .67)])]
    spiral = [(.20+.075*np.cos(a)*(1-a/9), .52+.075*np.sin(a)*(1-a/9)) for a in np.linspace(0, 7.4, 34)]
    sheet('moss_body_rune', [ribbon(b, side(k), p, .0095) for k in (1, -1) for p in st+[spiral]])
    h = Sculpt()
    h.blob((0, .10, .0), (.49, .42, .45), body, .1).limb([(0, -.03, .30), (0, -.10, .52), (0, -.115, .62)], [.22, .145, .115], cream, .12).blob((0, -.055, .715), (.062, .046, .042), '#33402c', .02)
    for s in (-1, 1):
        h.blob((s*.28, -.10, .16), (.22, .17, .22), cream, .12)
        # Galhada: ramo principal torto, dois ramos menores, brotos nas pontas.
        if s == 1:
            g = Sculpt()
            g.limb([(s*.17, .42, -.04), (s*.22, .62, -.08), (s*.34, .76, -.12), (s*.40, .94, -.10), (s*.34, 1.10, -.08)], [.070, .058, .050, .040, .018], bark, .03)
            g.limb([(s*.22, .62, -.08), (s*.10, .74, -.05), (s*.10, .85, -.04)], [.040, .030, .014], bark, .02).limb([(s*.36, .80, -.12), (s*.52, .86, -.10), (s*.58, .97, -.08)], [.040, .030, .013], bark, .02)
            for p, q in (((.34, 1.08, -.08), (.30, 1.21, -.06)), ((.10, .83, -.04), (.09, .95, -.02)), ((.575, .95, -.08), (.62, 1.07, -.06)), ((.52, .86, -.10), (.65, .85, -.08))): g.leaf(V(s, 1, 1)*V(*p), V(s, 1, 1)*V(*q), .042, .036, (0, 0, 1), '#bfd873', .008)
            part('moss_horn', g, (.02, .32, -.20), (.72, 1.26, .04), .0165)
            sheet('moss_horn_rune', [ribbon(g, front, curve(q), .0085) for q in ([(.20, .52), (.225, .62), (.33, .745), (.385, .86), (.385, .98)], [(.30, .71), (.29, .76), (.31, .79)], [(.38, .85), (.41, .88), (.415, .92)])])
        h.blob((s*.17, .43, -.02), (.11, .06, .10), moss, .03)
        for j, (y, z, L) in enumerate([(.10, .06, .20), (-.03, .10, .26), (-.15, .10, .17)]):
            h.leaf((s*.40, y, z), (s*(.46+L*.9), y-L*.55, z-.08), .10, .040, (s*.4, .3, 1), leafs[j % 3], .012, .1)
    for x, y, z, X, Y, Z in ((-.05, .48, .16, -.30, .36, .43), (.05, .48, .16, .30, .36, .43), (0, .50, .20, 0, .27, .50), (-.10, .46, .0, -.24, .68, .02), (.10, .46, .0, .24, .66, .02), (0, .46, -.02, 0, .76, -.02)):
        h.leaf((x, y, z), (X, Y, Z), .115, .045, (0, .7, .8), leafs[int(abs(X*10)) % 3], .010, .1)
    h.scales(.05, .010, lambda P: smooth(.3, .1, P[:, 2])*smooth(.5, .4, P[:, 1]), 3)
    h.paint(lambda P, N: smooth(.06, -.10, P[:, 1]-.35*np.maximum(np.abs(P[:, 0])-.14, 0))*smooth(.05, .28, P[:, 2])*(P[:, 1] < .2)*smooth(.42, .36, np.abs(P[:, 0]))*smooth(.735, .715, P[:, 2]-.0*P[:, 0])*((np.abs(P[:, 0]) > .075) | (P[:, 1] < -.09) | (P[:, 2] < .66)), cream, .95)
    h.paint(lambda P, N: smooth(.075, .030, np.abs(P[:, 0]))*smooth(-.03, .03, P[:, 1])*smooth(.2, .3, P[:, 2])*smooth(.69, .64, P[:, 2]), body, .9)      # faixa verde do focinho
    cheeks(h, .33, -.12, .32, '#f0a878', .09, .45)
    m = eyes(h, .245, .065, line, (.18, .125), .55)
    part('moss_head', h, (-.80, -.52, -.60), (.80, 1.24, .84), .0235, **m)
    M = lambda x: -.165+.55*x*x*1.4-.010*np.cos(x/.05)*(abs(x) < .08)
    sheet('moss_mouth', [ribbon(h, front, [(x, M(x)) for x in np.linspace(-.155, .155, 27)], .0075, line, .008), ribbon(h, front, [(0, -.095), (0, -.170)], .006, line, .008, False)])
    st = both(curve([(.34, .24), (.40, .15), (.40, .05), (.35, -.05)]))+both(curve([(.40, .13), (.36, .10), (.345, .125)]))+both(curve([(.395, .03), (.43, -.01), (.42, -.05)]))
    sheet('moss_head_rune', [ribbon(h, front, p, .0085) for p in st])
    e = Sculpt(); e.leaf((0, -.08, 0), (0, .84, -.02), .25, .055, (0, 0, 1), '#6fa545', .03, .22).leaf((0, .0, .035), (0, .68, .045), .17, .035, (0, 0, 1), cream, .02, .1)
    e.limb([(0, .74, .02), (-.03, .86, .03), (-.10, .93, .04), (-.17, .92, .05)], [.050, .036, .024, .008], gold, .04)
    e.paint(lambda P, N: smooth(.016, .007, np.abs(P[:, 0]))*(N[:, 2] < .2), '#3f7a3c'); e.paint(lambda P, N: smooth(.62, .82, P[:, 1])*.8, gold)
    part('moss_ear', e, (-.34, -.14, -.20), (.34, 1.0, .24), .0185)
    # Perna de cervo: alta para passar por cima do mato, casca só na canela.
    l = Sculpt(); l.limb([(0, .05, -.02), (.01, -.14, .02), (.02, -.30, -.02), (.02, -.45, .02)], [.150, .112, .076, .080], body, .05).blob((.02, -.485, .07), (.115, .068, .135), body, .05)
    for i in range(9):
        a = i*2*np.pi/9+.2; d = V(np.sin(a), 0, np.cos(a)); c = V(.02, -.46, .0)
        l.leaf(c+d*.080, c+d*(.110+.018*(i % 2))+V(0, .21+.06*(i % 3), 0), .066, .042, d, bark if i % 2 else '#8d6b4e', .012)
    for t in (-1, 0, 1): l.blob((.02+t*.070, -.495, .165), (.044, .044, .055), body, .020).limb([(.02+t*.072, -.488, .205), (.02+t*.076, -.516, .262)], [.026, .006], bone, .008)
    l.leaf((.07, .06, .02), (.13, -.20, .03), .10, .04, (1, .1, .4), leafs[0], .015)
    part('moss_leg', l, (-.24, -.60, -.24), (.28, .26, .34), .0175)
    t = Sculpt(); T = [(0, .02, .12), (0, -.02, -.16), (0, .0, -.40), (0, .16, -.62), (0, .42, -.70), (0, .64, -.62)]
    t.limb(T, [.18, .15, .12, .088, .062, .042], body, .05)
    for i in range(9):
        u = .5+i*.47; k = int(u); a, c = V(*T[k]), V(*T[k+1]); p = a+(c-a)*(u-k); d = unit(c-a); up = unit(np.cross(d, V(1, 0, 0))); up = up if up[1]-up[2]*1.2 > 0 else -up; r = .155-.013*i
        for f in (-1.0, 0, 1.0): o = unit(up*np.cos(f)+V(np.sin(f), 0, 0)); t.leaf(p+o*r*.75, p+o*(r+.06)+d*(.20-.008*i), .085-.004*i, .035, o, leafs[(i+int(f)) % 3], .010, .1)
    t.paint(lambda P, N: smooth(-.2, -.7, N[:, 1])*(P[:, 1] < .3), cream)
    B = V(0, .64, -.62); D = unit(V(0, 1, .30))        # botão de flor
    t.blob(B+D*.12, (.085, .125, .085), '#f7dcd2', .02)
    for i in range(6):
        a = i*np.pi/3; o = V(np.sin(a), 0, np.cos(a)); t.leaf(B+o*.03, B+D*(.27 if i % 2 else .23)+o*.055, .085, .035, o, '#f9c9c4' if i % 2 else '#fbe6da', .010, .1)
        t.leaf(B-D*.02, B+D*.09+o*.15, .06, .03, o+V(0, .5, 0), leafs[i % 3], .010)
    part('moss_tail', t, (-.34, -.24, -1.0), (.34, 1.02, .34), .021)

# ------------------------------------------------------------------ Foxy: raposa dracônica da nevasca
def foxy():
    fur, shade, ice, deepice, line = '#c3cfe8', '#8ea6dc', '#7db4f2', '#3f78d6', '#26365e'
    b = Frost()
    b.blob((0, .48, -.14), (.34, .30, .46), fur, .1).blob((0, .56, .12), (.31, .33, .28), fur, .14).limb([(0, .68, .08), (0, .94, .18)], [.22, .20], fur, .12)
    for s in (-1, 1): b.blob((s*.22, .40, -.36), (.20, .23, .23), fur, .1)
    for row, (y, n, L) in enumerate([(.52, 5, .28), (.66, 7, .30), (.80, 9, .30), (.93, 9, .26)]):      # peito felpudo
        for i in range(n):
            f = (i-(n-1)/2)/((n-1)/2); a = f*(1.0+.25*row); out = V(np.sin(a), 0, np.cos(a)); base = V(0, y+.03, .10)+out*V(.20+.02*row, 0, .23-.01*row)
            b.leaf(base, base+unit(out*.75+V(.18*np.sin(i*2.1), -1, 0))*L, .105, .055, out, fur, .022, .1)
    for i, (y, z, L) in enumerate([(.96, -.04, .20), (.86, -.18, .22), (.79, -.32, .20), (.70, -.46, .16)]): b.leaf((0, y-.08, z+.05), (0, y+L*.8, z-L*.5), .075, .055, (1, 0, 0), ice, .012)
    b.paint(lambda P, N: smooth(.45, .10, P[:, 1])*.35, shade)
    part('frost_body', b, (-.62, .04, -.80), (.62, 1.22, .72), .0225)
    st = [curve([(.02, .62), (-.10, .60), (-.22, .66), (-.36, .60), (-.46, .50)]), curve([(-.14, .58), (-.22, .50), (-.24, .42)]), curve([(-.28, .635), (-.36, .69), (-.44, .66)])]
    st += [[(.06+.055*np.cos(a), .52+.055*np.sin(a)), (.06-.055*np.cos(a), .52-.055*np.sin(a))] for a in (0.0, np.pi/3, 2*np.pi/3)]
    sheet('frost_body_rune', [ribbon(b, side(k), p, .011) for k in (1, -1) for p in st])
    h = Frost()
    h.blob((0, .08, .0), (.50, .41, .45), fur, .1).limb([(0, -.07, .30), (0, -.115, .50), (0, -.12, .58)], [.21, .125, .085], fur, .12).blob((0, -.085, .665), (.050, .038, .036), line, .015)
    for s in (-1, 1):
        h.blob((s*.28, -.10, .16), (.22, .17, .22), fur, .12)
        for y, z, X, Y in ((.02, .08, .72, -.02), (-.10, .10, .72, -.22), (-.20, .12, .56, -.38)): h.leaf((s*.34, y, z), (s*X, Y, z-.10), .12, .055, (s*.4, .2, 1), fur, .03, .1)
        
        if s == 1:
            g = Frost().limb([(.13, .38, .04), (.17, .58, -.02), (.26, .72, -.08), (.27, .92, -.10)], [.070, .058, .042, .008], ice, .012); g.paint(lambda P, N: smooth(.60, .90, P[:, 1])*.7, deepice)
            G = np.random.RandomState(6).uniform((.0, .3, -.2), (.4, 1.0, .2), (160, 3)); plates(g, G, .02, .012, lambda P: np.ones(len(P)))
            part('frost_horn', g, (.02, .28, -.20), (.38, .96, .16), .015)
    for x, L in ((-.07, .18), (.0, .24), (.07, .18)): h.leaf((x, .42, .14), (x*1.8, .42+L, .12), .06, .045, (0, .2, 1), fur, .02)
    h.paint(lambda P, N: smooth(.05, -.4, P[:, 2])*.35*(P[:, 1] < .5), shade); cheeks(h, .33, -.11, .32, '#ffc3d6', .085, .4)
    m = eyes(h, .245, .055, line, (.17, .12), .22)
    part('frost_head', h, (-.80, -.48, -.56), (.80, .94, .78), .0235, **m)
    M = lambda x: -.170+.9*x*x-.010*np.cos(x/.05)*(abs(x) < .08)
    sheet('frost_mouth', [ribbon(h, front, [(x, M(x)) for x in np.linspace(-.14, .14, 25)], .0070, line, .008), ribbon(h, front, [(0, -.12), (0, -.175)], .0055, line, .008, False)])
    st = [[(0, .41), (.028, .33), (0, .22), (-.028, .33), (0, .41)]]+both(curve([(.055, .24), (.075, .33), (.14, .40)]))+both(curve([(.085, .27), (.13, .32), (.19, .335)]))
    st += [p for x, y in ((.37, -.03), (.43, -.09), (.335, -.105)) for p in both(diamond(x, y, .020, .034))]
    sheet('frost_head_rune', [ribbon(h, front, p, .0095) for p in st])
    e = Frost(); e.leaf((0, -.16, 0), (0, .60, -.02), .25, .075, (0, 0, 1), fur, .03, .3).leaf((0, -.06, .055), (0, .44, .050), .15, .035, (0, 0, 1), '#b9c4e6', .02, .2)
    for x, y in ((-.08, .16), (.0, .24), (.07, .14)): e.leaf((x*.7, -.06, .07), (x*1.4, y, .13), .055, .035, (0, 0, 1), fur, .015)
    part('frost_ear', e, (-.32, -.22, -.18), (.32, .66, .28), .019)
    # Asa pequena de gelo.
    w = Frost(); w.limb([(0, 0, 0), (.13, .22, -.10), (.46, .34, -.34), (.62, .22, -.52)], [.055, .042, .028, .008], fur, .02)
    for X, Y, Z in ((.56, .16, -.48), (.42, .02, -.44), (.26, -.06, -.34)): w.leaf((.05, .06, -.04), (X, Y, Z), .15, .030, (.3, -.6, -1), ice, .02).limb([(.13, .20, -.10), (X, Y, Z)], [.022, .008], '#cfe2fb', .01)
    part('frost_wing', w, (-.12, -.22, -.66), (.74, .46, .12), .0185)
    l = Frost(); l.limb([(0, .03, -.02), (.01, -.14, .0), (.01, -.25, .02)], [.145, .115, .108], fur, .05).blob((.01, -.275, .08), (.165, .070, .185), fur, .06)
    for t in (-1, 0, 1): l.blob((.01+t*.096, -.285, .21), (.058, .050, .066), fur, .020).limb([(.01+t*.098, -.285, .255), (.01+t*.102, -.31, .305)], [.022, .006], deepice, .006)
    l.paint(lambda P, N: smooth(-.10, -.30, P[:, 1])*.35, shade)
    part('frost_leg', l, (-.24, -.40, -.22), (.28, .24, .37), .018)
    # Cauda-nevasca: um redemoinho de pelos.
    t = Frost(); T = curve([(0, .02, .10), (0, .0, -.18), (0, .16, -.52), (0, .52, -.76), (0, .92, -.70), (0, 1.08, -.40), (0, .92, -.20), (0, .76, -.32)], 3)
    n = len(T); r = np.interp(np.linspace(0, 1, n), [0, .12, .35, .55, .75, .9, 1], [.12, .15, .29, .31, .23, .13, .04])
    t.limb(T, r, fur, .05)
    tree = cKDTree(T); arc = np.arange(n)
    def strands(P):
        d, i = tree.query(P); a = T[np.clip(i+1, 0, n-1)]-T[np.clip(i-1, 0, n-1)]; a = a/np.linalg.norm(a, axis=1, keepdims=True)
        q = P-T[i]; o = np.cross(a, V(1, 0, 0)); th = np.arctan2(np.sum(q*o, 1), P[:, 0]); return -.030*smooth(.35, 1.0, np.cos(th*4+i*.42))*smooth(2, 6, i)
    t.groove(strands)
    for i in (7, 9, 11, 13, 15, 17):
        a = unit(T[min(i+1, n-1)]-T[i-1]); o = unit(np.cross(a, V(1, 0, 0))); o = o if o@(T[i]-V(0, .72, -.42)) > 0 else -o
        for x in (-.12, .12): p = T[i]+o*r[i]*.55+V(x, 0, 0); t.leaf(p, p+a*.42+o*.24, .15, .09, V(1, 0, 0), fur, .05)
    t.paint(lambda P, N: smooth(.1, .9, np.abs(tree.query(P)[1]/n-.95)*0+smooth(.6, 1, tree.query(P)[1]/n))*.5, shade)
    part('frost_tail', t, (-.44, -.32, -1.36), (.44, 1.56, .30), .027)
    st = [curve([(-.80, .28), (-.90, .46), (-.93, .66)]), [(-.92, .72), (-.86, .80), (-.92, .86), (-.84, .94)], curve([(-.42, .10), (-.56, .20), (-.68, .34)])]
    sheet('frost_tail_rune', [ribbon(t, side(k), p, .015) for k in (1, -1) for p in st])

# ------------------------------------------------------------------ estátua
def raw(s, f, col, k=.03): s.shapes.append((f, rgb(col), k)); return s
def disco(y, h, r0, r1, sides=0, bevel=.010):
    """Disco ou prisma: raio r0 embaixo e r1 em cima."""
    def f(P):
        a = np.arctan2(P[:, 0], P[:, 2]); d = np.hypot(P[:, 0], P[:, 2])
        if sides: w = np.pi/sides; d = d*np.cos((a+w) % (2*w)-w)/np.cos(w)
        r = r0+(r1-r0)*np.clip((P[:, 1]-y+h)/(2*h), 0, 1); q = np.stack([d-r+bevel, np.abs(P[:, 1]-y)-h+bevel], 1)
        return np.linalg.norm(np.maximum(q, 0), axis=1)+np.minimum(q.max(1), 0)-bevel
    return f
def guardiao():
    """Dragão talhado em pedra, sentado num pedestal, com a tigela na cabeça."""
    a, d, e = '#b9adb4', '#8f8290', '#5b4f62'
    s = Sculpt()
    raw(s, disco(.045, .050, .40, .385, 8), d, .004); raw(s, disco(.145, .055, .335, .325, 8), a, .004); raw(s, disco(.215, .020, .36, .35, 8), d, .004)
    s.blob((0, .43, -.05), (.17, .23, .165), a, .02).blob((0, .57, .03), (.145, .16, .125), a, .04)
    for k in (-1, 1):
        s.blob((k*.155, .32, .04), (.085, .105, .145), a, .012)
        for j in range(3): s.blob((k*(.115+.042*j), .255, .20-.012*j), (.021, .024, .055), a, .006)
        s.limb([(k*.115, .56, .09), (k*.135, .42, .165), (k*.075, .27, .19)], [.052, .042, .034], a, .010)
        for j in range(3): s.blob((k*(.045+.028*j), .250, .225), (.014, .020, .036), d, .004)
        s.limb([(k*.085, .93, -.03), (k*.150, 1.00, -.09), (k*.200, 1.10, -.10), (k*.205, 1.19, -.05)], [.042, .034, .024, .006], d, .008)
        s.leaf((k*.150, .85, -.01), (k*.330, .93, -.08), .060, .016, (0, .1, 1), d, .008)
        s.leaf((k*.150, .79, .00), (k*.280, .77, -.08), .045, .014, (0, .1, 1), d, .008)
        root = V(k*.10, .60, -.13); tips = [V(k*.50, 1.00, -.24), V(k*.58, .76, -.27), V(k*.50, .54, -.26), V(k*.33, .40, -.22)]
        for j, q in enumerate(tips): s.limb([root, (root+q)/2+V(0, .045, -.02), q], [.030, .022, .008], d, .006)
        for p, q in zip(tips[:-1], tips[1:]):
            m = (p+q)/2*.80+root*.20
            def pele(P, A=root, B=p, C=m, D=q):
                out = None
                for u, v, w in ((A, B, C), (A, C, D)):
                    n = unit(np.cross(v-u, w-u)); g = np.abs((P-u)@n)-.011
                    for x, y, o in ((u, v, w), (v, w, u), (w, u, v)):
                        z = np.cross(n, y-x); z = unit(z)*(-1 if z@(o-x) > 0 else 1); g = np.maximum(g, (P-x)@z)
                    out = g if out is None else np.minimum(out, g)
                return out
            raw(s, pele, a, .006)
        s.blob((k*.078, .855, .150), (.040, .030, .030), e, .003)
        s.leaf((k*.020, .872, .188), (k*.165, .925, .120), .030, .022, (0, .6, 1), d, .004)
        s.blob((k*.032, .815, .268), (.010, .008, .010), e, .002)
        s.leaf((k*.052, .772, .235), (k*.055, .715, .245), .014, .012, (0, 0, 1), '#d8cfd2', .003)
    s.blob((0, .84, .02), (.170, .135, .150), a, .02).blob((0, .800, .16), (.095, .055, .115), a, .02).blob((0, .752, .12), (.080, .026, .115), a, .006)
    for y, z, l in ((.70, -.145, .085), (.59, -.185, .095), (.48, -.205, .095), (.37, -.205, .080)): s.leaf((0, y, z), (0, y+.035, z-l), .050, .020, (1, 0, 0), d, .006)
    s.limb([(0, .30, -.17), (.15, .265, -.27), (.285, .262, -.16), (.315, .262, .02), (.27, .262, .14)], [.075, .058, .044, .030, .016], a, .015)
    s.leaf((.275, .262, .12), (.215, .275, .27), .060, .018, (0, 1, 0), d, .006)
    raw(s, disco(.985, .030, .075, .095), d, .006); raw(s, disco(1.085, .075, .170, .285, 8), d, .004)
    s.groove(lambda P: -.055*smooth(.235, .215, np.hypot(P[:, 0], P[:, 2]))*smooth(1.115, 1.140, P[:, 1]))
    # Placas do ventre, friso da tigela e marcas rúnicas do pedestal: sulcos de talhadeira.
    def ventre(P):
        t = (P[:, 1]+.35*np.abs(P[:, 0]))/.046; m = smooth(.105, .090, np.abs(P[:, 0]))*(P[:, 2] > .06)*smooth(.33, .36, P[:, 1])*smooth(.71, .68, P[:, 1])
        return -.011*np.exp(-((t-np.round(t))/.16)**2)*m
    s.groove(ventre)
    def friso(P):
        r = np.hypot(P[:, 0], P[:, 2]); return -.010*np.exp(-((P[:, 1]-1.105)/.007)**2)*(r > .2)
    s.groove(friso)
    def runas(P):
        w = np.pi/4; u = ((np.arctan2(P[:, 0], P[:, 2])+w/2) % w-w/2)*.335; y = P[:, 1]-.145; r = np.hypot(P[:, 0], P[:, 2])
        g = np.minimum.reduce([np.abs(np.abs(u)+np.abs(y)-.032), np.maximum(np.abs(np.abs(u)-.075), np.abs(y)-.030), np.maximum(np.abs(u)+np.abs(y)-.010, 0)])
        return -.014*smooth(.009, .004, g)*(r > .28)*(np.abs(y) < .042)
    s.groove(runas)
    # Lascas nas quinas do pedestal, pelo tempo.
    rs = np.random.RandomState(6)
    for q in range(9):
        w = rs.uniform(0, 6.28); c = V(np.sin(w)*.385, rs.choice([.095, .235]), np.cos(w)*.385); s.groove(lambda P, c=c, r=rs.uniform(.03, .055): -.030*smooth(r, r*.4, np.linalg.norm(P-c, axis=1)))
    s.paint(lambda P, N: smooth(.55, .95, N[:, 1])*smooth(.60, .05, P[:, 1])*.55, '#8fa06a')
    part('statue', s, (-.64, -.02, -.40), (.64, 1.24, .42), .021)

# ------------------------------------------------------------------ cenário
# Peças em tons claros e neutros: a cor final vem de cada cópia no jogo.

def cenario():
    for name, seed, r in (('rock_a', 3, (.50, .40, .46)), ('rock_b', 8, (.52, .30, .40)), ('rock_c', 21, (.36, .58, .34))):
        rs = np.random.RandomState(seed); s = Sculpt(); base = Sculpt().blob((0, r[1]*.55, 0), r, '#ffffff')
        for _ in range(2):
            a = rs.uniform(0, 6.28); base.blob((np.cos(a)*r[0]*.6, r[1]*.35, np.sin(a)*r[2]*.6), np.array(r)*rs.uniform(.45, .65), '#ffffff', .05)
        cuts = []
        for _ in range(13):
            n = unit(rs.randn(3)*V(1, .8, 1)); cuts.append((n, (np.abs(n)*r).sum()*rs.uniform(.50, .74)+n[1]*r[1]*.55))
        def f(P, b=base, c=cuts):
            d = b.eval(P)
            for n, o in c:
                e = P@n-o; h = np.clip(.5+.5*(d-e)/.035, 0, 1); d = e*(1-h)+d*h+.035*h*(1-h)
            return d
        raw(s, f, '#d6d1d6').scales(.30, .010, lambda P: np.ones(len(P)), seed)
        s.paint(lambda P, N: smooth(.35, .95, N[:, 1])*.8, '#f4f0ee').paint(lambda P, N: smooth(.10, -.02, P[:, 1])*.6, '#9d949e')
        part(name, s, (-.75, -.12, -.72), (.75, 1.10, .72), .042)
    t = Sculpt()
    t.limb([(0, -.05, 0), (.03, .55, .02), (-.02, 1.15, 0), (.02, 1.75, .02)], [.20, .135, .115, .09], '#d8c6b8', .06)
    for i in range(5):
        a = i*1.257+.3; d = V(np.cos(a), 0, np.sin(a)); t.limb([(0, .16, 0), d*.22+V(0, .05, 0), d*.40+V(0, -.06, 0)], [.10, .075, .03], '#cbb7a8', .07)
    for a, y, L in ((.4, 1.15, .52), (2.6, 1.32, .46), (4.5, 1.22, .50)):
        d = V(np.cos(a), 0, np.sin(a)); t.limb([(0, y, 0), d*L*.5+V(0, y+.24, 0), d*L+V(0, y+.55, 0)], [.07, .055, .035], '#d8c6b8', .05)
    t.groove(lambda P: .010*np.cos(np.arctan2(P[:, 2], P[:, 0])*9+P[:, 1]*5)*smooth(0, .3, P[:, 1]))
    t.paint(lambda P, N: smooth(.3, .95, np.sin(np.arctan2(P[:, 2], P[:, 0])*7+np.sin(P[:, 1]*9)))*.5, '#9b8474')
    part('trunk', t, (-.66, -.14, -.66), (.66, 1.98, .66), .040)
    c = Sculpt(); rs = np.random.RandomState(5)
    for q, r in (((0, .08, 0), .60), ((.46, -.10, .10), .43), ((-.42, -.08, .22), .44), ((.05, -.12, -.46), .43), ((.10, -.10, .48), .40), ((-.30, .22, -.24), .38), ((.28, .30, .16), .36), ((0, .46, 0), .33)): c.blob(q, (r, r*.86, r), '#e9efe4', .05)
    c.scales(.17, .055, lambda P: np.ones(len(P)), 4)
    c.paint(lambda P, N: smooth(.2, 1.0, N[:, 1])*smooth(-.2, .6, P[:, 1]), '#ffffff').paint(lambda P, N: smooth(.1, -.55, P[:, 1])*.8, '#a9b8a6')
    part('crown', c, (-1.05, -.72, -1.05), (1.05, .95, 1.05), .058)
    n = Sculpt(); n.limb([(0, -.05, 0), (0, .5, 0)], [.10, .07], '#8a6a5c', .02)
    for i, (y, h, r) in enumerate([(.20, .62, .46), (.50, .56, .37), (.80, .50, .28), (1.08, .44, .18)]):
        def f(P, y=y, h=h, r=r, i=i):
            a = np.arctan2(P[:, 2], P[:, 0]); q = np.hypot(P[:, 0], P[:, 2]); w = 1+.13*np.cos(a*8+i*1.3)+.05*np.cos(a*17)
            t_ = (P[:, 1]-y+.07*(q/r)**2)/h; lim = r*np.clip(1-t_, 0, 1.4)**.85*w
            return np.maximum((q-lim)*.62, -t_*h*.8-.0)
        raw(n, f, '#eee6dc', .015)
    n.paint(lambda P, N: smooth(.1, -.7, N[:, 1])*.7, '#9c8f8a')
    part('pine', n, (-.62, -.10, -.62), (.62, 1.62, .62), .040)
    x = Sculpt(); rs = np.random.RandomState(2)
    for i, (px, pz, h, w, lx, lz) in enumerate([(0, 0, 1.0, .13, .03, -.02), (.17, .06, .66, .10, .34, .10), (-.16, .08, .58, .10, -.36, .14), (.02, -.17, .52, .09, .02, -.40), (-.05, .19, .40, .08, -.10, .46)]):
        ax = unit(V(lx, 1, lz)); u = unit(np.cross(ax, V(.3, .1, 1))); v = np.cross(ax, u)
        def f(P, o=V(px, -.06, pz), ax=ax, u=u, v=v, h=h, w=w):
            q = P-o; y = q@ax; a, b = q@u, q@v; m = np.maximum.reduce([np.abs(a), np.abs(a*.5+b*.866), np.abs(a*.5-b*.866)])
            return np.maximum.reduce([m-w, (y-h)*.75+m*.62, -y])
        raw(x, f, '#ffffff' if i % 2 == 0 else '#e6e2ff', .008)
    x.paint(lambda P, N: smooth(.45, .0, P[:, 1])*.6, '#b9aede').paint(lambda P, N: smooth(.55, .9, N[:, 0]*.6+N[:, 1]*.6+N[:, 2]*.3)*.8, '#ffffff')
    part('crystal', x, (-.55, -.12, -.55), (.55, 1.12, .62), .031)
    f_ = Sculpt().blob((0, 0, .03), (.075, .095, .17), '#ffffff', .03).blob((0, -.02, -.10), (.040, .055, .12), '#f3f3f3', .05)
    f_.leaf((0, .0, -.17), (0, .13, -.33), .055, .016, (1, 0, 0), '#ffe9d2', .02).leaf((0, 0, -.17), (0, -.11, -.31), .050, .016, (1, 0, 0), '#ffe9d2', .02)
    f_.leaf((0, .07, .06), (0, .16, -.09), .055, .014, (1, 0, 0), '#ffe9d2', .02)
    for k in (-1, 1): f_.leaf((k*.06, -.03, .06), (k*.15, -.08, -.05), .035, .010, (0, 1, 0), '#ffe9d2', .015)
    f_.paint(lambda P, N: smooth(-.02, -.09, P[:, 1]), '#fff8ec').paint(lambda P, N: smooth(.3, .8, np.sin(P[:, 2]*42+1.2))*smooth(-.03, .04, P[:, 1])*.55, '#d9a48c')
    for k in (-1, 1): dots(f_, [(k*.055, .022, .135)], .024, '#ffffff'); dots(f_, [(k*.060, .022, .140)], .017, '#191524')
    part('fish', f_, (-.20, -.17, -.38), (.20, .21, .25), .0125)
    o = Sculpt()
    raw(o, lambda P: np.hypot(np.hypot(P[:, 0], P[:, 1]-1.75)-.98, P[:, 2])-.125, '#cfc6cb')
    for i in range(12):
        a = i*np.pi/6; o.blob((np.cos(a)*.98, 1.75+np.sin(a)*.98, 0), (.19, .19, .17), '#bdb1ba' if i % 2 else '#dcd4d6', .02)
    for k in (-1, 1): o.limb([(k*.55, 0, 0), (k*.60, .5, 0), (k*.66, 1.05, 0)], [.24, .16, .14], '#b3a7b0', .06)
    o.scales(.17, .012, lambda P: np.ones(len(P)), 6)
    part('hoop', o, (-1.30, -.10, -.34), (1.30, 3.00, .34), .045)

def smin(a, b, k): h = np.clip(.5+.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a, b, k): return -smin(-a, -b, k)
def wobble(P, f, seed=0.0):
    x, y, z = P[:, 0]*f, P[:, 1]*f, P[:, 2]*f
    return (np.sin(x+1.7*np.sin(z*.9+seed)+seed)+np.sin(y*1.3+1.3*np.sin(x*.8+seed*2))+np.sin(z*1.1+1.5*np.sin(y*.7+seed*3)))/3

def moradas():
    """Casas ocas: porta para +z, chão em y=0. O jogo abre a parede da frente quando alguém entra."""
    vol = Sculpt(); base = '#6d5560'
    rs = np.random.RandomState(4); ang = np.sort(rs.uniform(0, 2*np.pi, 26)); push = rs.uniform(-.16, .16, 26); tops = rs.uniform(.55, 1.0, 26)
    def cone(P):
        q = np.hypot(P[:, 0], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 0]) % (2*np.pi); y = P[:, 1]
        i = np.argmin(np.abs((a[:, None]-ang[None]+np.pi) % (2*np.pi)-np.pi), axis=1)       # colunas de basalto
        step = push[i]*smooth(4.4, 1.5, y)*(y < 4.2*tops[i])
        R = 1.02+1.95*np.clip(1-y/4.5, 0, 1.1)**1.25+step
        return smax((q-R)*.80, y-4.45-.10*np.sin(a*5), .12)
    def door(P):
        x, y, z = P.T; r = np.hypot(x*1.0, np.maximum(y-.75, 0))
        return np.maximum(smax(r-.92, np.abs(x)-.92, .1), -z)
    def hollow(P):
        q = np.hypot(P[:, 0], P[:, 2]); return (np.hypot(q/2.02, np.maximum(P[:, 1], 0)/2.55)-1)*1.9
    def crater(P):
        q = np.hypot(P[:, 0], P[:, 2]); return smax(q-.62-.22*(P[:, 1]-3.9), 3.72-P[:, 1], .1)
    raw(vol, lambda P: smax(smax(smax(cone(P)+.05*wobble(P, 3.1), -hollow(P)+.04*wobble(P, 4, 2), .10), -door(P), .12), -crater(P), .12), base)
    lava = lambda P: smooth(-.10, .10, P[:, 1]-(3.55-.95*np.clip(np.cos(np.arctan2(P[:, 2], P[:, 0])*4+.6)+.35*np.cos(np.arctan2(P[:, 2], P[:, 0])*7), 0, 2)))*(np.hypot(P[:, 0], P[:, 2]) > .3)
    vol.paint(lambda P, N: smooth(.2, .9, N[:, 1])*.7, '#a5707a').paint(lambda P, N: smooth(.9, 0, P[:, 1])*.5, '#4a3644')
    vol.paint(lambda P, N: (hollow(P) < .16)*.75, '#8a4a44').paint(lambda P, N: lava(P)*(hollow(P) > .3), '#ff8a2a').paint(lambda P, N: smooth(.15, .6, P[:, 1]-3.9)*(hollow(P) > .3), '#ffc04a')
    part('volcano', vol, (-3.3, -.25, -3.3), (3.3, 4.75, 3.3), .088)

    gr = Sculpt(); rs = np.random.RandomState(12); bl = []
    for i in range(13):
        a = i*2*np.pi/13+.2; bl.append(((np.cos(a)*1.72, rs.uniform(.1, .45), np.sin(a)*1.72), (rs.uniform(.52, .72), rs.uniform(.75, 1.15), rs.uniform(.52, .72))))
    for i in range(7):
        a = i*2*np.pi/7; bl.append(((np.cos(a)*1.0, 1.25+rs.uniform(-.1, .15), np.sin(a)*1.0), (rs.uniform(.62, .8), rs.uniform(.40, .55), rs.uniform(.62, .8))))
    bl.append(((.1, 1.55, -.2), (.95, .42, .9))); bl.append(((-1.5, 1.0, -.7), (.6, .8, .6)))
    core = Sculpt()
    for c, r in bl: core.blob(c, r, '#ffffff', .10)
    cuts = [(unit(rs.randn(3)*V(1, .7, 1)), rs.uniform(1.75, 2.15)) for _ in range(16)]
    def rock(P):
        d = core.eval(P); low = np.hypot(P[:, 0], P[:, 2])-2.05
        d = smin(d, np.maximum(low, np.maximum(P[:, 1]-.35, -1.35-P[:, 1])), .18)
        for n, o in cuts: d = smax(d, P@n-o, .05)
        return d
    def cave(P):
        q = np.hypot(P[:, 0], P[:, 2]*.95); y = P[:, 1]; return (np.sqrt((q/1.62)**2+(np.maximum(y, 0)/1.36)**2)-1)*1.36
    def mouth(P):
        x, y, z = P.T; return np.maximum(smax(np.hypot(x, np.maximum(y-.30, 0)*1.15)-1.08, np.abs(x)-1.08, .1), -z)
    raw(gr, lambda P: smax(smax(rock(P)+.05*wobble(P, 4.5), -cave(P)+.05*wobble(P, 5, 1), .10), -mouth(P)+.05*wobble(P, 5, 3), .12), '#cbb08c')
    gr.paint(lambda P, N: smooth(.3, -.5, wobble(P, 2.4, 5))*.45, '#a98f7c').paint(lambda P, N: (cave(P) < .14)*.55, '#8f8a86')
    gr.paint(lambda P, N: smooth(.12, -.10, P[:, 1])*.75, '#6f8f82').paint(lambda P, N: smooth(.45, .80, N[:, 1]+.25*wobble(P, 6, 2))*smooth(.7, 1.0, P[:, 1])*(cave(P) > .2), '#7fb255')
    part('grotto', gr, (-2.6, -1.35, -2.6), (2.6, 2.35, 2.6), .072)

    p = Sculpt(); pts = [(0, -.1, 0), (.10, .6, 0), (.28, 1.2, .02), (.52, 1.78, .04)]
    p.limb(pts, [.15, .11, .095, .085], '#b58a62', .05)
    p.groove(lambda P: .014*np.sin(P[:, 1]*34)*(P[:, 1] < 1.7))
    for i in range(9):
        a = i*2*np.pi/9+.2; d = V(np.cos(a), 0, np.sin(a)); o = V(.53, 1.82, .04); up = .22 if i % 2 else .05
        m = o+d*.45+V(0, up+.12, 0); e = o+d*(.98-.1*(i % 3))+V(0, up-.36, 0)
        p.leaf(o-d*.05, m+(m-o)*.35, .17, .050, (0, 1, 0)-d*.2, '#8fce58', .04).leaf(m-(e-m)*.35, e, .19, .046, (0, 1, 0)+d*.7, '#6bb04a', .04)
    for i in range(4): a = i*1.6; p.blob((.53+np.cos(a)*.10, 1.70, .04+np.sin(a)*.10), (.075, .08, .075), '#8a5a3c', .01)
    part('palm', p, (-.60, -.15, -1.1), (1.65, 2.35, 1.2), .036)

    k = Sculpt(); rs = np.random.RandomState(3)
    for i in range(7):
        a = i*.9; d = V(np.cos(a), 0, np.sin(a))*rs.uniform(.10, .24); h = rs.uniform(.38, .72)
        k.limb([(0, -.05, 0), d*.6+V(0, h*.5, 0), d*1.2+V(0, h, 0)], [.075, .06, .065], '#ffffff', .05).blob(d*1.2+V(0, h, 0), (.08, .07, .08), '#fff2ec', .04)
    part('coral', k, (-.5, -.1, -.5), (.5, .9, .5), .034)
    t = Sculpt().blob((0, .05, 0), (.10, .055, .10), '#ff9a6a', .05)
    for i in range(5): a = i*2*np.pi/5; t.limb([(0, .045, 0), (np.cos(a)*.24, .03, np.sin(a)*.24)], [.065, .028], '#ff9a6a', .04)
    dots(t, [(np.cos(i*2*np.pi/5)*q, .085-.12*q, np.sin(i*2*np.pi/5)*q) for i in range(5) for q in (.07, .14, .2)]+[(0, .1, 0)], .018, '#ffe2c4')
    part('star', t, (-.3, -.03, -.3), (.3, .14, .3), .014)

    b = Sculpt(); rs = np.random.RandomState(9)
    for i in range(7):
        a = i*2.4; r = .07+.035*i; o = V(np.cos(a)*r, -.08, np.sin(a)*r); h = 1.5+.75*rs.rand(); lean = V(np.cos(a), 0, np.sin(a))*.18
        b.limb([o, o+lean*.4+V(0, h*.5, 0), o+lean*1.2+V(0, h, 0)], [.048, .042, .034], ['#9ccf5a', '#86bd52', '#b9d66a'][i % 3], .008)
        for y in (.55, .8, .97):
            for j in (0, 1):
                q = a+j*2.6+y*7; c = o+lean*y+V(0, h*y, 0); e = c+V(np.cos(q)*.34, .06-.10*j, np.sin(q)*.34); b.leaf(c, c+(e-c)*1.15, .080, .034, (0, 1, 0), '#7fc24f', .02)
    b.groove(lambda P: .012*smooth(.86, 1.0, np.cos(P[:, 1]*24)))
    part('bamboo', b, (-.75, -.1, -.75), (.75, 2.45, .75), .030)

def prism(o, ax, h, w, sides=6):
    """Coluna de gelo facetada, com ponta."""
    o, ax = V(*o), unit(V(*ax)); u = unit(np.cross(ax, V(.3, .1, 1))); v = np.cross(ax, u)
    ang = [i*2*np.pi/sides for i in range(sides)]
    def f(P):
        q = P-o; y = q@ax; a, b = q@u, q@v; m = np.maximum.reduce([a*np.cos(t)+b*np.sin(t) for t in ang])
        return np.maximum.reduce([m-w*(1-.25*np.clip(y/h, 0, 1)), (y-h)*.72+m*.69, -y-.3])
    return f

def vale():
    """Vale Congelado: a casa na geleira, o pinheiro nevado e o arbusto de inverno."""
    snow, ice, deep, bright = '#f2f7ff', '#a8d2f0', '#4c86c8', '#d8f1ff'
    g = Frost(); rs = np.random.RandomState(7); blocks = []
    # Parede de blocos de gelo talhados, um encostado no outro, e um teto cortado em planos.
    for i in range(13):
        a = i*2*np.pi/13+.24; out = V(np.cos(a), 0, np.sin(a))
        blocks.append(prism(out*rs.uniform(1.62, 1.78)-V(0, .2, 0), (-out[0]*.20+rs.uniform(-.08, .08), 1, -out[2]*.20+rs.uniform(-.08, .08)), rs.uniform(1.75, 2.75), rs.uniform(.52, .66), 5+i % 2))
    cuts = [(unit(V(np.cos(b)*.80, rs.uniform(.75, 1.05), np.sin(b)*.80)), rs.uniform(2.12, 2.28)) for b in np.arange(7)*2*np.pi/7+.3]
    cuts += [(unit(V(np.cos(b), .22, np.sin(b))), rs.uniform(1.92, 2.05)) for b in np.arange(9)*2*np.pi/9]+[(unit(V(.10, 1, .06)), 2.36)]
    spikes_ = [prism(o, ax, h, w) for o, ax, h, w in (((-1.0, .4, -1.35), (-.22, 1, -.16), 3.1, .46), ((.35, .5, -1.55), (.08, 1, -.20), 3.6, .52), ((1.45, .2, -1.05), (.30, 1, -.10), 2.5, .40),
        ((-1.85, .0, -.35), (-.42, 1, .05), 1.9, .34), ((1.95, .0, .15), (.45, 1, .10), 1.6, .30), ((-1.65, .0, .95), (-.30, 1, .22), 1.25, .26), ((1.55, .0, 1.15), (.28, 1, .26), 1.35, .26))]
    def rock(P):
        d = np.maximum.reduce([P@n-o for n, o in cuts])
        for b in blocks: d = smin(d, b(P), .04)
        for s in spikes_: d = smin(d, s(P), .05)
        return d
    def cave(P):
        q = np.hypot(P[:, 0], P[:, 2]); return (np.sqrt((q/1.62)**2+(np.maximum(P[:, 1], 0)/1.95)**2)-1)*1.5
    def mouth(P):
        x, y, z = P.T; return np.maximum(smax(np.hypot(x, np.maximum(y-.80, 0))-.98, np.abs(x)-.98, .1), -z)
    raw(g, lambda P: smax(smax(rock(P), -cave(P)+.04*wobble(P, 4, 1), .08), -mouth(P), .10), ice)
    g.paint(lambda P, N: smooth(1.1, -.1, P[:, 1])*.55, deep).paint(lambda P, N: smooth(.25, .8, wobble(P, 2.6, 5))*.45, bright)
    g.paint(lambda P, N: (cave(P) < .13)*.60, '#6fb2ea').paint(lambda P, N: smooth(.62, .86, N[:, 1])*(cave(P) > .2), snow)
    part('glacier', g, (-3.0, -.25, -2.7), (3.0, 4.35, 2.7), .078)

    n = Frost(); n.limb([(0, -.05, 0), (0, .5, 0)], [.10, .07], '#7d6672', .02)
    for i, (y, h, r) in enumerate([(.20, .62, .46), (.50, .56, .37), (.80, .50, .28), (1.08, .44, .18)]):
        def f(P, y=y, h=h, r=r, i=i):
            a = np.arctan2(P[:, 2], P[:, 0]); q = np.hypot(P[:, 0], P[:, 2]); w = 1+.13*np.cos(a*8+i*1.3)+.05*np.cos(a*17)
            t_ = (P[:, 1]-y+.07*(q/r)**2)/h; lim = r*np.clip(1-t_, 0, 1.4)**.85*w
            return np.maximum((q-lim)*.62, -t_*h*.8)
        raw(n, f, '#4f8f96', .015)
    n.paint(lambda P, N: smooth(.1, -.7, N[:, 1])*.6, '#356a7c')
    n.paint(lambda P, N: smooth(-.10, .35, N[:, 1]+.30*wobble(P, 9, 2))*smooth(.24, .34, P[:, 1])*.95, snow)
    part('snowpine', n, (-.62, -.10, -.62), (.62, 1.62, .62), .040)

    k = Frost(); rs = np.random.RandomState(11)
    for i in range(9):
        a = i*2.4; d = V(np.cos(a), 0, np.sin(a)); h = rs.uniform(.42, .72); r = rs.uniform(.18, .34)
        tip = d*r+V(0, h, 0); mid = d*r*.45+V(0, h*.55, 0)
        k.limb([(0, -.05, 0), mid, tip], [.034, .026, .014], '#8b6788', .02)
        for s in (-1, 1):
            e = mid+(tip-mid)*.35+V(np.cos(a+s)*.14, .15, np.sin(a+s)*.14); k.limb([mid+(tip-mid)*.3, e], [.020, .011], '#a57a9c', .01)
            if (i+s) % 3 == 0: k.blob(e, (.040, .040, .040), '#e2557c', .004)
        k.blob(tip, (.042, .030, .042), snow, .01)
    k.blob((0, .0, 0), (.24, .09, .24), snow, .04)
    part('winterbush', k, (-.55, -.10, -.55), (.55, .92, .55), .022)

# ------------------------------------------------------------------ brotos
# O que nasce no corpo e cresce com a idade: base na origem, para cima, altura perto de 1.
def cogumelo(name, r, h, sh, bend, seed):
    s = Sculpt(); cream, cap, deep = '#fff0dc', '#e8358c', '#b81f70'
    s.limb([(0, -.10, 0), (bend, sh*.5, 0), (bend*.5, sh+h*.2, 0)], [.17, .105, .10], cream, .05)
    s.blob((bend*.8, sh*.72, 0), (.155, .030, .155), cream, .03)                       # anel do pé
    C = V(bend*.5, sh, 0); R = V(r, h, r)
    def chapeu(P):
        q = (P-C)/R; a = np.linalg.norm(q, axis=1); d = a*(a-1)/np.maximum(np.linalg.norm(q/R, axis=1), 1e-6)
        rad = np.hypot(P[:, 0]-C[0], P[:, 2])/r
        return smax(d, (sh+.10*h-.30*h*rad**2)-P[:, 1], .035)
    raw(s, chapeu, cap, .02)
    def lamelas(P):
        a = np.arctan2(P[:, 0]-C[0], P[:, 2]); rad = np.hypot(P[:, 0]-C[0], P[:, 2])/r
        under = smooth(.10, .02, P[:, 1]-(sh+.10*h-.30*h*rad**2))
        return -.022*(.5+.5*np.cos(a*22))**3*under*smooth(.28, .40, rad)*smooth(.98, .88, rad)
    s.groove(lamelas)
    s.paint(lambda P, N: smooth(-.15, -.45, N[:, 1])*smooth(.13, .17, np.hypot(P[:, 0]-C[0], P[:, 2])), '#ffc9dc')
    s.paint(lambda P, N: smooth(sh+h*.35, sh-h*.1, P[:, 1])*smooth(-.1, .3, N[:, 1])*smooth(r*.5, r, np.hypot(P[:, 0]-C[0], P[:, 2]))*.6, deep)
    rs = np.random.RandomState(seed)
    for i in range(11):
        t = np.sqrt((i+.25)/11)*.86; a = i*2.39996+seed; u = V(np.sin(a)*t, np.sqrt(1-t*t), np.cos(a)*t); q = rs.uniform(.045, .085)*r/.45
        s.blob(C+R*u, (q, q*.40, q), '#fff3e2', .006, rot(x=np.cos(a)*t*1.1, z=-np.sin(a)*t*1.1))
    e = r+.06; part(name, s, (-e+min(0, bend), -.10, -e), (e+max(0, bend), sh+h+.10, e), .033)

def brotos():
    cogumelo('shroom_a', .44, .42, .52, .04, 1)
    cogumelo('shroom_b', .60, .34, .60, -.06, 4)
    # Rocha vulcânica: lascas escuras com a raiz em brasa.
    s = Sculpt(); rs = np.random.RandomState(5)
    for x, z, h, w, lx, lz in ((0, 0, .95, .20, .05, -.30), (.20, .06, .62, .16, .45, -.15), (-.20, .05, .55, .16, -.48, -.12), (.03, .20, .42, .15, .08, .34)):
        raw(s, prism((x, -.08, z), (lx, 1, lz), h, w, 5), '#4a3540', .012)
    s.paint(lambda P, N: smooth(.30, .0, P[:, 1])*.85, '#ff7a22').paint(lambda P, N: smooth(.5, .9, N[:, 1])*.35, '#8a6a70')
    part('rockshard', s, (-.52, -.12, -.62), (.52, 1.02, .52), .034)
    # Ramo de folhas com uma florzinha.
    s = Sculpt(); s.limb([(0, -.08, 0), (.03, .30, 0), (-.02, .62, .02)], [.035, .028, .020], '#5d7a34', .01)
    for i in range(8):
        a = i*2.4; y = .06+i*.066; d = V(np.sin(a), .55, np.cos(a)); s.leaf((0, y, 0), V(0, y, 0)+d*(.40-.022*i), .11, .022, (0, 1, 0), '#4f9a45' if i % 2 else '#79b84e', .012, .15)
    for i in range(5):
        a = i*2*np.pi/5; s.leaf((-.02, .64, .02), (-.02+np.sin(a)*.19, .72, .02+np.cos(a)*.19), .080, .022, (0, 1, 0), '#fff2dc', .008)
    s.blob((-.02, .69, .02), (.055, .045, .055), '#f2b632', .006)
    part('sprig', s, (-.46, -.12, -.46), (.46, .86, .46), .0235)

if __name__ == '__main__':
    out = sys.argv[1]
    sys.modules['sculpt'] = sys.modules['__main__']      # quintal.py usa estas mesmas ferramentas
    import pandora, quintal
    for fn in (filhote_mochi, filhote_brasa, filhote_musgo, filhote_foxy, mochi, brasa, musgo, foxy, guardiao, cenario, moradas, vale, brotos, quintal.carro, quintal.carro_branco, quintal.sofa, quintal.bicicleta, quintal.poltrona, quintal.mesa, quintal.miudezas, quintal.plantas, pandora.pandora):
        if len(sys.argv) < 3 or fn.__name__ in sys.argv[2:]: fn()
    index = {}
    for name, (v, n, c, f, meta, *rig) in OUT.items():
        with open(f'{out}/{name}.bin', 'wb') as fh:
            for a, t in ((v, '<f4'), (n, '<f4'), (c if c.shape[1] == 4 else np.c_[c, np.ones(len(c))], '<f4'), (f, '<i4')): fh.write(a.astype(t).tobytes())
            if rig: fh.write(rig[0][0].astype('<i4').tobytes()); fh.write(rig[0][1].astype('<f4').tobytes())
        index[name] = dict(verts=len(v), tris=len(f), meta=meta)
        if rig: index[name]['joints'] = rig[1]
    json.dump(index, open(f'{out}/index.json', 'w'))
