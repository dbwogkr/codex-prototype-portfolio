"""그림들을 큰 그림(1024x1024) 몇 장으로 모읍니다. 사용: python pack.py <아이콘 폴더> <글자·버튼 폴더> <만화 컷 폴더> <출력 폴더>"""
import sys, os, glob, json; import numpy as np; from PIL import Image; from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); LET = json.load(open(HERE+'/letters.json'))
def outline(im, st):
    """글자 안쪽 틈을 먹색으로 메우고, 바깥에 흰 띠와 먹선을 둘러 스티커처럼 만듭니다."""
    ink = st['ink']; R = int(ink*.8)+4; im = Image.fromarray(np.pad(np.array(im.convert('RGBA')), ((R, R), (R, R), (0, 0)))); a = np.array(im).astype(float)
    core = a[..., 3] > 110; q = max(2, int(ink*.55)); y, x = np.ogrid[-q:q+1, -q:q+1]; solid = nd.binary_fill_holes(nd.binary_closing(np.pad(core, q), x*x+y*y <= q*q)[q:-q, q:-q] | core)
    d = nd.distance_transform_edt(~solid); base = np.zeros_like(a); INK, RIM = np.array((29, 16, 48.)), np.array((255, 255, 255.))
    lay = lambda r: np.clip(r-d+.5, 0, 1)[..., None]; outer, rim, inner = (lay(ink*.66), lay(ink*.3), lay(.5)) if st.get('rim') else (lay(.5), 0, lay(.5))
    col = INK*(1-rim)+RIM*rim; col = col*(1-inner)+INK*inner; al = a[..., 3:]/255; base[..., :3] = col*(1-al)+a[..., :3]*al; base[..., 3:] = np.maximum(outer, al)*255
    return Image.fromarray(base.round().astype('uint8'))
ico, spr, comic, out = sys.argv[1:5]; S, PAD = 1024, 4; os.makedirs(out, exist_ok=True)
TOOL = dict(hammer=1, pan=2, bowling=3, piano=4, rocket=5, whale=6, finger=7); items = {}
def clean(im, white=False):
    a = np.array(im.convert('RGBA')); a[a[..., 3] == 0] = (255, 255, 255, 0) if white else (29, 16, 48, 0); return Image.fromarray(a)
def trim(im): b = im.getchannel('A').getbbox(); return im.crop(b) if b else im
for f in sorted(glob.glob(ico+'/i_*.png'))+sorted(glob.glob(HERE+'/gpt/i_*.png')):  # art/gpt 의 확정 그림이 있으면 그것을 씁니다
    n = os.path.basename(f)[2:-4]; n = f'tool{TOOL[n]}' if n in TOOL else n.replace('-', '_'); items['i_'+n] = clean(Image.open(f))
for f in glob.glob(spr+'/*.png'):
    n = os.path.basename(f)[:-4]
    if n.startswith('single_'): clean(Image.open(f), n not in ('single_dots', 'single_vignette')).save(f'{out}/{n}.png', optimize=True); continue
    im = Image.open(f); st = LET['style'][LET['items'][n][0] if n in LET['items'] else 'name'] if not n.startswith('u_') else None
    if st and st['ink']: im = outline(im, st)
    im = im if n.startswith('u_') else trim(im)
    if n in ('logo',): im = im.resize((im.width*3//4, im.height*3//4), Image.LANCZOS)
    items[n] = clean(im, n in ('u_star4', 'u_ring', 'u_glow', 'u_gloss', 'u_bar'))
for f in glob.glob(comic+'/c_*.jpg'): Image.open(f).save(f'{out}/{os.path.basename(f)[:-4]}.png')
# 키 큰 것부터 줄 단위로 채우기
sheets, pos = [], {}
def place(w, h):
    for i, sh in enumerate(sheets):
        for row in sh['rows']:
            if h <= row['h'] and row['x']+w <= S: x = row['x']; row['x'] += w+PAD; return i, x, row['y']
        if sh['y']+h <= S: sh['rows'].append(dict(y=sh['y'], h=h, x=w+PAD)); y = sh['y']; sh['y'] += h+PAD; return i, 0, y
    sheets.append(dict(rows=[], y=0, im=Image.new('RGBA', (S, S), (29, 16, 48, 0)))); return place(w, h)
for n, im in sorted(items.items(), key=lambda t: (-t[1].height, t[0])): i, x, y = place(*im.size); sheets[i]['im'].paste(im, (x, y)); pos[n] = (i+1, x, y, im.width, im.height)
for i, sh in enumerate(sheets): sh['im'].save(f'{out}/sheet{i+1}.png', optimize=True)
L = ['-- art/pack.py 가 만든 파일입니다. 직접 고치지 마세요.', '-- [이름] = { 장 번호, x, y, 너비, 높이 }', 'return {']+[f'\t{n} = {{ {", ".join(map(str, p))} }},' for n, p in sorted(pos.items())]+['}']
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../src/shared/ArtSprites.luau'), 'w').write('\n'.join(L)+'\n'); print(len(items), '개 그림 →', len(sheets), '장')
