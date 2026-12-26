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
# Mármore da cerâmica: nuvens no vermelho, veios finos no verde, grão no azul. A cor é do shader (yard.gd).
def marmore():
    soft = lambda h, a, b: np.clip((h-a)/(b-a), 0, 1)
    wx, wy = .55*ruido(41, 5, 5), .55*ruido(42, 5, 5)
    cloud = ruido(43, 4, 4)+.40*ruido(44, 9, 9)+.10*ruido(45, 24, 24)
    vein = np.exp(-((ruido(46, 4, 4)+.25*wx+.16*ruido(47, 18, 18))/.075)**2)*soft(ruido(48, 4, 4)+.3*wy, -.2, 1.2)
    return np.dstack([soft(cloud, -2.6, 2.6), vein, soft(ruido(49, 90, 90), -2.5, 2.5)])
Image.fromarray(np.uint8(marmore()*255)).save(f'{out}/marmore.png')
grava('chifre', .5*ruido(11, 5, 46)+.25*ruido(12, 14, 90)+.12*ruido(13, 70, 70), 2.6, .62)
