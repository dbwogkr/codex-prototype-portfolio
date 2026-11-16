import unittest
import time
import tempfile
from pathlib import Path
from unittest.mock import patch
from datetime import datetime, timedelta, timezone

from providers import MarketService, ProviderError, TossClient, parse_toss_prices, history_return, positive, quote_ready, validate_credentials, save_credentials


class ProviderTests(unittest.TestCase):
    def test_credentials_cannot_inject_env_lines(self):
        for secret in ['first\nTOSS_CLIENT_ID=injected', 'secret with spaces', 'short', None, 'bad\"quote']:
            with self.subTest(secret=secret), self.assertRaises(ValueError):
                validate_credentials('example-client-id', secret)
        self.assertEqual(validate_credentials('  example-client-id  ', ' example-secret '),
                         ('example-client-id', 'example-secret'))

    def test_optional_save_preserves_other_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / '.env'
            path.write_text('# local settings\nOTHER_SETTING=keep\nTOSS_CLIENT_ID=old-id\n', encoding='utf-8')
            save_credentials(path, 'example-client-id', 'example-secret')
            content = path.read_text(encoding='utf-8')
            self.assertIn('OTHER_SETTING=keep', content)
            self.assertIn('TOSS_CLIENT_ID=example-client-id', content)
            self.assertEqual(content.count('TOSS_CLIENT_ID='), 1)
            self.assertEqual(len(list(Path(directory).iterdir())), 1)

    def test_official_price_result_and_decimal_fields(self):
        rows = parse_toss_prices({'result': [
            {'symbol': 'SPY', 'lastPrice': '540.30', 'currency': 'USD', 'timestamp': None}]})
        self.assertEqual(rows['SPY']['price'], 540.3)
        self.assertIsNone(rows['SPY']['timestamp'])
        self.assertFalse(quote_ready(None, 96 * 3600))

    def test_wrong_currency_and_duplicate_fail(self):
        with self.assertRaises(ProviderError):
            parse_toss_prices({'result': [{'symbol': 'SPY', 'lastPrice': '100', 'currency': 'KRW'}]})
        with self.assertRaises(ProviderError):
            parse_toss_prices({'result': [
                {'symbol': 'SPY', 'lastPrice': '100', 'currency': 'USD'},
                {'symbol': 'SPY', 'lastPrice': '101', 'currency': 'USD'}]})

    def test_bad_price_never_becomes_zero(self):
        for value in ['NaN', 'Infinity', '-1', '0', True, None]:
            with self.subTest(value=value), self.assertRaises(ProviderError):
                positive(value)

    def test_history_uses_completed_days_sorted_and_20_intervals(self):
        today = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
        rows = [{'timestamp': (today - timedelta(days=i)).isoformat(), 'closePrice': str(121 - i)}
                for i in range(22)]
        rows[0]['closePrice'] = '99999'  # incomplete day must not influence heat.
        heat = history_return(rows, 'timestamp', 'closePrice')
        self.assertAlmostEqual(heat, 20)
        self.assertAlmostEqual(history_return(list(reversed(rows)), 'timestamp', 'closePrice'), 20)

    def test_insufficient_and_stale_history_is_unknown(self):
        self.assertIsNone(history_return([], 'timestamp', 'closePrice'))
        now = datetime.now(timezone.utc)
        rows = [{'timestamp': (now - timedelta(days=100 + i)).isoformat(), 'closePrice': '100'}
                for i in range(21)]
        self.assertIsNone(history_return(rows, 'timestamp', 'closePrice'))

    def test_overflowing_history_is_unknown(self):
        today = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
        rows = [{'timestamp': (today - timedelta(days=i + 1)).isoformat(), 'closePrice': '100'}
                for i in range(21)]
        rows[0]['closePrice'] = '1e308'
        rows[-1]['closePrice'] = '1e-308'
        self.assertIsNone(history_return(rows, 'timestamp', 'closePrice'))

    def test_stale_future_and_naive_quote_timestamps_are_not_ready(self):
        now = datetime.now(timezone.utc)
        self.assertFalse(quote_ready((now - timedelta(days=10)).isoformat(), 96 * 3600))
        self.assertFalse(quote_ready((now + timedelta(days=1)).isoformat(), 96 * 3600))
        self.assertFalse(quote_ready('2026-01-01', 96 * 3600))
        self.assertTrue(quote_ready(now.isoformat(), 96 * 3600))

    def test_token_reused_and_form_auth_used(self):
        calls = []

        def fake(url, data=None, headers=None):
            calls.append((url, data, headers))
            if url.endswith('/oauth2/token'):
                return {'access_token': 'test-token', 'token_type': 'Bearer', 'expires_in': 3600}
            return {'result': []}

        client = TossClient('example-id', 'example-secret', fetch=fake)
        client.get('/api/v1/prices', {'symbols': 'SPY'})
        client.get('/api/v1/prices', {'symbols': 'GLD'})
        self.assertEqual(sum(c[0].endswith('/oauth2/token') for c in calls), 1)
        self.assertIn(b'grant_type=client_credentials', calls[0][1])
        self.assertEqual(calls[1][2]['Authorization'], 'Bearer test-token')

    def test_401_refresh_only_once(self):
        token_calls = []

        def fake(url, data=None, headers=None):
            if url.endswith('/oauth2/token'):
                token_calls.append(url)
                return {'access_token': 'test-token', 'token_type': 'Bearer', 'expires_in': 3600}
            raise ProviderError('인증 실패', status=401)

        client = TossClient('example-id', 'example-secret', fetch=fake)
        with self.assertRaises(ProviderError):
            client.get('/api/v1/prices', {'symbols': 'SPY'})
        self.assertEqual(len(token_calls), 2)

    def test_old_snapshot_cannot_keep_ready_flag(self):
        service = MarketService(TossClient('', ''))
        now = datetime.now(timezone.utc).isoformat()
        service.cache['live'] = (time.monotonic() - 301, {
            'mode': 'live', 'quotes': [{'id': 'crypto', 'ready': True, 'timestamp': now}],
            'fx': {'ready': True, 'timestamp': now}})
        snapshot = service.cached('live')
        self.assertFalse(snapshot['quotes'][0]['ready'])
        self.assertFalse(snapshot['fx']['ready'])

    def test_live_failure_never_falls_back_to_demo(self):
        service = MarketService(TossClient('', ''))
        with patch('providers.fetch_json', side_effect=ProviderError('connection failed')):
            snapshot = service.snapshot('live')
        self.assertEqual(snapshot['mode'], 'live')
        self.assertTrue(all(row['price'] is None for row in snapshot['quotes']))
        self.assertIsNone(snapshot['fx']['rate'])


if __name__ == '__main__':
    unittest.main()
