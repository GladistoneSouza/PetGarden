"""A Pandora: uma cachorra de verdade, no traço do jogo.

O corpo é uma peça só, com ossos, em vez de peças soltas: pelo branco e liso mostra
qualquer emenda. Um osso é dono das formas criadas depois de of('nome'); perto da
divisa, a pele é dos dois. Chão em y=0, ela olha para +z, a cernelha fica perto de 1.
"""
import os
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from sculpt import (V, Sculpt, OUT, around, curve, front, finish, part, patch, rgb, ribbon, rot, sheet, smooth, unit)

FUR, CREAM, PINK, ROSE = '#dcdad6', '#dccbb0', '#d29a92', '#b57a72'
NOSE, NOSTRIL, LIP, RIM, CLAW = '#6b3b35', '#2f1817', '#5a3a37', '#7a544e', '#9a7168'

# Onde cada osso gira. L é o lado esquerdo dela, o do olho azul: x positivo.
JOINT = {
    'hips': (0, .84, -.40), 'chest': (0, .84, .02), 'neck': (0, .93, .27), 'head': (0, 1.29, .46),
    'tail0': (0, .93, -.60), 'tail1': (0, .945, -.77), 'tail2': (0, .955, -.94), 'tail3': (0, .960, -1.11), 'tail4': (0, .955, -1.27)}
for n, k in (('L', 1), ('R', -1)):
    JOINT |= {'ear'+n: (k*.115, 1.475, .455), 'arm'+n: (k*.115, .74, .235), 'fore'+n: (k*.125, .545, .185), 'hand'+n: (k*.122, .115, .225),
              'thigh'+n: (k*.105, .78, -.43), 'shin'+n: (k*.140, .535, -.335), 'foot'+n: (k*.130, .285, -.590)}
BONES = list(JOINT)
# Traço: quanto a cabeça e as patas crescem sobre a proporção das fotos, como no desenho
# aprovado. 1 é a medida das fotos. Muda o tamanho, nunca a forma do rosto.
HEAD, PAW = float(os.environ.get('CABECA', 1.18)), float(os.environ.get('PATA', 1.14))

class Dog(Sculpt):
    ink = (.33, .44, .48)          # sombra quente no pelo branco
    def __init__(self): super().__init__(); self.owner, self.now, self.bare = [], 'chest', []
    def of(self, bone): self.tag(); self.now = bone; return self
    def tag(self): self.owner += [self.now]*(len(self.shapes)-len(self.owner)); return self
    def limb(self, pts, rad, col, k=.06, joint=.001):
        """Curva em vez de quinas, com emenda quase seca: somar macio engordava cada junta da perna fina."""
        if len(pts) > 2: n = len(pts); pts = curve(pts, 5); rad = np.interp(np.arange(len(pts))/5, range(n), rad)
        for i in range(len(pts)-1): super().limb(pts[i:i+2], rad[i:i+2], col, k if i == 0 else joint)
        return self
    def skin(self, mask, col, amount=1.0):
        """Pele à mostra: nariz, dentro da orelha, unha. Sem pelo e com mais brilho."""
        self.bare.append((mask, amount)); return self.paint(mask, col, amount)
    def air(self, P):
        """Mecha quase não faz sombra: somada em pelo branco, a sombra delas parece sujeira."""
        full, self.shapes = self.shapes, self.shapes[:self.smooth]; d = self.eval(P); self.shapes = full; return .7*d+.3*self.eval(P)
    def field(self, ax, n=5):
        """Só calcula fino perto da pele; longe dela, vale a conta grossa."""
        big = [np.append(a[::n], a[::n][-1]+n*(a[1]-a[0])) for a in ax]; D = super().field(big)
        C = np.minimum.reduce([D[i:i-1 or None, j:j-1 or None, k:k-1 or None] for i in (0, 1) for j in (0, 1) for k in (0, 1)])
        A = np.minimum.reduce([abs(D)[i:i-1 or None, j:j-1 or None, k:k-1 or None] for i in (0, 1) for j in (0, 1) for k in (0, 1)])
        up = lambda X: X.repeat(n, 0).repeat(n, 1).repeat(n, 2)[:len(ax[0]), :len(ax[1]), :len(ax[2])]
        d = up(C); near = up(A) < 2.2*n*(ax[0][1]-ax[0][0]); i, j, k = np.nonzero(near)
        P = np.stack([ax[0][i], ax[1][j], ax[2][k]], 1); 
        with ThreadPoolExecutor(5) as crew: d[near] = np.concatenate(list(crew.map(self.eval, [P[a:a+40000] for a in range(0, len(P), 40000)])))
        return d
    def bones(self, P, soft=.030):
        self.tag(); D = np.full((len(P), len(BONES)), 9.0)
        for (f, _, _), b in zip(self.shapes, self.owner): i = BONES.index(b); D[:, i] = np.minimum(D[:, i], f(P))
        W = np.exp(-(D-D.min(1, keepdims=True))/soft); W[W < .05] = 0
        I = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, I, 1); return I, w/w.sum(1, keepdims=True)

def ear(s, k):
    """Triângulo grande de ponta redonda, um pouco aberto para fora, com concha."""
    base, tip = V(k*.112, 1.440, .455), V(k*.212, 1.835, .440)
    L = np.linalg.norm(tip-base); y = (tip-base)/L; z = V(k*.38, .05, 1); z = unit(z-y*(z@y)); x = np.cross(y, z)*k
    T = [-.12, 0, .10, .25, .42, .60, .76, .88, .95, 1.0]; W = 1.08*np.array([.040, .090, .106, .110, .103, .085, .062, .042, .029, .012])
    def local(P):
        q = P-base; t = (q@y)/L; u = q@x-.012*np.sin(np.clip(t, 0, 1)*3.14)      # a borda de fora é mais curva
        w = np.interp(t, T, W); return u, t, q@z-.42*u*u/.105+.030*np.sin(np.clip(t, 0, 1)*3.14), w
    def f(P):
        u, t, h, w = local(P); th = np.interp(t, [0, 1], [.026, .0135])
        g = np.hypot(np.maximum(np.abs(u)-np.maximum(w-th, 0), 0), h)-th       # borda redonda, da grossura da orelha
        return np.maximum(g, np.maximum(-.12-t, t-1)*L)
    s.shapes.append((f, rgb(FUR), .030))
    def inside(P, N):
        u, t, h, w = local(P); return smooth(.84, .62, np.abs(u)/w)*smooth(.95, .84, t)*smooth(.05, .35, N@z)*smooth(-.03, .03, t-.20-.30*smooth(.0, -1, u/w)**2-.13*np.abs(((u/w*2.6+.3) % 1)*2-1))      # embaixo, pelos brancos em pontas*(np.linalg.norm(P-base, axis=1) < .6)
    def edge(P, N):
        u, t, h, w = local(P); return smooth(.02, .30, t)*(np.linalg.norm(P-base-y*.2, axis=1) < .30)*(P[:, 1] > 1.44)
    s.paint(edge, CREAM, .60); s.skin(inside, PINK, .90)
    s.paint(lambda P, N: inside(P, N)*smooth(.55, .05, local(P)[1])*smooth(.55, 0, np.abs(local(P)[0])/local(P)[3]), ROSE, .55)

def paw(s, x, z, k, big=1.0):
    s.blob((x, .052, z), (.055*big, .043, .076*big), FUR, .035)
    for i, (dx, dz) in enumerate(((-.043, -.012), (-.015, .008), (.015, .008), (.043, -.012))):
        c = V(x+dx*big, .036, z+.066*big+dz); s.blob(c, (.0205, .034, .040), FUR, .007)
        p = c+V(dx*.10, -.010, .040)
        s.skin(lambda P, N, p=p: smooth(.017, .009, np.linalg.norm((P-p)*V(1.5, .9, 1), axis=1)), CLAW, .9)

def ruff(s):
    """Pelo mais denso no pescoço e no peito: mechas em telhado, a ponta de cima cobrindo a
    raiz de baixo. A raiz fica enterrada; raiz para fora vira rachadura no pelo liso."""
    out = []; rs = np.random.RandomState(4)
    for row, (y, n) in enumerate([(1.150, 7), (1.085, 8), (1.020, 9), (.955, 8), (.890, 9), (.825, 8)]):
        for i in range(n):
            a = (i-(n-1)/2)*.285+rs.uniform(-.06, .06); y0 = y+rs.uniform(-.030, .030); l = rs.uniform(.14, .19)
            z = np.interp(y, [.72, .9, 1.17], [.16, .22, .36]); o = lambda a, h: (V(0, h, z)+2*V(np.sin(a), 0, np.cos(a)), V(0, h, z))
            b, t = s.surface(*o(a, y0)), s.surface(*o(a*.95+rs.uniform(-.06, .06), max(y0-l, .66))); f = unit(V(np.sin(a), 0, np.cos(a)))
            out.append(('neck' if y > 1.0 else 'chest', b-f*.022, t+f*((.011 if y > 1 else .006)-.004*abs(a)), rs.uniform(.032, .042), .019, f))
    for k, n in ((1, 'L'), (-1, 'R')):
        for y, x, l in ((.80, .075, .16), (.75, .125, .15), (.69, .085, .15), (.66, .130, .14)):
            b, t = s.surface((k*x, y, -1.2), (k*x, y, -.3)), s.surface((k*x, y-l, -1.2), (k*x, y-l, -.1))
            out.append(('thigh'+n, b+V(0, 0, .022), V(k*x, y-l, max(t[2], b[2]-.02))+V(0, 0, -.016), .046, .019, V(k*.25, 0, -1)))
    return out

def tail(s, more):
    path = [V(*JOINT['tail%d' % i]) for i in range(5)]+[V(0, .940, -1.440)]; r = [.050, .072, .094, .106, .092, .022]
    P = curve(path, 8); R = np.interp(np.arange(len(P))/8, range(6), r)
    for i in range(5): s.of('tail%d' % i).limb([path[i], path[i+1]], [r[i], r[i+1]], FUR, .05)
    for j in range(30):
        i = int(4+j*.95); a = j*2.4; o = V(np.sin(a), np.cos(a), 0); e = min(i+10, len(P)-1)
        last = i+13 > len(P); more.append(('tail%d' % min(4, i//8), P[i]+o*(R[i]-.008), (P[-1]+V(0, 0, -.05+.012*(j % 3)) if last else P[e])+o*(.003 if last else R[e]*.97+.016), .058, .020, o))
    s.smooth = len(s.shapes)
    for bone, b, t, w, th, f in more: s.of(bone).leaf(b, t, w, th, f, FUR, .008 if 'tail' in bone else .016)

def style(v, I, w):
    """Cresce cabeça e patas pelo peso dos ossos: na divisa a mudança é macia."""
    own = lambda *names: (w*np.isin(I, [BONES.index(n) for n in names])).sum(1)[:, None]
    h = V(*JOINT['head']); v = v+(v-h)*(HEAD-1)*own('head', 'earL', 'earR')
    for n, k in (('L', 1), ('R', -1)):
        for bone, c in (('hand', (k*.122, 0, .250)), ('foot', (k*.128, 0, -.525))):
            low = smooth(.13, .07, v[:, 1:2]); v = v+(v-V(*c))*V(PAW-1, (PAW-1)*.5, PAW-1)*own(bone+n)*low
    return v

def pandora():
    s = Dog()
    # Tronco: peito fundo, barriga recolhida, garupa arredondada.
    s.of('chest').blob((0, .800, .130), (.158, .205, .285), FUR, .1).blob((0, .860, .190), (.150, .150, .190), FUR, .10)
    for k in (-1, 1): s.blob((k*.060, .720, .335), (.088, .115, .085), FUR, .05)       # os dois músculos do peito
    s.of('hips').blob((0, .868, -.190), (.124, .126, .290), FUR, .12).blob((0, .862, -.440), (.142, .142, .190), FUR, .10)
    s.of('neck').limb([(0, .900, .220), (0, 1.080, .335), (0, 1.250, .430)], [.168, .142, .128], FUR, .12)
    # Cabeça: testa larga e lisa, focinho longo que afina pouco, bochecha discreta.
    s.of('head').blob((0, 1.375, .490), (.180, .158, .190), FUR, .06).blob((0, 1.420, .545), (.140, .100, .130), FUR, .06)
    s.limb([(0, 1.312, .600), (0, 1.274, .760), (0, 1.256, .870)], [.106, .085, .070], FUR, .070)
    s.limb([(0, 1.250, .580), (0, 1.210, .820)], [.080, .046], FUR, .045)               # queixo
    for k in (-1, 1): s.blob((k*.092, 1.305, .505), (.076, .090, .120), FUR, .06).blob((k*.032, 1.236, .866), (.038, .036, .044), FUR, .025)
    s.blob((0, 1.286, .926), (.053, .038, .034), NOSE, .010).blob((0, 1.262, .930), (.032, .030, .026), NOSE, .012)
    for n, k in (('L', 1), ('R', -1)): s.of('ear'+n); ear(s, k)
    # Pernas longas e finas.
    for n, k in (('L', 1), ('R', -1)):
        s.of('arm'+n).limb([(k*.100, .800, .220), (k*.128, .560, .195)], [.092, .066], FUR, .07)
        s.of('fore'+n).limb([(k*.128, .550, .190), (k*.124, .330, .215), (k*.122, .130, .225)], [.066, .051, .043], FUR, .025)
        s.of('hand'+n).limb([(k*.122, .115, .225), (k*.122, .060, .245)], [.043, .045], FUR, .012); paw(s, k*.122, .262, k)
        s.of('thigh'+n).blob((k*.098, .700, -.420), (.086, .195, .165), FUR, .09, rot(x=-.25)).limb([(k*.120, .640, -.370), (k*.140, .545, -.345)], [.105, .080], FUR, .05)
        s.of('shin'+n).limb([(k*.140, .535, -.345), (k*.135, .400, -.480), (k*.130, .295, -.580)], [.082, .058, .044], FUR, .025)
        s.of('foot'+n).limb([(k*.130, .285, -.588), (k*.128, .070, -.545)], [.044, .043], FUR, .012); paw(s, k*.128, -.515, k)
    tail(s, ruff(s))
    # Creme na testa, nas orelhas, na cauda e atrás das pernas.
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-V(0, 1.53, .50))*V(1, 1.2, .8), axis=1)/.125)**2), CREAM, .34)
    s.paint(lambda P, N: smooth(-.70, -1.25, P[:, 2])*smooth(-.6, .5, N[:, 1]), CREAM, .42)
    s.paint(lambda P, N: smooth(.55, .15, P[:, 1])*smooth(.1, -.8, N[:, 2]), CREAM, .35)
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-V(0, .60, .0))*V(1, 1, .35), axis=1)/.10)**2), '#eebfae', .30)     # barriga rosada
    # Olhos: amendoados, contorno marrom-rosado. O rosto entre eles e o nariz é liso.
    p = s.surface((.086, 1.398, 1.2), (.086, 1.398, .3)); n = s.normal(p[None])[0]
    for k in (1, -1): s.paint(lambda P, N, e=p*V(k, 1, 1): np.exp(-(np.linalg.norm((P-e)*V(1, 1.15, .7), axis=1)/.080)**4), RIM, .42)
    s.skin(lambda P, N: smooth(.060, .050, np.linalg.norm((P-V(0, 1.282, .915))*V(1, 1.25, 1), axis=1))*smooth(.872, .886, P[:, 2]), NOSE, 1.0)
    s.paint(lambda P, N: smooth(.060, .050, np.linalg.norm((P-V(0, 1.282, .915))*V(1, 1.25, 1), axis=1))*smooth(.882, .895, P[:, 2])*smooth(.35, .95, N[:, 1]), '#94635a', .55)
    step = STEP; v, n_, c, f = s.mesh((-.36, -.02, -1.62), (.36, 1.90, 1.00), step)
    bare = np.zeros(len(v))
    for m, am in s.bare: bare = np.maximum(bare, np.clip(m(v, n_)*am, 0, 1))
    rig = s.bones(v); h = V(*JOINT['head']); joints = {b: (h+(V(*j)-h)*HEAD).tolist() if b.startswith('ear') else j for b, j in JOINT.items()}
    OUT['pandora_body'] = (style(v, *rig), n_, np.c_[c, 1-bare], f, dict(eye=((p-h)*HEAD).tolist(), eye_normal=n.tolist(), head_size=[HEAD]*3), rig, joints)
    print('pandora_body', len(v), 'v', len(f), 't')
    # Boca e narinas, presas à cabeça.
    view = around(0, .800, .070)
    side = [(.000, 1.224), (.022, 1.214), (.050, 1.210), (.080, 1.213), (.105, 1.221), (.126, 1.233)]
    bits = [ribbon(s, view, curve([(k*u, y) for u, y in side]), .0046, LIP, .003) for k in (1, -1)]
    bits += [ribbon(s, front, [(0, 1.250), (0, 1.224)], .0040, LIP, .003, False)]
    for k in (1, -1): bits.append(ribbon(s, front, curve([(k*.020, 1.268), (k*.030, 1.273), (k*.037, 1.283), (k*.045, 1.280)]), .0062, NOSTRIL, .002))
    sheet('pandora_mouth', [((v-h)*HEAD, n, c, f) for v, n, c, f in bits])

STEP = float(__import__("os").environ.get("PASSO", .012))
