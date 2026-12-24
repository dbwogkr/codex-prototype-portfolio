"""로블록스 서버에서 Luau 를 직접 실행해 결과를 봅니다. (모형이 제대로 올라갔는지 실물 검사)
사용: python remote.py <게임 번호(universe)> <장소 번호(place)> <실행할 파일.luau>"""
import sys, json, time, subprocess
uni, place, f = sys.argv[1:4]; API = 'https://apis.roblox.com/cloud/v2/'
def curl(*a):
    r = subprocess.run(['curl', '-sS', '--max-time', '60', '-H', 'x-api-key: set-by-proxy', *a], capture_output=True, text=True)
    try: return json.loads(r.stdout)
    except ValueError: sys.exit('응답을 읽을 수 없음: '+(r.stdout or r.stderr)[:400])
t = curl('-H', 'content-type: application/json', '-d', json.dumps(dict(script=open(f).read(), timeout='120s')), f'{API}universes/{uni}/places/{place}/luau-execution-session-tasks')
if 'path' not in t: sys.exit(f'시작하지 못함: {t}')
for _ in range(40):
    time.sleep(3); t = curl(API+t['path'])
    if t.get('state') in ('COMPLETE', 'FAILED', 'CANCELLED'): break
print(t.get('state'), json.dumps(t.get('output') or t.get('error'), ensure_ascii=False)[:6000])
for x in curl(API+t['path']+'/logs').get('luauExecutionSessionTaskLogs', []): print('\n'.join(x.get('messages', []))[:4000])
