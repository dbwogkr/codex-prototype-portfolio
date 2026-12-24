"""소품: 도구, 아이콘, 마을 건물"""
from lib import *
from cast import egg
INK = '#1d1030'
def star_pts(R, r, n=5): return [(math.cos(i*math.pi/n+TAU/4)*(R if i % 2 == 0 else r), math.sin(i*math.pi/n+TAU/4)*(R if i % 2 == 0 else r)) for i in range(2*n)]
def smooth_egg(m, at, r, c, turn=(0,0,0), **k):
    m.lathe([(0, 0), (.62, .1), (1, .72), (.92, 1.45), (.5, 2.2), (0, 2.45)], c, at=at, turn=turn, sq=(1, 1), n=22, **k) if r == 1 else m.lathe([(x*r, z*r) for x, z in ((0, 0), (.62, .1), (1, .72), (.92, 1.45), (.5, 2.2), (0, 2.45))], c, at=at, turn=turn, n=22, **k)

# ---------------------------------------------------------------- 내리치기 도구
def hammer(broken=True):
    m = Model('Hammer', .07); T = (0, 38, 0); R = rot(T); P = lambda *v: tuple(R@np.array(v, float)+np.array([.5, 0, 2.5]))
    if broken:
        smooth_egg(m, (-1.0, .2, -.6), 1.15, '#ffe9c4'); m.tube([(-1.5, -.85, 1.7), (-1.05, -1.1, 1.3), (-1.3, -1.12, .9), (-.8, -1.12, .5), (-1.0, -1.05, .1)], [.05, .08, .07, .08, .02], INK, ink=0, n=14)
        for a, d, r in ((-60, 2.3, .3), (-105, 2.2, .24), (20, 2.4, .26), (55, 2.0, .2)): m.box((-1.0+math.sin(math.radians(a))*d, -.4, 1.9+math.cos(math.radians(a))*d*.7), (r*2, r, r*1.6), '#ffe9c4', turn=(20, a, 15))
        m.slab([(math.cos(i*TAU/24)*(2.5 if i % 2 == 0 else 1.5)-.9, math.sin(i*TAU/24)*(1.9 if i % 2 == 0 else 1.1)+1.9) for i in range(24)], .1, '#ffcf3a', at=(0, .9, 0), glow=True)
    m.lathe([(.26, -2.6), (.3, -2.2), (.22, -1.4), (.22, .6), (.25, 1.2)], '#e08a3a', at=P(0, 0, 0), turn=T); m.lathe([(.36, -2.7), (.4, -2.4), (.34, -1.9)], '#e8384a', at=P(0, 0, 0), turn=T, n=10)
    for x in (-1, 1): m.lathe([(.95, 0), (1.0, .12), (1.0, .75), (.8, .95)], '#8fa3c4', at=P(x*.55, 0, 1.55), turn=(0, 38+x*90, 0), n=12); m.lathe([(1.03, 0), (1.06, .1), (1.03, .2)], '#ffd04a', at=P(x*.95, 0, 1.55), turn=(0, 38+x*90, 0), n=8)
    m.lathe([(.86, -.6), (.88, 0), (.86, .6)], '#6d80a6', at=P(0, 0, 1.55), turn=(0, 38+90, 0), n=8); return m
def pan():
    m = Model('Pan', .07); T = (72, 0, 0)
    m.lathe([(0, 0), (1.75, .02), (2.05, .3), (2.12, .62), (1.98, .62), (1.8, .22), (0, .18)], '#4a4d66', at=(-.4, 0, 2.4), turn=T, n=30); m.tube([(1.5, -.35, 2.9), (2.6, -.4, 3.7), (3.6, -.4, 4.5)], [.24, .22, .3], '#e8384a')
    m.ball((-.5, -.34, 2.5), (1.25, .16, 1.05), '#ffffff', warp=lambda x, y, z: (x*(1+.14*math.sin(5*math.atan2(z, x))), y, z*(1+.14*math.sin(5*math.atan2(z, x))))); m.ball((-.4, -.52, 2.55), (.5, .28, .5), '#ffb81e')
    for x in (-.65, -.2): m.ball((x, -.78, 2.7), (.07, .05, .1), INK, ink=0)
    m.tube([(-.6, -.79, 2.45), (-.42, -.82, 2.36), (-.24, -.79, 2.45)], [.03, .04, .03], INK, ink=0, n=6)
    for x in (-1.6, -.4, .8): m.tube([(x, .2, 4.6), (x+.25, .2, 5.0), (x-.05, .2, 5.4), (x+.2, .2, 5.8)], [.06, .1, .1, .03], '#ffffff', n=16)
    return m
def bowling():
    m = Model('Bowling', .07); m.ball((-.4, 0, 2.4), 2.0, '#5a45e0', seg=30, rings=20)
    for x, z in ((-.9, 3.4), (-.1, 3.55), (-.35, 2.75)): m.ball((x, -1.62 if z > 3 else -1.94, z), (.27, .14, .3), INK, ink=0)
    m.ball((-1.35, -1.25, 3.1), (.24, .12, .42), '#cfc8ff', turn=(0, 32, 30), ink=0)
    for x, t, z in ((2.0, 24, 2.9), (2.7, 52, 1.2), (-2.9, -36, 1.6)):
        T = (0, t, 0); m.lathe([(0, 0), (.36, .02), (.52, .6), (.44, 1.1), (.22, 1.5), (.24, 1.75), (.32, 2.0), (.2, 2.3), (0, 2.36)], '#fff8ee', at=(x, .4, z), turn=T, n=26); m.lathe([(.235, 0), (.25, .08), (.235, .16)], '#e8283c', at=tuple(np.array([x, .4, z])+rot(T)@np.array([0, 0, 1.5])), turn=T, n=6, ink=0)
    m.slab(star_pts(3.3, 2.2, 11), .1, '#ff8a3a', at=(0, 1.8, 2.6), glow=True); return m
def piano():
    m = Model('Piano', .07); T = (0, -9, 0); R = rot(T); P = lambda x, y, z: tuple(R@np.array([x, y, z], float)+np.array([0, 0, .2]))
    m.box(P(0, .3, 2.2), (4.6, 2.0, 1.5), '#2d2440', turn=T, bevel=.16); m.box(P(0, .2, 3.05), (4.9, 2.4, .26), '#4a3b66', turn=T); m.box(P(0, 1.1, 4.1), (4.5, .3, 2.2), '#3a2e54', turn=(14, -9, 0)); m.box(P(0, -1.1, 2.0), (4.5, 1.1, .3), '#2d2440', turn=T)
    for i in range(11): m.box(P(-2.0+i*.4, -1.15, 2.2), (.37, .95, .2), '#fffaf0', turn=T, bevel=.04, ink=.03)
    for i in range(10):
        if i % 7 not in (2, 6): m.box(P(-1.8+i*.4, -.95, 2.36), (.2, .6, .2), INK, turn=T, bevel=.04, ink=0)
    for x in (-1.9, 1.9): m.lathe([(.2, 0), (.28, .5), (.2, 1.5)], '#ffc93a', at=P(x, -.6, 0), turn=T, n=8)
    for x, z, k in ((-2.9, 4.6, 1), (2.9, 5.2, 1.2), (.2, 6.1, .9)): m.ball((x, -.3, z), (.34*k, .2, .26*k), '#ff5f8f', turn=(0, -20, 0)); m.box((x+.28*k, -.3, z+.6*k), (.12, .14, 1.2*k), '#ff5f8f', bevel=.03); m.tube([(x+.28*k, -.3, z+1.15*k), (x+.65*k, -.3, z+.95*k), (x+.7*k, -.3, z+.6*k)], [.1, .12, .03], '#ff5f8f', n=8)
    return m
TOOLS = dict(hammer=hammer, pan=pan, bowling=bowling, piano=piano)

# ---------------------------------------------------------------- 메뉴 아이콘
def book():
    m = Model('Book', .08); T = (0, -10, 24); m.box((0, 0, 2), (3.1, .95, 3.9), '#2f8bff', turn=T, bevel=.16); m.box((.12, 0, 2), (3.0, .74, 3.62), '#fff6df', turn=T, bevel=.05); m.box((0, -.42, 2), (3.1, .2, 3.9), '#3f9bff', turn=T, bevel=.1)
    R = rot(T); c = np.array([.1, -.42, 2.0]); o = tuple(np.array([0, 0, 2])+R@np.array([.1, -.62, -1.05])); smooth_egg(m, o, .82, '#fff0c8', turn=T)
    for x in (-.28, .28): m.ball(tuple(np.array([0, 0, 2])+R@np.array([.1+x, -1.38, .1])), (.11, .07, .16), INK, ink=0)
    m.box(tuple(np.array([0, 0, 2])+R@np.array([-1.35, -.45, 0])), (.42, .3, 3.95), '#ffcf3a', turn=T); return m
def paw():
    m = Model('Paw', .08); m.ball((0, 0, 1.7), (1.45, .7, 1.2), '#ff8a5c', warp=lambda x, y, z: (x*(1-.18*z), y, z))
    for x, z, t in ((-1.55, 2.95, -24), (-.58, 3.75, -8), (.58, 3.75, 8), (1.55, 2.95, 24)): m.ball((x, 0, z), (.55, .5, .74), '#ff8a5c', turn=(0, t, 0))
    m.ball((-.5, -.55, 2.25), (.3, .14, .16), '#ffd9c4', turn=(0, -20, 0), ink=0); return m
def chest():
    m = Model('Chest', .08); W, G = '#c9682e', '#ffcf3a'; m.box((0, 0, 1.1), (4.2, 2.6, 2.0), W); m.tube([(-2.1, 0, 2.5), (2.1, 0, 2.5)], [1.32, 1.32], '#dd7a38', n=4, seg=20)
    for x in (-1.6, 1.6): m.box((x, 0, 1.1), (.5, 2.8, 2.1), G); m.tube([(x-.25, 0, 2.5), (x+.25, 0, 2.5)], [1.42, 1.42], G, n=4, seg=20)
    m.box((0, -.05, 2.15), (4.4, 2.8, .36), G, bevel=.08); m.box((0, -1.42, 2.05), (.95, .35, 1.1), '#fff0a8'); m.ball((0, -1.64, 2.15), (.17, .1, .2), INK, ink=0)
    for x, z, s in ((-2.4, 4.3, .5), (2.3, 4.6, .6), (.3, 5.0, .38)): m.slab(star_pts(s, s*.36, 4), .14, '#fff3b0', at=(x, -.6, z), glow=True)
    return m
def gear():
    m = Model('Gear', .08); pts = []
    for i in range(8):
        for a, r in ((-.17, 1.55), (-.12, 2.15), (.12, 2.15), (.17, 1.55)): t = i*TAU/8+a*1.6; pts.append((math.cos(t)*r, math.sin(t)*r))
    m.slab(pts, .8, '#a9b8d8', at=(0, 0, 2.2)); m.lathe([(1.15, -.5), (1.25, 0), (1.15, .5)], '#7f92bb', at=(0, 0, 2.2), turn=(90, 0, 0), n=8); m.ball((0, -.4, 2.2), (.62, .3, .62), '#3b4468'); return m
def gift():
    m = Model('Gift', .08); m.box((0, 0, 1.4), (3.4, 3.0, 2.6), '#ff4d6d', turn=(0, 0, 22)); m.box((0, 0, 2.95), (3.8, 3.4, .75), '#ff6b86', turn=(0, 0, 22))
    for t in (22, 112): m.box((0, 0, 1.72), (.62, 3.55 if t == 22 else 3.95, 3.35), '#ffd84a', turn=(0, 0, t), bevel=.06)
    for s in (-1, 1): m.tube([(0, 0, 3.4), (s*1.0, -.1, 4.5), (s*1.6, -.2, 4.0), (s*.2, -.1, 3.5)], [.2, .36, .36, .2], '#ffe27a')
    m.ball((0, -.2, 3.6), .36, '#ffe27a'); return m
def coin():
    m = Model('Coin', .08)
    for i, (x, z) in enumerate(((-.9, .3), (1.0, .3), (0, .3))): 
        for k in range(3 if i < 2 else 2): m.lathe([(0, 0), (1.12, .02), (1.2, .12), (1.2, .4), (1.12, .5), (0, .5)], '#ffc21e', at=(x+.06*k, (.4 if i < 2 else -.7), z+.52*k), n=16)
    T = (80, 0, -14); m.lathe([(0, 0), (1.42, .02), (1.52, .12), (1.52, .4), (1.42, .5), (0, .5)], '#ffd23a', at=(.1, -.5, 3.1), turn=T, n=18); smooth_egg(m, (.02, -1.06, 2.2), .72, '#fff3c4', ink=.05); return m
def arm():
    m = Model('Arm', .08); S = '#ffd2a0'; m.tube([(-1.9, 0, 1.0), (-.6, 0, .85), (.9, 0, 1.1)], [.62, .85, .7], S); m.ball((-.35, -.05, 1.75), (.98, .72, .78), S); m.tube([(1.0, 0, 1.0), (1.35, 0, 2.2), (.7, -.1, 3.3)], [.72, .72, .46], S); m.ball((.45, -.1, 3.75), (.72, .62, .62), S)
    for k in range(3): m.ball((.05+.33*k, -.62, 3.85), (.19, .17, .3), S, ink=.045)
    m.tube([(-.9, -.72, 2.3), (-.35, -.82, 2.45), (.2, -.72, 2.25)], [.03, .05, .03], '#ff8f6a', ink=0, n=8); m.lathe([(.68, 0), (.74, .2), (.68, .4)], '#e8384a', at=(-2.05, 0, 1.0), turn=(0, 90, 0), n=8); return m
def clover():
    m = Model('Clover', .08); m.tube([(0, 0, 1.6), (.3, 0, .6), (.9, 0, .0)], [.14, .15, .1], '#2f9a3a')
    for a in range(4):
        t = math.radians(45+90*a); c, s = math.cos(t), math.sin(t)
        for d in (-1, 1): m.ball((c*1.05-d*s*.42, 0, 2.2+s*1.05+d*c*.42), (.72, .36, .72), '#4fd84a')
    m.ball((0, -.05, 2.2), (.75, .34, .75), '#4fd84a', ink=0)
    return m
ICONS = dict(book=book, paw=paw, chest=chest, gear=gear, gift=gift, coin=coin, arm=arm, clover=clover)

# ---------------------------------------------------------------- 알 공장 마을
CORAL, CREAM, MINT, PLUM, SUN = '#ff7a59', '#fff1d6', '#58d6a9', '#5b3f8c', '#ffc83a'
def tower(h=22, w=8, c=CORAL, dome='#fff3dc', seed=0, chimney=True):
    m = Model('Tower', .16); rng = np.random.default_rng(seed); m.box((0, 0, h/2), (w, w, h), c, bevel=.3)
    for z in np.arange(3, h-1, 4.4): m.box((0, 0, z+2.6), (w+.5, w+.5, .5), CREAM, bevel=.1)
    for z in np.arange(3, h-2, 4.4):
        for x in (-1, 0, 1):
            on = rng.random() < .62; m.lathe([(0, 0), (.62, .02), (.7, .5), (.5, 1.3), (0, 1.75)], '#fff2a0' if on else '#7f86d8', at=(x*w*.29, -w/2-.05, z-.2), n=14, sq=(1, .25), glow=on)
    m.box((0, 0, h+.3), (w+1.4, w+1.4, .9), CREAM); smooth_egg(m, (0, 0, h+.6), w*.42, dome)
    for x in (-1, 1): m.ball((x*w*.13, -w*.385, h+w*.55), (w*.05, .2, w*.07), INK, ink=0)
    m.tube([(-w*.07, -w*.42, h+w*.42), (0, -w*.435, h+w*.39), (w*.07, -w*.42, h+w*.42)], [.1, .14, .1], INK, ink=0, n=6)
    if chimney:
        m.lathe([(1.0, 0), (.85, 5), (1.15, 5.4), (1.15, 6.4)], '#e85a4a', at=(w*.38, w*.2, h), n=10); m.lathe([(1.0, 0), (.98, 1.0)], CREAM, at=(w*.38, w*.2, h+2.6), n=4)
        for i, (x, z, r) in enumerate(((.3, 8.0, 1.3), (1.4, 9.8, 1.7), (3.2, 11.6, 2.2), (1.7, 12.2, 1.5))): m.ball((w*.38+x, w*.2, h+z), (r, r*.8, r*.85), '#ffffff', grad=(-.16, 0))
    return m
def carton(n=6, eggs=True, seed=0):
    """달걀판 벽: 계단처럼 쌓인 칸마다 알이 들어 있음"""
    m = Model('Carton', .12); rng = np.random.default_rng(seed); cols = ['#fff3dc', '#ffd9b0', '#ffe9a8', '#c9f0ff', '#ffc9d8', '#d8c9ff']
    for row in range(3):
        z, y = row*2.5, row*2.0; m.box((0, y+1.0, z+1.0), (n*2.5, 2.4, 2.0), ['#8c86c8', '#9d97d8', '#aea9e6'][row], bevel=.25)
        for i in range(n):
            x = (i-(n-1)/2)*2.5; m.lathe([(1.05, 0), (1.18, .5), (1.08, .8), (.9, .7)], '#c3beF4'.lower(), at=(x, y+.8, z+1.8), n=10)
            if eggs and rng.random() < .82:
                smooth_egg(m, (x, y+.8, z+1.75), .92, cols[int(rng.integers(6))])
                if rng.random() < .55:
                    for s in (-1, 1): m.ball((x+s*.3, y-.1, z+3.0), (.1, .08, .15), INK, ink=0)
    return m
def stall(title_tool='hammer', c='#ff5f74'):
    m = Model('Stall', .1); W = '#b8683a'
    m.box((0, 0, .3), (11, 6, .6), '#8a4b2c'); m.box((0, -1.6, 1.9), (10, 1.6, 2.6), CREAM); m.box((0, -1.7, 3.35), (10.8, 2.3, .5), W); m.box((0, 2.3, 4.2), (10.4, .6, 7.4), '#9a5530')
    for i in range(6): m.box((-4.2+i*1.68, -2.45, 1.9), (.5, .2, 2.2), c if i % 2 else SUN, bevel=.05)
    for x in (-5, 5): m.box((x, -2.4, 4.2), (.7, .7, 7.6), CREAM)
    for i in range(7):
        x = -4.8+i*1.6; col = c if i % 2 == 0 else '#ffffff'; m.box((x, -.6, 8.2), (1.62, 6.6, .4), col, turn=(16, 0, 0), bevel=.08); m.ball((x, -3.78, 7.15), (.81, .3, .8), col)
    for x, col in ((-3.4, '#5a45e0'), (0, SUN), (3.2, MINT)): m.ball((x, -1.7, 4.1), (.55, .55, .55), col)
    m.box((0, -3.0, 10.4), (8.2, .7, 2.3), '#5b2f22'); m.box((0, -3.35, 10.4), (7.6, .3, 1.75), '#ffe2a0'); return m
def forge():
    m = Model('Forge', .1); B = '#e8604a'; m.box((0, 1, 2.2), (6.4, 4, 4.4), B); m.box((0, 1, 4.6), (7.2, 4.8, .8), CREAM); m.box((0, 1.2, 6.8), (2.8, 2.6, 4), '#d24c3c'); m.box((0, 1.2, 8.9), (3.4, 3.2, .7), CREAM)
    for r in range(3):
        for i in range(5): m.box((-2.6+i*1.3+(r % 2)*.4, -1.05, .7+r*1.35), (1.05, .2, .5), '#ff8468', bevel=.06, ink=.05)
    m.lathe([(1.7, 0), (1.75, 1.2), (1.2, 2.3), (0, 2.7)], '#3a1420', at=(0, -.95, .3), sq=(1, .25), n=14); m.lathe([(1.0, 0), (1.15, .5), (.5, 1.4), (0, 2.0)], '#ff9a2a', at=(0, -1.3, .4), sq=(1, .3), glow=True, n=14, ink=.05); m.lathe([(.55, 0), (.6, .3), (0, 1.1)], '#fff0a0', at=(0, -1.55, .4), sq=(1, .3), glow=True, ink=0)
    m.box((-1.0, -4.2, .7), (1.8, 1.4, 1.4), '#7a4a34'); m.box((-1.0, -4.2, 1.9), (1.3, 1.1, 1.0), '#6d80a6'); m.box((-1.0, -4.2, 2.75), (3.2, 1.5, .8), '#8fa3c4'); m.lathe([(.42, 0), (.3, .7), (0, 1.5)], '#8fa3c4', at=(-2.5, -4.2, 2.85), turn=(0, -90, 0), n=10); return m
def fence(n=4):
    m = Model('Fence', .08)
    for i in range(n+1): m.box((i*3.2, 0, 1.4), (.75, .75, 2.8), CREAM, bevel=.1); smooth_egg(m, (i*3.2, 0, 2.7), .52, SUN)
    for z in (.9, 1.95): m.box((n*1.6, 0, z), (n*3.2, .32, .5), '#ffffff', bevel=.08)
    return m
def altar():
    m = Model('Altar', .1); m.lathe([(0, 0), (5.2, .02), (5.4, .3), (5.4, .7), (5.1, .95), (0, .95)], SUN, n=20, seg=40); m.lathe([(0, 0), (4.4, .02), (4.4, .3), (0, .3)], '#ff5f74', at=(0, 0, .85), n=10, seg=40, ink=0); m.lathe([(0, 0), (3.3, .02), (3.3, .3), (0, .3)], CREAM, at=(0, 0, .95), n=10, seg=40, ink=0)
    for i in range(12): a = i*TAU/12; m.ball((math.cos(a)*4.85, math.sin(a)*4.85, 1.05), .34, '#fff2a0', glow=True)
    return m
def worker(c='#ff9a2e', hold=False):
    """안전모를 쓴 알바생"""
    m = Model('Worker', .07); S, B = '#ffd2a0', '#3b4a9a'
    for x in (-1, 1): m.box((x*.5, 0, .95), (.9, .95, 1.9), B, bevel=.12); m.box((x*.5, -.15, .2), (1.0, 1.3, .42), INK)
    m.box((0, 0, 2.9), (2.05, 1.1, 2.1), '#ffffff', bevel=.14); m.box((0, -.05, 2.85), (2.12, 1.14, 1.9), c, bevel=.12)
    for x in (-.55, .55): m.box((x, -.62, 2.85), (.24, .1, 1.92), '#fff6a0', bevel=.03, ink=0)
    m.box((0, -.62, 2.35), (2.14, .1, .24), '#fff6a0', bevel=.03, ink=0)
    for x in (-1, 1):
        if hold: m.box((x*1.15, -.75, 3.9), (.72, .72, 2.0), S, turn=(52, 0, -x*14), bevel=.14)
        else: m.box((x*1.42, 0, 2.85), (.78, .85, 2.0), S, turn=(0, -x*8, 0), bevel=.14)
    m.box((0, 0, 4.75), (1.55, 1.4, 1.45), S, bevel=.3)
    for x in (-1, 1): m.ball((x*.34, -.72, 4.8), (.15, .08, .24), INK, ink=0)
    m.tube([(-.28, -.74, 4.42), (0, -.78, 4.32), (.28, -.74, 4.42)], [.04, .06, .04], INK, ink=0, n=6)
    m.lathe([(.98, 0), (1.02, .3), (.8, .85), (0, 1.12)], '#ffd23a', at=(0, 0, 5.28), n=16); m.lathe([(1.0, 0), (1.3, .04), (1.0, .16)], '#ffd23a', at=(0, -.25, 5.25), n=8); m.box((0, .02, 6.1), (.36, 1.9, .5), '#ffe88a'); return m
def tree(c='#3fcf8e'):
    m = Model('Tree', .12); m.lathe([(.9, 0), (.6, 1.5), (.65, 4)], '#9a5a3a', n=10)
    for x, y, z, r in ((0, 0, 6.2, 3.0), (1.9, .4, 5.4, 2.0), (-1.9, .2, 5.3, 2.1), (.4, -.5, 8.3, 2.0)): m.ball((x, y, z), (r, r*.95, r*.86), c)
    return m
def crate():
    m = Model('Crate', .08); m.box((0, 0, 1), (3, 2.4, 2), '#c98046'); m.box((0, -1.22, 1), (2.5, .2, .4), '#e8a868', bevel=.05)
    for x, y, c in ((-.8, -.3, '#fff3dc'), (.1, -.4, '#c9f0ff'), (.9, -.2, '#ffc9d8'), (-.3, .5, '#ffe9a8'), (.6, .5, '#fff3dc')): smooth_egg(m, (x, y, 1.6), .5, c)
    return m
def belt(n=9):
    m = Model('Belt', .12); m.box((0, 0, 0), (n*3, 2.6, .7), '#4a4470'); 
    for i in range(n): x = (i-(n-1)/2)*3; m.box((x, 0, .42), (.3, 2.5, .2), '#7f78b0', bevel=.03, ink=0); smooth_egg(m, (x+.9, 0, .4), .72, ['#fff3dc', '#ffd9b0', '#c9f0ff', '#ffc9d8'][i % 4])
    for x in (-n*1.5, n*1.5): m.lathe([(.9, 0), (.95, 1.3), (.9, 2.6)], SUN, at=(x, 1.3, 0), turn=(90, 0, 0), n=8)
    return m
