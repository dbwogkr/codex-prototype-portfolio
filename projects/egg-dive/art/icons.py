"""그림을 투명 배경으로 굽습니다. 사용: python icons.py <저장 폴더> <크기> <샘플> <이름...>
이름: hammer, boss, egg_moss, p1-1(1층 일반 펫) 등"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props import *; import cast, pets
extra = dict(boss=lambda: cast.boss('yell'), boss_sleep=lambda: cast.boss('sleep'), boss_shock=lambda: cast.boss('shock'))
def find(name):
    import decor
    if name in decor.DECOR: return decor.DECOR[name]()
    if name in decor.TOWN: return decor.TOWN[name]()
    if name[0] == 'p' and name[1].isdigit(): return pets.PETS[(int(name[1]), int(name[3]))]()
    if name.startswith('egg_'): k = name.split('_'); return cast.egg(k[1], k[2] if len(k) > 2 else 'sleep')
    return {**TOOLS, **ICONS, **extra}[name]()
def icon(name, out, size, samples):
    stage(size, size, samples); objs = find(name).build((0, 0, 0), (0, 0, -14 if name[0] == 'p' and name[1].isdigit() else 12 if name.startswith('boss') else 0))
    P = np.array([o.matrix_world@v.co for o in objs for v in o.data.vertices]); lo, hi = P.min(0), P.max(0); c = (lo+hi)/2; r = max(hi[0]-lo[0], hi[2]-lo[2])*.56
    camera((c[0]+r*.5, c[1]-r*7, c[2]+r*1.3), tuple(c), 2*math.degrees(math.atan(r*1.04/(r*7.14)))); render(f'{out}/i_{name}.png')
if __name__ == '__main__':
    for n in sys.argv[4:]: icon(n, sys.argv[1], int(sys.argv[2]), int(sys.argv[3]))
