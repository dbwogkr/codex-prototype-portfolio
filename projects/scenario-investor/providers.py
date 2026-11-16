"""Read-only official market APIs. Credentials and tokens never leave this module."""
import json
import math
import os
import re
import tempfile
import threading
import time
from datetime import datetime, timezone
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

PRODUCTS = [
    {'id': 'bonds', 'name': '채권', 'symbol': 'IEF', 'detail': '미국 7~10년 국채 ETF', 'currency': 'USD'},
    {'id': 'gold', 'name': '금', 'symbol': 'GLD', 'detail': '금 가격 추종 ETF', 'currency': 'USD'},
    {'id': 'crypto', 'name': '코인', 'symbol': 'KRW-BTC', 'detail': '비트코인 · 업비트 원화', 'currency': 'KRW'},
    {'id': 'stocks', 'name': '주식', 'symbol': 'SPY', 'detail': '미국 S&P 500 ETF', 'currency': 'USD'},
]


class ProviderError(Exception):
    def __init__(self, message, status=None):
        super().__init__(message)
        self.status = status


def validate_credentials(client_id, client_secret):
    values = []
    for value, label, limit in ((client_id, 'client_id', 512), (client_secret, 'client_secret', 2048)):
        if not isinstance(value, str):
            raise ValueError(f'{label}를 붙여넣어 주세요.')
        cleaned = value.strip()
        if not 8 <= len(cleaned) <= limit or not re.fullmatch(r'[A-Za-z0-9_.~:+/=\-]+', cleaned):
            raise ValueError(f'{label} 형식을 확인해 주세요. 키 전체를 공백 없이 복사해야 합니다.')
        values.append(cleaned)
    return tuple(values)


def save_credentials(path, client_id, client_secret):
    client_id, client_secret = validate_credentials(client_id, client_secret)
    previous = path.read_text(encoding='utf-8-sig').splitlines() if path.exists() else []
    kept = [line for line in previous if line.split('=', 1)[0].strip()
            not in ('TOSS_CLIENT_ID', 'TOSS_CLIENT_SECRET')]
    content = '\n'.join(kept + [f'TOSS_CLIENT_ID={client_id}', f'TOSS_CLIENT_SECRET={client_secret}']) + '\n'
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent,
                                         prefix='.key-setup-', suffix='.tmp', delete=False) as file:
            temporary = file.name
            file.write(content)
        os.replace(temporary, path)
    finally:
        if temporary and os.path.exists(temporary):
            os.unlink(temporary)


def load_env(path):
    """Only known settings are loaded; OS environment takes precedence."""
    if not path.exists():
        return
    for line in path.read_text(encoding='utf-8-sig').splitlines():
        line = line.strip()
        if not line or line.startswith('#') or '=' not in line:
            continue
        key, value = line.split('=', 1)
        if key.strip() in ('TOSS_CLIENT_ID', 'TOSS_CLIENT_SECRET'):
            os.environ.setdefault(key.strip(), value.strip().strip('\"\''))


def positive(value):
    if isinstance(value, bool):
        raise ProviderError('가격 응답의 숫자가 올바르지 않습니다.')
    try:
        result = float(value)
    except (TypeError, ValueError):
        raise ProviderError('가격 응답의 숫자가 올바르지 않습니다.') from None
    if not math.isfinite(result) or result <= 0:
        raise ProviderError('가격 응답이 0 이하이거나 유효하지 않습니다.')
    return result


def parsed_time(value):
    try:
        stamp = datetime.fromisoformat(value.replace('Z', '+00:00'))
        if stamp.tzinfo is None:
            raise ValueError()
        return stamp
    except (AttributeError, TypeError, ValueError):
        return None


def quote_ready(stamp, max_age):
    parsed = parsed_time(stamp)
    return parsed is not None and -300 <= (datetime.now(timezone.utc) - parsed).total_seconds() <= max_age


def fetch_json(url, data=None, headers=None):
    request = Request(url, data=data, headers={
        'Accept': 'application/json', 'User-Agent': 'ScenarioInvestor/1.0', **(headers or {})})
    try:
        with urlopen(request, timeout=8) as response:
            raw = response.read(2 * 1024 * 1024 + 1)
        if len(raw) > 2 * 1024 * 1024:
            raise ProviderError('시세 응답이 너무 큽니다.')
        return json.loads(raw)
    except HTTPError as error:
        messages = {400: 'API 요청 형식을 확인해 주세요.', 401: 'API 인증이 실패했습니다. 로컬 키 설정을 확인해 주세요.',
                    403: 'API 접근이 거부됐습니다. 토스 허용 IP 설정을 확인해 주세요.',
                    404: '종목 또는 시세를 찾을 수 없습니다.', 429: '호출 한도를 초과했습니다. 잠시 후 다시 시도해 주세요.'}
        raise ProviderError(messages.get(error.code, f'시세 API 오류 (HTTP {error.code})'), error.code) from None
    except (URLError, OSError, TimeoutError):
        raise ProviderError('시세 서버에 연결하지 못했습니다. 인터넷 연결을 확인해 주세요.') from None
    except (json.JSONDecodeError, UnicodeDecodeError):
        raise ProviderError('시세 서버의 응답 형식이 올바르지 않습니다.') from None


class TossClient:
    BASE = 'https://openapi.tossinvest.com'

    def __init__(self, client_id, client_secret, fetch=fetch_json):
        self.client_id = client_id.strip()
        self.client_secret = client_secret.strip()
        self.fetch = fetch
        self.access_token = None
        self.expires_at = 0
        self.lock = threading.Lock()

    @property
    def configured(self):
        return bool(self.client_id and self.client_secret)

    def token(self, force=False):
        if not self.configured:
            raise ProviderError('토스 API 키가 없습니다. 화면의 토스 API 연결 설정에서 키 두 개를 입력해 주세요.')
        with self.lock:
            if not force and self.access_token and time.monotonic() < self.expires_at:
                return self.access_token
            form = urlencode({'grant_type': 'client_credentials', 'client_id': self.client_id,
                              'client_secret': self.client_secret}).encode('utf-8')
            body = self.fetch(self.BASE + '/oauth2/token', data=form,
                              headers={'Content-Type': 'application/x-www-form-urlencoded'})
            if (not isinstance(body, dict) or body.get('token_type') != 'Bearer'
                    or not isinstance(body.get('access_token'), str)
                    or not 1 <= len(body['access_token']) <= 16384
                    or any(c.isspace() for c in body['access_token'])):
                raise ProviderError('토스 인증 응답을 확인할 수 없습니다.')
            expires = positive(body.get('expires_in'))
            self.access_token = body['access_token']
            self.expires_at = time.monotonic() + max(0, expires - 60)
            return self.access_token

    def get(self, path, query):
        for attempt in range(2):
            token = self.token(force=attempt == 1)
            try:
                return self.fetch(self.BASE + path + '?' + urlencode(query),
                                  headers={'Authorization': 'Bearer ' + token})
            except ProviderError as error:
                if error.status != 401 or attempt == 1:
                    raise


def parse_toss_prices(body):
    if not isinstance(body, dict) or not isinstance(body.get('result'), list):
        raise ProviderError('토스 현재가 응답 형식이 올바르지 않습니다.')
    prices = {}
    for row in body['result']:
        if not isinstance(row, dict) or row.get('symbol') not in ('IEF', 'GLD', 'SPY'):
            raise ProviderError('예상하지 못한 종목 응답입니다.')
        if row['symbol'] in prices or row.get('currency') != 'USD':
            raise ProviderError('토스 종목 응답이 중복되거나 통화가 다릅니다.')
        prices[row['symbol']] = {'price': positive(row.get('lastPrice')), 'timestamp': row.get('timestamp')}
    return prices


def history_return(rows, time_key, close_key):
    if not isinstance(rows, list):
        return None
    completed = {}
    now = datetime.now(timezone.utc)
    for row in rows:
        if not isinstance(row, dict):
            return None
        stamp = parsed_time(row.get(time_key))
        if stamp is None:
            return None
        if stamp.date() >= now.astimezone(stamp.tzinfo).date():
            continue  # Never use an incomplete current-day bar.
        if stamp in completed:
            return None
        try:
            completed[stamp] = positive(row.get(close_key))
        except ProviderError:
            return None
    ordered = sorted(completed.items())
    if len(ordered) < 21 or (now - ordered[-1][0]).total_seconds() > 5 * 86400:
        return None
    recent = ordered[-21:]
    if (recent[-1][0] - recent[0][0]).days > 45:
        return None
    change = (recent[-1][1] / recent[0][1] - 1) * 100
    return change if math.isfinite(change) else None


def demo_market():
    # Deliberately artificial constants; these are never fallback live prices.
    prices = [95.0, 230.0, 90000000.0, 540.0]
    heats = [1.6, 11.3, 29.5, 4.2]
    return {'mode': 'demo', 'fetchedAt': datetime.now(timezone.utc).isoformat(), 'cacheSeconds': 60,
            'quotes': [{**p, 'price': price, 'timestamp': None, 'return20': heat, 'ready': False,
                        'source': '가상 예시', 'error': None}
                       for p, price, heat in zip(PRODUCTS, prices, heats)],
            'fx': {'rate': 1350.0, 'timestamp': None, 'ready': False, 'source': '가상 예시'},
            'errors': [], 'notice': '모든 가격·변동률·환율은 가상 예시입니다. 실제 현재 가격이 아닙니다.'}


class MarketService:
    def __init__(self, client):
        self.client = client
        self.cache = {}
        self.lock = threading.Lock()

    def configure(self, client, persist_path=None):
        with self.lock:
            client.token()  # Check credentials before replacing a working configuration.
            if persist_path is not None:
                save_credentials(persist_path, client.client_id, client.client_secret)
            self.client = client
            self.cache.clear()

    def snapshot(self, mode):
        if mode not in ('demo', 'live'):
            raise ValueError('시세 모드는 demo 또는 live여야 합니다.')
        with self.lock:
            if mode in self.cache and time.monotonic() - self.cache[mode][0] < 60:
                return self.cache[mode][1]
            data = demo_market() if mode == 'demo' else self._live()
            self.cache[mode] = (time.monotonic(), data)
            return data

    def cached(self, mode):
        # Analysis never makes fresh upstream calls or silently changes data mode.
        saved, data = self.cache.get(mode, (None, {}))
        if mode != 'live' or saved is None:
            return data
        recent = time.monotonic() - saved <= 300
        quotes = [{**q, 'ready': recent and q['ready']
                   and quote_ready(q['timestamp'], 900 if q['id'] == 'crypto' else 96 * 3600)}
                  for q in data['quotes']]
        return {**data, 'quotes': quotes,
                'fx': {**data['fx'], 'ready': recent and data['fx']['ready']
                       and quote_ready(data['fx']['timestamp'], 96 * 3600)}}

    def _live(self):
        data = {'mode': 'live', 'fetchedAt': datetime.now(timezone.utc).isoformat(),
                'cacheSeconds': 60, 'quotes': [], 'fx': {'rate': None, 'timestamp': None, 'ready': False},
                'errors': [], 'notice': '공급자 시각을 확인하세요. 토스 시세는 일부 미국 거래소 기준이며 체결 가능 가격과 다를 수 있습니다.'}
        prices, toss_error = {}, None
        try:
            prices = parse_toss_prices(self.client.get('/api/v1/prices', {'symbols': 'IEF,GLD,SPY'}))
        except ProviderError as error:
            toss_error = str(error)
            data['errors'].append(toss_error)
        for product in PRODUCTS:
            quote = {**product, 'price': None, 'timestamp': None, 'return20': None, 'ready': False,
                     'source': '업비트' if product['id'] == 'crypto' else '토스증권', 'error': None}
            try:
                if product['id'] == 'crypto':
                    ticker = fetch_json('https://api.upbit.com/v1/ticker?markets=KRW-BTC')
                    if not isinstance(ticker, list) or len(ticker) != 1 or ticker[0].get('market') != 'KRW-BTC':
                        raise ProviderError('업비트 현재가 응답 형식이 올바르지 않습니다.')
                    row = ticker[0]
                    quote['price'] = positive(row.get('trade_price'))
                    millis = positive(row.get('trade_timestamp'))
                    quote['timestamp'] = datetime.fromtimestamp(millis / 1000, timezone.utc).isoformat()
                    candles = fetch_json('https://api.upbit.com/v1/candles/days?market=KRW-BTC&count=40')
                    # Upbit candle_date_time_utc has no suffix but is explicitly UTC.
                    rows = [{**c, 'utc_time': str(c.get('candle_date_time_utc', '')) + '+00:00'}
                            for c in candles] if isinstance(candles, list) else []
                    quote['return20'] = history_return(rows, 'utc_time', 'trade_price')
                    max_age = 15 * 60
                else:
                    if toss_error:
                        raise ProviderError(toss_error)
                    if product['symbol'] not in prices:
                        raise ProviderError('이 종목의 시세 응답이 누락됐습니다.')
                    quote.update(prices[product['symbol']])
                    candles = self.client.get('/api/v1/candles',
                                              {'symbol': product['symbol'], 'interval': '1d', 'count': 60, 'adjusted': 'true'})
                    if not isinstance(candles, dict) or not isinstance(candles.get('result'), dict):
                        raise ProviderError('토스 일봉 응답 형식이 올바르지 않습니다.')
                    quote['return20'] = history_return(candles['result'].get('candles'), 'timestamp', 'closePrice')
                    max_age = 96 * 3600  # Conservative weekend allowance; displayed, not called realtime streaming.
                quote['ready'] = quote_ready(quote['timestamp'], max_age) and quote['return20'] is not None
                if not quote['ready']:
                    quote['error'] = '가격 시각이 오래됐거나 21개 이상의 최근 완료 일봉이 부족합니다.'
            except (ProviderError, ValueError, OverflowError, TypeError, AttributeError) as error:
                quote['error'] = str(error) if isinstance(error, ProviderError) else '시세 응답 형식을 확인할 수 없습니다.'
            data['quotes'].append(quote)
        if not toss_error:
            try:
                result = self.client.get('/api/v1/exchange-rate', {'baseCurrency': 'USD', 'quoteCurrency': 'KRW'})
                row = result.get('result') if isinstance(result, dict) else None
                if not isinstance(row, dict) or row.get('baseCurrency') != 'USD' or row.get('quoteCurrency') != 'KRW':
                    raise ProviderError('환율 응답 형식이 올바르지 않습니다.')
                data['fx'] = {'rate': positive(row.get('midRate')), 'timestamp': row.get('validFrom'),
                              'ready': quote_ready(row.get('validFrom'), 96 * 3600), 'source': '토스 매매기준율'}
            except ProviderError as error:
                data['errors'].append(str(error))
        return data
