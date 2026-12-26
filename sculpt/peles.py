"""Relevo fino das peles e da pedra: texturas que se repetem sem emenda.
Uso: python3 sculpt/peles.py texturas/   (peles: relevo em RGB e tom no alfa, num arquivo só; pedra do cenário: _cor e _rel)"""
import sys, os
import numpy as np
from PIL import Image
S = 512
Y, X = np.mgrid[0:S, 0:S]/S
def ruido(seed, fx, fy, power=1.0):
    """Ruído que se repete: filtra ruído branco nas frequências."""
    f = np.fft.fft2(np.random.RandomState(seed).randn(S, S))
    u, v = np.fft.fftfreq(S)*S, np.fft.fftfreq(S)*S
    g = np.exp(-((u[None]/fx)**2+(v[:, None]/fy)**2)**power)
    n = np.fft.ifft2(f*g).real; return (n-n.mean())/n.std()
def grava(name, h, force, low, tint=None, junto=True):
    gx = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*force; gy = (np.roll(h, -1, 0)-np.roll(h, 1, 0))*force
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    k = np.clip((h-np.percentile(h, 2))/(np.percentile(h, 70)-np.percentile(h, 2)), 0, 1)
    c = low+(1-low)*k
    if tint is not None: c = c*tint
    n, c = np.uint8(np.clip(n*.5+.5, 0, 1)*255), np.uint8(np.clip(c, 0, 1)*255)
    if junto: Image.fromarray(np.dstack([n, c]), 'RGBA').save(f'{out}/{name}.png')
    else: Image.fromarray(n).save(f'{out}/{name}_rel.png'); Image.fromarray(c).save(f'{out}/{name}_cor.png')
def escamas(nx=8, ny=10):
    """Fileiras sobrepostas: a de cima cobre a raiz da de baixo."""
    rs = np.random.RandomState(4); h = np.full((S, S), -9.); tone = np.ones((S, S)); done = np.zeros((S, S), bool)
    for j in range(-2, ny+2):                       # de cima para baixo; a primeira que cobre fica
        for i in range(-1, nx+1):
            r = np.random.RandomState((j % ny)*37+(i % nx)); cx = i+.5*(j % 2)+.5; cy = j
            u = (X*nx-cx)/.60; v = (Y*ny-cy)/1.25
            d = np.where(v > 0, np.abs(u)**2.2+np.abs(v)**1.7, 9)
            m = (d < 1) & ~done
            h[m] = (.30+.55*v+.50*np.clip(1-d, 0, 1)**.45)[m]+r.uniform(-.05, .05)
            tone[m] = r.uniform(.90, 1.06); done |= m
    h[~done] = 0
    return h, tone
def pelo(seed, count, size, wide):
    """Mechas curtas, viradas para baixo, uma por cima da outra."""
    rs = np.random.RandomState(seed); h = np.zeros((S, S)); yy, xx = np.mgrid[0:S, 0:S]
    order = np.argsort(rs.rand(count))
    for k in range(count):
        cx, cy = rs.rand(2)*S; L = size*rs.uniform(.7, 1.3); w = wide*rs.uniform(.7, 1.3); a = rs.normal(0, .22); bend = rs.normal(0, .25)
        n = int(L+w+2); y = np.arange(-2, n); x = np.arange(-n, n+1); gx, gy = np.meshgrid(x, y); t = np.clip(gy/L, 0, 1)
        mid = gy*np.tan(a)+bend*L*t*t; ww = w*np.sqrt(np.clip(t*6, 0, 1))*(1-t)**.7+.01
        q = 1-((gx-mid)/ww)**2; ok = (q > 0) & (gy >= 0) & (gy <= L)
        val = (.25+.55*t+.40*np.sqrt(np.clip(q, 0, 1)))*(1+.15*rs.randn()); iy = (gy+int(cy)) % S; ix = (gx+int(cx)) % S
        old = h[iy, ix]; h[iy, ix] = np.where(ok, np.maximum(old*.72, val), old)
    return h
def pedra():
    h = .30*ruido(1, 6, 6)+.16*ruido(2, 22, 22)+.09*ruido(3, 80, 80)
    rs = np.random.RandomState(7)
    pits = ruido(5, 34, 34); h -= .55*np.clip(pits-1.35, 0, .8)              # furinhos
    # Rachaduras finas: divisas tortas entre lascas, que somem em alguns trechos.
    P = rs.rand(9, 2); wx = X+.045*ruido(8, 7, 7)+.010*ruido(9, 30, 30); wy = Y+.045*ruido(12, 7, 7)+.010*ruido(13, 30, 30)
    d = np.sort([np.hypot((wx-a+.5) % 1-.5, (wy-b+.5) % 1-.5) for a, b in P], axis=0)
    h -= 1.5*np.exp(-((d[1]-d[0])/.009)**2)*np.clip(ruido(10, 4, 4)+.9, 0, 1)
    return h
def placa():
    """Rocha vulcânica: lascas de alturas diferentes; as fendas ficam bem escuras (é onde brilha)."""
    rs = np.random.RandomState(12); P = rs.rand(26, 2); up = rs.uniform(-.12, .12, 26)
    wx = X+.012*ruido(21, 10, 10); wy = Y+.012*ruido(22, 10, 10)
    D = np.array([np.hypot((wx-a+.5) % 1-.5, (wy-b+.5) % 1-.5) for a, b in P]); o = np.argsort(D, axis=0)
    e = np.take_along_axis(D, o[1:2], 0)[0]-np.take_along_axis(D, o[:1], 0)[0]
    return 1.0-1.0*np.exp(-(e/.016)**2)+up[o[0]]*.6+.05*ruido(23, 40, 40)
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
h, tone = escamas(); grava('escama', h, 5.0, .66, tone)
grava('pelo', pelo(3, 5200, 46, 5.5), 4.0, .80)
grava('pedra', pedra(), 3.0, .74, junto=False)
grava('placa', placa(), 3.5, .10)
# Do quintal: máscaras, uma por canal. A cor é do shader (yard.gd), para acertar sem refazer a imagem.
soft = lambda h, a, b: np.clip((h-a)/(b-a), 0, 1)**2*(3-2*np.clip((h-a)/(b-a), 0, 1))
def torto(h, seed, force, f=6):
    """Entorta uma imagem que se repete, sem criar emenda."""
    from scipy.ndimage import map_coordinates
    y, x = np.mgrid[0:S, 0:S]; return map_coordinates(h, [y+force*ruido(seed, f, f), x+force*ruido(seed+1, f, f)], order=1, mode='grid-wrap')
def marmore():
    """Placas irregulares de dois tons (vermelho), com riscos claros que seguem a borda delas (verde)."""
    h = torto(ruido(43, 6, 6)+.50*ruido(44, 14, 14)+.20*ruido(45, 34, 34), 41, 13, 7)
    tone = .70*soft(h, -.85, .75)+.30*soft(h+.35*ruido(50, 26, 26), -2.0, 2.2)
    vein = np.max([k*np.exp(-((h-t+.10*ruido(51, 40, 40))/w)**2) for t, w, k in ((-.55, .085, 1), (.10, .060, .8), (.85, .075, .7))], 0)*soft(ruido(48, 7, 7), -1.0, .8)
    return np.dstack([tone, vein, soft(ruido(49, 90, 90), -2.5, 2.5)])
def cimento():
    """Manchas de uso (vermelho), rachaduras que nascem e somem (verde) e grão (azul)."""
    P = np.random.RandomState(31).rand(7, 2); wx = X+.030*ruido(61, 6, 6)+.007*ruido(62, 26, 26); wy = Y+.030*ruido(63, 6, 6)+.007*ruido(64, 26, 26)
    d = np.sort([np.hypot((wx-a+.5) % 1-.5, (wy-b+.5) % 1-.5) for a, b in P], axis=0)
    crack = np.exp(-((d[1]-d[0])/.0045)**2)*soft(ruido(65, 4, 4), -.1, .9); stain = torto(ruido(66, 3, 3)+.55*ruido(67, 9, 9)+.25*ruido(68, 26, 26), 69, 10)
    return np.dstack([soft(stain, -2.1, 2.1), crack, soft(.7*ruido(71, 60, 60)+.7*ruido(72, 150, 150), -2.4, 2.4)])
def toalha():
    """Ondas largas e tortas (vermelho) com uma linha escura encostada de um lado (verde)."""
    def wave(x, y): return np.sin(2*np.pi*(3*x+.34*np.sin(2*np.pi*(2*y+.10*np.sin(2*np.pi*x)))+.13*np.sin(2*np.pi*(3*y+x))))-.30*np.sin(2*np.pi*(2*y+x+.2))
    a, b = wave(X, Y), wave(X-.020, Y-.012); return np.dstack([soft(a, .28, .42), soft(b, .28, .42)*(1-soft(a, .28, .42)), soft(ruido(73, 120, 120), -2.5, 2.5)])
for nome, f in (('marmore', marmore), ('cimento', cimento), ('toalha', toalha)): Image.fromarray(np.uint8(np.clip(f(), 0, 1)*255)).save(f'{out}/{nome}.png')
grava('chifre', .5*ruido(11, 5, 46)+.25*ruido(12, 14, 90)+.12*ruido(13, 70, 70), 2.6, .62)
