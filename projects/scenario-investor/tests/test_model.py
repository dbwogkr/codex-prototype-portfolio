import copy
import unittest

from model import ASSETS, DEFAULT_SCENARIOS, analyze, scenario_returns


def request(**changes):
    value = {
        'budget': 10000000, 'profile': 'balanced', 'horizon': 'medium',
        'lossTolerance': 15, 'focusAsset': 'crypto',
        'scenarios': copy.deepcopy(DEFAULT_SCENARIOS),
    }
    value.update(changes)
    return value


class ModelTests(unittest.TestCase):
    def test_allocation_sums_to_budget_and_respects_caps(self):
        result = analyze(request(), {})
        self.assertEqual(sum(row['weight'] for row in result['allocation']), 100)
        self.assertEqual(sum(row['amount'] for row in result['allocation']), 10000000)
        for row in result['allocation'][:-1]:
            self.assertLessEqual(row['weight'], result['caps'][row['id']])
        self.assertGreaterEqual(result['worstReturn'], -15 - 1e-8)

    def test_zero_probability_still_counts_as_stress(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for scenario in scenarios:
            scenario['probability'] = 0
            scenario['returns'] = dict.fromkeys(ASSETS, -80)
            scenario['fx'] = 0
        scenarios[0]['probability'] = 100
        scenarios[0]['returns'] = dict.fromkeys(ASSETS, 100)
        result = analyze(request(scenarios=scenarios, lossTolerance=5, analysisMode='weighted'), {})
        self.assertGreaterEqual(result['worstReturn'], -5 - 1e-8)
        self.assertLessEqual(sum(r['weight'] for r in result['allocation'][:-1]), 5)

    def test_krw_conversion_does_not_double_count_crypto(self):
        row = copy.deepcopy(DEFAULT_SCENARIOS[0])
        row['returns'] = dict.fromkeys(ASSETS, 10)
        row['fx'] = -10
        values = scenario_returns(row)
        self.assertAlmostEqual(values['stocks'], -1)
        self.assertAlmostEqual(values['crypto'], 10)

    def test_bad_inputs_fail_closed(self):
        for changes in [{'budget': -1}, {'budget': True}, {'profile': 'unknown'},
                        {'lossTolerance': float('nan')}, {'scenarios': []},
                        {'focusAsset': 'unknown'}, {'horizon': 'tomorrow'}, {'analysisMode': 'unknown'}]:
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                analyze(request(**changes), {})
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        scenarios[0]['returns']['crypto'] = float('inf')
        with self.assertRaises(ValueError):
            analyze(request(scenarios=scenarios, analysisMode='weighted'), {})

    def test_all_zero_probabilities_rejected(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for row in scenarios:
            row['probability'] = 0
        with self.assertRaises(ValueError):
            analyze(request(scenarios=scenarios, analysisMode='weighted'), {})

    def test_probability_weights_normalized(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for row in scenarios:
            row['probability'] /= 2
        result = analyze(request(scenarios=scenarios, analysisMode='weighted'), {})
        self.assertAlmostEqual(sum(row['probability'] for row in result['scenarios']), 100)

    def test_default_analysis_needs_no_probabilities_or_expected_return(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for row in scenarios:
            row.pop('probability')
        result = analyze(request(scenarios=scenarios), {})
        self.assertEqual(result['analysisMode'], 'robust')
        self.assertIsNone(result['expectedReturn'])
        self.assertIsNone(result['focus']['expectedReturn'])
        self.assertTrue(all(row['probability'] is None for row in result['scenarios']))
        self.assertAlmostEqual(result['bestReturn'], max(row['portfolioReturn'] for row in result['scenarios']))

    def test_robust_allocation_does_not_depend_on_probability_guesses(self):
        first = request()
        second = request()
        for row in first['scenarios']:
            row['probability'] = 0
        for row in second['scenarios']:
            row['probability'] = 100 if row['id'] == 'liquidity_boom' else 0
        self.assertEqual(analyze(first, {})['allocation'], analyze(second, {})['allocation'])

    def test_robust_solution_balances_opposing_cases_without_using_their_frequency(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for i, row in enumerate(scenarios):
            row['fx'] = 0
            row['returns'] = dict.fromkeys(ASSETS, 0)
            row['returns'].update({'bonds': 12 if i == 0 else -4, 'stocks': -8 if i == 0 else 20})
        result = analyze(request(scenarios=scenarios), {})
        weights = {row['id']: row['weight'] for row in result['allocation']}
        # Feasible scenario benchmarks: bonds 60% earns 7.2%; stocks 60% earns 12%.
        # On the 5% grid, 45% / 45% limits the largest missed return to 5.4 percentage points.
        self.assertEqual(weights, {'bonds': 45, 'gold': 0, 'crypto': 0, 'stocks': 45, 'cash': 10})
        self.assertAlmostEqual(result['worstRegret'], 5.4)
        self.assertAlmostEqual(result['worstReturn'], 1.8)

    def test_robust_benchmark_uses_the_same_investment_limits(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for row in scenarios:
            row['fx'] = 0
            row['returns'] = dict.fromkeys(ASSETS, 0)
            row['returns'].update({'stocks': 10, 'crypto': 200})
        result = analyze(request(scenarios=scenarios, horizon='short'), {})
        self.assertEqual(next(row['weight'] for row in result['allocation'] if row['id'] == 'stocks'), 20)
        self.assertAlmostEqual(result['worstRegret'], 0)
        self.assertTrue(all(abs(row['benchmarkReturn'] - 2) < 1e-9 for row in result['scenarios']))

    def test_weighted_mode_still_uses_explicit_probabilities(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for i, row in enumerate(scenarios):
            row['probability'] = 100 if i == 0 else 0
        result = analyze(request(scenarios=scenarios, analysisMode='weighted'), {})
        self.assertEqual(result['analysisMode'], 'weighted')
        self.assertAlmostEqual(result['expectedReturn'], result['scenarios'][0]['portfolioReturn'])
        self.assertTrue(all(row['portfolioReturn'] >= -15 - 1e-9 for row in result['scenarios']))

    def test_uniform_losses_choose_cash(self):
        scenarios = copy.deepcopy(DEFAULT_SCENARIOS)
        for row in scenarios:
            row['returns'] = dict.fromkeys(ASSETS, -20)
            row['fx'] = 0
        result = analyze(request(scenarios=scenarios), {})
        self.assertEqual(result['allocation'][-1]['weight'], 100)
        self.assertEqual(result['decision'], 'wait')

    def test_short_term_excludes_crypto_and_reserves_cash(self):
        result = analyze(request(horizon='short'), {})
        self.assertEqual(result['caps']['crypto'], 0)
        self.assertGreaterEqual(result['allocation'][-1]['weight'], 30)

    def test_heat_reduces_cap_and_adds_warning(self):
        market = {'quotes': [{'id': 'crypto', 'return20': 40}]}
        result = analyze(request(), market)
        self.assertEqual(result['caps']['crypto'], 5)
        self.assertTrue(any(w['code'] == 'heat_crypto' for w in result['warnings']))

    def test_no_prices_never_claims_purchase_readiness(self):
        result = analyze(request(), {})
        self.assertFalse(result['marketReady'])
        self.assertTrue(any(w['code'] == 'market_not_ready' for w in result['warnings']))

    def test_focus_has_concentration_and_loss_checks(self):
        result = analyze(request(focusAsset='crypto'), {})
        self.assertLess(result['focus']['worstReturn'], -15)
        self.assertTrue(result['focus']['exceedsTolerance'])


if __name__ == '__main__':
    unittest.main()
