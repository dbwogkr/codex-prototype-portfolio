"""아이콘을 투명 배경 그림으로 굽습니다. 사용: python icons.py <저장 폴더> <이름...>"""
import sys; sys.path.insert(0, '.')
from props import *; import cast
extra = dict(bird=cast.dopey_bird, mush=cast.buff_mushroom, dragon=cast.star_dragon, boss=lambda: cast.boss('yell'), egg_moss=lambda: cast.egg('moss'), egg_lava=lambda: cast.egg('lava', 'shock'), egg_star=lambda: cast.egg('star'))
def icon(name, out, size=512):
    stage(size, size, 32); objs = {**TOOLS, **ICONS, **extra}[name]().build((0, 0, 0), (0, 0, {'dragon': -16, 'boss': 12}.get(name, 0)))
    P = np.array([o.matrix_world@v.co for o in objs for v in o.data.vertices]); lo, hi = P.min(0), P.max(0); c = (lo+hi)/2; r = max(hi[0]-lo[0], hi[2]-lo[2])*.6
    camera((c[0]+r*.5, c[1]-r*7, c[2]+r*1.3), tuple(c), 2*math.degrees(math.atan(r*1.04/(r*7.14)))); render(f'{out}/i_{name}.png')
if __name__ == '__main__':
    for n in sys.argv[2:]: icon(n, sys.argv[1])
