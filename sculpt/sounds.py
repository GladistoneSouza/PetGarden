"""Todos os sons do jogo, sintetizados do zero (numpy + ffmpeg). Nada de terceiros.

Uso: python3 sculpt/sounds.py sounds/ [começo dos nomes...]
Sem nomes, grava tudo; "frost" grava só o que tem frost no nome.
Os ambientes e músicas são circulares: o fim emenda no começo sem estalo.
"""
import subprocess, sys
import numpy as np
SR = 32000
rs = np.random.RandomState(4)
T = lambda d: np.arange(int(d*SR))/SR
def env(n, a=.01, r=.1, p=1.6):
    a, r = max(1, int(a*SR)), max(1, int(r*SR)); e = np.ones(n)
    a = min(a, n); r = min(r, n)
    e[:a] *= np.sin(np.linspace(0, np.pi/2, a))**1.2; e[-r:] *= np.cos(np.linspace(0, np.pi/2, r))**p; return e
def band(n, lo, hi, slope=0.0, seed=None):
    """Ruído filtrado, circular."""
    r = np.random.RandomState(seed) if seed is not None else rs
    f = np.fft.rfftfreq(n, 1/SR); X = np.fft.rfft(r.randn(n)); g = 1/(1+(lo/np.maximum(f, 1))**6)*1/(1+(f/hi)**6)
    x = np.fft.irfft(X*g*(np.maximum(f, 20)/1000)**slope, n); return x/np.sqrt(np.mean(x**2)+1e-12)
def slow(n, per, seed, lo=0., hi=1.):
    """Ondulação lenta e circular entre lo e hi."""
    r = np.random.RandomState(seed); t = np.arange(n)/n; k = max(1, int(n/SR/per)); x = sum(np.sin(2*np.pi*(k+j)*t+r.rand()*6.28)/(1+j*.5) for j in range(4))
    x = (x-x.min())/(x.max()-x.min()); return lo+(hi-lo)*x
def put(buf, x, at):
    i = (int(at*SR)+np.arange(len(x))) % len(buf); np.add.at(buf, i, x)
def sweep(f0, f1, d, curve=1.0, a=.005, r=.05):
    t = T(d); f = f0+(f1-f0)*(t/d)**curve; return np.sin(2*np.pi*np.cumsum(f)/SR)*env(len(t), a, r)
def drop(f, d=.09): t = T(d); return np.sin(2*np.pi*np.cumsum(f*(1+.9*(t/d)**1.6))/SR)*np.exp(-t*38)*env(len(t), .002, .02)
def bell(f, d, bright=1.0):
    t = T(d); return sum(a*np.sin(2*np.pi*f*m*t+p)*np.exp(-t*k) for m, a, k, p in ((1, 1, 2.4, 0), (2.0, .45*bright, 4.2, .4), (3.01, .22*bright, 7, 1), (5.2, .10*bright, 13, 2)))*env(len(t), .003, .08)
def pluck(f, d=1.6):
    t = T(d); return (np.sin(2*np.pi*f*t)*np.exp(-t*3.2)+.35*np.sin(2*np.pi*f*2*t)*np.exp(-t*6)+.12*np.sin(2*np.pi*f*4.02*t)*np.exp(-t*14))*env(len(t), .004, .1)

def voice(points, d, formants, tilt=1.1, breath=.02, rasp=0., vib=(6., .012), a=.02, r=.08, seed=1):
    """Voz: harmônicos passando por formantes. points = [(tempo 0..1, Hz)]."""
    t = T(d); u = t/d; f0 = np.exp(np.interp(u, [p[0] for p in points], np.log([p[1] for p in points])))
    k = np.ones(400)/400; f0 = np.convolve(np.pad(f0, 200, 'edge'), k, 'same')[200:-200][:len(t)]
    f0 *= 1+vib[1]*np.sin(2*np.pi*vib[0]*t)*np.clip(u*3, 0, 1)
    ph = 2*np.pi*np.cumsum(f0)/SR; out = np.zeros(len(t))
    F = [(np.interp(u, [0, .35, 1], c), bw, g) for c, bw, g in formants]
    for h in range(1, 22):
        fh = f0*h; gain = sum(g/(1+((fh-c)/bw)**2) for c, bw, g in F)
        out += np.sin(ph*h)*h**-tilt*gain*(fh < SR*.45)
    if rasp: out *= 1+rasp*np.sign(np.sin(ph/2))*.5+rasp*.4*band(len(t), 60, 400, seed=seed)
    out += breath*band(len(t), 900, 5000, -.4, seed)*np.abs(out).max()
    return out*env(len(t), a, r)
def join(*xs, gap=.03):
    z = np.zeros(int(gap*SR)); return np.concatenate([y for x in xs for y in (x, z)])

S = {}
# ------------------------------------------------------------ vozes
def speaker(who, K, b, q=1.0):
    v = lambda pts, d, **k: voice([(t, b*m) for t, m in pts], d, **{**K, **k})
    S[who+'_happy'] = join(v([(0, .95), (.4, 1.45), (1, 1.25)], .20*q), v([(0, 1.2), (.5, 1.75), (1, 1.5)], .28*q))
    S[who+'_happy2'] = v([(0, 1.0), (.25, 1.5), (.5, 1.25), (.75, 1.7), (1, 1.4)], .46*q)
    S[who+'_excited'] = join(v([(0, 1.2), (1, 1.7)], .11*q), v([(0, 1.3), (1, 1.9)], .11*q), v([(0, 1.5), (.4, 2.1), (1, 1.8)], .24*q), gap=.035)
    S[who+'_curious'] = v([(0, 1.0), (.45, .95), (1, 1.65)], .36*q)
    S[who+'_ask'] = join(v([(0, 1.25), (.3, 1.4), (1, .95)], .42*q), v([(0, 1.1), (.4, 1.3), (1, 1.05)], .34*q), gap=.10)
    S[who+'_yawn'] = v([(0, .9), (.35, 1.35), (1, .55)], .95*q, breath=.12, a=.12, r=.35)
    S[who+'_hum'] = join(v([(0, 1.0), (1, 1.0)], .17*q), v([(0, 1.26), (1, 1.26)], .17*q), v([(0, 1.5), (1, 1.5)], .30*q), gap=.05)
    S[who+'_grumble'] = v([(0, .9), (.5, .72), (1, .62)], .42*q)
    S[who+'_snore'] = join(voice([(0, b*.36), (1, b*.42)], .75, **{**K, 'breath': .5, 'a': .25, 'r': .3}), voice([(0, b*.50), (1, b*.34)], .8, **{**K, 'breath': .35, 'a': .2, 'r': .45}), gap=.35)
def voices():
    M = dict(formants=[((350, 620, 420), 210, 1.), ((1100, 1500, 1200), 320, .35)], tilt=1.25, breath=.012)       # Mochi: redonda, "mruu"
    E = dict(formants=[((500, 900, 600), 260, 1.), ((1700, 2300, 1700), 480, .55)], tilt=.95, breath=.03, rasp=.32, vib=(11, .02))  # Faísca: rouquinha
    G = dict(formants=[((420, 560, 460), 160, 1.), ((900, 1000, 900), 260, .15)], tilt=1.7, breath=.05, vib=(5, .018), a=.05, r=.14)  # Musgo: flauta de madeira
    for who, K, b in (('spore', M, 520.), ('ember', E, 400.), ('moss', G, 610.)):
        speaker(who, K, b, 1.0 if who != 'moss' else 1.35)
    S['ember_sneeze'] = join(voice([(0, 380), (1, 760)], .34, **{**E, 'breath': .15}), band(int(.22*SR), 700, 6000, -.3, 9)*np.exp(-T(.22)*16)*.5*3, gap=.06)

# ------------------------------------------------------------ efeitos
def effects():
    for i in range(3):
        n = int(.11*SR); t = T(.11)
        S[f'step_grass{i+1}'] = band(n, 500, 3800-500*i, -.5, 20+i)*np.exp(-t*42)*env(n, .006, .02)+.7*np.sin(2*np.pi*(95+9*i)*t)*np.exp(-t*48)
        S[f'step_stone{i+1}'] = band(n, 900, 5200, -.2, 30+i)*np.exp(-t*75)*.8+1.1*np.sin(2*np.pi*(150+14*i)*t)*np.exp(-t*60)
        x = band(int(.26*SR), 400, 3000, -.4, 40+i)*np.exp(-T(.26)*15)*env(int(.26*SR), .008, .05)*.55
        put(x, drop(520+130*i)*.9, .03); put(x, drop(760+90*i)*.6, .10); S[f'splash{i+1}'] = x
    n = int(.42*SR); S['swim'] = band(n, 250, 1500, -.4, 50)*env(n, .14, .24)*.7
    x = np.zeros(int(.9*SR)); y = band(len(x), 200, 2600, -.5, 51)*np.exp(-T(.9)*6)*env(len(x), .012, .3); x += y*.9
    for k in range(9): put(x[:], drop(380+rs.randint(0, 700), .10)*.6, .12+.07*k)
    x[-800:] *= np.linspace(1, 0, 800); S['plunge'] = x
    x = np.zeros(int(.75*SR))
    for k in range(8): put(x, drop(420+rs.randint(0, 800), .11)*(.9-.06*k), .02+.075*k)
    S['bubbles'] = x
    n = int(.24*SR); S['flap'] = band(n, 90, 900, -.6, 53)*env(n, .05, .16)
    n = int(1.15*SR); t = T(1.15); S['fire'] = (band(n, 120, 1800, -.7, 54)*(.75+.25*np.sin(2*np.pi*17*t+3*np.sin(9*t)))+.25*band(n, 1500, 6000, -.3, 55))*env(n, .10, .5)
    n = int(.45*SR); S['shake'] = band(n, 700, 5000, -.4, 56)*(.5+.5*np.sin(2*np.pi*22*T(.45)))*env(n, .03, .2)
    t = T(.34); S['boing'] = np.sin(2*np.pi*np.cumsum(230+260*t/.34+60*np.sin(2*np.pi*19*t)*np.exp(-t*9))/SR)*np.exp(-t*7)*env(len(t), .004, .08)
    x = np.zeros(int(.26*SR)); put(x, band(int(.2*SR), 500, 4200, -.4, 57)*env(int(.2*SR), .03, .12), 0); S['dig'] = x
    x = np.zeros(int(1.3*SR))
    for k, m in enumerate((0, 4, 7, 12, 16)): put(x, pluck(523.25*2**(m/12), .8)*.6, .11*k)
    x[-3000:] *= np.linspace(1, 0, 3000); S['grow'] = x
    n = int(.6*SR); S['puff'] = band(n, 900, 5000, -.5, 58)*env(n, .06, .5)*.6
    S['bell'] = bell(660, 2.6)+.5*bell(990.5, 2.6)
    x = np.zeros(int(.6*SR)); put(x, band(int(.07*SR), 900, 7000, 0, 59)*np.exp(-T(.07)*60), 0); put(x, band(int(.07*SR), 700, 6000, 0, 60)*np.exp(-T(.07)*60)*.8, .09)
    for k in range(4): put(x, bell(1900+420*k, .3)*.25, .13+.03*k)
    S['crack'] = x*env(len(x), .001, .1)
    x = np.zeros(int(1.2*SR))
    for k, m in enumerate((0, 7, 12, 16, 19)): put(x, bell(784*2**(m/12), .8, .7)*.45, .065*k)
    x[-3000:] *= np.linspace(1, 0, 3000); S['sparkle'] = x
    x = np.zeros(int(1.9*SR))
    for k, m in enumerate((0, 4, 7, 12, 7, 12, 16)): put(x, bell(587.3*2**(m/12), 1.0, .8)*.45, .13*k)
    x[-4000:] *= np.linspace(1, 0, 4000); S['party'] = x
    x = np.zeros(int(.62*SR))
    for k in range(3): put(x, (band(int(.10*SR), 700, 5200, -.2, 61+k)*np.exp(-T(.10)*45)+.5*np.sin(2*np.pi*190*T(.10))*np.exp(-T(.10)*50)), .02+.19*k)
    S['munch'] = x
    t = T(.16); S['kick'] = np.sin(2*np.pi*np.cumsum(300*np.exp(-t*9)+120)/SR)*np.exp(-t*20)*env(len(t), .002, .03)+.15*band(len(t), 800, 4000, 0, 65)*np.exp(-t*90)
    n = int(.24*SR); S['throw'] = band(n, 500, 2600, -.3, 66)*env(n, .09, .13)*.7
    S['tap'] = sweep(880, 1175, .07, 1, .003, .05)*.8
    S['open'] = join(pluck(587, .5)*.6)[:int(.5*SR)]; x = np.zeros(int(.9*SR))
    for k, m in enumerate((0, 5, 9)): put(x, pluck(587*2**(m/12), .7)*.55, .08*k)
    x[-3000:] *= np.linspace(1, 0, 3000); S['open'] = x

# ------------------------------------------------------------ ambientes
def birds(b, seed, amount, lo, hi, vol):
    r = np.random.RandomState(seed)
    for _ in range(amount):
        at, f, kind, v = r.rand()*len(b)/SR, r.uniform(lo, hi), r.randint(4), vol*r.uniform(.35, 1)
        for k in range(r.randint(2, 6)):
            c = {0: lambda: sweep(f, f*1.35, .07), 1: lambda: sweep(f*1.3, f*.9, .10), 2: lambda: sweep(f*(1+.08*k), f*(1.15+.08*k), .05), 3: lambda: sweep(f, f*1.02, .16, a=.03, r=.08)}[kind]()
            put(b, c*v, at+k*(.11 if kind != 3 else .24))
def ambients():
    n = int(24*SR)
    x = band(n, 250, 1100, -.6, 70)*slow(n, 5, 1, .25, .75)*.55+band(n, 900, 3200, -.7, 71)*slow(n, 3.4, 2, .05, .30)*.5
    r = np.random.RandomState(8)
    for _ in range(34): put(x, drop(r.uniform(420, 1100), .1)*r.uniform(.15, .6), r.rand()*24)
    birds(x, 3, 9, 2100, 3400, .35); S['amb_spore'] = x
    x = band(n, 90, 420, -.5, 72)*slow(n, 6, 3, .3, .9)*.7+band(n, 400, 1300, -.9, 73)*slow(n, 7.5, 4, .05, .6)*.8+band(n, 35, 90, 0, 74)*slow(n, 2.5, 5, .3, .9)*.5
    for _ in range(26): put(x, sweep(r.uniform(90, 150), r.uniform(170, 260), .13, 1.5, .01, .06)*r.uniform(.4, 1.1), r.rand()*24)
    for _ in range(130): k = int(.012*SR); put(x, band(k, 1200, 7000, 0)*np.exp(-T(.012)*330)*r.uniform(.3, 1.3), r.rand()*24)
    S['amb_ember'] = x
    x = band(n, 500, 2600, -.9, 75)*slow(n, 5.5, 6, .15, .75)*.5+band(n, 350, 1300, -.5, 76)*.22
    for _ in range(26): put(x, drop(r.uniform(500, 1000), .09)*r.uniform(.1, .35), r.rand()*24)
    birds(x, 11, 22, 1700, 3900, .42)
    for at in (5., 16.5): put(x, sweep(690, 700, .22, a=.05, r=.1)*.45, at); put(x, sweep(545, 550, .34, a=.05, r=.18)*.45, at+.34)
    S['amb_moss'] = x
    x = band(n, 200, 700, -.7, 77)*.16; t = np.arange(n)/SR
    for f, rate, sd in ((4100, 2., 1), (4550, 1.5, 2), (3700, 1.25, 3)):
        g = np.clip(np.sin(2*np.pi*rate*t+sd), 0, 1)**2*(.5+.5*np.sin(2*np.pi*32*t))*slow(n, 6, 20+sd, .1, 1.)
        x += np.sin(2*np.pi*f*t)*g*.11
    for _ in range(5): put(x, sweep(420, 400, .4, a=.08, r=.2)*.22, r.rand()*24)
    S['amb_night'] = x
    x = band(n, 900, 7000, -.45, 78)*.5*slow(n, 7, 9, .75, 1.)+band(n, 200, 800, -.5, 79)*.18
    for _ in range(260): put(x, drop(r.uniform(900, 2400), .05)*r.uniform(.05, .35), r.rand()*24)
    S['amb_rain'] = x

# ------------------------------------------------------------ musiquinhas
def music():
    global piece
    def piece(name, bpm, root, scale, chords, seed, tone, dens):
        r = np.random.RandomState(seed); beat = 60/bpm; bars = 16; n = int(bars*4*beat*SR); x = np.zeros(n); hz = lambda m: root*2**(m/12)
        motif = [r.randint(0, len(scale)) for _ in range(8)]
        for bar in range(bars):
            c = chords[bar % len(chords)]
            for m in c:   # cama macia
                d = 4*beat+1.2; t = T(d); put(x, sum(np.sin(2*np.pi*hz(m-12)*(1+q)*t) for q in (-.0018, .0021))*env(len(t), 1.0, 1.5)*.045, bar*4*beat)
            put(x, pluck(hz(c[0]-24), 2.4)*.20, bar*4*beat)
            if bar % 8 == 7: continue
            for s in range(8):
                if r.rand() > dens[s % 4]: continue
                i = motif[(s+bar*3) % 8]+(1 if r.rand() < .25 else 0); m = scale[i % len(scale)]+12*(i//len(scale))
                if s % 4 == 0: m = min((q+12*o for q in c for o in (0, 1)), key=lambda q: abs(q-m))
                put(x, tone(hz(m))*r.uniform(.16, .26), (bar*4+s*.5)*beat+r.uniform(0, .012))
        for d, g in ((.31, .28), (.53, .16)): x = x+np.roll(x, int(d*SR))*g
        S[name] = x
    maj, mnr = [0, 2, 4, 7, 9], [0, 3, 5, 7, 10]
    piece('music_spore', 74, 523.25, maj, [(0, 4, 7), (-3, 0, 4), (5, 9, 12), (7, 11, 14)], 5, lambda f: bell(f, 1.6, .5), (.85, .35, .6, .3))
    piece('music_ember', 84, 440.0, mnr, [(0, 3, 7), (-4, 0, 3), (3, 7, 10), (-2, 2, 5)], 9, lambda f: pluck(f, 1.2), (.9, .5, .7, .45))
    piece('music_moss', 62, 392.0, maj, [(0, 4, 7), (5, 9, 12), (-3, 0, 4), (2, 5, 9)], 14, lambda f: pluck(f, 2.0), (.8, .25, .5, .2))

# ------------------------------------------------------------ Vale Congelado
# Vem por último e só usa ruído com semente própria: não muda os sons dos outros mundos.
def frost():
    speaker('frost', dict(formants=[((560, 860, 640), 230, 1.), ((1500, 2100, 1650), 380, .45)], tilt=1.2, breath=.05, vib=(7, .014)), 690.)   # Foxy: fina e arejada
    for i in range(3):
        n = int(.17*SR); t = T(.17); x = band(n, 700, 4200, -.3, 120+i)*(np.exp(-t*34)+.7*np.exp(-np.abs(t-.075)*60))
        S[f'step_snow{i+1}'] = x*env(n, .010, .05)                                                   # neve que range
        t = T(.12); S[f'step_ice{i+1}'] = .5*band(len(t), 2200, 8000, 0, 130+i)*np.exp(-t*95)+np.sin(2*np.pi*(1250+170*i)*t)*np.exp(-t*60)*.5
    d = 1.7; t = T(d); S['slide_ice'] = (band(len(t), 1100, 5200, -.5, 140)*.6+.35*np.sin(2*np.pi*np.cumsum(620+520*(t/d)+30*np.sin(2*np.pi*7*t))/SR))*env(len(t), .18, .9)
    x = np.zeros(int(1.7*SR)); r = np.random.RandomState(141)
    for k in range(26): put(x, bell(1500+r.uniform(0, 2600), .35, .6)*.16*(.3+k/26), .05+.9*(k/26)**.8)
    put(x, band(int(1.0*SR), 1500, 7000, -.3, 142)*env(int(1.0*SR), .3, .6)*.22, 0); x[-4000:] *= np.linspace(1, 0, 4000); S['freeze'] = x
    n = int(24*SR); x = band(n, 200, 900, -.6, 143)*slow(n, 6, 144, .2, .9)*.6+band(n, 1100, 2100, -.4, 145)*slow(n, 4.5, 146, .0, .35)*.45
    for _ in range(16): put(x, bell(r.uniform(1500, 3400), .9, .4)*r.uniform(.05, .22), r.rand()*24)
    for _ in range(12): put(x, band(int(.03*SR), 900, 6000, 0, 147+_)*np.exp(-T(.03)*150)*r.uniform(.2, .7), r.rand()*24)
    S['amb_frost'] = x
    S['amb_snow'] = band(n, 180, 800, -.6, 170)*slow(n, 7, 171, .5, 1.)*.8+band(n, 1500, 5000, -.8, 172)*slow(n, 5, 173, .1, .4)*.35
    piece('music_frost', 66, 466.16, [0, 2, 4, 7, 9], [(-3, 0, 4), (5, 9, 12), (0, 4, 7), (-5, -1, 2)], 23, lambda f: bell(f, 2.2, .8), (.75, .25, .55, .30))

# ------------------------------------------------------------ Quintal de Casa
# Um cachorro de verdade: arfa, funga, gane baixinho e suspira. Nada da fala cantada das
# criaturas. Também por último, e só com semente própria.
def yard():
    D = dict(formants=[((700, 1000, 800), 420, 1.), ((1900, 2400, 2000), 600, .35)], tilt=1.9, breath=.06, vib=(9, .010), a=.03, r=.09)
    w = lambda pts, d, **k: voice(pts, d, **{**D, **k})
    def air(d, lo, hi, seed, a=.35):                                                              # um sopro: sobe depressa, solta devagar
        n = int(d*SR); return band(n, lo, hi, -.4, seed)*env(n, d*a, d*(1-a))
    def pant(k, seed): return join(*[y for i in range(k) for y in (air(.11, 900, 4200, seed+i)*.9, air(.13, 500, 2600, seed+40+i)*.7)], gap=.012)
    def bark(f, d, seed):                                                                          # "au": curto, aberto e um pouco rouco
        return voice([(0, f*.8), (.22, f*1.35), (1, f*.72)], d, [((620, 1050, 560), 330, 1.), ((1500, 1900, 1300), 520, .55)], tilt=.95, breath=.10, rasp=.28, vib=(1, 0), a=.008, r=d*.55, seed=seed)
    S['yard_happy'] = pant(3, 200)
    S['yard_happy2'] = join(w([(0, 620), (.5, 980), (1, 760)], .22)*.8, pant(2, 210), gap=.04)
    S['yard_excited'] = join(bark(400, .15, 220), bark(440, .17, 221), gap=.11)
    S['yard_curious'] = join(air(.07, 1200, 5200, 230), air(.07, 1200, 5200, 231), w([(0, 560), (1, 900)], .24)*.55, gap=.04)
    S['yard_ask'] = join(w([(0, 760), (.3, 1020), (1, 700)], .42), w([(0, 700), (.35, 940), (1, 640)], .36)*.8, gap=.12)
    S['yard_yawn'] = join(w([(0, 520), (.45, 1150), (1, 430)], .85, breath=.22, a=.16, r=.35), air(.34, 300, 1800, 240, .2)*.5, gap=.01)
    S['yard_hum'] = air(.75, 260, 1500, 250, .18)+.12*voice([(0, 230), (1, 150)], .75, [((420, 380, 340), 200, 1.)], tilt=1.8, a=.05, r=.5)
    S['yard_grumble'] = voice([(0, 170), (.5, 150), (1, 125)], .46, [((420, 480, 380), 210, 1.), ((1100, 1200, 1000), 300, .2)], tilt=1.3, breath=.12, rasp=.2, a=.05, r=.2, seed=260)
    S['yard_snore'] = join(air(1.0, 180, 900, 270, .55)*(1+.35*np.sin(2*np.pi*27*T(1.0))), air(1.1, 240, 1300, 271, .15)*.6, gap=.18)
    S['yard_sniff'] = join(*[air(.075+.01*(i % 2), 1100, 5600, 280+i, .45)*(1-.12*i) for i in range(5)], gap=.055)
    n = int(24*SR); r = np.random.RandomState(290)                                                 # manhã de bairro: brisa, pardais e rolinhas ao longe
    x = band(n, 260, 1200, -.6, 291)*slow(n, 6, 292, .15, .6)*.40+band(n, 900, 3000, -.8, 293)*slow(n, 4.2, 294, .02, .22)*.4
    birds(x, 295, 15, 2400, 4300, .30)
    for at in (3.2, 11.8, 19.4):
        for k, (f, d) in enumerate(((505, .16), (540, .30), (500, .34))): put(x, sweep(f, f*.985, d, a=.05, r=.12)*.24, at+(0, .22, .60)[k])
    S['amb_yard'] = x
    piece('music_yard', 68, 440.0, [0, 2, 4, 7, 9], [(0, 4, 7), (5, 9, 12), (-3, 0, 4), (7, 11, 14)], 31, lambda f: pluck(f*.5, 1.8)+.35*pluck(f, 1.8), (.85, .30, .60, .35))

voices(); effects(); ambients(); music(); frost(); yard()
out = sys.argv[1]
for k, x in S.items():
    if len(sys.argv) > 2 and not any(w in k for w in sys.argv[2:]): continue
    loop = k.startswith(('amb_', 'music_'))
    x = x-np.mean(x)
    if loop: x = np.tanh(x/np.sqrt(np.mean(x**2))*.11*1.2)/1.2
    else:
        x = x/np.abs(x).max()*.72; x[:32] *= np.linspace(0, 1, 32); x[-160:] *= np.linspace(1, 0, 160)
    y = (np.clip(x, -1, 1)*32767).astype('<i2').tobytes()
    if loop: subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '2', f'{out}/{k}.ogg'], input=y, check=True)
    else:
        import wave
        with wave.open(f'{out}/{k}.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(y)
    rms = np.sqrt(np.mean(x**2)); f = np.fft.rfftfreq(len(x), 1/SR); P = np.abs(np.fft.rfft(x))**2
    print(f'{k:16s} {len(x)/SR:5.2f}s pico {np.abs(x).max():.2f} rms {rms:.3f} centro {np.sum(f*P)/np.sum(P):6.0f} Hz emenda {abs(x[0]-x[-1]):.3f}' )
