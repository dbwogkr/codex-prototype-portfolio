"""견본 장면. 사용: python scenes.py <장면> <저장 폴더>"""
import sys; sys.path.insert(0, '.')
from props import *; from cast import *
def floor(size=220, c1='#63dcae', c2='#4fcb9b', tile=5.0, at=(0, 0, 0), tex=256):
    """돌기가 있는 체크 바닥"""
    n = tex; px = np.ones((n, n, 4), np.float32); h = n//2
    for i in range(2):
        for j in range(2): px[i*h:(i+1)*h, j*h:(j+1)*h, :3] = rgb(c1 if (i+j) % 2 else c2)
    yy, xx = np.mgrid[0:n, 0:n]; k = h//3
    for cy in range(k//2, n, k):
        for cx in range(k//2, n, k):
            d = np.hypot(xx-cx, yy-cy); r = k*.33; edge = np.abs(d-r) < 1.6; up = (yy-cy) > (xx-cx)*.2; ins = d < r
            px[ins, :3] = px[ins, :3]*.93+.07; px[edge & up, :3] = px[edge & up, :3]*.6+.4; px[edge & ~up, :3] *= .68
    img = bpy.data.images.new('floor', n, n); img.pixels[:] = px.ravel(); img.pack()
    me = bpy.data.meshes.new('floor'); s = size/2; me.from_pydata([(-s,-s,0), (s,-s,0), (s,s,0), (-s,s,0)], [], [(0,1,2,3)]); uv = me.uv_layers.new(); k = size/tile/2
    uv.data.foreach_set('uv', [0,0,k,0,k,k,0,k]); o = bpy.data.objects.new('floor', me); o.location = at; bpy.context.collection.objects.link(o); m = paint('floor', img); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .7; me.materials.append(m); return o
def disc(r, c, z, at=(0, 0), ink=.12):
    m = Model('Disc', ink); m.lathe([(0, 0), (r-.1, .01), (r, .12), (r-.1, .24), (0, .24)], c, at=(at[0], at[1], z), n=12, seg=64, grad=(0, 0)); return m.build()
def town():
    """마을 배경: 알 공장 건물, 달걀판 벽, 가게"""
    floor()
    T = [tower(26, 9, CORAL, seed=1), tower(18, 8, '#7d6bff', '#ffd9b0', seed=2, chimney=False), tower(34, 10, '#ffb23e', '#c9f0ff', seed=3), tower(22, 8, '#ff6f91', '#ffe9a8', seed=4, chimney=False), tower(29, 9, '#35b8d6', '#ffc9d8', seed=5)]
    objs = [t.build((0, 0, -500)) for t in T]
    for i, (k, x, y) in enumerate(((0, -36, 62), (1, -24, 54), (2, -10, 72), (3, 5, 58), (4, 18, 68), (0, 31, 56), (1, 44, 62), (2, 56, 72), (3, -48, 54), (4, -60, 66), (1, 68, 58), (3, 24, 84), (0, -20, 86), (4, 40, 88), (2, -76, 78), (0, 80, 74))): copies(objs[k], [((x, y, 500), (0, 0, (i*37) % 14-7), 1)])
    c = [carton(7, seed=s).build((0, 0, -500)) for s in (1, 2)]
    for i in range(-5, 6): copies(c[i % 2], [((i*17.6, 40, 500), (0, 0, 0), 1)])
    for y, sx in ((32, -1), (14, -1), (32, 1), (14, 1)): copies(c[0 if y > 20 else 1], [((sx*48, y, 500), (0, 0, sx*-90), 1)])
    belt(12).build((-6, 47, 17), (0, 0, 3)); belt(9).build((34, 50, 13), (0, 0, -5))
    tr = tree().build((0, 0, -500)); copies(tr, [((-33, 33, 500), (0, 0, 0), .9), ((35, 34, 500), (0, 0, 40), 1.05), ((-41, 22, 500), (0, 0, 80), .8), ((42, 20, 500), (0, 0, 10), .8)])
    disc(15, '#ffe59a', -.05, (0, 22)); disc(12.6, '#fff3cf', .1, (0, 22), .0)
    stall().build((-20, 27, 0), (0, 0, 16)); hammer(False).build((-21, 25.2, 11.2), (0, 0, 16), .82); stall(c='#3f8bff').build((21, 27, 0), (0, 0, -16)); m = Model('Star', .12); m.slab(star_pts(2.4, 1.1), .9, '#ffe27a', at=(0, 0, 0), glow=True); m.build((21.6, 25.4, 14.2), (0, 0, -16))
def scene(name, out):
    if name == 'town':
        stage(1600, 900, 14); town()
        nest = Model('Nest', .12)
        for i in range(26): a = i*TAU/13+i*.04; nest.box((math.cos(a)*6.4, math.sin(a)*6.4, .8+(i//13)*1.3), (4.4, 1.1, 1.1), ['#d99a4e', '#b8743a', '#e8b46a'][i % 3], turn=((i*13) % 16-8, (i*7) % 14-7, math.degrees(a)+90+(i % 5)*5-10), bevel=.15)
        nest.build((0, 22, 0))
        rng = np.random.default_rng(2); cols = ['#fff3dc', '#ffd9b0', '#ffe9a8', '#c9f0ff', '#ffc9d8']; pile = Model('Pile', .1)
        for i in range(24): a, r = i*2.4, 4.6*math.sqrt(i/24); smooth_egg(pile, (math.cos(a)*r, math.sin(a)*r, 2.6-r*.28), 1.15, cols[int(rng.integers(5))], turn=(rng.uniform(-30, 30), rng.uniform(-30, 30), 0))
        pile.build((0, 22, 0)); boss('yell').build((0, 21.4, 3.9), (0, 0, 6), 1.55)
        f = fence(4).build((0, 0, -500)); copies(f, [((-28, 6, 500), (0, 0, 0), 1), ((-28, -8, 500), (0, 0, 90), 1), ((15.4, 6, 500), (0, 0, 0), 1), ((28.2, -8, 500), (0, 0, 90), 1)])
        dopey_bird().build((-20, 1.5, 0), (0, 0, 22), 1.0); buff_mushroom().build((-14.6, 3.2, 0), (0, 0, 8), 1.0); dopey_bird().build((-24.6, 3.4, 0), (0, 0, 46), .72); star_dragon().build((-10.5, 8.5, 0), (0, 0, 10), .92)
        forge().build((25, 7, 0), (0, 0, -24), .95); altar().build((11.5, 2.5, 0), (0, 0, 0), .92); egg('moss').build((11.5, 2.5, 1.0), (0, 0, -12), .82); crate().build((27, -3.5, 0), (0, 0, -30)); crate().build((-12.5, -3.5, 0), (0, 0, 18), .85)
        worker().build((.8, -4.5, 0), (0, 0, 172), 1.0); camera((-.5, -35, 15.5), (.4, 12, 7.2), 58)
    elif name == 'hatch':
        stage(1280, 720, 14); town(); altar().build((0, -8, 0), (0, 0, 0), .9)
        e = egg('star', 'shock'); e.build((0, -8, 1.0), (0, 0, 4), 1.15); m = Model('Crack', 0)
        for pts in ([(-.1, 5.6), (.35, 4.9), (-.25, 4.2), (.3, 3.4), (-.2, 2.6), (.25, 1.8)], [(.3, 3.4), (1.0, 3.7), (1.5, 3.2), (2.0, 3.4)], [(-.25, 4.2), (-.9, 3.9), (-1.35, 4.3), (-1.8, 4.0)], [(-.2, 2.6), (-.8, 2.2), (-1.4, 2.5)], [(.25, 1.8), (.9, 1.5), (1.4, 1.7)]):
            p3 = []
            for x, z in pts: t = z/6.2; r = 2.36*math.sin(math.pi*min(max(t, .02), .98)**.82)**.72; p3.append((x, -math.sqrt(max(.2, r*r-x*x))-.12, z))
            for a, b in zip(p3, p3[1:]): m.tube([a, b], [.11, .09], '#fffbe0', n=3, seg=6, glow=True)
        m.build((0, -8, 1.0), (0, 0, 4)); camera((0, -29, 6.6), (0, -6, 5.2), 42)
    elif name == 'p1':
        stage(1300, 620, 26); floor(90, '#ffb469', '#ffa650'); rng = np.random.default_rng(5); cols = ['#fff3dc', '#ffd9b0', '#ffe9a8', '#c9f0ff', '#ffc9d8', '#d8c9ff']; pile = Model('Pile', .09)
        for i in range(120):
            a, r = i*2.39996, 9.2*math.sqrt(i/120); z = 5.6*(1-(r/9.4)**1.5)
            smooth_egg(pile, (math.cos(a)*r*1.25, math.sin(a)*r*.7+1, z+rng.uniform(-.2, .3)), 1.2, cols[int(rng.integers(6))], turn=(rng.uniform(-40, 40), rng.uniform(-40, 40), 0))
        pile.build(); boss('sleep').build((0, .5, 6.3), (0, 6, 10), 1.25); belt(5).build((-17, 9, 9), (0, 0, 10)); belt(5).build((17, 9, 7), (0, 0, -10)); camera((0, -38, 12.5), (0, 0, 8.4), 40)
    elif name == 'p2':
        stage(760, 760, 26); rng = np.random.default_rng(8); cols = ['#fff3dc', '#ffd9b0', '#ffe9a8', '#c9f0ff', '#ffc9d8', '#d8c9ff']; floor(70, '#ffb469', '#ffa650'); disc(7.4, '#2a1238', .02, ink=.25); disc(8.6, '#7a4226', -.12, ink=.2); p = Model('Fall', .1)
        for i in range(26): a, r = i*2.4, 1.5+4.2*rng.random(); smooth_egg(p, (math.cos(a)*r+(3.2 if i > 13 else 0), math.sin(a)*r*.8-1, -.6+i*.34), .92, cols[int(rng.integers(6))], turn=tuple(rng.uniform(-90, 90, 3)))
        p.build(); boss('shock').build((-3.4, 9.5, 0), (0, -10, 6), 1.75); camera((1.5, -22, 13), (.2, 3, 5.4), 46)
    elif name == 'p3':
        stage(760, 760, 26); boss('yell').build((0, 0, 0), (0, 0, 24)); camera((1.7, -9.2, 2.2), (-.3, 0, 4.15), 46)
    elif name == 'p4':
        stage(1300, 620, 26); floor(90, '#ffb469', '#ffa650'); disc(6.2, '#2a1238', .02, (4.4, 0), .25); disc(7.2, '#7a4226', -.12, (4.4, 0), .2); worker(hold=True).build((-3.6, 0, 0), (0, 0, 62), 1.25); hammer(False).build((-2.6, -1.3, 4.8), (0, -58, 14), 1.05); egg('moss', 'shock').build((4.4, 0, .6), (0, 8, -10), .95); boss('yell').build((13.5, 6, 0), (0, 0, -34), 1.15); camera((1.8, -27, 7), (3.0, 0, 5.2), 46)
    render(f'{out}/s_{name}.png')
if __name__ == '__main__': scene(sys.argv[1], sys.argv[2])
