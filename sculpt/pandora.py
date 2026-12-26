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
    'hips': (0, .80, -.40), 'chest': (0, .80, .02), 'neck': (0, .88, .26), 'head': (0, 1.095, .455),
    'tail0': (0, .885, -.565), 'tail1': (0, .885, -.72), 'tail2': (0, .880, -.88), 'tail3': (0, .875, -1.03), 'tail4': (0, .870, -1.17)}
for n, k in (('L', 1), ('R', -1)):
    JOINT |= {'ear'+n: (k*.128, 1.245, .450), 'arm'+n: (k*.120, .72, .225), 'fore'+n: (k*.128, .505, .185), 'hand'+n: (k*.124, .115, .225),
              'thigh'+n: (k*.112, .74, -.43), 'shin'+n: (k*.138, .500, -.360), 'foot'+n: (k*.130, .285, -.600)}
BONES = list(JOINT)
O = V(*JOINT['head'])
def at(x, y, z): return V(x, y, z)+O          # a cabeça é medida a partir do pivô dela
# Traço: quanto a cabeça e as patas crescem sobre a proporção das fotos, como no desenho
# aprovado. 1 é a medida das fotos. Muda o tamanho, nunca a forma do rosto.
HEAD, PAW = float(os.environ.get('CABECA', 1.08)), float(os.environ.get('PATA', 1.06))

class Dog(Sculpt):
    ink = (.33, .44, .48)          # sombra quente no pelo branco
    def __init__(self): super().__init__(); self.owner, self.now, self.bare = [], 'chest', []
    def of(self, bone): self.tag(); self.now = bone; return self
    def tag(self): self.owner += [self.now]*(len(self.shapes)-len(self.owner)); return self
    def limb(self, pts, rad, col, k=.06):
        """Um tubo curvo só, que se junta de uma vez ao resto: somado aos pedaços, cada emenda virava anel."""
        if len(pts) > 2: n = len(pts); q = 16 if STEP <= .012 else 5; pts = curve(pts, q); rad = np.interp(np.arange(len(pts))/q, range(n), rad)      # com 5, só no rascunho: deixa anéis na luz de raspão
        P0, R0 = np.array(pts, float), np.array(rad, float)
        def f(P):
            d = np.full(len(P), 9.0)
            for a, b, r1, r2 in zip(P0, P0[1:], R0, R0[1:]):
                ab = b-a; t = np.clip(((P-a)@ab)/(ab@ab), 0, 1); d = np.minimum(d, np.linalg.norm(P-(a+t[:, None]*ab), axis=1)-(r1+(r2-r1)*t))
            return d
        self.shapes.append((f, rgb(col), k)); return self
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

EYE = (.065, .054)          # meia largura e meia altura do olho; em pandora.gd, a mesma medida inteira

def ear(s, k):
    """Triângulo grande de ponta redonda, um pouco aberto para fora, com concha."""
    base, tip = at(k*.128, .150, -.005), at(k*.205, .438, -.018)
    L = np.linalg.norm(tip-base); y = (tip-base)/L; z = V(k*.38, .05, 1); z = unit(z-y*(z@y)); x = np.cross(y, z)*k
    T = [-.12, 0, .10, .25, .42, .60, .76, .88, .95, 1.0]; W = 1.06*np.array([.040, .090, .106, .110, .103, .085, .062, .042, .029, .012])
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
        u, t, h, w = local(P); return smooth(.02, .30, t)*(np.linalg.norm(P-base-y*.16, axis=1) < .26)*(P[:, 1] > base[1])
    s.paint(edge, CREAM, .30); s.skin(inside, PINK, .90)
    s.paint(lambda P, N: inside(P, N)*smooth(.55, .05, local(P)[1])*smooth(.55, 0, np.abs(local(P)[0])/local(P)[3]), ROSE, .55)

def paw(s, x, z, k, big=1.0):
    s.blob((x, .052, z), (.055*big, .043, .076*big), FUR, .035)
    for i, (dx, dz) in enumerate(((-.043, -.012), (-.015, .008), (.015, .008), (.043, -.012))):
        c = V(x+dx*big, .036, z+.066*big+dz); s.blob(c, (.0205, .034, .040), FUR, .007)
        p = c+V(dx*.10, -.010, .040)
        s.skin(lambda P, N, p=p: smooth(.017, .009, np.linalg.norm((P-p)*V(1.5, .9, 1), axis=1)), CLAW, .9)

def tail(s):
    """Cheia e macia: engorda depois da base e fecha em pincel. O pelo é risco comprido e raso;
    mecha por mecha virava pena, depois lagarta."""
    path = [V(*JOINT['tail%d' % i]) for i in range(5)]+[V(0, .866, -1.350)]; r = [.062, .086, .110, .116, .088, .012]
    for i in range(5): s.of('tail%d' % i).limb([path[i], path[i+1]], [r[i], r[i+1]], FUR, .06)
    s.smooth = len(s.shapes)
    for j in range(6): a = j*1.05+.3; o = V(np.sin(a), np.cos(a), 0); s.of('tail4').leaf(path[4]+o*.050, path[5]+o*.014-V(0, 0, .030*(j % 3)), .050, .024, o, FUR, .030)
    def hair(P):
        a = np.arctan2(P[:, 0], P[:, 1]-.875); z = P[:, 2]
        return .0055*(np.sin(6*a+7*z)+.6*np.sin(11*a-5*z+1))*smooth(-.64, -.86, z)*smooth(-1.36, -1.18, z)
    s.groove(hair)

def lids(s, p, n):
    """A pálpebra de cima cobre a beira do olho, que fica encaixado, e não pousado na pele."""
    z = unit(n*V(.95, 1, 1)*V(.85, .5, 1)); x = unit(np.cross(V(0, 1, 0), z)); y = np.cross(z, x); a, b = EYE
    fold = []
    for u in np.linspace(-.62, .96, 9):      # no meio cobre o olho; nas pontas some dentro da pele
        q = p+x*u*a*.92+y*b*.90*np.sqrt(1-u*u); near = s.surface(q+z*.12, q-z*.12)-z*.006; fold.append(near+(q+z*.010-near)*max(1-((u-.24)/.80)**2, 0))
    s.of('head')
    for k in (1, -1): s.limb([q*V(k, 1, 1) for q in fold], np.interp(np.linspace(0, 4, 9), range(5), [.001, .006, .011, .010, .003]), FUR, .020)

def style(v, I, w):
    """Cresce cabeça e patas pelo peso dos ossos: na divisa a mudança é macia."""
    own = lambda *names: (w*np.isin(I, [BONES.index(n) for n in names])).sum(1)[:, None]
    h = V(*JOINT['head']); v = v+(v-h)*(HEAD-1)*own('head', 'earL', 'earR')
    for n, k in (('L', 1), ('R', -1)):
        for bone, c in (('hand', (k*.122, 0, .250)), ('foot', (k*.128, 0, -.545))):
            low = smooth(.13, .07, v[:, 1:2]); v = v+(v-V(*c))*V(PAW-1, (PAW-1)*.5, PAW-1)*own(bone+n)*low
    return v

def pandora():
    s = Dog()
    # Tronco: costela funda e larga, cintura que sobe pouco, garupa redonda. Medido na foto de corpo inteiro.
    s.of('chest').blob((0, .755, .120), (.188, .240, .295), FUR, .1).blob((0, .850, .150), (.165, .155, .210), FUR, .10).blob((0, .770, -.060), (.176, .202, .240), FUR, .10)
    for k in (-1, 1): s.blob((k*.070, .720, .325), (.100, .150, .100), FUR, .08)       # os dois músculos do peito
    s.of('hips').blob((0, .806, -.190), (.158, .176, .290), FUR, .12).blob((0, .805, -.420), (.170, .178, .200), FUR, .10)
    s.of('neck').limb([(0, .830, .210), (0, .955, .330), (0, 1.070, .415)], [.216, .200, .180], FUR, .12)
    # Cabeça: crânio largo, bochecha cheia, focinho que nasce largo e afina em cunha.
    s.of('head').blob(at(0, .080, .010), (.200, .158, .190), FUR, .07).blob(at(0, .112, .085), (.150, .098, .125), FUR, .06)
    s.blob(at(0, .012, .185), (.100, .080, .150), FUR, .08)                              # a testa desce macia até o focinho
    s.limb([at(0, .004, .200), at(0, -.017, .300), at(0, -.028, .370)], [.098, .089, .078], FUR, .06)
    s.limb([at(0, -.045, .110), at(0, -.078, .322)], [.096, .055], FUR, .06)              # queixo
    for k in (-1, 1): s.blob(at(k*.108, .000, .050), (.092, .108, .135), FUR, .08).blob(at(k*.036, -.052, .366), (.045, .041, .050), FUR, .030)
    s.blob(at(0, -.002, .430), (.055, .039, .034), NOSE, .010).blob(at(0, -.026, .434), (.033, .030, .026), NOSE, .012)
    for n, k in (('L', 1), ('R', -1)): s.of('ear'+n); ear(s, k)
    # Pernas compridas, mas de cachorro forte: ombro e coxa têm músculo, a canela tem osso.
    for n, k in (('L', 1), ('R', -1)):
        s.of('arm'+n).blob((k*.122, .735, .190), (.086, .190, .130), FUR, .08, rot(x=.25)).limb([(k*.120, .700, .215), (k*.128, .510, .190)], [.104, .082], FUR, .06)
        s.of('fore'+n).limb([(k*.128, .510, .188), (k*.127, .400, .203), (k*.126, .270, .216), (k*.125, .195, .222), (k*.124, .125, .226)], [.082, .070, .057, .058, .059], FUR, .03)
        s.of('hand'+n).limb([(k*.124, .115, .226), (k*.124, .062, .245)], [.057, .055], FUR, .012); paw(s, k*.124, .262, k, 1.14)
        s.of('thigh'+n).blob((k*.110, .665, -.455), (.104, .225, .178), FUR, .09, rot(x=-.12)).limb([(k*.126, .600, -.405), (k*.138, .510, -.370)], [.122, .092], FUR, .05)
        s.of('shin'+n).limb([(k*.138, .505, -.370), (k*.135, .390, -.490), (k*.130, .290, -.590)], [.094, .068, .054], FUR, .03)
        s.of('foot'+n).limb([(k*.130, .285, -.596), (k*.128, .070, -.560)], [.055, .051], FUR, .012).blob((k*.130, .315, -.622), (.034, .046, .034), FUR, .03); paw(s, k*.128, -.532, k, 1.14)
    tail(s)
    # Creme na testa, nas orelhas, na cauda e atrás das pernas.
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-at(0, .24, .04))*V(1, 1.2, .8), axis=1)/.125)**2), CREAM, .12)
    s.paint(lambda P, N: smooth(-.70, -1.25, P[:, 2])*smooth(-.6, .5, N[:, 1]), CREAM, .14)
    s.paint(lambda P, N: smooth(.55, .15, P[:, 1])*smooth(.1, -.8, N[:, 2]), CREAM, .14)
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-V(0, .57, -.10))*V(1, 1, .35), axis=1)/.10)**2), '#eebfae', .22)     # barriga rosada
    # Olhos: amendoados, contorno marrom-rosado. O rosto entre eles e o nariz é liso.
    p = s.surface(at(.104, .100, .8), at(.104, .100, -.1)); n = s.normal(p[None])[0]
    lids(s, p, n)
    for k in (1, -1): s.paint(lambda P, N, e=p*V(k, 1, 1): np.exp(-(np.linalg.norm((P-e)*V(1, 1.15, .7), axis=1)/.066)**4), RIM, .26)
    s.skin(lambda P, N: smooth(.060, .050, np.linalg.norm((P-at(0, -.008, .421))*V(1, 1.25, 1), axis=1))*smooth(.378, .392, P[:, 2]-O[2]), NOSE, 1.0)
    s.paint(lambda P, N: smooth(.060, .050, np.linalg.norm((P-at(0, -.008, .421))*V(1, 1.25, 1), axis=1))*smooth(.388, .401, P[:, 2]-O[2])*smooth(.35, .95, N[:, 1]), '#94635a', .55)
    step = STEP; v, n_, c, f = s.mesh((-.36, -.02, -1.52), (.36, 1.72, 1.00), step)
    bare = np.zeros(len(v))
    for m, am in s.bare: bare = np.maximum(bare, np.clip(m(v, n_)*am, 0, 1))
    rig = s.bones(v); h = V(*JOINT['head']); joints = {b: (h+(V(*j)-h)*HEAD).tolist() if b.startswith('ear') else j for b, j in JOINT.items()}
    OUT['pandora_body'] = (style(v, *rig), n_, np.c_[c, 1-bare], f, dict(eye=((p-h)*HEAD).tolist(), eye_normal=n.tolist(), head_size=[HEAD]*3), rig, joints)
    print('pandora_body', len(v), 'v', len(f), 't')
    # Boca e narinas, presas à cabeça.
    view = around(0, .770, .075)
    side = [(u, y+O[1]) for u, y in ((.000, -.067), (.024, -.078), (.054, -.082), (.086, -.079), (.110, -.073), (.128, -.065))]
    bits = [ribbon(s, view, curve([(k*u, y) for u, y in side]), .0046, LIP, .0018) for k in (1, -1)]
    bits += [ribbon(s, front, [(0, O[1]-.041), (0, O[1]-.067)], .0040, LIP, .003, False)]
    for k in (1, -1): bits.append(ribbon(s, front, curve([(k*x, O[1]+y) for x, y in ((.021, -.022), (.032, -.017), (.040, -.007), (.048, -.010))]), .0062, NOSTRIL, .002))
    sheet('pandora_mouth', [((v-h)*HEAD, n, c, f) for v, n, c, f in bits])

STEP = float(__import__("os").environ.get("PASSO", .012))
