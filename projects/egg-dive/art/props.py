"""소품: 도구, 아이콘, 마을 건물"""
import lib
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
def pan(solo=False):
    m = Model('Pan', .07); T = (72, 0, 0)
    m.lathe([(0, 0), (1.75, .02), (2.05, .3), (2.12, .62), (1.98, .62), (1.8, .22), (0, .18)], '#4a4d66', at=(-.4, 0, 2.4), turn=T, n=30); m.tube([(1.5, -.35, 2.9), (2.6, -.4, 3.7), (3.6, -.4, 4.5)], [.24, .22, .3], '#e8384a')
    m.ball((-.5, -.34, 2.5), (1.25, .16, 1.05), '#ffffff', warp=lambda x, y, z: (x*(1+.14*math.sin(5*math.atan2(z, x))), y, z*(1+.14*math.sin(5*math.atan2(z, x))))); m.ball((-.4, -.52, 2.55), (.5, .28, .5), '#ffb81e')
    for x in (-.65, -.2): m.ball((x, -.78, 2.7), (.07, .05, .1), INK, ink=0)
    m.tube([(-.6, -.79, 2.45), (-.42, -.82, 2.36), (-.24, -.79, 2.45)], [.03, .04, .03], INK, ink=0, n=6)
    for x in () if solo else (-1.6, -.4, .8): m.tube([(x, .2, 4.6), (x+.25, .2, 5.0), (x-.05, .2, 5.4), (x+.2, .2, 5.8)], [.06, .1, .1, .03], '#ffffff', n=16)
    return m
def bowling(solo=False):
    m = Model('Bowling', .07); m.ball((-.4, 0, 2.4), 2.0, '#1f5ae6', seg=30, rings=20)
    for x, z in ((-.75, 3.2), (.1, 3.25), (-.28, 2.4)): m.ball((x, -math.sqrt(max(0, 4-(x+.4)**2-(z-2.4)**2))+.05, z), (.33, .14, .33), '#0d1d55', ink=0)
    m.ball((-1.35, -1.25, 3.1), (.24, .12, .42), '#cfe4ff', turn=(0, 32, 30), ink=0)
    for x, t, z in () if solo else ((2.0, 24, 2.9), (2.7, 52, 1.2), (-2.9, -36, 1.6)):
        T = (0, t, 0); m.lathe([(0, 0), (.36, .02), (.52, .6), (.44, 1.1), (.22, 1.5), (.24, 1.75), (.32, 2.0), (.2, 2.3), (0, 2.36)], '#fff8ee', at=(x, .4, z), turn=T, n=26); m.lathe([(.235, 0), (.25, .08), (.235, .16)], '#e8283c', at=tuple(np.array([x, .4, z])+rot(T)@np.array([0, 0, 1.5])), turn=T, n=6, ink=0)
    if not solo: m.slab(star_pts(3.3, 2.2, 11), .1, '#ff8a3a', at=(0, 1.8, 2.6), glow=True)
    return m
def piano(solo=False):
    m = Model('Piano', .07); T = (0, 0 if solo else -9, 0); R = rot(T); P = lambda x, y, z: tuple(R@np.array([x, y, z], float)+np.array([0, 0, .2]))
    m.box(P(0, .3, 2.2), (4.6, 2.0, 1.5), '#2d2440', turn=T, bevel=.16); m.box(P(0, .2, 3.05), (4.9, 2.4, .26), '#4a3b66', turn=T); m.box(P(0, 1.1, 4.1), (4.5, .3, 2.2), '#3a2e54', turn=(14, T[1], 0)); m.box(P(0, -1.1, 2.0), (4.5, 1.1, .3), '#2d2440', turn=T)
    for i in range(11): m.box(P(-2.0+i*.4, -1.15, 2.2), (.37, .95, .2), '#fffaf0', turn=T, bevel=.04, ink=.03)
    for i in range(10):
        if i % 7 not in (2, 6): m.box(P(-1.8+i*.4, -.95, 2.36), (.2, .6, .2), INK, turn=T, bevel=.04, ink=0)
    for x in (-1.9, 1.9): m.lathe([(.2, 0), (.28, .5), (.2, 1.5)], '#ffc93a', at=P(x, -.6, 0), turn=T, n=8)
    for x, z, k in () if solo else ((-2.9, 4.6, 1), (2.9, 5.2, 1.2), (.2, 6.1, .9)): m.ball((x, -.3, z), (.34*k, .2, .26*k), '#ff5f8f', turn=(0, -20, 0)); m.box((x+.28*k, -.3, z+.6*k), (.12, .14, 1.2*k), '#ff5f8f', bevel=.03); m.tube([(x+.28*k, -.3, z+1.15*k), (x+.65*k, -.3, z+.95*k), (x+.7*k, -.3, z+.6*k)], [.1, .12, .03], '#ff5f8f', n=8)
    return m
def rocket(solo=False):
    m = Model('Rocket', .07); T = (0, 128, 0); R = rot(T); c = np.array([.3, 0, 3.2]); P = lambda x, y, z: tuple(c+R@np.array([x, y, z], float))
    m.lathe([(.9, 0), (1.05, 1.6), (.95, 2.6)], '#eef2ff', at=P(0, 0, -2.6), turn=T, n=10); m.lathe([(1.08, 0), (1.12, .2), (1.08, .4)], '#ffd04a', at=P(0, 0, -.4), turn=T, n=6); m.lathe([(.7, -.5), (.95, 0)], '#8fa3c4', at=P(0, 0, -2.6), turn=T, n=4)
    m.ball(P(0, 0, 1.0), (1.35, 1.2, 1.25), '#ff3b4e', turn=T)
    for i in range(4): m.ball(P(-.85+.57*i, -.35, 1.95), (.36, .5, .46), '#ff5a6a', turn=T, ink=.05)
    m.ball(P(1.15, -.7, .9), (.4, .46, .7), '#ff5a6a', turn=(0, 100, 0), ink=.05)
    for d in (-1, 1): m.slab([(0, 0), (d*1.1, -.7), (d*1.0, .9), (0, 1.6)], .2, '#ff3b4e', at=P(d*.85, 0, -2.4), turn=T)
    m.lathe([(0, 0), (.75, .3), (.6, 1.4), (0, 2.6)], '#ff8a1e', at=P(0, 0, -2.9), turn=(0, 128+180, 0), n=10, glow=True); m.lathe([(0, 0), (.42, .3), (.3, .9), (0, 1.7)], '#ffe88a', at=P(0, -.3, -2.9), turn=(0, 128+180, 0), n=8, glow=True, ink=0)
    for x, z in () if solo else ((-3.4, 4.6), (-2.6, 5.7), (-3.8, 6.0)): m.tube([(x, .3, z), (x-1.0, .3, z+.8)], [.12, .03], '#ffffff', n=3)
    return m
def whale(solo=False):
    m = Model('Whale', .07); C, B = '#4f9be8', '#eaf5ff'; w = lambda x, y, z: (x, y, z*(1+.18*x)); m.ball((0, 0, 2.6), (2.7, 1.8, 1.75), C, warp=w, turn=(0, 12, 0), seg=26, rings=18); m.ball((-.25, -.2, 2.0), (2.4, 1.6, 1.25), B, turn=(0, 12, 0), ink=0)
    for i in range(5): m.tube([(-2.1+.35*i, -1.05-.12*i, 2.35), (-1.9+.42*i, -1.2-.06*i, 1.5), (-1.3+.45*i, -.9, 1.0)], [.04]*3, '#9cc4ea', ink=0, n=8)
    m.eye((-1.35, -1.32, 3.0), .3, look=(-.2, -.3), pupil=.5); m.tube([(2.1, 0, 2.7), (3.1, .1, 3.6), (3.5, .1, 4.4)], [.95, .5, .34], C, n=10)
    for d in (-1, 1): m.tube([(3.5, .1, 4.3), (3.5+d*.9, .1, 5.0), (3.5+d*1.7, .1, 4.9)], [.35, .45, .05], C, flat=.45, side=(0, 0, 1), n=10)
    m.tube([(.2, -1.4, 2.0), (.5, -2.2, 1.3), (.9, -2.3, .7)], [.5, .45, .06], C, flat=.4, side=(1, 0, 0), n=8); m.tube([(-2.3, -1.0, 2.35), (-1.7, -1.5, 2.2), (-.9, -1.72, 2.35)], [.05, .07, .04], INK, ink=0, n=10)
    for a in () if solo else (-34, -12, 12, 34): t = math.radians(a); m.tube([(-.7, 0, 4.3), (-.7+math.sin(t)*.8, 0, 5.2), (-.7+math.sin(t)*2.0, 0, 5.4-abs(a)*.02)], [.14, .2, .08], '#a8ecff', n=9)
    for x in () if solo else (-2.4, 0, 2.2): m.tube([(x, .4, .1), (x*1.1, .4, -.7)], [.1, .03], '#ffffff', n=3)
    return m
def finger(solo=False):
    m = Model('Finger', .08); S, D = '#ffd2a0', '#f0b27c'; m.tube([(0, 0, 5.8), (0, 0, 4.2), (0, 0, 2.2), (0, 0, .9)], [1.05, 1.0, .92, .78], S, n=12); m.ball((0, 0, .9), (.82, .82, .78), S, ink=.05); m.ball((0, -.62, 1.15), (.5, .26, .66), '#ffeadb', ink=.04)
    for z in (3.0, 3.3, 3.6): m.tube([(-.6, -.82, z), (0, -.98, z-.06), (.6, -.82, z)], [.04]*3, D, ink=0, n=6)
    m.box((.9, .2, 6.6), (4.0, 2.4, 2.0), S, bevel=.6)
    for i in range(3): m.ball((1.05+.95*i, -.6, 5.75), (.6, .9, .72), D, ink=.05)
    m.lathe([(1.7, 0), (1.9, .3), (1.7, .9)], '#ffffff', at=(1.0, .2, 7.4), sq=(1.25, .8), n=8); m.lathe([(1.55, 0), (1.6, 1.4)], '#5f8fff', at=(1.0, .2, 8.1), sq=(1.25, .8), n=5)
    for i in range(0 if solo else 9): a = i*TAU/9; m.tube([(math.cos(a)*1.5, .3, .4+math.sin(a)*1.1), (math.cos(a)*2.4, .3, .4+math.sin(a)*1.8)], [.13, .04], '#ffd84a', n=3, glow=True)
    return m
# ---- 게임에서 쓰는 3D 도구. 확정한 그림(art/gpt/i_hammer.png 등)과 같은 모양
def g_hammer():
    """나무통 망치. 손잡이 끝이 원점, 위로 뻗고 머리는 앞뒤로 길다"""
    m = Model('GHammer', .07); H = 4.25; W, D, ST, GOLD, RED = '#e08c34', '#8a4a1c', '#5b638a', '#ffc027', '#e8283c'; F = (90, 0, 0)
    m.lathe([(.25, .4), (.24, 2.4), (.28, 3.4)], '#c9762c', n=5, seg=16); m.ball((0, 0, .22), (.42, .42, .36), GOLD)
    for i in range(4): m.lathe([(.33, 0), (.4, .17), (.33, .34)], RED, at=(0, 0, .48+i*.33), n=5, seg=16, ink=.045)
    m.lathe([(.36, 0), (.4, .1), (.36, .2)], GOLD, at=(0, 0, 1.82), n=4, seg=16)
    m.lathe([(1.06, -1.62), (1.22, -.9), (1.28, 0), (1.22, .9), (1.06, 1.62)], W, at=(0, 0, H), turn=F, n=12, seg=28)
    for d in (-1, 1): m.lathe([(0, 0), (.9, .02), (.92, .05), (0, .07)], '#f6b45e', at=(0, -d*1.6, H), turn=(90*d, 0, 0), n=6, seg=24, ink=0)
    for i in range(12):
        q = i*TAU/12; c, z = math.cos(q), math.sin(q); m.tube([(c*1.09, -1.6, H+z*1.09), (c*1.25, -.9, H+z*1.25), (c*1.31, 0, H+z*1.31), (c*1.25, .9, H+z*1.25), (c*1.09, 1.6, H+z*1.09)], [.03]*5, D, ink=0, n=9, seg=5)
    for y in (-.92, .92):
        m.lathe([(1.25, -.24), (1.34, -.22), (1.36, .22), (1.27, .24)], ST, at=(0, y, H), turn=F, n=6, seg=28)
        for i in range(8): q = (i+.5)*TAU/8; m.ball((math.cos(q)*1.37, y, H+math.sin(q)*1.37), .13, GOLD, ink=.03)
    return m
def g_pan():
    """웃는 달걀프라이가 붙은 프라이팬. 손잡이 끝이 원점, 앞(-y)을 봄"""
    m = Model('GPan', .07); Z, ST, RED = 4.75, '#474a63', '#e8283c'; F = (90, 0, 0)
    m.tube([(0, 0, .1), (0, 0, 1.1), (0, 0, 2.2)], [.36, .33, .27], RED, n=8); m.ball((0, 0, .2), (.4, .34, .36), RED); m.ball((0, -.3, .3), (.13, .1, .15), '#4a0f1c', ink=0); m.lathe([(.27, 0), (.24, .7)], '#9aa3bd', at=(0, 0, 2.15), n=4, seg=14)
    m.lathe([(0, 0), (1.8, .02), (2.1, .3), (2.18, .66), (2.02, .66), (1.84, .24), (0, .2)], ST, at=(0, .3, Z), turn=F, n=26, seg=32)
    w = lambda x, y, z: (x*(1+.13*math.sin(6*math.atan2(z, x))), y, z*(1+.13*math.sin(6*math.atan2(z, x)))); m.ball((0, -.02, Z), (1.42, .17, 1.3), '#fff8ef', warp=w, seg=30); m.ball((0, -.2, Z+.05), (.74, .3, .64), '#ffb81e')
    for x in (-.24, .24): m.ball((x, -.49, Z+.17), (.075, .05, .12), INK, ink=0); m.ball((x*1.75, -.42, Z-.03), (.12, .05, .07), '#ff8a5a', ink=0)
    m.ball((0, -.5, Z-.08), (.16, .05, .13), '#c2243a', ink=0); return m
def g_piano():
    """그랜드 피아노. 바닥이 원점, 건반이 앞"""
    m = Model('GPiano', .07); B, B2, GOLD = '#2c2440', '#433760', '#f0ad2c'
    plan = [(-2.4, -1.5), (2.4, -1.5), (2.4, 0), (2.05, .7), (1.2, 1.15), (.7, 1.8), (.2, 2.6), (-.7, 3.0), (-1.7, 2.9), (-2.4, 2.3)]
    def plate(pts, f, up, c, **k):  # 위에서 본 다각형을 자리 함수 f 로 놓은 판
        n = len(pts); v = [np.array(f(x, y), float)-np.array(up)*.5 for x, y in pts]+[np.array(f(x, y), float)+np.array(up)*.5 for x, y in pts]
        m.add(v, [tuple(range(n)), tuple(range(2*n-1, n-1, -1))]+[(i, n+i, n+(i+1) % n, (i+1) % n) for i in range(n)], c, smooth=False, **k)
    plate(plan, lambda x, y: (x, y, 2.45), (0, 0, 1.3), B); plate([(x*.88, y*.9+.12) for x, y in plan[2:]]+[(-2.1, -.7), (2.1, -.7)], lambda x, y: (x, y, 3.12), (0, 0, .1), GOLD, ink=.03)
    for i in range(6): m.tube([(-1.7+i*.62, -.55, 3.22), (-1.8+i*.42, 1.6-.12*i, 3.22)], [.035, .035], '#fff0b8', ink=0, n=3, seg=5)
    th = math.radians(58); L = lambda x, y, o=0: (-2.4+math.cos(th)*(x+2.4)+math.sin(th)*o, y, 3.25+math.sin(th)*(x+2.4)-math.cos(th)*o); N = (math.sin(th)*.2, 0, -math.cos(th)*.2)
    plate(plan, lambda x, y: L(x, y), N, B2); plate([(x*.93-.05, y*.93+.04) for x, y in plan], lambda x, y: L(x, y, .14), tuple(q*.4 for q in N), GOLD, ink=0); plate([(x*.84-.1, y*.84+.1) for x, y in plan], lambda x, y: L(x, y, .2), tuple(q*.4 for q in N), B, ink=0)
    m.tube([(1.9, .2, 3.1), L(3.9*.62-.3, .2, .2)], [.09, .09], B2, n=3, seg=8)
    m.box((0, -2.0, 2.05), (4.8, 1.2, .5), B, bevel=.1)
    for x in (-2.22, 2.22): m.box((x, -1.95, 2.5), (.42, 1.3, .8), B, bevel=.12)
    for i in range(11): m.box((-1.8+i*.36, -2.12, 2.4), (.33, .95, .22), '#fffaf0', bevel=.04, ink=.03)
    for i in range(10):
        if i % 7 not in (2, 6): m.box((-1.62+i*.36, -1.92, 2.56), (.19, .6, .2), INK, bevel=.03, ink=0)
    for x, y in ((-1.95, -1.3), (1.95, -1.3), (-1.1, 2.2)): m.lathe([(.2, .3), (.24, .8), (.42, 1.9)], B2, at=(x, y, 0), n=6, seg=12); m.ball((x, y, .28), .29, GOLD)
    return m
def g_rocket():
    """로켓 주먹. 바닥이 원점, 주먹이 아래, 불꽃이 위"""
    m = Model('GRocket', .07); R1, R2, ST, GOLD = '#d81c2c', '#ff3a48', '#666c88', '#ffc027'
    m.box((0, .1, 2.0), (2.7, 2.1, 2.1), R1, bevel=.5); m.box((0, -.55, 2.72), (2.5, 1.35, .7), R2, bevel=.3)
    for i in range(4): x = -1.02+i*.68; m.box((x, -.75, 1.75), (.66, .95, 1.25), R2, bevel=.15); m.box((x, -.62, .7), (.66, 1.25, 1.0), R2, bevel=.2)
    m.box((1.52, -.62, 1.55), (.7, 1.1, 1.75), R2, turn=(0, 14, 0), bevel=.2); m.box((-1.42, .1, 2.1), (.4, 1.4, 1.5), R1, bevel=.18)
    m.lathe([(1.0, 0), (1.05, .3), (1.0, .6)], ST, at=(0, 0, 3.0), n=5, seg=24); m.lathe([(1.12, 0), (1.18, .5), (1.12, 1.0)], R1, at=(0, 0, 3.55), n=5, seg=24)
    for z in (3.6, 4.4): m.lathe([(1.22, 0), (1.3, .13), (1.22, .26)], GOLD, at=(0, 0, z), n=4, seg=24)
    for i in range(4): q = i*TAU/4+TAU/8; m.box((math.cos(q)*1.2, math.sin(q)*1.2, 4.1), (.42, .42, 1.15), GOLD, turn=(0, 0, math.degrees(q)), bevel=.1); m.ball((math.cos(q)*1.44, math.sin(q)*1.44, 4.1), .13, '#fff0b0', ink=.03)
    m.lathe([(1.0, 0), (1.12, .35), (.92, .8)], ST, at=(0, 0, 4.6), n=5, seg=24)
    m.lathe([(.7, 0), (1.15, .6), (.95, 1.5), (.35, 2.7), (0, 3.5)], '#ff5a1c', at=(0, 0, 5.3), n=12, seg=16, glow=True)
    for q, h in ((.6, 2.1), (2.7, 2.4), (4.6, 1.9)): m.lathe([(.5, 0), (.5, .7), (0, h)], '#ff5a1c', at=(math.cos(q)*.65, math.sin(q)*.65, 5.4), turn=(-math.sin(q)*16, math.cos(q)*16, 0), n=7, seg=10, glow=True)
    m.lathe([(.5, 0), (.8, .5), (.55, 1.2), (0, 2.3)], '#ffd23a', at=(0, -.5, 5.35), n=9, seg=14, glow=True, ink=0); return m
def g_whale():
    """배치기 하는 고래. 바닥이 원점, 얼굴이 앞(-y)"""
    m = Model('GWhale', .07); C, B, SK = '#2558dc', '#fbeadb', '#7fe4ff'
    m.ball((0, .2, 2.5), (2.35, 2.75, 2.1), C, seg=30, rings=20); m.ball((0, -.32, 1.85), (2.2, 2.42, 1.62), B, seg=30, rings=18, ink=.045)
    for i in range(-3, 4): x = i*.52; k = math.sqrt(max(.05, 1-(x/2.25)**2)); m.tube([(x, -.32-2.44*k*.93, 2.4), (x*.98, -.32-2.44*k*.97, 1.6), (x*.92, -.32-2.44*k*.74, .74)], [.035, .045, .03], '#d9b8a4', ink=0, n=8, seg=5)
    m.tube([(-2.18, -.55, 2.72), (-1.5, -2.0, 2.52), (0, -2.68, 2.45), (1.5, -2.0, 2.52), (2.18, -.55, 2.72)], [.05, .07, .07, .07, .05], '#16276e', ink=0, n=22, seg=6)
    for d in (-1, 1):
        m.tube([(d*1.62, -1.72, 3.12), (d*1.34, -1.98, 3.4), (d*1.0, -2.1, 3.18)], [.06, .085, .06], INK, ink=0, n=9, seg=7); m.ball((d*1.86, -1.62, 2.84), (.24, .1, .14), '#ff9fb0', ink=0, turn=(0, 0, d*48))
        m.tube([(d*2.0, -.3, 2.3), (d*3.0, -.7, 1.9), (d*3.5, -.9, 1.1)], [.5, .62, .12], C, flat=.42, side=(0, 1, 0), n=10); m.tube([(0, 2.95, 5.1), (d*.95, 3.0, 5.9), (d*2.0, 3.0, 5.75)], [.42, .55, .06], C, flat=.42, side=(0, 0, 1), n=11)
    m.tube([(0, 1.9, 2.9), (0, 2.8, 3.7), (0, 2.95, 5.1)], [1.25, .72, .4], C, n=10)
    for q in range(5): a = q*TAU/5+.3; m.tube([(0, .1, 4.5), (math.cos(a)*.35, .1+math.sin(a)*.35, 5.5), (math.cos(a)*1.15, .1+math.sin(a)*1.15, 5.35)], [.16, .22, .13], SK, n=9, seg=8); m.ball((math.cos(a)*1.2, .1+math.sin(a)*1.2, 5.1), .2, SK, seg=10, rings=7)
    return m
def g_finger():
    """구름에서 내려온 손가락. 바닥이 원점, 손톱이 앞"""
    m = Model('GFinger', .08); SK, D, GOLD = '#ffc79c', '#e59b6c', '#ffcf4a'
    m.tube([(0, 0, 6.0), (0, 0, 4.4), (0, 0, 2.4), (0, 0, .95)], [1.02, .98, .9, .8], SK, n=12); m.ball((0, 0, .92), (.84, .84, .84), SK, ink=.05); m.ball((0, -.66, 1.15), (.5, .24, .64), '#ffe6d6', ink=.04)
    for z in (3.2, 3.5): m.tube([(-.55, -.8, z), (0, -.97, z-.06), (.55, -.8, z)], [.035]*3, D, ink=0, n=6)
    m.ball((.95, .25, 6.3), (2.2, 1.5, 1.5), SK)
    for i in range(3): m.ball((1.15+.85*i, -.55, 5.55+.1*i), (.55, .95, .8), SK, ink=.05)
    for x, y, z, r in ((-1.7, .2, 7.4, 1.35), (-.2, -.5, 7.7, 1.5), (1.5, -.5, 7.6, 1.5), (3.0, .1, 7.3, 1.3), (.6, .4, 8.7, 1.7), (-1.0, .5, 8.4, 1.3), (2.3, .5, 8.4, 1.35), (-2.8, .5, 7.1, .9), (4.0, .5, 7.0, .85)): m.ball((x, y+.35, z-.12), r*1.06, GOLD, ink=.05); m.ball((x, y, z), r, '#f3efff', ink=.03, grad=(-.24, .05))
    return m
def game_tools():
    """게임에서 쓰는 자세. 손에 드는 1·2번은 손잡이 끝이 원점이고 위로 뻗고, 나머지는 바닥이 원점"""
    b = bowling(True).move((.4, 0, 0), scale=1).floor().move(scale=1.5)
    return dict(tool1=g_hammer(), tool2=g_pan(), tool3=b, tool4=g_piano().floor().move(scale=1.5), tool5=g_rocket().floor().move(scale=1.12), tool6=g_whale().floor().move(scale=2.5), tool7=g_finger().floor().move(scale=3.5))
TOOLS = dict(hammer=hammer, pan=pan, bowling=bowling, piano=piano, rocket=rocket, whale=whale, finger=finger)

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
def auto():
    m = Model('Auto', .09)
    for k in (0, 1): t0 = k*math.pi; m.tube([(math.cos(t0+t)*1.55, 0, 2.2+math.sin(t0+t)*1.55) for t in np.linspace(.35, 2.55, 8)], [.36]*8, '#ffffff', n=16); a = t0+2.75; p = np.array([math.cos(a)*1.55, 0, 2.2+math.sin(a)*1.55]); m.lathe([(.95, 0), (.5, .7), (0, 1.3)], '#ffffff', at=tuple(p-np.array([-math.sin(a), 0, math.cos(a)])*.2), turn=(0, math.degrees(math.atan2(-math.sin(a), math.cos(a))), 0), n=5, seg=4, smooth=False)
    return m
def anvil():
    m = Model('Anvil', .08); m.box((0, 0, .5), (2.6, 1.7, 1.0), '#7a4a34'); m.box((0, 0, 1.4), (1.5, 1.2, .9), '#6d80a6'); m.box((.2, 0, 2.35), (3.3, 1.6, 1.0), '#8fa3c4'); m.lathe([(.5, 0), (.36, .8), (0, 1.8)], '#8fa3c4', at=(-1.3, 0, 2.45), turn=(0, -90, 0), n=10)
    for x, z, k in ((-1.2, 4.2, .4), (.4, 4.7, .55), (1.7, 4.1, .4)): m.slab(star_pts(k, k*.36, 4), .14, '#ffe27a', at=(x, -.4, z), glow=True)
    return m
def lock():
    m = Model('Lock', .09); m.tube([(-.85, 0, 2.0), (-.9, 0, 3.4), (0, 0, 4.2), (.9, 0, 3.4), (.85, 0, 2.0)], [.3]*5, '#c3cce0', n=20); m.box((0, 0, 1.2), (2.8, 1.3, 2.3), '#ffc93a', bevel=.24); m.ball((0, -.7, 1.4), (.32, .12, .32), INK, ink=0); m.box((0, -.7, .95), (.24, .1, .7), INK, bevel=.03, ink=0); return m
def dice():
    m = Model('Dice', .09); T = (24, 0, 38); R = rot(T); c = np.array([0, 0, 1.9]); m.box(tuple(c), (2.6, 2.6, 2.6), '#ffffff', turn=T, bevel=.34)
    for n, ps in (((0, -1, 0), [(-.6, -.6), (.6, .6), (0, 0), (-.6, .6), (.6, -.6)]), ((-1, 0, 0), [(0, 0)]), ((0, 0, 1), [(-.6, 0), (.6, 0), (-.6, .65), (.6, .65), (-.6, -.65), (.6, -.65)])):
        n = np.array(n, float); a = np.array([0, 0, 1.]) if abs(n[2]) < .5 else np.array([1., 0, 0]); b = np.cross(n, a)
        for u, v in ps: m.ball(tuple(c+R@(n*1.3+a*u+b*v)), (.24, .24, .24), '#ff3b4e' if len(ps) == 1 else INK, ink=0)
    return m
# ---------------------------------------------------------------- 보물 7종
def t_compass():
    m = Model('Compass', .08); m.lathe([(0, 0), (1.9, .02), (2.0, .2), (2.0, .5), (1.9, .7), (0, .7)], GOLD_, at=(0, .35, 2.2), turn=(90, 0, 0), n=16); m.lathe([(0, 0), (1.6, .02), (0, .06)], '#a8e06a', at=(0, -.36, 2.2), turn=(90, 0, 0), n=6, ink=0)
    m.slab([(0, 1.35), (.34, 0), (-.34, 0)], .14, '#ff3b4e', at=(0, -.5, 2.2), turn=(0, 32, 0), ink=.04); m.slab([(0, -1.35), (.34, 0), (-.34, 0)], .14, '#ffffff', at=(0, -.5, 2.2), turn=(0, 32, 0), ink=.04); m.ball((0, -.6, 2.2), .2, GOLD_); m.lathe([(.4, 0), (.55, .16), (.4, .34)], GOLD_, at=(0, 0, 4.2), n=8); m.ball((-1.2, -.3, 1.0), (.6, .3, .4), '#5fb84a', ink=.04); return m
def t_lamp():
    m = Model('Lamp', .08); m.lathe([(0, 0), (.9, .03), (.8, .5), (.7, 1.6)], '#fff4e0', n=10); m.lathe([(0, 1.9), (1.2, 1.7), (2.0, .7), (2.1, .1), (1.2, .1), (0, .2)], '#ff5f8f', at=(0, 0, 1.6), n=16); m.ball((0, -.5, 1.4), (.62, .5, .62), '#7dffe6', glow=True)
    for x, z in ((-.9, 2.7), (.3, 3.2), (1.1, 2.4)): m.ball((x, -1.25 if z < 3 else -.9, z), (.32, .2, .28), '#ffffff', ink=.035)
    m.tube([(-.9, 0, 3.3), (0, 0, 4.9), (.9, 0, 3.3)], [.1]*3, GOLD_, n=14); return m
def t_dice():
    m = dice(); m.name = 'CrystalDice'
    for p in m.pieces:
        if p['c'] == rgb('#ffffff'): p['c'] = rgb('#6fd6ff')
        else: p['c'] = rgb('#ffffff')
    for x, z, k in ((-2.0, 3.8, .5), (2.1, 3.5, .6), (1.8, .6, .4)): m.slab(star_pts(k, k*.36, 4), .14, '#fff3b0', at=(x, -.8, z), glow=True)
    return m
def t_hourglass():
    m = Model('Hourglass', .08)
    for z in (.2, 4.2): m.lathe([(0, 0), (1.5, .02), (1.6, .2), (1.5, .4), (0, .4)], GOLD_, at=(0, 0, z), n=8)
    m.lathe([(1.15, 0), (1.2, .8), (.24, 1.8), (1.2, 2.9), (1.15, 3.6)], '#c9f4ff', at=(0, 0, .6), n=22); m.lathe([(0, 0), (1.0, .03), (.8, .5), (0, .95)], '#fff0f8', at=(0, -.32, .7), n=8, glow=True)
    for i in range(3): a = i*TAU/3-TAU/4+.5; m.lathe([(.14, 0), (.14, 3.8)], GOLD_, at=(math.cos(a)*1.32, math.sin(a)*1.32, .5), n=3)
    m.ball((0, -1.15, 2.35), .34, '#ffffff', glow=True); return m
def t_heart():
    m = Model('Heart', .09); 
    for d in (-1, 1): m.ball((d*.85, 0, 2.9), (1.15, .85, 1.1), '#ff4a2e', turn=(0, d*18, 0), ink=.09)
    m.lathe([(0, 0), (.9, 1.1), (1.75, 2.3)], '#ff4a2e', at=(0, 0, .5), sq=(1, .5), n=10); line = [(-1.2, -.75, 3.4), (-.5, -.95, 2.8), (-.8, -.95, 2.2), (0, -.85, 1.7), (.4, -.9, 2.5), (1.1, -.85, 2.9)]; m.tube(line, [.06, .1, .12, .12, .1, .05], '#ffd84a', ink=0, n=26, glow=True)
    m.lathe([(0, 0), (.45, .3), (.32, .9), (0, 1.6)], '#ff9a2a', at=(0, 0, 3.7), n=10, glow=True); return m
def t_key():
    m = Model('Key', .08); m.lathe([(1.05, 0), (1.35, .14), (1.35, .4), (1.05, .54), (.7, .4), (.7, .14)], GOLD_, at=(0, .27, 4.0), turn=(90, 0, 0), n=16); m.tube([(0, 0, 2.8), (0, 0, .4)], [.26, .26], GOLD_, n=4)
    for z, w in ((.5, 1.0), (1.2, .75)): m.box((w/2, 0, z), (w, .4, .4), GOLD_, bevel=.08)
    m.lathe([(0, -.5), (.5, 0), (0, .5)], '#4fe8d0', at=(0, 0, 4.0), n=4, seg=6, smooth=False, glow=True); m.lathe([(.42, 0), (.5, .15), (.42, .3)], GOLD_, at=(0, 0, 2.55), n=6)
    for a in (-34, 0, 34): t = math.radians(a); m.lathe([(.2, 0), (.1, .4), (0, .65)], GOLD_, at=(math.sin(t)*1.3, 0, 4.0+math.cos(t)*1.3), turn=(0, a, 0), n=5)
    return m
def t_seed():
    m = Model('Seed', .08); m.lathe([(0, 0), (.8, .2), (1.15, 1.1), (.8, 2.1), (0, 2.7)], '#7a4fe0', n=16); m.tube([(0, 0, 2.6), (.2, 0, 3.3), (0, 0, 3.8)], [.16, .13, .1], '#5fd34a', n=8)
    for d in (-1, 1): m.tube([(0, 0, 3.1), (d*.8, 0, 3.6), (d*1.5, 0, 3.3)], [.08, .4, .05], '#5fd34a', flat=.35, side=(0, 0, 1), n=8)
    m.slab(star_pts(1.1, .52), .5, '#fff0a0', at=(0, 0, 4.7), glow=True)
    for x, z in ((-.5, 1.2), (.4, .8), (.3, 1.8), (-.2, 2.1)): m.ball((x, -.98+abs(z-1.2)*.12, z), (.12, .06, .12), '#ffb0f0', glow=True, ink=0)
    return m
GOLD_ = '#ffc93a'
TREASURES = [t_compass, t_lamp, t_dice, t_hourglass, t_heart, t_key, t_seed]
# ---------------------------------------------------------------- 꼬리빛 7종: 꼬리를 끄는 알
TRAIL_COLORS = [('#ffffff', '#cfe6b0'), ('#8fdcff', '#2f6fe8'), ('#ffb04a', '#e83c2e'), ('#e6ff5a', '#2fe08a'), ('#5fffc4', '#a84dff'), ('#8f7bff', '#ff8fe6'), ('#fff0a0', '#ff6f91')]
def trail(i):
    a, b = TRAIL_COLORS[i]; m = Model('Trail', .08); T = (0, 38, 0)
    for k, (dx, w) in enumerate(((0, .95), (-.75, .6), (.7, .55))): m.tube([(-.5+dx*.6, .5+k*.1, 1.9+dx*.4), (1.0+dx, .6, 3.6), (2.6+dx*1.1, .7, 5.2+dx*-.3)], [w, w*.7, .04], b if k == 0 else a, n=12, glow=True)
    smooth_egg(m, (-1.5, 0, .1), 1.35, '#fff6e2', turn=T); 
    for x in (-.75, -.1): m.ball((x-.35, -1.28, 1.75), (.13, .08, .2), INK, ink=0)
    m.ball((-.62, -1.36, 1.3), (.16, .08, .13), '#7a1230', ink=0)
    for x, z, k in ((2.7, 2.6, .4), (.2, 5.0, .5), (3.4, 4.0, .3)): m.slab(star_pts(k, k*.36, 4), .14, '#ffffff', at=(x, -.4, z), glow=True)
    return m
ICONS = dict(book=book, paw=paw, chest=chest, gear=gear, gift=gift, coin=coin, arm=arm, clover=clover, auto=auto, anvil=anvil, lock=lock, dice=dice, **{f'treasure{i+1}': f for i, f in enumerate(TREASURES)}, **{f'trail{i+1}': (lambda i=i: trail(i)) for i in range(7)})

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
def thrifty(f):
    """수십 번 반복되는 배경 모형은 면을 더 줄입니다. (휴대폰 성능)"""
    def g(*a, **k):
        q, lib.Q = lib.Q, min(lib.Q, .23) if lib.Q < 1 else lib.Q
        try: return f(*a, **k)
        finally: lib.Q = q
    return g
@thrifty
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
def forge(anvil_too=True):
    m = Model('Forge', .1); B = '#e8604a'; m.box((0, 1, 2.2), (6.4, 4, 4.4), B); m.box((0, 1, 4.6), (7.2, 4.8, .8), CREAM); m.box((0, 1.2, 6.8), (2.8, 2.6, 4), '#d24c3c'); m.box((0, 1.2, 8.9), (3.4, 3.2, .7), CREAM)
    for r in range(3):
        for i in range(5): m.box((-2.6+i*1.3+(r % 2)*.4, -1.05, .7+r*1.35), (1.05, .2, .5), '#ff8468', bevel=.06, ink=.05)
    m.lathe([(1.7, 0), (1.75, 1.2), (1.2, 2.3), (0, 2.7)], '#3a1420', at=(0, -.95, .3), sq=(1, .25), n=14); m.lathe([(1.0, 0), (1.15, .5), (.5, 1.4), (0, 2.0)], '#ff9a2a', at=(0, -1.3, .4), sq=(1, .3), glow=True, n=14, ink=.05); m.lathe([(.55, 0), (.6, .3), (0, 1.1)], '#fff0a0', at=(0, -1.55, .4), sq=(1, .3), glow=True, ink=0)
    if anvil_too: m.box((-1.0, -4.2, .7), (1.8, 1.4, 1.4), '#7a4a34'); m.box((-1.0, -4.2, 1.9), (1.3, 1.1, 1.0), '#6d80a6'); m.box((-1.0, -4.2, 2.75), (3.2, 1.5, .8), '#8fa3c4'); m.lathe([(.42, 0), (.3, .7), (0, 1.5)], '#8fa3c4', at=(-2.5, -4.2, 2.85), turn=(0, -90, 0), n=10)
    return m
@thrifty
def fence(n=4):
    m = Model('Fence', .08)
    for i in range(n+1): m.box((i*3.2, 0, 1.4), (.75, .75, 2.8), CREAM, bevel=.1); smooth_egg(m, (i*3.2, 0, 2.7), .52, SUN)
    for z in (.9, 1.95): m.box((n*1.6, 0, z), (n*3.2, .32, .5), '#ffffff', bevel=.08)
    return m
def stump():
    m = Model('Stump', .1); m.lathe([(1.7, 0), (1.45, .5), (1.4, 1.6)], '#9a5a34', n=8); m.lathe([(0, 0), (1.3, .02), (1.3, .12)], '#ffd9a0', at=(0, 0, 1.55), n=5, ink=0); return m
def anvil_top():
    """색을 등급에 따라 바꾸는 모루"""
    m = Model('AnvilTop', .1); m.box((0, 0, .5), (1.7, 1.4, 1.1), '#ffffff'); m.box((.2, 0, 1.45), (4.0, 1.9, 1.0), '#ffffff'); m.lathe([(.5, 0), (.36, .9), (0, 1.9)], '#ffffff', at=(-1.7, 0, 1.55), turn=(0, -90, 0), n=10); return m
def arch():
    """목장 입구: 기둥과 간판. 좁고 높은 비율"""
    m = Model('Arch', .15)
    for x in (-1, 1): m.lathe([(1.1, 0), (.8, .6), (.75, 14)], '#d98f45', at=(x*6.6, 0, 0), n=8); m.box((x*6.6, 0, 14.2), (2.2, 2.2, .7), CREAM); smooth_egg(m, (x*6.6, 0, 14.4), .95, SUN)
    m.box((0, 0, 12.2), (12.4, .9, 4.2), '#8a4b2c', bevel=.3); m.box((0, -.42, 12.2), (11.6, .3, 3.5), '#ffe2a0', bevel=.12, ink=.05); m.box((0, .42, 12.2), (11.6, .3, 3.5), '#2b1a4d', bevel=.12, ink=.05)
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
