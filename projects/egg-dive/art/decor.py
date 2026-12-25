"""땅속 7개 층의 소품과 마을 부속"""
from lib import *
from props import *
from props import smooth_egg, star_pts, INK
import cast
def D(n, ink=.13): return Model(n, ink)
def face(m, x, y, z, r=.3, mood='smile', gap=.8, c=INK):
    for s in (-1, 1): m.ball((x+s*gap, y, z), (r*.7, r*.4, r), c, ink=0)
    k = {'smile': -.35, 'sad': .35, 'flat': 0}[mood]*r*2; m.tube([(x-r*1.3, y, z-r*2.1-k*.0), (x, y-.08, z-r*2.1+k), (x+r*1.3, y, z-r*2.1)], [r*.2, r*.3, r*.2], c, ink=0, n=8)
def l1_root():
    m = D('l1_root'); m.tube([(-7, 0, 2), (-3, -.5, 5), (1, 0, 4), (4, .3, 7), (8, 0, 6)], [1.3, 1.1, .9, .7, .25], '#a86f42', n=24); m.tube([(-3, -.5, 5), (-2.4, -.5, 8), (-.5, -.3, 10)], [.7, .5, .15], '#a86f42', n=12); m.tube([(1, 0, 4), (1.6, -.4, 1.6), (.6, -.4, 0)], [.6, .4, .12], '#a86f42', n=10)
    for x, z, r in ((-5, 4.8, 1.3), (-1, 6, 1.1), (5, 7.8, 1.2)): m.ball((x, -.4, z), (r*1.3, r, r*.6), '#8fdc55')
    return m
def l1_acorn():
    m = D('l1_acorn'); m.lathe([(0, 0), (1.8, 1.2), (2.6, 3.2), (2.5, 4.6)], '#d98f45', n=16); m.lathe([(2.9, 0), (3.0, .5), (2.3, 1.6), (.7, 2.3), (.4, 3.2), (0, 3.3)], '#8a5a34', at=(0, 0, 4.4), n=16); face(m, 0, -2.5, 3.4, .42, 'smile', .85); m.ball((-1.6, -1.9, 2.8), (.4, .2, .28), '#ff9a8a', ink=0); m.ball((1.6, -1.9, 2.8), (.4, .2, .28), '#ff9a8a', ink=0); return m
def l1_fossil():
    m = D('l1_fossil'); C = '#fff4dc'; m.ball((0, 0, 3.4), (3.0, 1.4, 2.0), C); m.ball((-3.0, 0, 2.6), (2.0, 1.2, 1.1), C); m.ball((.6, -1.1, 3.9), (.85, .4, .85), INK, ink=0); m.ball((.8, -1.35, 4.1), (.22, .2, .22), '#ffffff', ink=0); m.ball((-4.4, -.8, 3.0), (.25, .2, .3), INK, ink=0); m.tube([(1.6, 0, 1.8), (-1.6, 0, .8), (-4.6, 0, 1.0)], [.8, .7, .5], C, n=10)
    for i in range(6): m.lathe([(.26, 0), (0, .7)], '#ffffff', at=(-4.4+i*.75, -.7, 1.9), turn=(180, 0, 0), n=4, ink=.06)
    for i in range(3): m.tube([(3.4+i*1.5, 0, 4.6-i*.2), (3.8+i*1.5, -.6, 3.2-i*.2), (3.3+i*1.5, -.8, 1.9)], [.34, .3, .12], C, n=8)
    return m
def l2_tall():
    m = D('l2_tall'); m.lathe([(1.5, 0), (1.0, 2), (.9, 7), (1.2, 9)], '#f4e4ff', n=12); m.lathe([(0, 4.2), (2.5, 3.8), (5.2, 1.6), (5.4, .2), (3, 0), (0, .3)], '#ff5f9a', at=(0, 0, 8.6), n=20)
    for i in range(7): a = i*TAU/7-TAU/4; m.ball((math.cos(a)*3.3, math.sin(a)*3.3, 11.4), (.9, .9, .5), '#ffffff', ink=.07)
    m.ball((0, -.8, 12.6), (1.0, .8, .5), '#ffffff', ink=.07); face(m, 0, -1.05, 6.2, .36, 'smile', .5); return m
def l2_cluster():
    m = D('l2_cluster')
    for x, h, r, c in ((-3.2, 3.6, 2.2, '#7dffe6'), (0, 5.6, 2.8, '#b98aff'), (3.0, 2.8, 2.0, '#ffd84a')): m.lathe([(r*.34, 0), (r*.26, h)], '#fff0fa', at=(x, 0, 0), n=5); m.lathe([(0, r*.95), (r*.6, r*.8), (r, .2), (r*.5, 0), (0, .1)], c, at=(x, 0, h), n=12, glow=c == '#7dffe6')
    m.ball((0, 0, 0), (5.2, 2.4, 1.1), '#5a4690'); return m
def l2_lamp():
    m = D('l2_lamp', .1); m.tube([(0, 0, 9), (.8, 0, 6), (-.4, 0, 3.4)], [.22, .2, .16], '#6fdc8a', n=12); m.ball((-.4, 0, 2.2), (1.3, 1.3, 1.5), '#7dffe6', glow=True)
    for z, d in ((7.4, 1), (5.2, -1)): m.tube([(.6, 0, z), (.6+d*1.0, 0, z+.5), (.6+d*2.0, 0, z)], [.08, .5, .05], '#6fdc8a', flat=.35, side=(0, 0, 1), n=8)
    return m
def gem(m, x, y, z, h, w, c, t=0, glow=False): m.lathe([(w*.8, 0), (w, h*.2), (w*.8, h*.72), (0, h)], c, at=(x, y, z), turn=(0, t, 0), n=5, seg=6, smooth=False, glow=glow)
def l3_cluster():
    m = D('l3_cluster'); 
    for x, h, w, t, c in ((0, 11, 1.7, 0, '#6fd6ff'), (-2.4, 8, 1.3, -20, '#b79aff'), (2.5, 8.6, 1.4, 22, '#ff9ae0'), (-4.2, 5.4, 1.0, -40, '#8fe8ff'), (4.4, 5.6, 1.1, 42, '#a8b4ff')): gem(m, x*.5, -abs(x)*.1, .4, h, w, c, t)
    m.ball((0, 0, .3), (4.8, 2.4, 1.2), '#4a5a96'); return m
def l3_cart():
    m = D('l3_cart'); m.box((0, 0, 3), (6, 3.6, 2.8), '#b8683a', bevel=.3); m.box((0, 0, 4.4), (6.6, 4.2, .6), '#8fa3c4', bevel=.12)
    for x in (-1.8, 1.8): m.lathe([(0, 0), (1.05, .02), (1.1, .3), (0, .35)], '#6d80a6', at=(x, -1.9, 1.2), turn=(90, 0, 0), n=6); m.ball((x, -2.3, 1.2), .3, '#ffd84a')
    for x, y, h, c, t in ((-1.8, 0, 2.6, '#ff5f8f', -14), (0, -.4, 3.4, '#6fd6ff', 4), (1.7, 0, 2.7, '#ffd84a', 16), (-.8, .8, 3.0, '#b79aff', -5), (.9, .8, 2.7, '#7dffb0', 9)): gem(m, x, y, 4.2, h, .85, c, t)
    m.box((0, 0, .2), (11, .5, .3), '#6d80a6', bevel=.06); return m
def l3_geode():
    m = D('l3_geode'); m.ball((0, 0, 3.2), (4.0, 2.0, 3.2), '#7682b0', seg=14, rings=9, smooth=False); m.ball((0, -1.2, 3.2), (2.9, 1.2, 2.2), '#5a3fd0', ink=.06)
    for i in range(9): a = i*TAU/9; gem(m, math.cos(a)*2.1, -1.9, 3.2+math.sin(a)*1.5, 1.5, .42, ['#e0b0ff', '#a8ecff', '#ffb0e6'][i % 3], 90-math.degrees(a)+180)
    return m
def l4_coral():
    m = D('l4_coral')
    for x, c, k in ((-2.6, '#ff7a8a', 1), (.6, '#ffb84a', 1.3), (3.4, '#ff8fe0', .9)):
        m.tube([(x, 0, 0), (x+.2, 0, 3*k), (x-.3, 0, 6*k)], [.75*k, .6*k, .55*k], c, n=10); m.ball((x-.3, 0, 6*k), .75*k, c)
        for s, z in ((-1, 2.4), (1, 3.4)): m.tube([(x, 0, z*k), (x+s*1.5*k, -.2, (z+.6)*k), (x+s*1.7*k, -.2, (z+2.3)*k)], [.5*k, .46*k, .42*k], c, n=9); m.ball((x+s*1.7*k, -.2, (z+2.4)*k), .56*k, c)
    m.ball((0, 0, 0), (5.4, 2.4, 1.2), '#3a8fa8'); return m
def l4_fish():
    m = D('l4_fish', .1); m.ball((0, 0, 1.8), (2.2, 1.0, 1.6), '#ffb84a'); m.tube([(1.8, 0, 1.8), (2.8, 0, 2.6), (3.5, 0, 3.2)], [.3, .8, .1], '#ff8a3a', flat=.3, side=(0, 0, 1), n=8); m.tube([(1.8, 0, 1.8), (2.8, 0, 1.0), (3.5, 0, .4)], [.3, .8, .1], '#ff8a3a', flat=.3, side=(0, 0, 1), n=8); m.eye((-1.1, -.85, 2.2), .5, look=(-.6, .3), pupil=.4); m.ball((-2.15, -.2, 1.5), (.26, .3, .36), '#ff6f5a', ink=.05)
    for x in (.1, .9): m.tube([(x, -.98, 3.0-x*.3), (x+.25, -1.08, 1.8), (x, -.98, .7+x*.3)], [.12]*3, '#ffffff', ink=0, n=8)
    return m
def l4_wheel():
    m = D('l4_wheel'); T = (90, 0, 14); m.lathe([(2.7, 0), (3.2, .15), (3.2, .55), (2.7, .7), (2.4, .55), (2.4, .15)], '#a8683a', at=(0, .35, 4), turn=T, n=12, seg=30); m.ball((0, 0, 4), .85, '#ffd04a')
    for i in range(8): a = i*TAU/8+.2; m.tube([(math.cos(a)*.6, 0, 4+math.sin(a)*.6), (math.cos(a)*4.2, 0, 4+math.sin(a)*4.2)], [.28, .24], '#c98046', n=3); m.ball((math.cos(a)*4.2, 0, 4+math.sin(a)*4.2), .42, '#c98046')
    return m
def l5_fall():
    m = D('l5_fall'); m.box((0, .6, 9), (5.4, 1.6, 18), '#4a2a34', bevel=.5); m.box((0, -.35, 9), (3.4, .8, 18.2), '#ff6a1e', bevel=.3, glow=True); 
    for x, z, h in ((-.7, 3, 4), (.8, 8, 5), (-.3, 14, 4)): m.box((x, -.85, z), (.7, .3, h), '#ffd84a', bevel=.14, glow=True, ink=0)
    for s in (-1, 1):
        for i in range(4): m.ball((s*(2.6+.3*(i % 2)), -.3, 2+i*4.4), (1.2, 1.2, 1.5), '#5e3540', seg=9, rings=6, smooth=False)
    return m
def l5_rock():
    m = D('l5_rock'); m.ball((0, 0, 2.4), (4.4, 2.6, 2.6), '#5e3540', seg=11, rings=7, smooth=False); m.lathe([(2.6, 0), (2.8, .4), (0, .6)], '#ff6a1e', at=(0, -.2, 4.3), sq=(1.2, .8), n=6, glow=True); m.ball((-1, -.4, 5.0), .8, '#ffb02e', glow=True); m.ball((1.2, -.3, 4.8), .5, '#ffd84a', glow=True); face(m, 0, -2.35, 3.2, .4, 'sad', .95, '#ffd84a'); return m
def l5_grill():
    m = D('l5_grill'); m.box((0, 0, 2.2), (6.4, 3, 1.2), '#8a93b0', bevel=.2)
    for x in (-2.7, 2.7): m.box((x, 0, .8), (.5, 2.2, 1.7), '#6d7698', bevel=.1)
    m.box((0, 0, 2.8), (5.8, 2.5, .3), '#ff7a1e', bevel=.05, glow=True)
    for i in range(4):
        x = -2.1+1.4*i; m.tube([(x, -2.4, 3.3), (x, 1.4, 3.3)], [.1, .1], '#e8c08a', n=3)
        for k, c in enumerate(('#c9683a', '#7ad05a', '#e87a4a', '#ffd04a')): m.box((x, -1.0+k*.72, 3.35), (.85, .6, .75), c, bevel=.18, ink=.07)
    for x in (-1.8, .2, 1.9): m.tube([(x, 0, 4.4), (x+.4, 0, 5.2), (x-.1, 0, 6.0), (x+.3, 0, 6.9)], [.12, .22, .2, .04], '#ffffff', n=12, ink=.08)
    return m
def l6_column():
    m = D('l6_column'); m.lathe([(2.2, 0), (2.4, .4), (2.2, .9)], '#e0b860', n=8); m.lathe([(1.7, 0), (1.55, 7), (1.7, 14)], '#f4dca0', at=(0, 0, .9), n=6, seg=14, smooth=False); m.lathe([(1.7, 0), (2.5, .8), (2.4, 1.6)], '#e0b860', at=(0, 0, 14.6), n=8); m.box((0, 0, 16.7), (5.4, 5.0, 1.0), '#f4dca0', bevel=.2)
    for z, c in ((3, '#2fa3b8'), (7.6, '#e8604a'), (12, '#2fa3b8')): m.lathe([(1.72, 0), (1.84, .4), (1.72, .8)], c, at=(0, 0, z), n=6, seg=14)
    return m
def l6_head():
    m = D('l6_head'); C, S = '#d9b878', '#b8945a'; m.box((0, 0, 4.6), (6.4, 4.6, 7.4), C, bevel=.9); m.box((0, 0, 8.6), (7.4, 5.4, 1.6), '#2fa3b8', bevel=.3); m.box((0, 0, 9.6), (6.4, 4.6, .8), '#ffd04a', bevel=.2); m.box((0, -2.6, 4.4), (1.3, 1.3, 2.4), S, bevel=.3)
    for s in (-1, 1): m.box((s*1.65, -2.45, 5.7), (2.3, .5, 1.3), INK, turn=(0, s*-5, 0), bevel=.24); m.box((s*1.3, -2.74, 6.0), (.6, .06, .22), '#ffffff', turn=(0, 30, 0), bevel=.02, ink=0); m.box((s*3.4, 0, 4.8), (.8, 1.8, 2.4), S, bevel=.3)
    m.box((0, -2.5, 6.05), (1.2, .4, .3), INK, bevel=.08); m.box((0, -2.36, 2.2), (2.6, .3, .34), '#6a4a28', bevel=.08, ink=.05); return m
def l6_torch():
    m = D('l6_torch', .1); m.lathe([(.3, 0), (.42, 3.4), (.9, 4.2), (1.0, 4.6)], '#c98a3a', n=8); m.lathe([(0, 0), (.9, .3), (1.1, 1.1), (.5, 2.4), (0, 3.6)], '#ff8a1e', at=(0, 0, 4.4), n=12, glow=True); m.lathe([(0, 0), (.5, .3), (.6, .8), (0, 2.2)], '#ffe88a', at=(0, -.5, 4.4), n=8, glow=True, ink=0); return m
def planet(n, c, ring, mood):
    m = D(n); m.ball((0, 0, 5), 4.0, c, seg=28, rings=18); 
    for x, z, r in ((-1.8, 6.9, .8), (2.0, 3.4, .95), (1.5, 7.4, .5)): m.ball((x, -math.sqrt(max(.1, 15.2-x*x-(z-5)**2)), z), (r, .35, r*.8), tuple(v*.8 for v in rgb(c)), ink=.05)
    face(m, 0, -3.85, 5.5, .5, mood, 1.1); m.lathe([(5.0, 0), (6.6, .1), (6.6, .3), (5.0, .4)], ring, at=(0, 0, 4.8), turn=(18, -16, 0), n=6, seg=44); return m
def l7_planet1(): return planet('l7_planet1', '#ff9a6a', '#ffe08a', 'smile')
def l7_planet2(): return planet('l7_planet2', '#6fb0ff', '#d8b0ff', 'flat')
def l7_astro():
    m = D('l7_astro'); smooth_egg(m, (0, 0, 0), 2.1, '#fff3dc', turn=(0, -14, 0)); T = (0, -14, 0); m.ball((-.55, 0, 2.7), (2.6, 2.5, 2.9), '#ffffff', ink=0) if False else None
    m.lathe([(2.2, 0), (2.45, .3), (2.2, .6)], '#ff5f74', at=(-.2, 0, 1.0), turn=T, n=8); m.lathe([(2.45, 0), (2.6, .3), (2.45, .6)], '#e4ebfa', at=(-.55, 0, 2.2), turn=T, n=8); m.box((.2, 1.9, 2.6), (2.4, 1.2, 2.6), '#c3cce0', bevel=.3); face(m, -.75, -1.75, 3.7, .32, 'smile', .55); m.tube([(-1.2, 0, 5.2), (-1.9, 0, 6.3)], [.1, .08], '#8fa3c4', n=3); m.ball((-2.0, 0, 6.5), .4, '#ff5f74', glow=True)
    for s in (-1, 1): m.ball((s*2.3-.3, -.4, 2.4), (.7, .6, .6), '#e4ebfa')
    return m
def l7_stars():
    m = D('l7_stars', .1)
    for x, z, k, c in ((0, 3.4, 1.7, '#fff0a0'), (-3.2, 5.4, 1.0, '#ff9af0'), (3.0, 1.6, 1.1, '#8fe8ff'), (2.4, 6.2, .8, '#fff0a0'), (-2.6, .9, .7, '#8fe8ff')): m.slab(star_pts(k, k*.5), .4, c, at=(x, 0, z), glow=True)
    return m
LEDGE = [('#7a5236', '#8fdc55'), ('#4a3a80', '#ff5f9a'), ('#3f5090', '#6fd6ff'), ('#2a7a94', '#ffe0a0'), ('#4a2a34', '#ff6a1e'), ('#c79a50', '#2fa3b8'), ('#2a1f70', '#b06aff')]
def ledge(i):
    a, b = LEDGE[i-1]; m = D(f'ledge{i}', .15); rng = np.random.default_rng(i); m.box((0, 0, -1.3), (30, 9, 2.8), a, bevel=.7); m.box((0, 0, .3), (30.6, 9.6, 1.0), b, bevel=.35, glow=i in (5,))
    for k in range(8): m.ball((-13+k*3.7, -4.7, -.2), (1.9, .7, 1.0+.5*rng.random()), b, ink=.1) if i not in (3, 6, 7) else m.box((-13+k*3.7, -4.6, -1.4), (2.6, .7, 1.5), b if k % 2 else a, bevel=.2, ink=.1)
    for k in range(6): m.lathe([(1.5, 0), (1.0, 1.6), (0, 3.4)], a, at=(-12+k*4.7+rng.uniform(-.6, .6), rng.uniform(-2, 2), -2.4), turn=(180, 0, 0), n=5, seg=8, smooth=False)
    return m
def star_sign():
    m = Model('StarSign', .12); m.slab(star_pts(2.4, 1.1), .9, '#ffe27a', at=(0, 0, 2.4), glow=True); return m
def nest():
    m = Model('nest', .12)
    for i in range(26): a = i*TAU/13+i*.04; m.box((math.cos(a)*6.4, math.sin(a)*6.4, .8+(i//13)*1.3), (4.4, 1.1, 1.1), ['#d99a4e', '#b8743a', '#e8b46a'][i % 3], turn=((i*13) % 16-8, (i*7) % 14-7, math.degrees(a)+90+(i % 5)*5-10), bevel=.15)
    rng = np.random.default_rng(2); cols = ['#fff3dc', '#ffd9b0', '#ffe9a8', '#c9f0ff', '#ffc9d8']
    for i in range(24): a, r = i*2.4, 4.6*math.sqrt(i/24); smooth_egg(m, (math.cos(a)*r, math.sin(a)*r, 2.6-r*.28), 1.15, cols[int(rng.integers(5))], turn=(rng.uniform(-30, 30), rng.uniform(-30, 30), 0))
    return m
# ---------------------------------------------------------------- 마을 남쪽·동쪽의 시설 (앞면 = -Y)
def mailbox():
    m = Model('Mailbox', .12); m.box((0, 0, 2.4), (1.1, 1.1, 4.8), '#ff5f74', bevel=.15); m.box((0, 0, .25), (2.6, 2.6, .5), '#8a4b2c'); m.lathe([(0, 0), (2.0, .3), (2.6, 1.9), (2.2, 3.7), (1.1, 4.9), (0, 5.3)], '#4a9bff', at=(0, 0, 4.4), n=14)
    m.box((0, -2.45, 6.9), (2.3, .5, .5), INK, bevel=.1, ink=0); m.box((0, -2.35, 6.45), (2.7, .5, .35), SUN, bevel=.1)
    for x in (-.8, .8): m.eye((x, -2.0, 7.9), .5, look=(0, -.4))
    for x, z, r in ((-.7, 9.6, .7), (0, 10.0, .95), (.75, 9.55, .65)): m.ball((x, .2, z), (r*.7, .5, r), '#ff3b4e')
    m.box((2.6, .2, 7.4), (.4, .4, 2.6), '#ff5f74'); m.box((2.75, -.5, 8.3), (.4, 1.5, .9), SUN); return m
def office():
    m = Model('Office', .14); m.box((0, 0, 4.6), (15, 10, 9.2), '#fff3dc', bevel=.3); m.box((0, 0, .5), (15.8, 10.8, 1.0), '#ff7a59', bevel=.2)
    for i in range(4): m.box((0, 0, 9.6+i*1.5), (17-i*3.4, 12-i*2.6, 1.6), '#ff5f74' if i % 2 == 0 else '#ffffff', bevel=.25)
    m.box((3.6, -5.05, 3.0), (3.8, .4, 6.0), '#8a4b2c', bevel=.15); m.ball((4.9, -5.4, 3.0), .28, SUN); m.box((-3.4, -5.05, 4.7), (5.4, .4, 3.8), '#5b2f22', bevel=.15); m.box((-3.4, -5.2, 4.7), (4.6, .3, 3.1), '#fff2a0', bevel=.08, glow=True, ink=0)
    for x in (-3.4,): m.box((x, -5.4, 4.7), (.3, .3, 3.2), '#5b2f22', ink=0); m.box((x, -5.4, 4.7), (4.7, .3, .3), '#5b2f22', ink=0)
    smooth_egg(m, (0, 0, 15.2), 1.9, SUN)
    for x, z, r in ((-1.0, 19.6, .8), (0, 20.1, 1.05), (1.0, 19.5, .75)): m.ball((x, 0, z), (r*.8, .6, r), '#ff3b4e')
    for x, c, k in ((-7.6, '#63dcae', 1.9), (-5.6, '#ffc83a', 1.4), (7.4, '#a86bff', 1.7)): m.box((x, -6.6, k/2), (k, k, k), c, bevel=.12); m.box((x, -6.6, k/2), (k*1.04, k*.26, k*1.04), '#ffffff', bevel=.05, ink=0)
    return m
def stampboard():
    m = Model('StampBoard', .14); m.box((0, 0, 8.4), (12.4, 3.4, 16.8), '#ff7a59', bevel=.3); m.box((0, -1.75, 8.2), (11, .3, 14.4), '#d94a4a', bevel=.1, ink=.05)
    for r in range(5):
        for c in range(5):
            x, z = (c-2)*2.05, 13.0-r*2.55; m.lathe([(0, 0), (.62, .12), (.8, .75), (.45, 1.6), (0, 1.8)], ['#fff3dc', '#ffe9a8', '#c9f0ff', '#ffc9d8', '#d8c9ff'][(r+c) % 5], at=(x, -1.95, z), sq=(1, .5), n=7, seg=12, ink=.05)
    for i in range(3): m.box((0, 0, 17.5+i*1.2), (13.6-i*3.4, 4.6-i*.9, 1.3), '#ffffff' if i % 2 == 0 else '#ff5f74', bevel=.2)
    for i in range(7): m.ball((-5.4+i*1.8, -2.0, 16.5), .38, [SUN, MINT, '#6fd6ff'][i % 3], glow=False, ink=.05)
    for x, z, r in ((-.9, 21.3, .7), (0, 21.8, .95), (.9, 21.2, .65)): m.ball((x, 0, z), (r*.8, .5, r), '#ff3b4e')
    return m
def minegate():
    m = Model('MineGate', .16); G = '#7a7f9e'
    for x, w, h in ((-13, 12, 17), (13, 12, 15.5), (0, 16, 21)): m.box((x, 2.5, h/2), (w, 7, h), G if w < 14 else '#8d92b2', bevel=.6)
    m.box((0, -.9, 5.6), (10.4, 1.2, 11.2), '#120a1e', bevel=.1, ink=0)
    for x in (-6, 6): m.box((x, -1.6, 6), (1.7, 1.7, 12), '#d98f45', bevel=.2)
    m.box((0, -1.6, 12.4), (15, 2.0, 1.9), '#b8743a', bevel=.25)
    for x in (-6, 6): m.ball((x, -2.9, 9.4), (.6, .6, .8), '#ffe27a', glow=True)
    for x in (-1.7, 1.7): m.box((x, -8, .35), (.4, 14, .35), '#c3c8dc', bevel=.05)
    for i in range(6): m.box((0, -2.6-i*2.2, .14), (5.4, .9, .28), '#8a4b2c', bevel=.06)
    rng = np.random.default_rng(4)
    for i in range(8): x = rng.uniform(-17, 17); m.ball((x if abs(x) > 8 else x+9, -1.4, .6), (rng.uniform(1, 1.8), 1.1, rng.uniform(.7, 1.3)), '#9aa0c0', seg=9, rings=6, smooth=False)
    return m
def giftbox():
    m = Model('GiftBox', .13); m.box((0, 0, 2.7), (6, 6, 5.4), '#6fd6ff', bevel=.2); m.box((0, 0, 5.9), (6.8, 6.8, 1.5), '#8fe4ff', bevel=.2)
    for a in (0, 90): m.box((0, 0, 3.3), (1.5, 6.95, 6.7), SUN, turn=(0, 0, a), bevel=.08, ink=.05)
    for s_ in (-1, 1): m.tube([(0, 0, 6.7), (s_*1.6, 0, 8.4), (s_*2.7, 0, 7.6), (0, 0, 6.8)], [.4, .6, .55, .3], SUN, flat=.7)
    m.ball((0, 0, 7.0), .7, '#ff7a59'); return m
def tv():
    m = Model('TV', .1); m.box((0, 0, 3.6), (7, .9, 4.4), '#1d1030', bevel=.2); m.box((0, .1, .9), (3.6, .6, 1.4), '#4a3a80'); m.box((0, 0, .2), (5, 2, .4), '#4a3a80'); m.box((0, -.42, 3.6), (6.3, .2, 3.7), '#6fd6ff', bevel=.05, ink=0); return m
def signpost():
    """목장 확장 표지판"""
    m = Model('SignPost', .12)
    for x in (-2.6, 2.6): m.box((x, .2, 1.4), (1.0, 1.0, 2.8), '#8a4b2c')
    m.box((0, 0, 4.4), (8.4, .9, 4.0), '#ffd98a', bevel=.25)
    for x in (-3.3, -1.1, 1.1, 3.3):
        for z in (3.1, 5.7): m.ball((x, .5, z), (.5, .25, .5), '#e8b85a', ink=.04)
    return m
def infoboard():
    """모루 안내판"""
    m = Model('InfoBoard', .12)
    for x in (-1.9, 1.9): m.box((x, .3, 1.4), (.6, .6, 2.8), '#b8743a')
    m.box((0, 0, 4.4), (6.2, .6, 4.6), '#2b1a4d', bevel=.2); m.box((0, -.2, 6.2), (5.8, .5, 1.3), '#ffb03a', bevel=.15); return m
DECOR = {f.__name__: f for f in (l1_root, l1_acorn, l1_fossil, l2_tall, l2_cluster, l2_lamp, l3_cluster, l3_cart, l3_geode, l4_coral, l4_fish, l4_wheel, l5_fall, l5_rock, l5_grill, l6_column, l6_head, l6_torch, l7_planet1, l7_planet2, l7_astro, l7_stars, nest)}
DECOR.update({f'ledge{i}': (lambda i=i: ledge(i)) for i in range(1, 8)})
TOWN = dict(tower1=lambda: tower(26, 9, CORAL, seed=1), tower2=lambda: tower(18, 8, '#7d6bff', '#ffd9b0', seed=2, chimney=False), tower3=lambda: tower(34, 10, '#ffb23e', '#c9f0ff', seed=3), tower4=lambda: tower(22, 8, '#ff6f91', '#ffe9a8', seed=4, chimney=False), tower5=lambda: tower(29, 9, '#35b8d6', '#ffc9d8', seed=5),
    carton1=lambda: carton(7, seed=1), carton2=lambda: carton(7, seed=2), stall_red=lambda: stall(), stall_blue=lambda: stall(c='#3f8bff'), forge=lambda: forge(False), stump=stump, anvil_top=anvil_top, arch=arch, star_sign=star_sign, mailbox=mailbox, office=office, stampboard=stampboard, minegate=minegate, giftbox=giftbox, tv=tv, signpost=signpost, infoboard=infoboard, fence=lambda: fence(4), altar=altar, tree=tree, tree2=lambda: tree('#ff9ac0'), crate=crate, belt=lambda: belt(9), boss_yell=lambda: cast.boss('yell'), boss_sleep=lambda: cast.boss('sleep'), boss_shock=lambda: cast.boss('shock'))
