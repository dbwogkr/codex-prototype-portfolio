"""그림과 모형을 로블록스에 올리고 src/shared/ArtIds.luau 를 채웁니다.
사용: python upload.py <export·pack 출력 폴더> <로블록스 사용자 번호> [이름 앞부분만 올리기]
열쇠(API 키)는 이 파일도 명령줄도 받지 않습니다. 요청이 나갈 때 환경의 보안 저장소가 x-api-key 를 넣습니다.
이미 올린 파일은 내용이 같으면 건너뜁니다. (기록: art/uploaded.json)"""
import sys, os, json, hashlib, subprocess, time, tempfile
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); LOG = HERE+'/uploaded.json'; API = 'https://apis.roblox.com/assets/v1/'
out, user = sys.argv[1], int(sys.argv[2]); only = sys.argv[3] if len(sys.argv) > 3 else ''
done = json.load(open(LOG)) if os.path.exists(LOG) else {}
def curl(*args):
    r = subprocess.run(['curl', '-sS', '--max-time', '100', '-w', '\n%{http_code}', '-H', 'x-api-key: set-by-proxy', *args], capture_output=True, text=True); body, _, code = r.stdout.rpartition('\n')
    try: data = json.loads(body)
    except ValueError: data = {'message': (body or r.stderr)[:300]}
    return int(code or 0), data
def upload(name):
    path = f'{out}/{name}'; sha = hashlib.sha256(open(path, 'rb').read()).hexdigest()
    if done.get(name, {}).get('sha') == sha: return name, done[name], '그대로'
    model = name.endswith('.glb'); req = dict(assetType='Model' if model else 'Image', displayName='EggDive '+name.split('.')[0], description='Egg Dive', creationContext=dict(creator=dict(userId=user)))
    for wait in (0, 5, 15, 40):
        time.sleep(wait); code, d = curl('--form-string', 'request='+json.dumps(req), '-F', f'fileContent=@{path};type={"model/gltf-binary" if model else "image/png"}', API+'assets')
        if code not in (0, 429, 500, 502, 503, 504): break
    if code != 200: return name, None, f'실패 {code}: {d.get("message") or d}'
    op = d.get('path') or 'operations/'+d.get('operationId', '')
    for i in range(45):
        if d.get('done'): break
        time.sleep(2); code, d = curl(API+op)
    if not d.get('response'): return name, None, f'실패: {d}'
    a = d['response']; return name, dict(sha=sha, id=int(a['assetId']), review=(a.get('moderationResult') or {}).get('moderationState', '')), '올림'
names = [n for n in sorted(os.listdir(out)) if n.endswith(('.png', '.glb')) and n.startswith(only)]
with ThreadPoolExecutor(3) as ex:
    for n, rec, note in ex.map(upload, names):
        if rec: done[n] = rec; json.dump(done, open(LOG, 'w'), indent=1, sort_keys=True)
        print(n, note, rec and rec['id'], rec and rec['review'], flush=True)
I = lambda n: done.get(n, {}).get('id', 0); row = lambda xs: '{ '+', '.join(map(str, xs))+' }'; keyed = lambda d: '{ '+', '.join(f'{k} = {v}' for k, v in d.items())+' }'
sheets = len([n for n in os.listdir(out) if n.startswith('sheet')])
L = ['-- 로블록스에 올린 그림과 모형의 번호. art/upload.py 가 채웁니다. 0 이면 아직 올리지 않은 상태이며, 게임은 기본 도형으로 보입니다.', 'return {',
     f'\tsheets = {row(I(f"sheet{i+1}.png") for i in range(sheets))},', f'\tcomic = {row(I(f"c_{i}.png") for i in range(1, 5))},',
     '\tsingle = '+keyed({k: I(f'single_{k}.png') for k in ('burst', 'dots', 'speed', 'stripe', 'stud', 'vignette')})+',',
     f'\tpalette = {row(I(f"palette_{k}.png") for k in ("normal", "gold", "glass", "rainbow", "shadow"))}, -- 보통, 황금, 유리, 무지개, 그림자 (Config.Variants 순서)',
     '\tmodels = '+keyed({k: I(k+'.glb') for k in ('Pets', 'Eggs', 'Props', 'World')})+',', '}']
open(HERE+'/../src/shared/ArtIds.luau', 'w').write('\n'.join(L)+'\n')
missing = [n for n in sorted(os.listdir(out)) if n.endswith(('.png', '.glb')) and n not in done]; print('남은 파일:', missing or '없음')
