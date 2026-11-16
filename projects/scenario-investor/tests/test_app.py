import copy
import json
import tempfile
import threading
import unittest
from pathlib import Path
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from app import make_server
from model import DEFAULT_SCENARIOS
from providers import MarketService, ProviderError, TossClient


class AppTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = make_server(0, MarketService(TossClient('', '')))
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
        cls.url = 'http://127.0.0.1:' + str(cls.server.server_address[1])

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join()

    def test_bootstrap_only_exposes_boolean_configuration(self):
        with urlopen(self.url + '/api/bootstrap') as response:
            body = json.load(response)
        self.assertFalse(body['tossConfigured'])
        self.assertNotIn('clientSecret', body)
        self.assertNotIn('access_token', body)

    def test_demo_to_analysis_round_trip(self):
        with urlopen(self.url + '/api/market?mode=demo') as response:
            self.assertEqual(json.load(response)['mode'], 'demo')
        body = {'mode': 'demo', 'budget': 10000000, 'profile': 'balanced', 'horizon': 'medium',
                'lossTolerance': 15, 'focusAsset': 'crypto', 'scenarios': copy.deepcopy(DEFAULT_SCENARIOS)}
        request = Request(self.url + '/api/analysis', data=json.dumps(body).encode(),
                          headers={'Content-Type': 'application/json'})
        with urlopen(request) as response:
            result = json.load(response)
        self.assertEqual(sum(row['weight'] for row in result['allocation']), 100)
        self.assertFalse(result['marketReady'])

    def test_secrets_and_path_traversal_not_served(self):
        for path in ['/.env', '/../app.py', '/app.py', '/tests/test_model.py']:
            with self.subTest(path=path), self.assertRaises(HTTPError) as raised:
                urlopen(self.url + path)
            self.assertEqual(raised.exception.code, 404)

    def test_cross_origin_and_host_rejected(self):
        for headers in [{'Origin': 'https://foreign.example'}, {'Host': 'foreign.example'}]:
            request = Request(self.url + '/api/bootstrap', headers=headers)
            with self.assertRaises(HTTPError) as raised:
                urlopen(request)
            self.assertEqual(raised.exception.code, 403)

    def test_invalid_json_uses_consistent_error(self):
        request = Request(self.url + '/api/analysis', data=b'{', headers={'Content-Type': 'application/json'})
        with self.assertRaises(HTTPError) as raised:
            urlopen(request)
        self.assertEqual(raised.exception.code, 400)
        self.assertEqual(json.load(raised.exception)['error']['code'], 'invalid_input')


class CredentialTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.path = Path(self.directory.name) / '.env'
        self.service = MarketService(TossClient('', ''))
        self.server = make_server(0, self.service, self.path)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.url = 'http://127.0.0.1:' + str(self.server.server_address[1])
        with urlopen(self.url + '/api/bootstrap') as response:
            self.setup_token = json.load(response)['setupToken']
        self.payload = {'clientId': 'dummy-client-id', 'clientSecret': 'dummy-secret-value', 'persist': False}

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
        self.directory.cleanup()

    def submit(self, payload=None, headers=None):
        request = Request(self.url + '/api/credentials',
                          data=json.dumps(self.payload if payload is None else payload).encode(),
                          headers={'Content-Type': 'application/json', 'Origin': self.url,
                                   'X-Setup-Token': self.setup_token, **(headers or {})})
        try:
            response = urlopen(request)
        except HTTPError as error:
            response = error
        with response:
            return response.code, json.load(response)

    def test_requires_origin_and_setup_capability(self):
        with patch.object(TossClient, 'token') as token:
            for headers in ({'Origin': ''}, {'Origin': 'https://foreign.example'},
                            {'X-Setup-Token': ''}, {'X-Setup-Token': 'incorrect'}):
                with self.subTest(headers=headers):
                    self.assertEqual(self.submit(headers=headers)[0], 403)
            token.assert_not_called()

    def test_verified_keys_stay_in_memory_by_default(self):
        with patch.object(TossClient, 'token', return_value='dummy-access-token') as token, \
                patch('providers.save_credentials') as save:
            status, body = self.submit()
            token.assert_called_once()
            save.assert_not_called()
        self.assertEqual(status, 200)
        self.assertEqual(body, {'tossConfigured': True, 'persisted': False})
        self.assertFalse(self.path.exists())
        with urlopen(self.url + '/api/bootstrap') as response:
            bootstrap = json.load(response)
        self.assertTrue(bootstrap['tossConfigured'])
        for secret in (*self.payload.values(), 'dummy-access-token'):
            if isinstance(secret, str):
                self.assertNotIn(secret, json.dumps([body, bootstrap]))

    def test_authentication_failure_is_redacted_and_preserves_configuration(self):
        original = self.service.client
        with patch.object(TossClient, 'token', side_effect=ProviderError('dummy-secret-value upstream text', 401)):
            status, body = self.submit()
        self.assertEqual(status, 401)
        self.assertNotIn('dummy-secret-value', json.dumps(body))
        self.assertIs(self.service.client, original)
        self.assertFalse(self.path.exists())

    def test_persistence_requires_explicit_choice(self):
        with patch.object(TossClient, 'token', return_value='dummy-access-token'):
            status, body = self.submit({**self.payload, 'persist': True})
        self.assertEqual(status, 200)
        self.assertTrue(body['persisted'])
        self.assertIn('TOSS_CLIENT_ID=dummy-client-id', self.path.read_text(encoding='utf-8'))
        self.assertEqual(list(Path(self.directory.name).iterdir()), [self.path])

    def test_invalid_input_does_not_reach_provider(self):
        with patch.object(TossClient, 'token') as token:
            for payload in ([], {**self.payload, 'persist': 'true'},
                            {**self.payload, 'clientSecret': 'dummy\nINJECTED=value'}):
                with self.subTest(payload=payload):
                    status, body = self.submit(payload)
                    self.assertEqual(status, 400)
                    self.assertNotIn('INJECTED', json.dumps(body))
            token.assert_not_called()

    def test_save_failure_does_not_expose_secrets_or_replace_client(self):
        original = self.service.client
        with patch.object(TossClient, 'token', return_value='dummy-access-token'), \
                patch('providers.save_credentials', side_effect=OSError('dummy-secret-value')):
            status, body = self.submit({**self.payload, 'persist': True})
        self.assertEqual(status, 500)
        self.assertEqual(body['error']['code'], 'save_failed')
        self.assertNotIn('dummy-secret-value', json.dumps(body))
        self.assertIs(self.service.client, original)

    def test_repeated_connection_attempts_are_limited(self):
        with patch.object(TossClient, 'token', side_effect=ProviderError('denied', 401)) as token:
            for _ in range(10):
                self.assertEqual(self.submit()[0], 401)
            self.assertEqual(self.submit()[0], 429)
            self.assertEqual(token.call_count, 10)


if __name__ == '__main__':
    unittest.main()
