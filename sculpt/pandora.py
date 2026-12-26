"""A Pandora: uma cachorra de verdade, no traço do jogo.

O corpo é uma peça só, com ossos, em vez de peças soltas: pelo branco e liso mostra
qualquer emenda. Um osso é dono das formas criadas depois de of('nome'); perto da
divisa, a pele é dos dois. Chão em y=0, ela olha para +z, a cernelha fica perto de 1.
"""
import numpy as np
from sculpt import (V, Sculpt, OUT, around, curve, front, finish, part, patch, rgb, ribbon, rot, sheet, smooth, unit)

FUR, CREAM, PINK, ROSE = '#efe9df', '#e6c79c', '#e79a90', '#c98078'
NOSE, NOSTRIL, LIP, RIM, CLAW = '#8a493f', '#3f1f1c', '#5d3733', '#6d453f', '#a87b70'

# Onde cada osso gira. L é o lado esquerdo dela, o do olho azul: x positivo.
JOINT = {
    'hips': (0, .84, -.40), 'chest': (0, .84, .02), 'neck': (0, .93, .27), 'head': (0, 1.29, .46),
    'tail0': (0, .93, -.60), 'tail1': (0, .945, -.77), 'tail2': (0, .955, -.94), 'tail3': (0, .960, -1.11), 'tail4': (0, .955, -1.27)}
for n, k in (('L', 1), ('R', -1)):
    JOINT |= {'ear'+n: (k*.115, 1.475, .455), 'arm'+n: (k*.115, .74, .235), 'fore'+n: (k*.125, .545, .185), 'hand'+n: (k*.122, .115, .225),
              'thigh'+n: (k*.105, .78, -.43), 'shin'+n: (k*.140, .535, -.335), 'foot'+n: (k*.130, .285, -.590)}
BONES = list(JOINT)

class Dog(Sculpt):
    ink = (.34, .47, .52)          # sombra quente no pelo branco
    def __init__(self): super().__init__(); self.owner, self.now, self.bare = [], 'chest', []
    def of(self, bone): self.tag(); self.now = bone; return self
    def tag(self): self.owner += [self.now]*(len(self.shapes)-len(self.owner)); return self
    def skin(self, mask, col, amount=1.0):
        """Pele à mostra: nariz, dentro da orelha, unha. Sem pelo e com mais brilho."""
        self.bare.append((mask, amount)); return self.paint(mask, col, amount)
    def bones(self, P, soft=.030):
        self.tag(); D = np.full((len(P), len(BONES)), 9.0)
        for (f, _, _), b in zip(self.shapes, self.owner): i = BONES.index(b); D[:, i] = np.minimum(D[:, i], f(P))
        W = np.exp(-(D-D.min(1, keepdims=True))/soft); W[W < .05] = 0
        I = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, I, 1); return I, w/w.sum(1, keepdims=True)

def ear(s, k):
    """Triângulo grande de ponta redonda, um pouco aberto para fora, com concha."""
    base, tip = V(k*.112, 1.440, .455), V(k*.200, 1.835, .440)
    L = np.linalg.norm(tip-base); y = (tip-base)/L; z = V(k*.38, .05, 1); z = unit(z-y*(z@y)); x = np.cross(y, z)*k
    T = [-.2, 0, .10, .25, .42, .60, .76, .88, .95, 1.0]; W = np.array([.080, .094, .102, .105, .097, .078, .054, .034, .021, .004])
    def local(P):
        q = P-base; t = (q@y)/L; u = q@x-.012*np.sin(np.clip(t, 0, 1)*3.14)      # a borda de fora é mais curva
        w = np.interp(t, T, W); return u, t, q@z-.42*u*u/.105+.030*np.sin(np.clip(t, 0, 1)*3.14), w
    def f(P):
        u, t, h, w = local(P); th = np.interp(t, [0, 1], [.034, .017])
        g = (np.sqrt((u/w)**2+(h/th)**2)-1)*np.minimum(w, th)
        return np.maximum(g, np.maximum(-.12-t, t-1)*L)
    s.shapes.append((f, rgb(FUR), .030))
    s.blob(tip-y*.022, (.020, .024, .012), FUR, .020, np.stack([x, y, z], 1))
    def inside(P, N):
        u, t, h, w = local(P); return smooth(.84, .62, np.abs(u)/w)*smooth(.96, .86, t)*smooth(-.06, .10, t)*smooth(.05, .35, N@z)*(np.linalg.norm(P-base, axis=1) < .6)
    def edge(P, N):
        u, t, h, w = local(P); return smooth(.02, .30, t)*(np.linalg.norm(P-base-y*.2, axis=1) < .30)*(P[:, 1] > 1.44)
    s.paint(edge, CREAM, .55); s.skin(inside, PINK, .95)
    s.paint(lambda P, N: inside(P, N)*smooth(.55, .05, local(P)[1])*smooth(.55, 0, np.abs(local(P)[0])/local(P)[3]), ROSE, .55)
    for u, h, l in ((-.052, .02, .15), (-.026, .0, .11), (.040, .0, .10), (.062, .03, .13)):      # pelos brancos na base
        b = base+x*u+y*(.02+h)+z*.030; s.leaf(b, b+y*l+x*(-u*.35)+z*.022, .026, .014, z, FUR, .008)

def paw(s, x, z, k, big=1.0):
    s.blob((x, .052, z), (.060*big, .050, .078*big), FUR, .035)
    for i, (dx, dz) in enumerate(((-.043, -.012), (-.015, .008), (.015, .008), (.043, -.012))):
        c = V(x+dx*big, .036, z+.066*big+dz); s.blob(c, (.0205, .034, .040), FUR, .007)
        p = c+V(dx*.10, -.010, .040)
        s.skin(lambda P, N, p=p: smooth(.017, .009, np.linalg.norm((P-p)*V(1.5, .9, 1), axis=1)), CLAW, .9)

def pandora():
    s = Dog()
    # Tronco: peito fundo, barriga recolhida, garupa arredondada.
    s.of('chest').blob((0, .800, .130), (.158, .205, .285), FUR, .1).blob((0, .865, .200), (.150, .165, .190), FUR, .10)
    for k in (-1, 1): s.blob((k*.060, .720, .335), (.088, .115, .085), FUR, .05)       # os dois músculos do peito
    s.of('hips').blob((0, .845, -.200), (.122, .128, .270), FUR, .12).blob((0, .850, -.440), (.140, .140, .185), FUR, .10)
    s.of('neck').limb([(0, .900, .220), (0, 1.080, .335), (0, 1.250, .430)], [.168, .142, .128], FUR, .12)
    # Cabeça: testa larga e lisa, focinho longo que afina pouco, bochecha discreta.
    s.of('head').blob((0, 1.375, .490), (.180, .158, .190), FUR, .06).blob((0, 1.420, .545), (.140, .100, .130), FUR, .06)
    s.limb([(0, 1.330, .600), (0, 1.300, .760), (0, 1.288, .850)], [.108, .076, .060], FUR, .075)
    s.limb([(0, 1.262, .580), (0, 1.243, .800)], [.080, .046], FUR, .045)               # queixo
    for k in (-1, 1): s.blob((k*.105, 1.300, .500), (.082, .092, .120), FUR, .06).blob((k*.030, 1.272, .845), (.036, .034, .042), FUR, .025)
    s.blob((0, 1.322, .900), (.049, .037, .036), NOSE, .010).blob((0, 1.300, .905), (.030, .028, .028), NOSE, .010)
    for n, k in (('L', 1), ('R', -1)): s.of('ear'+n); ear(s, k)
    # Pernas longas e finas.
    for n, k in (('L', 1), ('R', -1)):
        s.of('arm'+n).limb([(k*.100, .800, .220), (k*.128, .560, .195)], [.092, .066], FUR, .07)
        s.of('fore'+n).limb([(k*.128, .550, .190), (k*.124, .330, .215), (k*.122, .130, .225)], [.062, .049, .043], FUR, .05).blob((k*.122, .150, .228), (.047, .050, .048), FUR, .03)
        s.of('hand'+n).limb([(k*.122, .115, .225), (k*.122, .060, .245)], [.044, .046], FUR, .03); paw(s, k*.122, .262, k)
        s.of('thigh'+n).blob((k*.098, .700, -.420), (.082, .185, .150), FUR, .09, rot(x=-.25)).limb([(k*.120, .640, -.370), (k*.140, .545, -.345)], [.105, .080], FUR, .05)
        s.of('shin'+n).limb([(k*.140, .535, -.345), (k*.135, .400, -.480), (k*.130, .295, -.580)], [.080, .056, .043], FUR, .05)
        s.of('foot'+n).limb([(k*.130, .285, -.588), (k*.128, .070, -.545)], [.044, .043], FUR, .035); paw(s, k*.128, -.515, k)
    # Pelo mais comprido no pescoço e no peito, em mechas baixas.
    s.of('neck')
    for row, (y, z, n, l) in enumerate([(1.12, .355, 7, .15), (1.02, .315, 8, .16)]):
        for i in range(n):
            a = ((i-(n-1)/2)/((n-1)/2))*1.45; o = V(np.sin(a), 0, np.cos(a)); b = V(0, y, z-.02)+o*(.118+.012*row)
            s.leaf(b, b+unit(o*.30+V(.10*np.sin(i*2.3+row), -1, .02))*l, .062, .030, o, FUR, .022, .08)
    s.of('chest')
    for row, (y, z, n, l) in enumerate([(.91, .275, 7, .15), (.80, .285, 5, .13)]):
        for i in range(n):
            a = ((i-(n-1)/2)/((n-1)/2))*(1.10-.25*row); o = V(np.sin(a), 0, np.cos(a)); b = V(0, y, z)+o*V(.135, 0, .118)
            s.leaf(b, b+unit(o*.18+V(.12*np.sin(i*1.9+row*2), -1, -.05))*l, .058, .028, o, FUR, .022, .08)
    for n, k in (('L', 1), ('R', -1)):
        s.of('thigh'+n)
        for y, z, l in ((.70, -.545, .13), (.62, -.500, .12)): s.leaf((k*.100, y, z), (k*.112, y-l, z-.045), .050, .026, (k*.5, 0, -1), FUR, .025, .05)
        s.of('arm'+n).leaf((k*.125, .62, .145), (k*.130, .50, .105), .036, .022, (k*.3, 0, -1), FUR, .022)
    # Cauda: mais peluda que o corpo. Esculpida esticada; os ossos levantam ou baixam.
    path = [V(*JOINT['tail%d' % i]) for i in range(5)]+[V(0, .940, -1.420)]; r = [.046, .066, .086, .094, .080, .030]
    for i in range(5):
        s.of('tail%d' % i).limb([path[i], path[i+1]], [r[i], r[i+1]], FUR, .05)
        for j, a in enumerate(np.arange(5)*2*np.pi/5+i*.63):
            if i == 0: break
            o = V(np.sin(a), np.cos(a), 0); b = path[i]+o*r[i]*.55; s.leaf(b, b+V(0, 0, -.255+.03*(j % 2))+o*(.052 if i < 4 else -.03), .070, .034, o, FUR, .022, .05)
    # Creme na testa, nas orelhas, na cauda e atrás das pernas.
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-V(0, 1.53, .50))*V(1, 1.2, .8), axis=1)/.125)**2), CREAM, .50)
    s.paint(lambda P, N: smooth(-.70, -1.25, P[:, 2])*smooth(-.6, .5, N[:, 1]), CREAM, .55)
    s.paint(lambda P, N: smooth(.55, .15, P[:, 1])*smooth(.1, -.8, N[:, 2]), CREAM, .35)
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-V(0, .60, .0))*V(1, 1, .35), axis=1)/.10)**2), '#eebfae', .30)     # barriga rosada
    # Olhos: amendoados, contorno marrom-rosado. O rosto entre eles e o nariz é liso.
    p = s.surface((.086, 1.392, 1.2), (.086, 1.392, .3)); n = s.normal(p[None])[0]
    for k in (1, -1): s.paint(lambda P, N, e=p*V(k, 1, 1): np.exp(-(np.linalg.norm((P-e)*V(1, 1.15, .7), axis=1)/.072)**4), RIM, .45)
    s.skin(lambda P, N: smooth(.060, .050, np.linalg.norm((P-V(0, 1.316, .905))*V(1, 1.25, 1), axis=1))*smooth(.862, .876, P[:, 2]), NOSE, 1.0)
    s.paint(lambda P, N: smooth(.060, .050, np.linalg.norm((P-V(0, 1.316, .905))*V(1, 1.25, 1), axis=1))*smooth(.872, .885, P[:, 2])*smooth(.35, .95, N[:, 1]), '#b9786b', .55)
    step = STEP; v, n_, c, f = s.mesh((-.36, -.02, -1.62), (.36, 1.90, 1.00), step)
    bare = np.zeros(len(v))
    for m, am in s.bare: bare = np.maximum(bare, np.clip(m(v, n_)*am, 0, 1))
    OUT['pandora_body'] = (v, n_, np.c_[c, 1-bare], f, dict(eye=(p-V(*JOINT['head'])).tolist(), eye_normal=n.tolist()), s.bones(v), JOINT)
    print('pandora_body', len(v), 'v', len(f), 't')
    # Boca e narinas, presas à cabeça.
    view = around(0, .800, .070); h = V(*JOINT['head'])
    side = [(.000, 1.262), (.020, 1.252), (.050, 1.246), (.085, 1.250), (.115, 1.262), (.140, 1.280), (.155, 1.296)]
    bits = [ribbon(s, view, curve([(k*u, y) for u, y in side]), .0060, LIP, .003) for k in (1, -1)]
    bits += [ribbon(s, front, [(0, 1.288), (0, 1.262)], .0045, LIP, .003, False)]
    for k in (1, -1): bits.append(patch(s, front, k*.027-.013, k*.027+.013, lambda u, k=k: 1.318+.012*np.sqrt(max(0, 1-((u-k*.027)/.013)**2)), lambda u, k=k: 1.318-.010*np.sqrt(max(0, 1-((u-k*.027)/.013)**2)), NOSTRIL, .002, 10, 4))
    sheet('pandora_mouth', [(v-h, n, c, f) for v, n, c, f in bits])

STEP = float(__import__("os").environ.get("PASSO", .014))
