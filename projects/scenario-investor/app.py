"""Local, read-only investment scenario app. Run: python app.py"""
import argparse
import json
import mimetypes
import os
import secrets
import threading
import time
from collections import deque
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

from model import ASSETS, DEFAULT_SCENARIOS, analyze
from providers import MarketService, ProviderError, TossClient, load_env, validate_credentials

ROOT = Path(__file__).resolve().parent
STATIC = {'/': 'index.html', '/app.js': 'app.js', '/style.css': 'style.css', '/favicon.svg': 'favicon.svg'}


def make_server(port=8765, market=None, config_path=None):
    if market is None:
        load_env(ROOT / '.env')
    service = market or MarketService(TossClient(os.environ.get('TOSS_CLIENT_ID', ''),
                                               os.environ.get('TOSS_CLIENT_SECRET', '')))
    setup_token = secrets.token_urlsafe(32)
    setup_attempts = deque()
    setup_lock = threading.Lock()
    config_path = config_path or ROOT / '.env'

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, format, *args):
            pass  # No URLs, payloads, credentials, or upstream errors in logs.

        def allowed(self):
            port = self.server.server_address[1]
            hosts = {f'127.0.0.1:{port}', f'localhost:{port}'}
            if self.headers.get('Host') not in hosts:
                self.error(403, 'host_forbidden', '로컬 주소에서 접속해 주세요.')
                return False
            origin = self.headers.get('Origin')
            if origin and origin not in {'http://' + host for host in hosts}:
                self.error(403, 'origin_forbidden', '다른 사이트에서 요청할 수 없습니다.')
                return False
            if self.headers.get('Sec-Fetch-Site') == 'cross-site':
                self.error(403, 'origin_forbidden', '다른 사이트에서 요청할 수 없습니다.')
                return False
            return True

        def send(self, status, body, content_type):
            self.send_response(status)
            self.send_header('Content-Type', content_type)
            self.send_header('Content-Length', str(len(body)))
            self.send_header('Cache-Control', 'no-store')
            self.send_header('X-Content-Type-Options', 'nosniff')
            self.send_header('Referrer-Policy', 'no-referrer')
            self.send_header('Content-Security-Policy', "default-src 'self'; script-src 'self'; style-src 'self'; "
                             "connect-src 'self'; img-src 'self' data:; object-src 'none'; "
                             "frame-ancestors 'none'; base-uri 'none'; form-action 'self'")
            self.end_headers()
            self.wfile.write(body)

        def json(self, status, value):
            self.send(status, json.dumps(value, ensure_ascii=False, allow_nan=False).encode('utf-8'),
                      'application/json; charset=utf-8')

        def error(self, status, code, message):
            self.json(status, {'error': {'code': code, 'message': message}})

        def do_GET(self):
            if not self.allowed():
                return
            path = urlsplit(self.path)
            if path.path in STATIC:
                file = ROOT / 'static' / STATIC[path.path]
                if not file.exists():
                    self.error(404, 'not_found', '파일을 찾을 수 없습니다.')
                    return
                mime = mimetypes.guess_type(file.name)[0] or 'application/octet-stream'
                self.send(200, file.read_bytes(), mime + '; charset=utf-8')
            elif path.path == '/api/bootstrap':
                self.json(200, {'scenarios': DEFAULT_SCENARIOS, 'assets': ASSETS,
                                'tossConfigured': service.client.configured,
                                'setupToken': setup_token,
                                'defaults': {'budget': 10000000, 'profile': 'balanced', 'horizon': 'medium',
                                             'lossTolerance': 15, 'focusAsset': 'crypto', 'analysisMode': 'robust'}})
            elif path.path == '/api/market':
                mode = parse_qs(path.query).get('mode', ['demo'])[0]
                try:
                    self.json(200, service.snapshot(mode))
                except ValueError as error:
                    self.error(400, 'invalid_mode', str(error))
                except Exception:
                    self.error(502, 'market_error', '시세를 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.')
            else:
                self.error(404, 'not_found', '요청한 주소를 찾을 수 없습니다.')

        def do_POST(self):
            if not self.allowed():
                return
            path = urlsplit(self.path).path
            if path not in ('/api/analysis', '/api/credentials'):
                self.error(404, 'not_found', '요청한 주소를 찾을 수 없습니다.')
                return
            if self.headers.get('Content-Type', '').split(';')[0].strip() != 'application/json':
                self.error(415, 'content_type', 'JSON 형식으로 요청해 주세요.')
                return
            try:
                size = int(self.headers.get('Content-Length', '0'))
                if not 0 < size <= 65536:
                    raise ValueError('요청 크기가 올바르지 않습니다.')
                payload = json.loads(self.rfile.read(size))
                if path == '/api/credentials':
                    self.configure_credentials(payload)
                    return
                if not isinstance(payload, dict) or payload.get('mode') not in ('demo', 'live'):
                    raise ValueError('시세 모드를 확인해 주세요.')
                snapshot = service.cached(payload['mode'])
                self.json(200, analyze(payload, snapshot))
            except (ValueError, TypeError, KeyError) as error:
                self.error(400, 'invalid_input', str(error) if isinstance(error, ValueError) else '입력 형식을 확인해 주세요.')
            except Exception:
                self.error(500, 'analysis_error', '분석을 완료하지 못했습니다. 입력을 확인하고 다시 시도해 주세요.')

        def configure_credentials(self, payload):
            valid_origins = {f'http://127.0.0.1:{self.server.server_address[1]}',
                             f'http://localhost:{self.server.server_address[1]}'}
            supplied = self.headers.get('X-Setup-Token', '')
            if self.headers.get('Origin') not in valid_origins or not secrets.compare_digest(supplied, setup_token):
                self.error(403, 'setup_forbidden', '프로그램의 연결 설정 화면에서 입력해 주세요.')
                return
            with setup_lock:
                now = time.monotonic()
                while setup_attempts and now - setup_attempts[0] > 900:
                    setup_attempts.popleft()
                if len(setup_attempts) >= 10:
                    self.error(429, 'setup_rate_limit', '연결 시도가 많습니다. 15분 후 다시 시도해 주세요.')
                    return
                setup_attempts.append(now)
            if not isinstance(payload, dict) or type(payload.get('persist', False)) is not bool:
                raise ValueError('연결 설정 입력을 확인해 주세요.')
            client_id, client_secret = validate_credentials(payload.get('clientId'), payload.get('clientSecret'))
            try:
                candidate = TossClient(client_id, client_secret)
                service.configure(candidate, config_path if payload.get('persist') else None)
            except ProviderError as error:
                messages = {401: '키 인증에 실패했습니다. client_id와 client_secret을 다시 복사해 주세요.',
                            403: '토스에서 접근을 거부했습니다. Open API의 허용 IP 관리에 이 PC의 공인 IP를 등록해 주세요.',
                            429: '토스 호출 한도를 초과했습니다. 잠시 후 다시 연결해 주세요.'}
                status = error.status if error.status in messages else 502
                self.error(status, 'connection_failed', messages.get(status, '토스 인증 서버에 연결하지 못했습니다. 인터넷 연결을 확인해 주세요.'))
                return
            except OSError:
                self.error(500, 'save_failed', '이 PC에 키를 저장하지 못했습니다. 저장 체크를 해제하고 다시 연결하세요.')
                return
            self.json(200, {'tossConfigured': True, 'persisted': payload.get('persist', False)})

    server = ThreadingHTTPServer(('127.0.0.1', port), Handler)
    server.daemon_threads = True
    return server


def main():
    parser = argparse.ArgumentParser(description='Local investment scenario app')
    parser.add_argument('--port', type=int, default=8765)
    parser.add_argument('--no-browser', action='store_true')
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error('port must be 1..65535')
    try:
        server = make_server(args.port)
    except OSError:
        print('Port is unavailable. Try: python app.py --port 8766')
        return 1
    url = f'http://127.0.0.1:{args.port}'
    print(f'Scenario Investor: {url}  (Stop: Ctrl+C)', flush=True)
    if not args.no_browser:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
