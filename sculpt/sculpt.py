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
    def mesh(self, lo, hi, step):
        ax = [np.arange(l, h+step, step) for l, h in zip(lo, hi)]
        G = np.stack(np.meshgrid(*ax, indexing='ij'), -1); P = G.reshape(-1, 3)
        d = np.concatenate([self.eval(P[i:i+200000]) for i in range(0, len(P), 200000)]).reshape(G.shape[:3])
        v, f, _, _ = marching_cubes(d, 0, spacing=(step,)*3); v = v+np.array(lo)
        n = self.normal(v); v = v-n*np.clip(self.eval(v), -step, step)[:, None]
        n = self.normal(v); _, c = self.eval(v, True)
        for m, col, am in self.paints:
            w = np.clip(m(v, n)*am, 0, 1)[:, None]; c = c*(1-w)+col*w
        ao = np.ones(len(v))
        for h, s in ((.05, .5), (.12, .35), (.24, .2)):
            ao -= s*np.clip(1-self.eval(v+n*h)/h, 0, 1)
        ao = np.clip(ao, .35, 1)[:, None]
        # Sombra levemente quente/arroxeada, em vez de cinza.
        c = c*(1-(1-ao)*np.array([.55, .72, .50]))
        a, b, e = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
        if np.mean(np.sum(np.cross(b-a, e-a)*n[f[:, 0]], 1)) > 0: f = f[:, ::-1]   # Godot: horário
        return v, n, np.clip(c, 0, 1), f

OUT = {}
def part(name, s, lo, hi, step, **meta):
    v, n, c, f = s.mesh(lo, hi, step)
    OUT[name] = (v, n, c, f, meta); print(f'{name:14s} {len(v):6d} v {len(f):6d} t')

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

def cheeks(s, x, y, z, col, r=.12, am=.75):
    for k in (-1, 1): s.paint(lambda P, N, k=k: np.exp(-(np.linalg.norm((P-V(k*x, y, z))*V(1, 1.35, .8), axis=1)/r)**3), col, am)
def dots(s, pts, r, col):
    for p in pts: s.paint(lambda P, N, p=np.array(p, float): smooth(r, r*.7, np.linalg.norm(P-p, axis=1)), col)

# ------------------------------------------------------------------ Mochi
def mochi():
    lilac, cool, pale, crest, line = '#b48be0', '#7d86d6', '#efe2fb', '#cda4f2', '#5d3b83'
    b = Sculpt()
    b.blob((0, .46, -.22), (.62, .37, .72), lilac, .1).blob((0, .60, -.30), (.50, .34, .55), lilac, .12)
    b.blob((0, .40, .28), (.40, .28, .34), lilac, .16).limb([(0, .48, .30), (0, .62, .56)], [.27, .25], lilac, .14)
    for s in (-1, 1): b.blob((s*.46, .34, .30), (.20, .16, .22), lilac, .12).blob((s*.40, .30, -.68), (.20, .15, .22), lilac, .12)
    b.limb([(.08, .80, -.48), (.10, 1.02, -.50)], [.17, .12], pale, .10)
    b.limb([(-.40, .66, 0), (-.50, .80, 0)], [.11, .07], pale, .08).limb([(.38, .62, .08), (.50, .74, .12)], [.10, .06], pale, .08)
    b.scales(.135, .030, lambda P: smooth(.36, .52, P[:, 1])*smooth(.52, .25, P[:, 2]))
    b.paint(lambda P, N: smooth(.15, -.85, P[:, 2])*.9, cool)
    b.paint(lambda P, N: smooth(.34, .20, P[:, 1])*smooth(.35, -.2, N[:, 1]), pale)
    b.paint(lambda P, N: smooth(.62, .92, P[:, 1])*smooth(.3, .9, N[:, 1])*.5, '#d9c4f7')
    part('spore_body', b, (-.85, -.02, -1.1), (.85, 1.25, .95), .026)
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
    m = face('spore', h, .285, .08, -.105, line)
    part('spore_head', h, (-.90, -.42, -1.0), (.90, 1.10, .78), .024, **m)
    a = Sculpt()
    a.limb([(-.04, .02, 0), (.20, -.03, .05), (.44, -.08, .0), (.70, -.13, -.18), (.90, -.17, -.40)], [.16, .165, .15, .115, .05], lilac, .06)
    a.blob((.46, -.10, -.08), (.36, .085, .22), lilac, .10, rot(y=.62))
    a.scales(.10, .020, lambda P: smooth(-.10, -.02, P[:, 1])*smooth(.12, .3, P[:, 0]), 3)
    a.paint(lambda P, N: smooth(.25, .95, P[:, 0]), cool); a.paint(lambda P, N: smooth(-.1, -.75, N[:, 1]), pale)
    part('spore_arm', a, (-.24, -.34, -.60), (1.05, .24, .32), .022)
    l = Sculpt(); l.limb([(-.02, .02, .02), (.14, -.05, -.08), (.30, -.10, -.28), (.40, -.13, -.44)], [.15, .15, .125, .06], cool, .06)
    l.blob((.24, -.10, -.22), (.17, .07, .24), cool, .08, rot(y=-.55)); l.paint(lambda P, N: smooth(-.1, -.75, N[:, 1]), pale)
    part('spore_leg', l, (-.22, -.30, -.60), (.56, .22, .24), .022)
    t = Sculpt(); t.limb([(0, .02, .12), (0, .02, -.10), (0, .05, -.30), (0, .12, -.46)], [.19, .15, .10, .045], cool, .06)
    part('spore_tail', t, (-.26, -.24, -.60), (.26, .28, .36), .022)

# ------------------------------------------------------------------ Faísca
def faisca():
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
    part('ember_body', b, (-.56, .04, -.82), (.56, 1.24, .56), .023)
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
    m = face('ember', h, .285, .05, -.135, line, .10, .028)
    part('ember_head', h, (-1.0, -.40, -.92), (1.0, 1.0, .70), .024, **m)
    l = Sculpt()
    l.limb([(0, .03, -.02), (.02, -.14, .0), (.02, -.25, .03)], [.155, .135, .125], body, .05).blob((.02, -.27, .08), (.145, .075, .17), body, .06)
    for t in (-1, 0, 1): l.blob((.02+t*.085, -.285, .20), (.052, .050, .065), body, .025).limb([(.02+t*.088, -.285, .245), (.02+t*.092, -.31, .295)], [.028, .008], '#4a2b33', .008)
    l.paint(lambda P, N: smooth(-.10, -.30, P[:, 1])*.45, deep)
    part('ember_leg', l, (-.24, -.40, -.24), (.28, .24, .38), .018)
    t = Sculpt(); t.limb([(0, .02, .14), (0, -.03, -.10), (0, .02, -.32), (0, .17, -.52), (0, .38, -.63), (0, .54, -.66)], [.21, .18, .14, .105, .075, .045], body, .06)
    for i, (y, z) in enumerate([(.17, -.12), (.18, -.32), (.30, -.50)]): t.leaf((0, y-.08, z+.05), (0, y+.12, z-.02-.02*i), .06, .05, (1, 0, 0), deep, .02)
    t.paint(lambda P, N: smooth(-.2, -.62, P[:, 2])*.7, deep); t.paint(lambda P, N: smooth(-.2, -.8, N[:, 1])*.8, pale)
    part('ember_tail', t, (-.28, -.28, -.80), (.28, .64, .40), .021)

# ------------------------------------------------------------------ Musgo
def musgo():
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
    part('moss_body', b, (-.70, .04, -1.0), (.70, 1.18, .70), .0215)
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
    m = face('moss', h, .28, .05, -.125, line, .08, .026)
    part('moss_head', h, (-.82, -.54, -.62), (.82, 1.0, .72), .0235, **m)
    e = Sculpt(); e.leaf((0, -.06, 0), (0, .86, -.02), .23, .055, (0, 0, 1), '#58b05f', .03, .22)
    e.leaf((0, .02, .035), (0, .70, .045), .14, .035, (0, 0, 1), '#d6f2a0', .02, .1)
    e.paint(lambda P, N: smooth(.014, .006, np.abs(P[:, 0]))*(N[:, 2] > .2), '#6fb95c')
    e.paint(lambda P, N: smooth(.62, .86, P[:, 1])*.7, '#ffd98a')
    part('moss_ear', e, (-.32, -.12, -.20), (.32, .92, .24), .0185)
    l = Sculpt(); l.limb([(0, .03, -.02), (.02, -.14, .0), (.02, -.25, .02)], [.15, .13, .125], body, .05).blob((.02, -.27, .07), (.14, .075, .16), bark, .06)
    for t in (-1, 0, 1): l.blob((.02+t*.082, -.285, .19), (.052, .050, .062), bark, .025)
    l.paint(lambda P, N: smooth(-.12, -.22, P[:, 1]+.015*np.sin(P[:, 0]*60)), bark)
    part('moss_leg', l, (-.24, -.40, -.24), (.28, .24, .34), .018)
    t = Sculpt(); t.limb([(0, .02, .12), (0, .04, -.12), (0, .14, -.30)], [.15, .12, .08], body, .05)
    for i, (a, L) in enumerate([(-.75, .42), (.75, .42), (-.38, .54), (.38, .54), (0, .62)]):
        base = V(0, .12, -.27); t.leaf(base, base+unit(V(np.sin(a)*.8, .95, -.55))*L, .13, .035, (0, .5, -1), leafs[i % 3], .02, .2)
    part('moss_tail', t, (-.42, -.18, -.72), (.42, .78, .30), .021)

# ------------------------------------------------------------------ estátua
def guardiao():
    """Dragão de pedra sentado, em baixa resolução: há várias delas no cenário."""
    a, d = '#b9adb4', '#8f8290'
    s = Sculpt()
    s.blob((0, .10, 0), (.36, .13, .36), d, .03).blob((0, .20, 0), (.29, .06, .29), a, .02)
    s.blob((0, .42, -.05), (.19, .24, .18), a, .06).blob((0, .56, .03), (.15, .17, .13), a, .08)
    for k in (-1, 1):
        s.blob((k*.15, .29, .06), (.10, .10, .15), a, .04).blob((k*.15, .24, .19), (.07, .04, .08), a, .03)
        s.limb([(k*.11, .54, .09), (k*.12, .40, .17), (k*.10, .27, .18)], [.055, .045, .045], a, .03)
        s.limb([(k*.08, .93, -.04), (k*.13, 1.04, -.09), (k*.14, 1.13, -.17)], [.045, .035, .010], d, .02)
        s.leaf((k*.16, .84, -.02), (k*.31, .90, -.08), .06, .02, (0, .1, 1), d, .02)
        for j, (x, y) in enumerate([(.44, .92), (.50, .70), (.40, .50)]):
            s.leaf((k*.10, .56, -.13), (k*x, y, -.26), .13, .028, (0, 0, 1), d if j % 2 else a, .03)
        s.blob((k*.075, .84, .185), (.032, .040, .02), '#4d4252', .006)
        s.blob((k*.08, .895, .165), (.05, .018, .03), a, .02, rot(z=k*.3))
    s.blob((0, .82, .02), (.185, .155, .165), a, .05).blob((0, .765, .15), (.10, .065, .10), a, .05)
    s.limb([(0, .30, -.18), (.14, .24, -.30), (.28, .22, -.20), (.33, .24, -.04)], [.08, .065, .05, .02], a, .04)
    s.limb([(0, .95, -.02), (0, 1.02, -.02)], [.07, .07], d, .02)
    s.blob((0, 1.10, 0), (.27, .11, .27), d, .02)
    s.groove(lambda P: -.09*smooth(.21, .15, np.hypot(P[:, 0], P[:, 2]))*smooth(1.08, 1.14, P[:, 1]))
    s.scales(.16, .010, lambda P: np.ones(len(P)), 9)
    s.paint(lambda P, N: smooth(.45, .9, N[:, 1])*smooth(.75, .1, P[:, 1])*.45, '#8fa06a')
    part('statue', s, (-.60, -.05, -.46), (.60, 1.30, .46), .031)

# ------------------------------------------------------------------ cenário
# Peças em tons claros e neutros: a cor final vem de cada cópia no jogo.
def raw(s, f, col, k=.03): s.shapes.append((f, rgb(col), k)); return s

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

if __name__ == '__main__':
    out = sys.argv[1]
    for fn in (mochi, faisca, musgo, guardiao, cenario, moradas): fn()
    index = {}
    for name, (v, n, c, f, meta) in OUT.items():
        with open(f'{out}/{name}.bin', 'wb') as fh:
            for a, t in ((v, '<f4'), (n, '<f4'), (np.c_[c, np.ones(len(c))], '<f4'), (f, '<i4')): fh.write(a.astype(t).tobytes())
        index[name] = dict(verts=len(v), tris=len(f), meta=meta)
    json.dump(index, open(f'{out}/index.json', 'w'))
