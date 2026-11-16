import importlib.metadata
import json
import shutil
from pathlib import Path
import urllib.request

status = {}
for name in ['xlwings', 'openbb-core', 'openbb-cli', 'openbb-cboe', 'openbb-oecd', 'openbb-sec', 'tabula-py']:
    try: status[name] = importlib.metadata.version(name)
    except importlib.metadata.PackageNotFoundError: status[name] = 'NOT INSTALLED'
status['java'] = shutil.which('java')
for name, port in [('Tabula', 8081), ('ERPNext', 8080)]:
    try:
        with urllib.request.urlopen(f'http://127.0.0.1:{port}', timeout=3) as response:
            status[name] = f'HTTP {response.status}'
    except Exception: status[name] = 'NOT RUNNING'
try:
    from openbb import obb
    status['OpenBB import'] = type(obb).__name__
except Exception as error: status['OpenBB import'] = str(error)
try:
    import xlwings as xw
    with xw.App(visible=False, add_book=False) as app: status['Excel COM'] = str(app.version)
except Exception as error: status['Excel COM'] = str(error)
print(json.dumps(status, ensure_ascii=False, indent=2))
(Path(__file__).parent / 'logs' / 'status.json').write_text(json.dumps(status, ensure_ascii=False, indent=2), encoding='utf-8')
