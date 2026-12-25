"""모형을 로블록스용으로 내보냅니다.
- out/<묶음>.glb       : 모형 묶음 (로블록스 Model 로 올림)
- out/palette_*.png    : 함께 쓰는 색상표. 변형(황금·유리·무지개·그림자)은 색상표만 바꿉니다.
- ../src/shared/ArtData.luau : 각 조각의 크기와 위치
사용: python export.py <출력 폴더>"""
import sys, os, json, struct, colorsys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib; from lib import *
from mathutils.geometry import tessellate_polygon
from PIL import Image
out = sys.argv[1]; os.makedirs(out, exist_ok=True); CELL, GRID = 32, 32
cells = {}
def cell(c, g): return cells.setdefault((tuple(round(x, 3) for x in c), g), len(cells))
def tris(f, v):
    if len(f) == 3: return [f]
    if len(f) == 4: return [(f[0], f[1], f[2]), (f[0], f[2], f[3])]
    p = [Vector(v[i]) for i in f]; return [tuple(f[i] for i in t) for t in tessellate_polygon([p])]
def to_rbx(v): return np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1)  # 정면이 로블록스의 -Z 가 되게
def mesh(pieces, hull=False):
    """조각들을 삼각형 목록으로. 돌려주는 값: 위치, 법선, UV, 색인"""
    P, N, U, I = [], [], [], []
    for p in pieces:
        v = p['v']; F = [t for f in p['f'] for t in tris(f, v)]; F = np.array(F, int)
        a, b, c = v[F[:, 0]], v[F[:, 1]], v[F[:, 2]]; fn = np.cross(b-a, c-a); L = np.linalg.norm(fn, axis=1, keepdims=True); ok = L[:, 0] > 1e-9; F, fn, L = F[ok], fn[ok], L[ok]
        vn = np.zeros_like(v); [np.add.at(vn, F[:, k], fn) for k in range(3)]; vn /= np.linalg.norm(vn, axis=1, keepdims=True)+1e-12; flat = np.linalg.norm(vn, axis=1) < .5; away = v[flat]-v.mean(0)+(0, 0, 1e-6); vn[flat] = away/np.linalg.norm(away, axis=1, keepdims=True); base = len(P) and sum(len(x) for x in P)
        if hull: P.append(v+vn*p['ink']); N.append(vn); U.append(np.zeros((len(v), 2))); I.append(F[:, ::-1]+base); continue
        i = cell(p['c'], p['grad']); z0, z1 = v[:, 2].min(), v[:, 2].max(); t = (v[:, 2]-z0)/max(z1-z0, 1e-6)
        uv = np.stack([np.full(len(v), ((i % GRID)+.5)/GRID), ((i//GRID)+1-(.12+.76*t))/GRID], 1)
        if p['smooth']: P.append(v); N.append(vn); U.append(uv); I.append(F+base)
        else: q = F.ravel(); P.append(v[q]); N.append(np.repeat(fn/L, 3, 0)); U.append(uv[q]); I.append(np.arange(len(q)).reshape(-1, 3)+base)
    return to_rbx(np.concatenate(P)), to_rbx(np.concatenate(N)), np.concatenate(U), np.concatenate(I)[:, ::1]
def area(p): v = p['v']; return sum(np.linalg.norm(np.cross(v[t[1]]-v[t[0]], v[t[2]]-v[t[0]])) for f in p['f'] for t in tris(f, v))
def split(m):
    """본체 / 빛나는 색 2가지까지 / 외곽선"""
    glow = {}
    for p in m.pieces:
        if p['glow']: glow.setdefault(tuple(p['c']), []).append(p)
    keep = sorted(glow, key=lambda c: -sum(area(p) for p in glow[c]))[:2]; parts = []
    main = [p for p in m.pieces if not (p['glow'] and tuple(p['c']) in keep)]
    if main: parts.append(('', 'tex', main, None))
    for i, c in enumerate(keep): parts.append((f'_g{i+1}', 'glow', glow[c], c))
    ink = [p for p in m.pieces if p['ink'] > 0 and p['alpha'] == 1]
    if ink: parts.append(('_ink', 'ink', ink, None))
    return parts
def pack(name, models):
    bufs, views, accs, meshes, nodes, off, data, total = [], [], [], [], [], 0, {}, {}
    def acc(a, ct, ty, target, mm=False):
        nonlocal off
        b = a.tobytes(); b += b'\0'*(-len(b) % 4); views.append(dict(buffer=0, byteOffset=off, byteLength=len(b), target=target)); off += len(b); bufs.append(b); d = dict(bufferView=len(views)-1, componentType=ct, count=len(a) if ty != 'SCALAR' else a.size, type=ty)
        if mm: d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        accs.append(d); return len(accs)-1
    for key, m in models.items():
        rec, n = [], 0; allv = np.concatenate([p['v'] for p in m.pieces]); 
        for suf, kind, ps, col in split(m):
            P, N, U, I = mesh(ps, kind == 'ink'); lo, hi = P.min(0), P.max(0); c = (lo+hi)/2; n += len(I); assert len(I) < 20000, (key, suf, len(I))
            prim = dict(attributes=dict(POSITION=acc((P-c).astype('<f4'), 5126, 'VEC3', 34962, True), NORMAL=acc(N.astype('<f4'), 5126, 'VEC3', 34962), TEXCOORD_0=acc(U.astype('<f4'), 5126, 'VEC2', 34962)), indices=acc(I.astype('<u4'), 5125, 'SCALAR', 34963), material=0)
            meshes.append(dict(name=key+suf+'_mesh', primitives=[prim])); nodes.append(dict(name=key+suf, mesh=len(meshes)-1, translation=[float(x) for x in c])); rec.append((key+suf, kind, (hi-lo).round(3).tolist(), c.round(3).tolist(), col))
        data[key] = dict(h=round(float(allv[:, 2].max()), 2), parts=rec); total[key] = n
    g = dict(asset=dict(version='2.0', generator='egg-dive'), scene=0, scenes=[dict(name=name, nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=accs, bufferViews=views, buffers=[dict(byteLength=off)], materials=[dict(name='palette', pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0, roughnessFactor=.6))])
    j = json.dumps(g, separators=(',', ':')).encode(); j += b' '*(-len(j) % 4); b = b''.join(bufs)
    with open(f'{out}/{name}.glb', 'wb') as f: f.write(struct.pack('<4sII', b'glTF', 2, 28+len(j)+len(b))+struct.pack('<I4s', len(j), b'JSON')+j+struct.pack('<I4s', len(b), b'BIN\0')+b)
    print(f'{name}: 모형 {len(models)}개, 삼각형 {sum(total.values()):,}, 가장 무거운 것 {max(total, key=total.get)} {max(total.values()):,}, {os.path.getsize(f"{out}/{name}.glb")/1e6:.1f} MB'); return data
def palettes():
    n = CELL*GRID; base = np.ones((n, n, 3))
    for (c, g), i in cells.items():
        x, y = (i % GRID)*CELL, (i//GRID)*CELL
        for r in range(CELL): t = 1-min(max((r/CELL-.06)/.88, 0), 1); k = g[0]*(1-t)**1.4+g[1]*t**2; base[y+r, x:x+CELL] = shade(c, k)
    def ramp(l, stops):
        l = np.clip(l, 0, 1)*(len(stops)-1); i = np.minimum(l.astype(int), len(stops)-2); s = np.array([rgb(x) for x in stops]); f = (l-i)[..., None]; return s[i]*(1-f)+s[i+1]*f
    lum = base@np.array([.3, .59, .11]); keep = np.zeros((n, n), bool); hue = np.zeros((n, n))
    for (c, g), i in cells.items():
        x, y = (i % GRID)*CELL, (i//GRID)*CELL; keep[y:y+CELL, x:x+CELL] = c in (rgb('#ffffff'), rgb('#1a1024')) and g[0] > -.2 or max(c) < .16; hue[y:y+CELL, x:x+CELL] = (i*.137+np.linspace(.16, 0, CELL)[:, None]) % 1
    rain = np.array([[colorsys.hsv_to_rgb(h, .52, 1) for h in np.linspace(0, 1, 256)]])[0][(hue*255).astype(int)]*(.55+.45*lum[..., None])
    V = dict(normal=base, gold=ramp(lum, ['#6a2f08', '#c97a10', '#ffc22e', '#ffe98a', '#fffbe0']), glass=ramp(lum, ['#1f5fae', '#4fa8ea', '#9fe2ff', '#dff8ff', '#ffffff']), rainbow=np.clip(rain*1.12, 0, 1), shadow=ramp(lum, ['#0a0514', '#1e1038', '#3f1f78', '#7a35d0', '#d08aff']))
    for k, a in V.items(): a = np.where(keep[..., None] & (k != 'normal'), base if k != 'shadow' else np.where(lum[..., None] > .5, np.array(rgb('#e9b0ff')), base), a); Image.fromarray((a*255).astype('uint8')).save(f'{out}/palette_{k}.png', optimize=True)
    print('색', len(cells), '/', GRID*GRID)
if __name__ == '__main__':
    import cast, props, pets, decor
    lib.Q = .5; D = {}
    D['Pets'] = pack('Pets', {f'p{l}_{r}': f() for l, r, f in pets.all_pets()})
    eggs = {}
    for k in cast.EGGS:
        for f in ('sleep', 'shock'): eggs[f'egg_{k}_{f}'] = cast.egg(k, f)
    D['Eggs'] = pack('Eggs', eggs)
    lib.Q = .6; D['Props'] = pack('Props', {**props.game_tools(), **{f'treasure{i+1}': f() for i, f in enumerate(props.TREASURES)}, 'chest': props.chest()})
    lib.Q = .36
    D['World'] = pack('World', {**{k: f() for k, f in decor.TOWN.items()}, **{k: f() for k, f in decor.DECOR.items()}}); palettes()
    kinds = dict(tex=1, glow=2, ink=3); L = ['-- art/export.py 가 만든 파일입니다. 직접 고치지 마세요.', '-- [이름] = { h = 높이, { 조각 이름, 종류(1 본체 / 2 빛남 / 3 외곽선), 크기 xyz, 중심 xyz, 빛 색 } ... }', 'return {']
    for pk, ms in D.items():
        L.append(f'\t{pk} = {{')
        for k, d in ms.items():
            ps = ', '.join('{ "%s", %d, %s, %s%s }' % (n, kinds[kd], ', '.join(f'{x:g}' for x in s), ', '.join(f'{x:g}' for x in c), ', '+', '.join(str(round(x*255)) for x in col) if col else '') for n, kd, s, c, col in d['parts']); L.append(f'\t\t{k} = {{ h = {d["h"]}, {ps} }},')
        L.append('\t},')
    L.append('}'); open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../src/shared/ArtData.luau'), 'w').write('\n'.join(L)+'\n')
