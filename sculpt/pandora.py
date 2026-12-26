"""A Pandora: uma cachorra de verdade, no traço do jogo.

O corpo é uma peça só, com ossos, em vez de peças soltas: pelo branco e liso mostra
qualquer emenda. Tronco, pescoço, cabeça e pernas são cascos (`loft`): seções tiradas do
contorno de lado e da largura de frente, em pontos de uma folha de modelo de quatro lados.
Bola somada em bola parece boneco de pelúcia. Chão em y=0, ela olha para +z, a cernelha
fica perto de 1.
"""
import os
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree
from sculpt import (V, Sculpt, OUT, curve, front, ribbon, rgb, sheet, smooth, unit)

FUR, CREAM, PINK, ROSE = '#dcdad6', '#dccbb0', '#d29a92', '#b57a72'
NOSE, NOSTRIL, LIP, RIM, CLAW = '#6b3b35', '#2f1817', '#5a3a37', '#7a544e', '#9a7168'
STEP = float(os.environ.get('PASSO', .012))
FINE = 10 if STEP <= .012 else 6

# A folha de modelo, em pontos: ela de lado, olhando para a esquerda, com o chão em 748.
PX = .002576
def L(x, y, w=0): return V(w*PX, (748-y)*PX, (590-x)*PX)

# Onde cada osso gira. L é o lado esquerdo dela, o do olho azul: x positivo.
JOINT = {'hips': L(735, 398), 'chest': L(585, 425), 'neck': L(522, 385), 'head': L(436, 262)}
JOINT |= {'tail%d' % i: V(0, .935, -.676-.134*i) for i in range(5)}
for n, k in (('L', 1), ('R', -1)):
    JOINT |= {'ear'+n: L(434, 205, k*45), 'arm'+n: L(512, 425, k*50), 'fore'+n: L(526, 520, k*53), 'hand'+n: L(500, 662, k*48),
              'thigh'+n: L(835, 405, k*46), 'shin'+n: L(812, 520, k*47), 'foot'+n: L(908, 625, k*50),
              'toe'+n: V(k*50*PX, .065, .262), 'pad'+n: V(k*55*PX, .065, -.822)}      # os dedos: a pata fica plana enquanto a perna gira
JOINT = {b: tuple(float(x) for x in p) for b, p in JOINT.items()}
BONES = list(JOINT)
# Quanto a cabeça cresce sobre a folha: no celular ela precisa ser lida de longe.
HEAD = float(os.environ.get('CABECA', 1.08))

class Dog(Sculpt):
    ink = (.33, .44, .48)          # sombra quente no pelo branco
    def __init__(self): super().__init__(); self.owner, self.now, self.bare, self.skins, self.smooth = [], 'chest', [], [], None
    def of(self, bone): self.tag(); self.now = bone; return self
    def tag(self): self.owner += [self.now]*(len(self.shapes)-len(self.owner)); return self
    def loft(self, secs, k=.06, bones=None, cap=(.03, .03), col=FUR):
        """Casco: cada seção é (de cima, de baixo, meia largura, desvio para o lado, ovo).

        Ovo positivo alarga em cima e afina embaixo. bones=[(osso, seção, seção)] reparte a pele."""
        def build(lo, hi, ends):
            S = [(*c, *(0, 0)[len(c)-3:]) for c in secs]; n = len(S)
            A, B = np.array([L(*c[0], c[3]) for c in S]), np.array([L(*c[1], c[3]) for c in S])
            run = lambda x: curve(x, FINE)
            C, D = run((A+B)/2), run((A-B)/2); w = run(np.c_[[c[2]*PX for c in S], [c[4] for c in S], np.zeros(n)])
            a, b, e = np.linalg.norm(D, axis=1), w[:, 0], w[:, 1]
            i, j = int(lo*FINE), int(hi*FINE)+1; C, D, a, b, e = C[i:j], D[i:j], a[i:j], b[i:j], e[i:j]
            T = np.gradient(C, axis=0); ds = np.linalg.norm(T, axis=1)[:, None]; T = T/ds
            N = D-T*(D*T).sum(1)[:, None]; N /= np.linalg.norm(N, axis=1)[:, None]; tree = cKDTree(C); last = len(C)-1
            Q = np.c_[C, T, N, a, b, e, ds]      # tudo o que muda ao longo do casco, numa tabela só
            def f(P):
                s = tree.query(P)[1].astype(float)
                for step in range(5):      # desliza até o ponto mais perto; parar no índice deixava rugas
                    i = np.clip(s.astype(int), 0, last-1); m = (s-i)[:, None]; R = Q[i]*(1-m)+Q[i+1]*m; q = P-R[:, :3]; t = (q*R[:, 3:6]).sum(1)
                    if step < 4: s = np.clip(s+.8*t/R[:, 12], 0, last)
                out = np.where(s <= 0, np.maximum(-t, 0)/ends[0], np.where(s >= last, np.maximum(t, 0)/ends[1], 0)); reach = 1/np.where(s <= 0, ends[0], ends[1])
                q = q-t[:, None]*R[:, 3:6]; u = (q*R[:, 6:9]).sum(1); v2 = np.maximum((q*q).sum(1)-u*u, 0); aa, bb = R[:, 9], R[:, 10]; bb = bb*np.clip(1+R[:, 11]*u/aa, .35, 1.6)
                r = np.sqrt((u/aa)**2+v2/bb**2+out**2); g = np.sqrt((u/aa**2)**2+v2/bb**4+(out*reach)**2)
                return r*(r-1)/np.maximum(g, 1e-6)
            return f
        self.tag(); self.shapes.append((build(0, len(secs)-1, cap), rgb(col), k)); self.owner.append(None if bones else self.now)
        for bone, lo, hi in bones or (): self.skins.append((build(lo, hi, (cap[0] if lo == 0 else .02, cap[1] if hi == len(secs)-1 else .02)), bone))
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
        P = np.stack([ax[0][i], ax[1][j], ax[2][k]], 1)
        with ThreadPoolExecutor(5) as crew: d[near] = np.concatenate(list(crew.map(self.eval, [P[a:a+40000] for a in range(0, len(P), 40000)])))
        return d
    def bones(self, P, F, soft=.030):
        """Peso de cada osso. Junta grossa dobra numa faixa larga, junta fina numa estreita: o peso escorre pela pele."""
        self.tag(); D = np.full((len(P), len(BONES)), 9.0)
        for f, b in [(s[0], b) for s, b in zip(self.shapes, self.owner) if b]+self.skins: i = BONES.index(b); D[:, i] = np.minimum(D[:, i], f(P))
        W = np.exp(-(D-D.min(1, keepdims=True))/soft); W /= W.sum(1, keepdims=True)
        e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]]); n = len(P)
        near = coo_matrix((np.ones(len(e)), e.T), (n, n)).tocsr(); near.data[:] = 1; near = diags(1/np.maximum(near.sum(1).A1, 1))@near
        side = np.array([1 if b[-1] == 'L' else -1 if b[-1] == 'R' else 0 for b in BONES]); own = np.where(side, smooth(-.012, .020, P[:, :1]*side), 1)
        thick = np.array([b in ('chest', 'hips', 'neck', 'armL', 'armR', 'thighL', 'thighR') for b in BONES]); wide = round(60*(.0121/STEP)**2)
        for i in range(wide):
            if i == wide//10: thin = W
            W = (.4*W+.6*(near@W))*own; W /= W.sum(1, keepdims=True)
        m = smooth(.45, .95, W[:, thick].sum(1))[:, None]; W = W*m+thin*(1-m); W[W < .03] = 0
        I = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, I, 1); return I, w/w.sum(1, keepdims=True)

EYE = (.056, .048)          # meia largura e meia altura do olho; em pandora.gd, a mesma medida inteira

def ear(s, k):
    """Triângulo grande de ponta redonda, um pouco aberto para fora, com concha."""
    base, tip = L(439, 206, k*38.5), L(423, 114, k*57); G = .86
    H = np.linalg.norm(tip-base); y = (tip-base)/H; z = V(k*.80, .05, 1); z = unit(z-y*(z@y)); x = np.cross(y, z)*k
    T = [-.22, 0, .12, .28, .45, .62, .77, .88, .95, 1.0]; W = G*np.array([.050, .098, .114, .118, .108, .087, .063, .042, .029, .012])
    def local(P):
        q = P-base; t = (q@y)/H; u = q@x-.002*np.sin(np.clip(t, 0, 1)*3.14)      # a borda de fora é mais curva
        w = np.interp(t, T, W); return u, t, q@z-.42*u*u/(.105*G)+.024*np.sin(np.clip(t, 0, 1)*3.14), w
    def f(P):
        u, t, h, w = local(P); th = np.interp(t, [0, 1], [.021, .0115])
        g = np.hypot(np.maximum(np.abs(u)-np.maximum(w-th, 0), 0), h)-th       # borda redonda, da grossura da orelha
        return np.maximum(g, np.maximum(-.22-t, t-1)*H)
    s.shapes.append((f, rgb(FUR), .026))
    def inside(P, N):      # embaixo, pelos brancos em pontas
        u, t, h, w = local(P); return smooth(.86, .66, np.abs(u)/w)*smooth(.95, .84, t)*smooth(.05, .35, N@z)*smooth(-.03, .03, t-.10-.34*smooth(.1, -1, u/w)**2-.10*np.abs(((u/w*2.6+.3) % 1)*2-1))
    def edge(P, N):
        u, t, h, w = local(P); return smooth(.02, .30, t)*(np.linalg.norm(P-base-y*.12, axis=1) < .20)*(P[:, 1] > base[1])
    s.paint(edge, CREAM, .22); s.skin(inside, PINK, .90)
    s.paint(lambda P, N: inside(P, N)*smooth(.55, .05, local(P)[1])*smooth(.55, 0, np.abs(local(P)[0])/local(P)[3]), ROSE, .55)

def paw(s, x, z, k, big=1.0):
    s.blob((x, .050, z), (.054*big, .042, .066*big), FUR, .035)
    for i, (dx, dz) in enumerate(((-.043, -.014), (-.015, .008), (.015, .008), (.043, -.014))):
        c = V(x+dx*big, .036, z+.060*big+dz); s.blob(c, (.0205*big, .035, .040), FUR, .007)
        p = c+V(dx*.10, -.012, .040)
        s.skin(lambda P, N, p=p: smooth(.015, .008, np.linalg.norm((P-p)*V(1.5, .9, 1), axis=1)), CLAW, .9)

def tail(s):
    """Cheia e macia: engorda depois da base e fecha em pincel. O pelo é risco comprido e raso;
    mecha por mecha virava pena, depois lagarta."""
    path = [V(*JOINT['tail%d' % i]) for i in range(5)]+[V(0, .935, -1.350)]; r = [.053, .070, .082, .083, .070, .008]
    px = lambda p, d: (590-p[2]/PX, 748-(p[1]+d)/PX)
    s.loft([(px(p, q), px(p, -q), q/PX*.94) for p, q in zip(path, r)], .05, [('tail%d' % i, i, i+1) for i in range(5)], (.05, .01))
    s.smooth = len(s.shapes)
    for j in range(5): a = j*1.26+.3; o = V(np.sin(a), np.cos(a), 0); s.of('tail4').leaf(path[4]+o*.026, path[5]+o*.012-V(0, 0, .022*(j % 3)), .036, .018, o, FUR, .026)
    def hair(P):
        a = np.arctan2(P[:, 0], P[:, 1]-.935); z = P[:, 2]
        return .0030*(np.sin(6*a+9*z)+.6*np.sin(11*a-7*z+1))*smooth(-.80, -.94, z)*smooth(-1.34, -1.20, z)
    s.groove(hair)

def lids(s, p, n):
    """A pálpebra de cima cobre a beira do olho, que fica encaixado, e não pousado na pele."""
    z = n; x = unit(np.cross(V(0, 1, 0), z)); y = np.cross(z, x); a, b = EYE; fold = []
    for u in np.linspace(-.80, .96, 9):      # no meio cobre o olho; nas pontas some dentro da pele
        q = p+x*u*a*.94+y*b*.98*np.sqrt(1-u*u); near = s.surface(q+z*.10, q-z*.10)-z*.005; fold.append(near+(q+z*.003-near)*max(1-((u-.10)/.90)**2, 0))
    fold = curve(fold, 3); R = np.interp(np.linspace(0, 4, len(fold)), range(5), [.001, .003, .0045, .004, .001]); s.of('head')
    for k in (1, -1): Sculpt.limb(s, [q*V(k, 1, 1) for q in fold], R, FUR, .012)
    s.tag()

def style(v, I, w):
    """Cresce a cabeça pelo peso dos ossos: na divisa a mudança é macia."""
    own = (w*np.isin(I, [BONES.index(n) for n in ('head', 'earL', 'earR')])).sum(1)[:, None]
    return v+(v-V(*JOINT['head']))*(HEAD-1)*own

def body(s):
    # Tronco: costela funda, cintura que sobe em curva suave, garupa. Mais largo em cima que na quilha.
    s.loft([((458, 386), (464, 470), 40), ((485, 360), (488, 505), 58, 0, .06), ((520, 348), (520, 521), 71, 0, .10), ((560, 346), (560, 525), 77, 0, .12),
            ((600, 350), (600, 520), 77, 0, .12), ((640, 351), (640, 508), 72, 0, .10), ((680, 351), (680, 493), 66, 0, .06), ((720, 349), (720, 484), 59),
            ((760, 347), (760, 482), 58), ((800, 351), (800, 478), 61), ((838, 356), (834, 464), 56, 0, .15), ((864, 369), (852, 440), 46, 0, .25), ((882, 388), (868, 420), 28, 0, .2)],
           .08, [('chest', 0, 6), ('hips', 6, 12)], (.04, .035))
    # Pescoço: afina atrás da mandíbula e abre em cone até virar ombro e peito.
    s.loft([((452, 198), (386, 296), 44), ((473, 211), (401, 317), 45), ((490, 249), (410, 351), 47), ((512, 291), (414, 391), 54), ((542, 327), (423, 432), 64), ((580, 346), (436, 475), 69)],
           .08, [('neck', 0, 4), ('chest', 4, 5)], (.03, .06))
    # Cabeça: o crânio é um ovo; o focinho é um casco que nasce dentro dele, atrás dos olhos.
    s.of('head').blob(L(402, 244), (60*PX, 58*PX, 53*PX), FUR, .035).blob(L(424, 252), (52*PX, 50*PX, 40*PX), FUR, .05)
    s.loft([((374, 232), (384, 309), 43), ((352, 242), (362, 312), 36.5, 0, -.25), ((336, 251), (344, 316), 32, 0, -.25), ((322, 258), (330, 319), 28.5, 0, -.20), ((309, 265), (316, 319), 26, 0, -.10), ((299, 271), (303, 315), 23), ((292, 277), (298, 307), 18)], .045, None, (.03, .012))
    for k in (-1, 1):
        s.blob(L(396, 256, k*40), (.044, .052, .080), FUR, .05)                          # bochecha
        s.blob(L(369, 219, k*25), (.036, .022, .028), FUR, .035)                         # sobrancelha
        s.blob(L(309, 300, k*14), (.034, .036, .046), FUR, .022)                         # beiço
    s.blob(L(289, 285), (.0455, .028, .027), NOSE, .008).blob(L(292, 295), (.029, .029, .024), NOSE, .010)
    for n, k in (('L', 1), ('R', -1)): s.of('ear'+n); ear(s, k); s.tag()
    for n, k in (('L', 1), ('R', -1)):
        s.of('chest').blob(L(452, 434, k*22), (.054, .076, .046), FUR, .08)              # os dois músculos do peito
        s.of('chest').blob(L(480, 488, 0), (.110, .060, .080), FUR, .09) if k > 0 else None      # quilha: o peito desce macio entre as pernas
        # Da escápula ao punho, uma perna só: larga no ombro, com cotovelo atrás.
        s.loft([((500, 368), (548, 368), 17, k*52), ((474, 405), (560, 405), 27, k*55), ((457, 448), (558, 448), 31, k*54), ((465, 490), (549, 490), 31, k*53.5), ((478, 524), (543, 524), 29.5, k*53.5),
                ((481, 560), (535, 560), 26.5, k*52.5), ((481, 600), (527, 600), 22, k*50), ((480, 638), (520, 638), 19.5, k*48), ((478, 663), (518, 663), 20.5, k*48), ((475, 690), (510, 690), 18.5, k*48), ((468, 722), (503, 722), 20, k*49)],
               .075, [('arm'+n, 0, 4), ('fore'+n, 4, 8), ('hand'+n, 8, 10)], (.04, .03))
        s.of('arm'+n).blob(L(500, 402, k*68), (.040, .070, .060), FUR, .035).blob(L(532, 462, k*68), (.043, .090, .052), FUR, .035)      # escápula e tríceps
        s.of('hand'+n).blob(L(515, 671, k*48), (.011, .012, .008), FUR, .022).of('toe'+n); paw(s, k*50*PX, .280, k, 1.04)
        # Coxa larga e chata, que desce em cunha até o jarrete; o tendão fica atrás. A linha do meio
        # quase não dobra: onde ela dobra fechado, o lado de dentro da curva vira vinco.
        s.loft([((804, 376), (872, 384), 24, k*37), ((790, 420), (889, 416), 37, k*46), ((786, 468), (893, 460), 40, k*47), ((792, 508), (891, 498), 36.5, k*47), ((805, 540), (890, 530), 32, k*49), ((828, 570), (893, 560), 26, k*52),
                ((855, 597), (907, 581), 21.5, k*52), ((875, 619), (926, 604), 18.5, k*50), ((889, 642), (931, 628), 19.5, k*51), ((893, 668), (929, 667), 18, k*51.5), ((894, 698), (928, 698), 18, k*53), ((890, 722), (926, 722), 20, k*54)],
               .085, [('thigh'+n, 0, 4), ('shin'+n, 4, 7.5), ('foot'+n, 7.5, 11)], (.06, .03))
        s.of('thigh'+n).blob(L(786, 450, k*36), (.045, .080, .066), FUR, .10)           # prega do flanco: segue a coxa, senão o joelho dobrado fica pontudo
        s.of('thigh'+n).blob(L(826, 462, k*70), (.047, .115, .095), FUR, .035).blob(L(858, 520, k*60), (.040, .100, .050), FUR, .035)      # quadríceps e a parte de trás da coxa
        s.of('pad'+n); paw(s, k*55*PX, -.812, k, 1.08)
    s.of('tail0'); tail(s)

def pandora():
    s = Dog(); body(s)
    # Creme bem fraco na testa, na cauda e atrás das pernas; barriga rosada.
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-L(400, 176))*V(1, 1.2, .8), axis=1)/.10)**2), CREAM, .12)
    s.paint(lambda P, N: smooth(-.80, -1.30, P[:, 2])*smooth(-.6, .5, N[:, 1]), CREAM, .12)
    s.paint(lambda P, N: smooth(.55, .15, P[:, 1])*smooth(.1, -.8, N[:, 2]), CREAM, .12)
    s.paint(lambda P, N: np.exp(-(np.linalg.norm((P-L(690, 490))*V(1, 1, .35), axis=1)/.09)**2), '#eebfae', .20)
    # Olhos: amendoados, no canto entre a testa e a bochecha, olhando para a frente e um pouco para fora.
    p = s.surface(L(300, 239, 32), L(420, 239, 32)); n = unit(s.normal(p[None])[0]*V(1, .3, 1))
    lids(s, p, n)
    for k in (1, -1): s.paint(lambda P, N, e=p*V(k, 1, 1): np.exp(-(np.linalg.norm((P-e)*V(1, 1.25, 1), axis=1)/.056)**4), RIM, .26)
    tip = lambda P, m: np.minimum(np.linalg.norm((P-L(289, 285))/V(.0455, .028, .027), axis=1), np.linalg.norm((P-L(292, 295))/V(.029, .029, .024), axis=1))/m
    s.skin(lambda P, N: smooth(1.10, 1.02, tip(P, 1)), NOSE, 1.0)
    s.paint(lambda P, N: smooth(1.10, 1.02, tip(P, 1))*smooth(.35, .95, N[:, 1]), '#94635a', .55)
    v, n_, c, f = s.mesh((-.32, -.02, -1.50), (.32, 1.72, .90), STEP)
    bare = np.zeros(len(v))
    for m, am in s.bare: bare = np.maximum(bare, np.clip(m(v, n_)*am, 0, 1))
    rig = s.bones(v, f); h = V(*JOINT['head']); joints = {b: (h+(V(*j)-h)*HEAD).tolist() if b.startswith('ear') else j for b, j in JOINT.items()}
    OUT['pandora_body'] = (style(v, *rig), n_, np.c_[c, 1-bare], f, dict(eye=((p-h)*HEAD).tolist(), eye_normal=n.tolist(), head_size=[HEAD]*3, front_paw=[50*PX, 0, .280], back_paw=[55*PX, 0, -.812]), rig, joints)
    print('pandora_body', len(v), 'v', len(f), 't')
    # Boca e narinas, presas à cabeça. A boca corre em volta do focinho: ângulo e altura.
    mid = L(318, 0)[2]; view = lambda u, y: ((2*np.sin(u/.08), y, mid+2*np.cos(u/.08)), (0, y, mid))
    line = [(np.radians(a)*.08, L(0, y)[1]) for a, y in ((0, 309), (35, 311.5), (70, 309.5), (100, 305.5), (120, 301), (134, 296))]
    bits = [ribbon(s, view, curve([(k*u, y) for u, y in line]), .0036, LIP, .0014) for k in (1, -1)]
    bits += [ribbon(s, front, [(0, L(0, 303)[1]), (0, L(0, 311)[1])], .0030, LIP, .002, False)]
    for k in (1, -1): bits.append(ribbon(s, front, curve([(k*x, L(0, y)[1]) for x, y in ((.016, 293), (.024, 292), (.031, 288.5), (.037, 289.5))]), .0050, NOSTRIL, .0016))
    # Olho fechado: um risco só, deitado na pele. O do outro lado é o espelho.
    x = unit(np.cross(V(0, 1, 0), n)); y = np.cross(n, x); a, b = EYE
    shut = lambda u, w: (p+x*u+y*w+n*.10, p+x*u+y*w-n*.10)
    sheet('pandora_shut', [((v-h)*HEAD, m, c, f) for v, m, c, f in [ribbon(s, shut, [(a*u, b*(.45*u*u-.55)) for u in np.linspace(-.92, .92, 13)], .0052, LIP, .0022)]])
    sheet('pandora_mouth', [((v-h)*HEAD, n, c, f) for v, n, c, f in bits])
