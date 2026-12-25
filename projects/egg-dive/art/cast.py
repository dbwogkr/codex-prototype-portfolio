"""등장인물: 꼬 사장과 펫"""
import lib
from lib import *

def boss(mood='yell'):
    """꼬 사장: 성격 급한 거대 암탉. mood = yell(호통) / sleep(졸음) / shock(깜짝)"""
    m = Model('Boss', .075); W, Y, RED = '#fff3df', '#ffb21e', '#e8283c'
    for i, (x, h) in enumerate(((-1.0, 2.2), (-.5, 2.9), (0, 3.2), (.5, 2.9), (1.0, 2.2))):  # 꼬리깃
        m.tube([(x*.5, 1.2, 1.6), (x*.9, 2.2, 2.2), (x*1.5, 2.5, 1.2+h)], [.5, .62, .1], ['#b5442f', '#e06a3a', '#b5442f'][i % 3], flat=.45)
    for sx in (-1, 1):  # 다리
        m.tube([(sx*.75, 0, .9), (sx*.8, -.05, .12)], [.2, .17], Y, n=6)
        for a in (-.5, 0, .5): m.tube([(sx*.8, -.05, .13), (sx*.8+a*.8, -.75, .13)], [.17, .1], Y, n=6)
        m.tube([(sx*.8, 0, .13), (sx*.8, .5, .13)], [.15, .08], Y, n=5)
    m.lathe([(0, .55), (1.2, .62), (2.02, 1.5), (2.08, 2.3), (1.62, 3.25), (1.2, 4.0), (1.16, 4.65), (.86, 5.35), (0, 5.62)], W, sq=(1, .92), grad=(-.34, .1))
    for i, a in enumerate(np.linspace(-1.15, 1.15, 5)):  # 가슴 깃털
        m.ball((math.sin(a)*1.55, -math.cos(a)*1.5, 1.5+abs(a)*.25), (.42, .22, .5), '#ffe2b8', turn=(12, 0, math.degrees(a)), ink=.045)
    # 볏
    for x, y, r, z, t in ((-.62, -.1, .4, 5.62, -26), (.62, -.1, .4, 5.62, 26), (0, -.2, .56, 5.95, 0), (0, .5, .46, 5.6, 0)): m.ball((x, y, z), (r*.72, r*.8, r*1.35), RED, turn=(0, t, 0))
    # 넥타이
    m.slab([(-.27, 0), (.27, 0), (.19, -.4), (-.19, -.4)], .24, '#2f6bff', at=(0, -1.27, 3.42), turn=(-24, 0, 0))
    m.tube([(0, -1.36, 3.3), (.03, -1.72, 2.8), (.08, -2.02, 2.2), (.12, -2.08, 1.55), (.13, -1.98, 1.15)], [.2, .28, .42, .5, .03], '#3f7bff', flat=.22, side=(1, 0, 0), n=26)
    for z, y, r in ((2.72, -1.86, .3), (2.2, -2.13, .4), (1.68, -2.18, .46)): m.tube([(-r+.07, y+.06, z-.12), (.08, y-.02, z), (r+.09, y+.06, z+.14)], [.075, .085, .075], '#ffd84a', ink=0, n=8)
    for x, z, y in ((-1.15, 2.6, -1.42), (1.2, 2.45, -1.42), (-1.0, 1.35, -1.6), (1.05, 1.3, -1.6), (-1.55, 1.9, -1.1), (1.6, 1.85, -1.08)): m.tube([(x-.2, y, z+.1), (x, y-.1, z-.1), (x+.2, y, z+.1)], [.03, .05, .03], '#c98d6a', ink=0, n=8)
    m.tube([(-1.1, -.2, 3.72), (-.6, -1.05, 3.5), (0, -1.28, 3.42), (.6, -1.05, 3.5), (1.1, -.2, 3.72)], [.13]*5, '#ffffff', flat=.6)
    # 얼굴
    ey, ez = -1.0, 4.62
    if mood == 'sleep':
        for sx in (-1, 1): m.ball((sx*.5, ey, ez), (.46, .3, .46), '#ffe7c9'); m.tube([(sx*.5-.36, ey-.27, ez), (sx*.5, ey-.36, ez-.2), (sx*.5+.36, ey-.27, ez)], [.07, .08, .07], '#1a1024', ink=0)
        m.ball((.62, -1.75, 4.05), (.5, .5, .5), '#bfeaff', alpha=.5)
    else:
        r = .5 if mood == 'yell' else .6
        for sx in (-1, 1): m.eye((sx*.49, ey, ez), r, look=(-sx*.35, -.1) if mood == 'yell' else (-sx*.1, .1), pupil=.34 if mood == 'yell' else .22)
        for sx in (-1, 1):
            pts = [(sx*.1, ey-.42, ez+.28), (sx*.55, ey-.36, ez+.56), (sx*1.0, ey-.1, ez+.8)] if mood == 'yell' else [(sx*.15, ey-.3, ez+.9), (sx*.5, ey-.3, ez+1.05), (sx*.95, ey-.1, ez+.85)]
            m.tube(pts, [.15, .17, .08], '#3a1420', ink=.03)
    up = 24 if mood != 'sleep' else 4
    m.lathe([(.56, 0), (.44, .45), (.16, .95), (0, 1.1)], Y, at=(0, -1.02, 4.18), turn=(90-up, 0, 0), sq=(1, .62))
    m.lathe([(.46, 0), (.36, .35), (.12, .72), (0, .82)], '#f0921a', at=(0, -1.0, 3.95), turn=(90+up*1.15, 0, 0), sq=(1, .5))
    if mood != 'sleep': m.ball((0, -1.12, 4.04), (.42, .4, .28), '#7a1230', ink=0); m.ball((0, -1.42, 3.9), (.24, .4, .1), '#ff7a92', turn=(18, 0, 0), ink=0)
    for sx in (-1, 1): m.ball((sx*.2, -1.18, 3.52), (.18, .15, .36), RED)
    for sx in (-1, 1): m.ball((sx*.92, -.78, 4.18), (.24, .12, .17), '#ff9f8a', ink=0, turn=(0, 0, sx*38))
    # 날개
    def wing(sx, path, r): m.tube(path, r, W, flat=.55, grad=(-.36, .1)); return path[-1]
    if mood == 'yell':
        wing(1, [(1.5, 0, 3.2), (2.7, -.3, 3.1), (2.35, -.9, 2.0)], [.5, .55, .42])
        wing(-1, [(-1.5, 0, 3.2), (-2.5, -.6, 3.0), (-2.2, -1.5, 3.7)], [.5, .5, .4])
        T = (0, -78, 24); d = rot(T)@np.array([0, 0, 1.]); o = np.array([-1.35, -1.85, 4.05])
        m.lathe([(.2, 0), (.26, .4), (.46, 1.0), (.98, 1.7), (1.04, 1.78)], '#ff5a4a', at=tuple(o), turn=T); m.lathe([(1.0, 0), (1.12, .1), (1.0, .24)], '#ffffff', at=tuple(o+d*1.72), turn=T, n=8)
        m.lathe([(0, 0), (.95, .03)], '#5a1222', at=tuple(o+d*1.93), turn=T, n=4, ink=0)
    elif mood == 'shock':
        for sx in (-1, 1): wing(sx, [(sx*1.5, 0, 3.3), (sx*2.6, -.2, 4.1), (sx*2.9, -.4, 5.6)], [.5, .55, .3])
    else:
        for sx in (-1, 1): wing(sx, [(sx*1.6, 0, 3.0), (sx*2.2, -.3, 2.1), (sx*1.7, -.9, 1.3)], [.48, .55, .3])
    return m

def dopey_bird():
    """멍새 (일반): 초점 없는 눈, 늘어진 혀, 가느다란 다리"""
    m = Model('DopeyBird', .06); G = '#8fd63f'
    for sx in (-1, 1):
        m.tube([(sx*.42, 0, 1.2), (sx*.5, 0, .6), (sx*.45, -.05, .1)], [.09, .11, .09], '#ff9b2e', n=10)
        for a in (-.55, 0, .55): m.tube([(sx*.45, -.05, .1), (sx*.45+a*.75, -.7, .1)], [.12, .15], '#ff9b2e', n=6)
    m.ball((0, 0, 2.35), (1.55, 1.42, 1.42), G, warp=lambda x, y, z: (x*(1-.1*z), y*(1-.1*z), z))
    m.ball((0, -.42, 1.98), (1.12, 1.06, .95), '#f4f7c2', ink=0)
    m.eye((-.56, -1.08, 2.95), .62, look=(-.8, .35), pupil=.3); m.eye((.58, -1.1, 2.86), .48, look=(.85, -.45), pupil=.34)
    m.lathe([(.36, 0), (.27, .35), (0, .66)], '#ffb21e', at=(.02, -1.32, 2.4), turn=(76, 0, 0), sq=(1, .6)); m.lathe([(.3, 0), (.2, .25), (0, .42)], '#f08a1a', at=(.02, -1.28, 2.2), turn=(112, 0, 0), sq=(1, .5))
    m.tube([(.05, -1.45, 2.24), (.16, -1.95, 2.02), (.28, -1.98, 1.55)], [.14, .17, .16], '#ff6f8c', flat=.45)
    for sx in (-1, 1): m.tube([(sx*1.38, 0, 2.6), (sx*1.78, -.05, 2.2), (sx*1.72, -.1, 1.75)], [.3, .33, .06], '#6fb82c', flat=.4)
    m.tube([(0, 0, 3.6), (.1, 0, 4.1), (.35, -.05, 4.35)], [.08, .07, .05], '#4f9a2a')
    m.ball((.72, -.1, 4.26), (.48, .28, .14), '#5fcf4a', turn=(0, 28, 0)); m.ball((.02, .1, 4.5), (.38, .24, .13), '#7fe05a', turn=(0, -30, 0))
    m.tube([(1.02, -.9, 3.72), (1.12, -.95, 3.45)], [.03, .15], '#8fdcff', n=8, ink=.04)
    return m

def buff_mushroom():
    """근육 버섯 (고급): 작은 다리, 거대한 팔, 진지한 표정"""
    m = Model('BuffMushroom', .062); S, D, R = '#ffe3c2', '#f2bd92', '#ef3f56'
    for sx in (-1, 1): m.tube([(sx*.42, 0, 1.0), (sx*.5, -.05, .25)], [.3, .26], S, n=6); m.ball((sx*.52, -.2, .16), (.34, .5, .2), '#8a4b32')
    m.lathe([(0, .7), (.62, .74), (.78, 1.1), (1.28, 2.0), (1.32, 2.5), (.9, 2.95), (0, 3.05)], S, sq=(1, .72))
    for sx in (-1, 1):
        m.ball((sx*.52, -.76, 2.16), (.54, .26, .4), S, ink=.045)
        for k in range(3): m.ball((sx*.26, -.74+k*.03, 1.66-k*.27), (.25, .16, .14), S, ink=.035)
        m.ball((sx*1.5, 0, 2.52), (.62, .56, .56), S); m.tube([(sx*1.6, 0, 2.5), (sx*2.35, -.1, 2.42), (sx*2.62, -.15, 2.75)], [.42, .62, .4], S)
        m.ball((sx*2.2, -.12, 2.86), (.52, .44, .46), S, ink=.05); m.tube([(sx*2.6, -.15, 2.6), (sx*2.6, -.25, 3.3), (sx*2.25, -.35, 3.75)], [.4, .42, .28], S); m.ball((sx*2.12, -.42, 3.98), (.42, .4, .38), S)
        for k in range(3): m.ball((sx*(1.98+.17*k), -.76, 4.05-.02*k), (.1, .1, .16), D, ink=.03)
        m.tube([(sx*2.0, -.5, 3.12), (sx*2.28, -.56, 2.98)], [.03, .035], '#ff8f7a', ink=0, n=5)
    m.ball((0, -.08, 3.45), (.86, .78, .78), S)
    m.lathe([(0, 1.75), (.75, 1.6), (1.55, .98), (1.92, .18), (1.75, -.1), (.8, -.02), (0, .02)], R, at=(0, .1, 3.86), sq=(1, .95))
    for x, y, z, r in ((0, -1.12, 4.98, .36), (-1.12, -.92, 4.5, .3), (1.1, -.98, 4.42, .33), (-.55, .2, 5.42, .3), (.7, .1, 5.36, .26)): m.ball((x, y, z), (r, r*.75, r), '#fff7ea', ink=.035)
    for sx in (-1, 1): m.eye((sx*.33, -.74, 3.5), .24, look=(0, -.05), pupil=.5, lid=.32, lidc=D); m.tube([(sx*.06, -.98, 3.68), (sx*.36, -1.0, 3.8), (sx*.64, -.84, 3.72)], [.1, .13, .07], '#4a2018', ink=.025)
    m.tube([(-.22, -.86, 3.08), (0, -.92, 3.14), (.24, -.86, 3.04)], [.035, .045, .035], '#4a2018', ink=0); m.tube([(0, -.88, 2.92), (0, -.86, 2.8)], [.03, .03], '#d99a72', ink=0, n=4)
    return m

def star_dragon():
    """별의 용 (전설): 밤하늘 몸, 꼬 사장을 닮은 별 볏, 별빛 깃털 날개, 병아리 솜털"""
    m = Model('StarDragon', .07); N, DK, CR, PEACH, CY, LAV, GOLD = '#29319e', '#1a1f70', '#ffeccb', '#ffdcc4', '#4fdcff', '#d6ccff', '#ffc027'
    star = lambda R, r: [(math.cos(i*TAU/10+TAU/4)*(R if i % 2 == 0 else r), math.sin(i*TAU/10+TAU/4)*(R if i % 2 == 0 else r)) for i in range(10)]
    def feather(b, d, L, w, c, tip=None, side=None, flat=.26, ink=.045):
        b, d = np.array(b, float), np.array(d, float); d /= np.linalg.norm(d); sd = np.cross(d, (0, 1., 0)) if side is None else np.array(side, float)
        m.tube([b, b+d*L*.3, b+d*L*.7, b+d*L], [w*.55, w*.95, w, .05], c, flat=flat, side=sd, seg=9, n=7, ink=ink)
        if tip: m.tube([b+d*L*.5, b+d*L*.76, b+d*L*1.03], [w*.9, w*1.1, .05], tip, flat=flat*1.12, side=sd, seg=9, n=5, ink=ink)
    # 날개: 위로 활짝 편 깃털
    for sx in (-1, 1):
        arm = curve([(sx*.75, .75, 3.1), (sx*1.75, 1.0, 4.0), (sx*2.45, 1.1, 5.3), (sx*2.85, 1.1, 6.5)], 24)
        for i in range(8):
            t = i/7; b = arm[int(3+t*20)]; a = math.radians(-28+t*104); feather(b+np.array([0, .1+.02*i, 0]), (sx*math.cos(a), .04, math.sin(a)), 1.85+1.15*math.sin(t*2.3), .52, LAV, CY)
        for i in range(8):
            t = i/7; b = arm[int(1+t*20)]; a = math.radians(-46+t*104); feather(b+np.array([0, -.16-.015*i, 0]), (sx*math.cos(a), -.02, math.sin(a)), 1.25+.45*math.sin(t*2.4), .42, CR if i % 2 else '#fff5e0')
        m.tube([(sx*.6, .7, 2.9), *[tuple(p+np.array([0, -.12, 0])) for p in arm[4::6]], tuple(arm[-1])], [.44, .4, .34, .28, .2, .1], N)
    # 꼬리와 깃털 술
    m.tube([(0, .8, 1.0), (.9, 2.0, .62), (2.3, 1.9, .55), (3.2, .8, .8), (3.25, -.1, 1.6), (2.85, -.35, 2.5)], [.85, .72, .55, .43, .33, .2], N, n=30, seg=14)
    m.tube([(1.5, 1.4, 1.2), (2.5, 1.2, 1.12), (3.0, .35, 1.4), (2.98, -.35, 1.95)], [.05, .09, .08, .03], '#b7a6ff', ink=0, glow=True, n=16)
    for a, L, c in ((-.75, 1.0, CR), (-.3, 1.35, CR), (.2, 1.5, LAV), (.7, 1.1, LAV)): feather((2.86, -.35, 2.3), (math.sin(a), -.05, math.cos(a)), L, .26, c, CY, flat=.4)
    # 몸과 다리
    m.lathe([(0, .25), (1.1, .35), (1.55, 1.2), (1.32, 2.3), (.92, 3.3), (.8, 4.1)], N, sq=(1, .95))
    for sx in (-1, 1):
        m.ball((sx*1.22, .05, 1.05), (.7, 1.05, .98), N); m.ball((sx*1.42, -.95, .3), (.5, .72, .32), N); m.tube([(sx*.62, -.75, 2.4), (sx*.68, -1.12, 1.3), (sx*.62, -1.3, .4)], [.42, .37, .36], N, n=8); m.ball((sx*.6, -1.5, .3), (.44, .52, .31), N)
        for x, y, w in ((1.42, -1.6, .3), (.6, -1.95, .27)):
            for a in (-w, 0, w): m.lathe([(.13, 0), (.1, .16), (0, .36)], GOLD, at=(sx*x+a, y+abs(a)*.3, .3), turn=(112, 0, 0), n=6, ink=.035)
        m.tube([(sx*1.72, -.45, .75), (sx*1.86, -.1, 1.25), (sx*1.66, .1, 1.8)], [.03, .075, .02], '#b7a6ff', ink=0, glow=True, n=10)
    # 가슴 솜털: 아래로 갈수록 좁아지는 깃털 네 줄
    for z, n, w, r, L in ((2.2, 1, 0, 1.4, 1.15), (2.75, 2, .3, 1.3, 1.15), (3.25, 3, .62, 1.14, 1.15), (3.75, 4, .95, 1.0, 1.1), (4.15, 5, 1.25, .92, .95)):
        for i in range(n):
            a = (i/max(n-1, 1)-.5)*2*w if n > 1 else 0; o = np.array([math.sin(a), -math.cos(a), 0]); feather(o*r*np.array([1, .95, 1])+np.array([0, 0, z]), o*.3+np.array([o[0]*.2, 0, -1]), L*1.15, .47, CR if (i+n) % 2 else '#fff5e0', side=(math.cos(a), math.sin(a), 0), flat=.42)
    # 머리: 꼬 사장을 닮은 부리와 볏
    m.ball((0, -.35, 5.0), (1.3, 1.16, 1.08), N); m.ball((0, -.98, 4.55), (.84, .62, .52), PEACH, ink=.04)
    for sx in (-1, 1):
        for d, L in (((sx*.9, .1, .35), .8), ((sx*.95, .1, -.15), .9), ((sx*.75, .05, -.65), .85)): feather((sx*.98, -.25, 4.72), d, L, .24, PEACH if L > .82 else CR, side=(0, 1, 0), flat=.5)
        m.eye((sx*.56, -1.14, 5.12), .5, look=(-sx*.22, .02), pupil=.4, iris='#18c4c8', turn=(0, 0, sx*16))
        m.tube([(sx*.12, -1.5, 5.42), (sx*.55, -1.54, 5.6), (sx*1.1, -1.12, 5.82)], [.06, .12, .04], DK)
        m.tube([(sx*.92, -1.24, 5.22), (sx*1.16, -1.02, 5.42)], [.07, .02], DK, ink=0, n=6)
    m.lathe([(.4, 0), (.32, .36), (.13, .74), (0, .86)], '#ffb31a', at=(0, -1.38, 4.78), turn=(98, 0, 0), sq=(1, .66)); m.lathe([(.3, 0), (.22, .28), (0, .5)], '#f08a14', at=(0, -1.38, 4.6), turn=(104, 0, 0), sq=(1, .5))
    for x, y, z, r, t in ((0, -.3, 6.42, .66, 0), (-.74, -.25, 6.12, .52, -24), (.74, -.25, 6.12, .52, 24), (0, .5, 6.1, .56, 0), (-1.12, -.1, 5.72, .36, -50), (1.12, -.1, 5.72, .36, 50)): m.ball((x, y, z), (r*.9, r*.86, r*1.08), GOLD, turn=(0, t, 0), seg=12, rings=8, smooth=False, grad=(-.28, .3))
    m.slab(star(.46, .22), .26, '#fff4b8', at=(0, -.92, 6.32), turn=(-10, 0, 0), glow=True)
    for sx in (-1, 1): m.slab(star(.32, .15), .22, '#eef0ff', at=(sx*.62, -.8, 5.98), turn=(-8, sx*12, sx*14), glow=True)
    # 은하수처럼 흩어진 별
    rng = np.random.default_rng(11)
    for _ in range(34):
        a, z = rng.uniform(1.0, 5.3), rng.uniform(.8, 3.6); r = 1.52-.27*max(0, z-1.2); m.ball((math.sin(a)*r, -math.cos(a)*r*.95, z), rng.uniform(.035, .08), ['#fff6c0', '#cfe8ff', '#ffffff'][int(rng.integers(3))], glow=True, ink=0, seg=8, rings=6)
    for sx in (-1, 1):  # 앞에서 보이는 허벅지와 앞다리, 꼬리에는 별 모양으로
        for x, y, z, k, t in ((1.5, -.88, 1.45, .2, 20), (1.86, -.5, 1.0, .14, 50), (1.2, -.98, 1.05, .11, 10), (.72, -1.52, 1.55, .13, 6), (.6, -1.66, .95, .09, 0), (1.72, -.55, 1.82, .1, 40)): m.slab(star(k, k*.45), .1, '#fff6c8', at=(sx*x, y, z), turn=(-8, 0, sx*t), glow=True, ink=0)
    for x, y, z, k in ((2.6, .95, 1.02, .18), (3.35, .15, 1.75, .14), (2.0, 1.25, 1.15, .11)): m.slab(star(k, k*.45), .1, '#fff6c8', at=(x, y-.12, z+.05), turn=(-30, 0, 20), glow=True, ink=0)
    return m

EGGS = {
    'plain': dict(a=['#fff8ea', '#ffefd6', '#fffdf6', '#f6e4c6'], b='#ffd9a8', face='#2a1c10', top=None),
    'moss': dict(a=['#9be04f', '#86cf42', '#b3ec68', '#74bd3a'], b='#c98a4b', face='#1b2208', top='sprout'),
    'shroom': dict(a=['#ff5f7a', '#f04a68', '#ff7a90', '#e03a58'], b='#fff4e6', face='#3a0f1c', top='cap'),
    'crystal': dict(a=['#6fcfff', '#58b8f5', '#8fe0ff', '#7f9fff'], b='#e0c4ff', face='#12305a', top='gem'),
    'lake': dict(a=['#2fb8c9', '#259fb5', '#4fd0da', '#2a8fb8'], b='#fff0b8', face='#0d2c44', top='drop'),
    'lava': dict(a=['#4a2a34', '#5c3340', '#38202a', '#6e3b42'], b='#ff7a1e', face='#ffd84a', top='flame'),
    'ruin': dict(a=['#f2bf4a', '#e0aa38', '#ffd268', '#cf9628'], b='#2f9fb0', face='#4a2a08', top='crown'),
    'star': dict(a=['#4a2fc4', '#5b3de0', '#38249c', '#7a4bff'], b='#ff8fe6', face='#fff0a0', top='star'),
}
FACES = {  # 가로 11칸 픽셀 표정
    'sleep': ['.###...###.', '...........', '.....#.....'],
    'shock': ['..##...##..', '..##...##..', '...........', '....###....', '....#.#....', '....###....'],
}
def egg(kind='moss', face='sleep', cell=.36, crack=False):
    """조각을 쌓은 알: 얼굴이 있고, 층마다 색과 머리 장식이 다릅니다."""
    m = Model('Egg_'+kind, .05); e = EGGS[kind]; rng = np.random.default_rng(3); H, R = 5.4, 2.05
    def inside(x, y, z):
        t = z/H
        if not 0 < t < 1: return False
        r = R*math.sin(math.pi*t**.82)**.72; return x*x+y*y < r*r
    N = 8; pix = {}
    rows = FACES[face]; z0 = 7+len(rows)//2
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == '#': pix[(i-5, z0-j)] = 1
    for k in range(int(H/cell)+1):
        for i in range(-N, N+1):
            for j in range(-N, N+1):
                x, y, z = i*cell, j*cell, (k+.5)*cell
                if not inside(x, y, z): continue
                if all(inside(x+dx*cell, y+dy*cell, z+dz*cell) for dx, dy, dz in ((1,0,0), (-1,0,0), (0,1,0), (0,-1,0), (0,0,1), (0,0,-1))): continue
                front = not inside(x, y-cell, z); c = e['a'][int(rng.integers(4))]; glow = False
                band = (i*3+j*5+k*7) % 13 == 0 or k in (3,)
                if band: c = e['b']
                if front and y < 0 and (i, k) in pix: c = e['face']; glow = kind in ('lava', 'star')
                s = cell*float(rng.uniform(.93, 1.0)); off = float(rng.uniform(0, .045))
                n = np.array([x, y, 0]); n = n/(np.linalg.norm(n)+1e-6)*off
                if lib.Q < 1:  # 게임용: 이웃 조각에 가려진 면은 만들지 않음
                    h = cell*.485; V = [(x+n[0]+a*h, y+n[1]+b*h, z+d*h) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]; F = []
                    for q, ids in (((-1,0,0), (0,1,3,2)), ((1,0,0), (4,6,7,5)), ((0,-1,0), (0,4,5,1)), ((0,1,0), (2,3,7,6)), ((0,0,-1), (0,2,6,4)), ((0,0,1), (1,5,7,3))):
                        if not inside(x+q[0]*cell, y+q[1]*cell, z+q[2]*cell): F.append(ids)
                    m.add(V, F, c, grad=(-.12, .14), ink=.05, glow=glow, smooth=False, keep=True)
                else: m.box((x+n[0], y+n[1], z), (s, s, s), c, bevel=.045, grad=(-.12, .14), ink=.05, glow=glow)
    if e['top'] == 'sprout':
        m.tube([(0, 0, 5.3), (.05, 0, 6.0)], [.12, .09], '#4f9a2a', n=6)
        for sx in (-1, 1): m.tube([(0, 0, 5.95), (sx*.6, 0, 6.4), (sx*1.2, 0, 6.15)], [.08, .34, .05], '#5fd34a', flat=.35)
    elif e['top'] == 'flame': m.lathe([(.5, 0), (.62, .4), (.3, 1.0), (0, 1.7)], '#ff9a2a', at=(0, 0, 5.1), glow=True); m.lathe([(.3, 0), (.36, .3), (0, 1.0)], '#ffe27a', at=(0, -.25, 5.1), glow=True, ink=0)
    elif e['top'] == 'cap': m.lathe([(0, 1.5), (1.2, 1.35), (2.3, .5), (2.4, 0), (1.3, 0), (0, .1)], '#ff3f5f', at=(0, 0, 4.7), n=16); [m.ball((math.cos(a)*1.45, math.sin(a)*1.45, 5.75), (.36, .36, .24), '#ffffff', ink=.04) for a in np.arange(6)*TAU/6-TAU/4]
    elif e['top'] == 'gem': [m.lathe([(.42*k, 0), (.26*k, .9*k), (0, 1.5*k)], c, at=(x, 0, 5.15), turn=(0, t, 0), n=5, seg=6, smooth=False, glow=k == 1) for x, t, k, c in ((0, 0, 1, '#e8fbff'), (-.6, -34, .75, '#c9a8ff'), (.6, 34, .75, '#9fd8ff'))]
    elif e['top'] == 'drop': m.lathe([(0, 0), (.7, .35), (.62, .9), (.2, 1.6), (0, 2.0)], '#a8f0ff', at=(0, 0, 5.3), n=14); m.ball((-.22, -.52, 5.95), (.12, .08, .2), '#ffffff', ink=0)
    elif e['top'] == 'crown': m.lathe([(1.0, 0), (1.1, .2), (1.0, .6), (.85, .6), (.85, 0)], '#ffd84a', at=(0, 0, 5.1), n=10); [m.lathe([(.26, 0), (.14, .5), (0, .8)], '#ffd84a', at=(math.cos(a)*.92, math.sin(a)*.92, 5.6), n=5, seg=10) for a in np.arange(6)*TAU/6-TAU/4]
    elif e['top'] == 'star': m.slab([(math.cos(i*TAU/10+TAU/4)*(.8 if i % 2 == 0 else .36), math.sin(i*TAU/10+TAU/4)*(.8 if i % 2 == 0 else .36)) for i in range(10)], .34, '#fff0a0', at=(0, 0, 6.1), glow=True)
    return m
