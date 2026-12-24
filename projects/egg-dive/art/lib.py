"""에그 다이브 모형 제작 도구 (Blender bpy). 정면은 -Y, 위는 +Z.
조각(piece)을 쌓아 한 덩어리 메시로 만들고, 뒤집힌 검은 껍질로 만화 외곽선을 만듭니다."""
import bpy, bmesh, math
import numpy as np
from mathutils import Euler, Vector

TAU = math.tau
Q = 1.0  # 곡면의 촘촘함: 그림용 1, 게임용 .5 정도
def q_(n, lo): return max(lo, int(round(n*Q)))
def rgb(h):
    h = h.lstrip('#'); return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))
def rot(deg):
    return np.array(Euler([math.radians(a) for a in deg]).to_matrix())
def shade(c, k):
    """k<0 이면 보랏빛 그늘, k>0 이면 따뜻한 밝은 색"""
    t = rgb('#3a1f5c') if k < 0 else rgb('#fff6d8'); a = abs(k)
    return tuple(c[i]*(1-a)+t[i]*a for i in range(3))
def curve(points, n):
    """Catmull-Rom 보간"""
    p = np.array(points, float); p = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); out = []
    seg = len(p)-3
    for i in range(n):
        t = i/(n-1)*seg; k = min(int(t), seg-1); u = t-k; a, b, c, d = p[k:k+4]
        out.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return np.array(out)

class Model:
    def __init__(s, name, ink=.06):
        s.name, s.ink, s.pieces = name, ink, []
    def add(s, v, f, color, glow=False, grad=(-.30, .16), ink=None, smooth=True, alpha=1, keep=False):
        v = np.array(v, float)
        # 면이 바깥을 보도록 정리 (외곽선이 빠지지 않게)
        if keep: s.pieces.append(dict(v=v, f=f, c=rgb(color) if isinstance(color, str) else color, glow=glow, grad=grad, ink=s.ink if ink is None else ink, smooth=smooth, alpha=alpha, box=True)); return s.pieces[-1]
        bm = bmesh.new(); vs = [bm.verts.new(p) for p in v]
        for q in f:
            try: bm.faces.new([vs[i] for i in q])
            except ValueError: pass
        bm.verts.index_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); f = [tuple(x.index for x in q.verts) for q in bm.faces]; bm.free()
        s.pieces.append(dict(v=v, f=f, c=rgb(color) if isinstance(color, str) else color, glow=glow, grad=grad, ink=s.ink if ink is None else ink, smooth=smooth, alpha=alpha)); return s.pieces[-1]
    def ball(s, at, r, color, turn=(0,0,0), seg=22, rings=15, warp=None, **k):
        r = np.array([r]*3 if np.isscalar(r) else r, float); v, f = [], []; small = max(r) < .22; seg, rings = q_(seg*(.55 if small else 1), 6), q_(rings*(.55 if small else 1), 4)
        for i in range(1, rings):
            a = math.pi*i/rings
            for j in range(seg):
                b = TAU*j/seg; v.append((math.sin(a)*math.cos(b), math.sin(a)*math.sin(b), math.cos(a)))
        v += [(0,0,1), (0,0,-1)]; top, bot = len(v)-2, len(v)-1
        for i in range(rings-2):
            for j in range(seg):
                a, b = i*seg+j, i*seg+(j+1)%seg; f.append((a, a+seg, b+seg, b))
        for j in range(seg):
            f.append((top, j, (j+1)%seg)); o = (rings-2)*seg; f.append((bot, o+(j+1)%seg, o+j))
        v = np.array(v)
        if warp: v = np.array([warp(*p) for p in v])
        return s.add((v*r)@rot(turn).T+np.array(at), f, color, **k)
    def tube(s, points, radii, color, seg=12, n=18, flat=1, side=None, **k):
        """길을 따라 굵기가 변하는 관. flat<1 이면 납작해집니다."""
        n, seg = q_(n, 3), q_(seg, 5); c = curve(points, n); r = np.maximum(curve([[x] for x in radii], n)[:, 0], .004); v, f = [], []
        up = np.array([0, 0, 1.]); prev = None
        for i in range(n):
            t = c[min(i+1, n-1)]-c[max(i-1, 0)]; t /= np.linalg.norm(t)+1e-9
            if prev is None and side is not None: prev = np.array(side, float)
            a = prev-t*np.dot(prev, t) if prev is not None else np.cross(up if abs(t[2]) < .9 else np.array([1., 0, 0]), t)
            a /= np.linalg.norm(a)+1e-9; prev = a; b = np.cross(t, a)
            for j in range(seg):
                q = TAU*j/seg; v.append(c[i]+a*math.cos(q)*r[i]+b*math.sin(q)*r[i]*flat)
        for i in range(n-1):
            for j in range(seg):
                x, y = i*seg+j, i*seg+(j+1)%seg; f.append((x, y, y+seg, x+seg))
        f.append(tuple(range(seg-1, -1, -1))); f.append(tuple(range((n-1)*seg, n*seg)))
        return s.add(v, f, color, **k)
    def lathe(s, profile, color, at=(0,0,0), turn=(0,0,0), seg=28, n=26, sq=(1,1), **k):
        n, seg = q_(n, 4), q_(seg, 7); c = curve([(r, z) for r, z in profile], n); v, f = [], []
        for r, z in c:
            for j in range(seg):
                a = TAU*j/seg; v.append((max(r, .003)*math.cos(a)*sq[0], max(r, .003)*math.sin(a)*sq[1], z))
        for i in range(n-1):
            for j in range(seg):
                x, y = i*seg+j, i*seg+(j+1)%seg; f.append((x, y, y+seg, x+seg))
        f.append(tuple(range(seg-1, -1, -1))); f.append(tuple(range((n-1)*seg, n*seg)))
        return s.add(np.array(v)@rot(turn).T+np.array(at), f, color, **k)
    def box(s, at, size, color, turn=(0,0,0), bevel=.12, **k):
        """모서리를 깎은 상자"""
        h = np.array(size, float)/2; b = min(bevel, *(h*.95)); v, f, idx = [], [], {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for ax in range(3):
                        p = np.array([sx, sy, sz])*(h-b); p[ax] = (sx, sy, sz)[ax]*h[ax]; idx[(sx, sy, sz, ax)] = len(v); v.append(p)
        def quad(ids):
            pts = np.array([v[i] for i in ids]); n = np.cross(pts[1]-pts[0], pts[2]-pts[0]); f.append(tuple(ids) if np.dot(n, pts.mean(0)) > 0 else tuple(reversed(ids)))
        for ax in range(3):
            o = [a for a in range(3) if a != ax]
            for sg in (-1, 1):
                ids = []
                for a, c in ((-1,-1), (1,-1), (1,1), (-1,1)):
                    q = [0]*3; q[ax] = sg; q[o[0]] = a; q[o[1]] = c; ids.append(idx[(*q, ax)])
                quad(ids)
            for a in (-1, 1):
                for c in (-1, 1):
                    q1 = [0]*3; q1[o[0]] = a; q1[o[1]] = c; q2 = list(q1); q1[ax] = -1; q2[ax] = 1
                    quad([idx[(*q1, o[0])], idx[(*q2, o[0])], idx[(*q2, o[1])], idx[(*q1, o[1])]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): quad([idx[(sx, sy, sz, a)] for a in range(3)])
        return s.add(np.array(v)@rot(turn).T+np.array(at), f, color, smooth=False, **k)
    def slab(s, pts, thick, color, at=(0,0,0), turn=(0,0,0), **k):
        """XZ 평면의 다각형을 두껍게"""
        n = len(pts); area = sum(pts[i][0]*pts[(i+1)%n][1]-pts[(i+1)%n][0]*pts[i][1] for i in range(n))
        if area < 0: pts = pts[::-1]
        v = [(x, -thick/2, z) for x, z in pts]+[(x, thick/2, z) for x, z in pts]
        f = [tuple(range(n)), tuple(range(2*n-1, n-1, -1))]+[(i, n+i, n+(i+1)%n, (i+1)%n) for i in range(n)]
        return s.add(np.array(v)@rot(turn).T+np.array(at), f, color, smooth=False, **k)
    def move(s, by=(0,0,0), turn=(0,0,0), scale=1):
        """모든 조각을 돌린 뒤 옮깁니다."""
        R = rot(turn)
        for p in s.pieces: p['v'] = (p['v']*scale)@R.T+np.array(by, float); p['ink'] *= scale
        return s
    def floor(s):
        """바닥이 z=0 이 되게"""
        z = min(p['v'][:, 2].min() for p in s.pieces); return s.move((0, 0, -z))
    # ---- 얼굴
    def eye(s, at, r, look=(0,0), pupil=.42, iris=None, lid=0, lidc='#ffffff', tilt=0, turn=(0,0,0)):
        """흰자 + 눈동자 + 반짝임. look 은 눈동자 방향(-1~1), lid 는 눈꺼풀이 덮는 정도(0~1)"""
        R = rot(turn); at = np.array(at, float); r = np.array([r, r*.62, r*1.08]) if np.isscalar(r) else np.array(r, float)
        s.ball(at, r, '#ffffff', turn=turn, grad=(-.12, 0))
        px, pz = look[0]*.42, look[1]*.42; py = -math.sqrt(max(.05, 1-px*px-pz*pz))
        p = at+R@(np.array([px, py*.86, pz])*r); q = r*pupil
        if iris: s.ball(p, (q[0]*1.3, q[1]*.8, q[2]*1.3), iris, turn=turn, ink=0, grad=(-.1, .3)); p = p+R@np.array([0, -q[1]*.42, 0])
        s.ball(p, (q[0], q[1]*.8, q[2]), '#1a1024', turn=turn, ink=0, grad=(0, 0))
        s.ball(p+R@np.array([-q[0]*.36, -q[1]*.72, q[2]*.42]), (q[0]*.34, q[1]*.3, q[2]*.36), '#ffffff', turn=turn, ink=0, grad=(0, 0))
        if lid:
            cut = 1-2*lid
            def w(x, y, z): return (x*1.1, y*1.38, max(z, cut)*1.1)
            s.ball(at, r, lidc, turn=tuple(np.array(turn)+np.array([0, tilt, 0])), warp=w, grad=(-.1, .1))
    # ---- 블렌더 개체로
    def build(s, pos=(0,0,0), turn=(0,0,0), scale=1, ink=True):
        cols = {}; R = rot(turn)
        def group(ps, name, glow):
            V, F, UV, SM = [], [], [], []
            for p in ps:
                key = (tuple(round(x, 3) for x in p['c']), p['grad']); col = cols.setdefault(key, len(cols)); b = len(V); v = p['v']; z0, z1 = v[:, 2].min(), v[:, 2].max()
                V += list((v*scale)@R.T+np.array(pos)); t = (v[:, 2]-z0)/max(z1-z0, 1e-6)
                for f in p['f']: F.append([b+i for i in f]); UV += [(col, t[i]) for i in f]; SM.append(p['smooth'])
            return V, F, UV, SM, name, glow
        gs = [g for g in (group([p for p in s.pieces if not p['glow'] and p['alpha'] == 1], s.name, 0), group([p for p in s.pieces if p['glow']], s.name+'_glow', 1), group([p for p in s.pieces if p['alpha'] < 1], s.name+'_glass', 2)) if g[1]]
        H = 32; n = max(len(cols), 1); px = np.ones((H, n*4, 4), np.float32)
        for (c, g), i in cols.items():
            for y in range(H):
                t = y/(H-1); k = g[0]*(1-t)**1.4+g[1]*t**2; px[y, i*4:i*4+4, :3] = shade(c, k)
        img = bpy.data.images.new(s.name+'_tex', n*4, H); img.pixels[:] = px.ravel(); img.pack(); out = []
        for V, F, UV, SM, name, glow in gs:
            me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); uv = me.uv_layers.new(name='UVMap')
            uv.data.foreach_set('uv', np.array([((c+.5)/n, .03+.94*t) for c, t in UV]).ravel()); me.polygons.foreach_set('use_smooth', SM)
            o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(paint(name, img, glow)); out.append(o)
        if ink and s.ink:
            V, F = [], []
            for p in s.pieces:
                if not p['ink'] or p['alpha'] < 1: continue
                me = bpy.data.meshes.new('t'); me.from_pydata([tuple(x) for x in p['v']], [], p['f']); me.update(); nn = np.zeros(len(me.vertices)*3); me.vertices.foreach_get('normal', nn); nn = nn.reshape(-1, 3); bpy.data.meshes.remove(me)
                b = len(V); V += list(((p['v']+nn*p['ink'])*scale)@R.T+np.array(pos)); F += [[b+i for i in reversed(f)] for f in p['f']]
            me = bpy.data.meshes.new(s.name+'_ink'); me.from_pydata(V, [], F); o = bpy.data.objects.new(s.name+'_ink', me); bpy.context.collection.objects.link(o); me.materials.append(ink_mat()); o.visible_shadow = o.visible_diffuse = o.visible_glossy = o.visible_transmission = False; out.append(o)
        return out

def copies(objs, places):
    """같은 모형을 여러 곳에 (메시 공유)"""
    for pos, turn, k in places:
        for o in objs:
            c = o.copy(); c.location = pos; c.rotation_euler = [math.radians(a) for a in turn]; c.scale = (k, k, k); bpy.context.collection.objects.link(c)
            c.visible_shadow, c.visible_diffuse, c.visible_glossy, c.visible_transmission = o.visible_shadow, o.visible_diffuse, o.visible_glossy, o.visible_transmission
def hide(objs):
    for o in objs: o.hide_render = True

def paint(name, img, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; t.interpolation = 'Linear'
    nt.links.new(t.outputs['Color'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .42; b.inputs['Specular IOR Level'].default_value = .45
    if glow == 1: nt.links.new(t.outputs['Color'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .75
    if glow == 2: b.inputs['Alpha'].default_value = .45; b.inputs['Roughness'].default_value = .08
    return m
def ink_mat():
    m = bpy.data.materials.get('ink')
    if m: return m
    m = bpy.data.materials.new('ink'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    o, x, t, e, g = [nt.nodes.new(n) for n in ('ShaderNodeOutputMaterial', 'ShaderNodeMixShader', 'ShaderNodeBsdfTransparent', 'ShaderNodeEmission', 'ShaderNodeNewGeometry')]
    e.inputs[0].default_value = (.013, .006, .022, 1); L = nt.links.new
    L(g.outputs['Backfacing'], x.inputs[0]); L(e.outputs[0], x.inputs[1]); L(t.outputs[0], x.inputs[2]); L(x.outputs[0], o.inputs[0]); m.use_backface_culling = True
    return m

def stage(w=1024, h=1024, samples=48, clear=True):
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = True
    s.cycles.transparent_max_bounces = 40; s.cycles.max_bounces = 5; s.render.film_transparent = clear; s.render.resolution_x, s.render.resolution_y = w, h; s.view_settings.view_transform = 'Standard'
    wd = bpy.data.worlds.new('w'); s.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.80, .86, 1, 1); wd.node_tree.nodes['Background'].inputs[1].default_value = .62
    def sun(e, col, deg, ang):
        d = bpy.data.lights.new('sun', 'SUN'); d.energy = e; d.color = col; d.angle = math.radians(ang); o = bpy.data.objects.new('sun', d); o.rotation_euler = [math.radians(a) for a in deg]; bpy.context.collection.objects.link(o)
    sun(3.1, (1, .95, .86), (48, 8, -32), 6); sun(1.5, (.72, .8, 1), (-58, 0, 24), 10); return s
def camera(at, to, fov=30):
    c = bpy.data.cameras.new('c'); c.angle = math.radians(fov); c.clip_end = 2000; o = bpy.data.objects.new('c', c); o.location = at; o.rotation_euler = (Vector(to)-Vector(at)).to_track_quat('-Z', 'Y').to_euler(); bpy.context.collection.objects.link(o); bpy.context.scene.camera = o; return o
def render(path):
    bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)
