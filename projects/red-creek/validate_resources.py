"""Static checks of the final 0.2 resources and regression tests of generated quest commands."""
from pathlib import Path
import importlib.util
import json
import re
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT/'legacy'))
import validate as legacy

def main():
    src = ROOT/'src/main/resources'
    functions = src/'data/redcreek/functions'
    count = 0
    for p in src.rglob('*'):
        if p.suffix == '.json' or p.name == 'pack.mcmeta':
            json.loads(p.read_text(encoding='utf-8')); count += 1
    ids = {p.relative_to(functions).with_suffix('').as_posix() for p in functions.rglob('*.mcfunction')}
    for p in functions.rglob('*.mcfunction'):
        for line in p.read_text(encoding='utf-8').splitlines():
            assert not re.search(r'scoreboard players (?:add|remove) \S+ \S+ -\d+',line), (p,line)
            for target in re.findall(r'function redcreek:([a-z0-9_/]+)', line):
                assert target in ids, (p, target)
            if line.startswith('tellraw '): json.loads(line.split(' ',2)[2])
    meta = json.loads((src/'fabric.mod.json').read_text(encoding='utf-8'))
    assert meta['version'] == '0.3.0-alpha'
    assert meta['entrypoints'] == {'main':['kr.redcreek.RedCreek'], 'client':['kr.redcreek.RedCreekClient']}
    assert meta['depends']['minecraft'] == '1.20.1'
    # Test the final files, including the appended bounty menu, against the original quest VM.
    legacy.F = functions
    routes = legacy.stories()
    reachable = legacy.navigation()
    # Build exact occupied cells at the encounter and validate body/head space and path to combat.
    cells = {}
    for i in range(5):
        for line in legacy.lines(f'world/phase{i}'):
            words = line.split()
            if words[0] == 'fill':
                x1,y1,z1,x2,y2,z2 = map(int,words[1:7])
                assert (x2-x1+1)*(y2-y1+1)*(z2-z1+1) <= 32768
                for y in (63,64,65):
                    if y1 <= y <= y2:
                        for x in range(x1,x2+1):
                            for z in range(z1,z2+1): cells[x,y,z] = words[7].split('[')[0]
            elif words[0] == 'setblock':
                x,y,z=map(int,words[1:4]); cells[x,y,z]=words[4].split('[')[0]
    for x,z in [(-9,83),(-14,78),(0,88)]:
        assert all(cells.get((x,y,z),'minecraft:air') == 'minecraft:air' for y in (64,65)), (x,z)
        assert cells[x,63,z] == 'minecraft:coarse_dirt'
    report = {'resource_json_files':count, 'functions':len(ids), 'original_quest_routes':routes,
              'legacy_navigation_reachable_cells':reachable, 'three_bandit_spawn_positions_clear':True,
              'checks':legacy.checks,
              'scope':'Static resources and command-level story regression only; runtime results are separate.'}
    (ROOT/'build').mkdir(exist_ok=True)
    (ROOT/'build/resource-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(report,ensure_ascii=False,indent=2))

if __name__ == '__main__': main()
