"""Transparent scenario analysis. Returns are editable assumptions, not forecasts."""
import math

ASSETS = ('bonds', 'gold', 'crypto', 'stocks')
NAMES = {'bonds': '채권', 'gold': '금', 'crypto': '코인', 'stocks': '주식', 'cash': '원화 현금 대기'}
DEFAULT_SCENARIOS = [
    {'id': 'soft_landing', 'title': '물가 안정 · 완만한 성장', 'tag': '연착륙',
     'description': '물가가 둔화하고 금리가 내려가지만 기업 실적은 유지되는 경우.',
     'watch': '물가 둔화, 실업률 안정, 기업 이익 유지', 'probability': 35,
     'returns': {'bonds': 6, 'gold': 3, 'crypto': 18, 'stocks': 12}, 'fx': -3},
    {'id': 'recession', 'title': '경기 침체 · 금리 인하', 'tag': '경기 둔화',
     'description': '수요와 기업 이익이 줄고 금리 인하가 뒤따르는 경우.',
     'watch': '고용 악화, 소비 둔화, 이익 전망 하향', 'probability': 20,
     'returns': {'bonds': 12, 'gold': 8, 'crypto': -35, 'stocks': -22}, 'fx': 6},
    {'id': 'inflation', 'title': '물가 재상승 · 고금리 지속', 'tag': '인플레이션',
     'description': '물가가 다시 오르면서 금리 인하가 지연되거나 금리가 오르는 경우.',
     'watch': '물가 재상승, 장기금리 상승, 원자재 가격 상승', 'probability': 15,
     'returns': {'bonds': -8, 'gold': 10, 'crypto': -15, 'stocks': -10}, 'fx': 4},
    {'id': 'liquidity_boom', 'title': '유동성 확대 · 위험자산 강세', 'tag': '완화 국면',
     'description': '자금 공급이 늘고 투자 심리가 회복되는 경우.',
     'watch': '금융 여건 완화, 신용 스프레드 축소', 'probability': 15,
     'returns': {'bonds': 3, 'gold': 4, 'crypto': 40, 'stocks': 22}, 'fx': -4},
    {'id': 'liquidity_crisis', 'title': '유동성 위기 · 동반 매도', 'tag': '스트레스',
     'description': '현금 확보를 위한 매도가 겹쳐 금과 채권도 함께 하락하는 경우.',
     'watch': '신용 스프레드 급등, 자금 조달 경색', 'probability': 10,
     'returns': {'bonds': -6, 'gold': -10, 'crypto': -55, 'stocks': -32}, 'fx': 10},
    {'id': 'growth', 'title': '성장 가속 · 금리 상승', 'tag': '성장 회복',
     'description': '기업 이익이 예상보다 늘지만 장기금리도 함께 오르는 경우.',
     'watch': '이익 전망 상향, 생산성 개선, 장기금리 상승', 'probability': 5,
     'returns': {'bonds': -3, 'gold': -4, 'crypto': 15, 'stocks': 18}, 'fx': -2},
]
POLICIES = {
    'conservative': {'caps': [60, 30, 0, 30], 'downside': 0.45, 'name': '보수형'},
    'balanced': {'caps': [60, 40, 10, 60], 'downside': 0.2, 'name': '중립형'},
    'aggressive': {'caps': [60, 40, 20, 60], 'downside': 0.1, 'name': '공격형'},
}
HEAT_THRESHOLDS = {'bonds': 3, 'gold': 10, 'crypto': 25, 'stocks': 10}


def number(value, label, minimum, maximum):
    if isinstance(value, bool) or not isinstance(value, (float, int)):
        raise ValueError(f'{label}: 숫자를 입력해 주세요.')
    if not math.isfinite(value) or not minimum <= value <= maximum:
        raise ValueError(f'{label}: {minimum}~{maximum} 범위로 입력해 주세요.')
    return value


def validate(payload):
    if not isinstance(payload, dict):
        raise ValueError('분석 입력은 객체여야 합니다.')
    budget = number(payload.get('budget'), '투자 금액', 1, 1000000000000)
    if int(budget) != budget:
        raise ValueError('투자 금액은 원 단위 정수로 입력해 주세요.')
    profile = payload.get('profile')
    horizon = payload.get('horizon')
    focus = payload.get('focusAsset')
    if profile not in POLICIES or horizon not in ('short', 'medium', 'long') or focus not in ASSETS:
        raise ValueError('투자 성향·기간·집중 자산 선택을 확인해 주세요.')
    tolerance = number(payload.get('lossTolerance'), '허용 손실', 1, 50)
    analysis_mode = payload.get('analysisMode', 'robust')
    if analysis_mode not in ('robust', 'weighted'):
        raise ValueError('분석 방식을 확인해 주세요.')
    rows = payload.get('scenarios')
    if not isinstance(rows, list) or len(rows) != len(DEFAULT_SCENARIOS):
        raise ValueError('여섯 시나리오를 모두 입력해 주세요.')
    by_id = {}
    for row in rows:
        if not isinstance(row, dict) or row.get('id') not in {s['id'] for s in DEFAULT_SCENARIOS}:
            raise ValueError('알 수 없는 시나리오입니다.')
        if row['id'] in by_id:
            raise ValueError('중복된 시나리오입니다.')
        by_id[row['id']] = row
    scenarios = []
    for default in DEFAULT_SCENARIOS:
        row = by_id[default['id']]
        returns = row.get('returns')
        if not isinstance(returns, dict) or set(returns) != set(ASSETS):
            raise ValueError('각 시나리오의 네 자산 수익률이 필요합니다.')
        scenarios.append({**default,
                          'probability': number(row.get('probability'), '확률', 0, 100)
                          if analysis_mode == 'weighted' else None,
                          'returns': {a: number(returns[a], f'{NAMES[a]} 수익률', -95, 200) for a in ASSETS},
                          'fx': number(row.get('fx'), '원/달러 변화', -50, 50)})
    total = None
    if analysis_mode == 'weighted':
        total = sum(s['probability'] for s in scenarios)
        if total <= 0:
            raise ValueError('한 가지 이상의 시나리오에 확률을 넣어 주세요.')
        for row in scenarios:
            row['probability'] = row['probability'] / total * 100
    return int(budget), profile, horizon, focus, tolerance, scenarios, total, analysis_mode


def scenario_returns(row):
    return {a: ((1 + row['returns'][a] / 100) * (1 + row['fx'] / 100) - 1) * 100
            if a != 'crypto' else row['returns'][a] for a in ASSETS}


def analyze(payload, market):
    budget, profile, horizon, focus, tolerance, scenarios, raw_total, analysis_mode = validate(payload)
    policy = POLICIES[profile]
    caps = dict(zip(ASSETS, policy['caps']))
    reserve = {'short': 30, 'medium': 10, 'long': 5}[horizon]
    if horizon == 'short':
        for a, cap in zip(ASSETS, [35, 20, 0, 20]):
            caps[a] = min(caps[a], cap)
    warnings = []
    quotes = {q['id']: q for q in market.get('quotes', [])}
    for asset in ASSETS:
        quote = quotes.get(asset, {})
        heat = quote.get('return20')
        if heat is not None and heat >= HEAT_THRESHOLDS[asset]:
            caps[asset] = int(caps[asset] / 10) * 5
            warnings.append({'code': f'heat_{asset}', 'title': f'{NAMES[asset]} 급등 추격 점검',
                             'message': f'최근 20개 완료 일봉 수익률 {heat:+.1f}%가 점검 기준 '
                                        f'{HEAT_THRESHOLDS[asset]}% 이상입니다. 비중 한도를 {caps[asset]}%로 낮췄습니다. '
                                        '급등은 하락 예측 신호가 아닙니다.'})
    values = [scenario_returns(s) for s in scenarios]
    probs = [s['probability'] / 100 for s in scenarios] if analysis_mode == 'weighted' else None
    best_by_scenario = [0.0] * len(scenarios)
    candidates = []
    # Small exhaustive search: 5% increments, no leverage, cash is the remainder.
    for b in range(0, caps['bonds'] + 1, 5):
        for g in range(0, caps['gold'] + 1, 5):
            for c in range(0, caps['crypto'] + 1, 5):
                for s in range(0, min(caps['stocks'], 100 - reserve - b - g - c) + 1, 5):
                    weights = [b, g, c, s]
                    outcomes = [sum(w * row[a] / 100 for w, a in zip(weights, ASSETS)) for row in values]
                    worst = min(outcomes)
                    if worst < -tolerance - 1e-9:
                        continue
                    candidates.append((weights, outcomes, worst))
                    # The benchmark must satisfy exactly the same caps, cash floor and stress limits.
                    best_by_scenario = [max(benchmark, ret) for benchmark, ret in zip(best_by_scenario, outcomes)]
    best_score, best = -math.inf, None
    for weights, outcomes, worst in candidates:
        expected = sum(p * r for p, r in zip(probs, outcomes)) if probs is not None else None
        regret = max(benchmark - ret for benchmark, ret in zip(best_by_scenario, outcomes))
        if analysis_mode == 'robust':
            score = -regret - policy['downside'] * max(0, -worst)
        else:
            score = expected - policy['downside'] * max(0, -worst) - 0.08 * regret
        if score > best_score + 1e-9:
            best_score = score
            best = (weights, outcomes, expected, worst, regret)
    weights, outcomes, expected, worst, regret = best  # All-cash is always feasible.
    allocation = [{'id': a, 'name': NAMES[a], 'weight': w, 'amount': budget * w // 100}
                  for a, w in zip(ASSETS, weights)]
    allocation.append({'id': 'cash', 'name': NAMES['cash'], 'weight': 100 - sum(weights),
                       'amount': budget - sum(r['amount'] for r in allocation)})
    ready = (market.get('mode') == 'live' and market.get('fx', {}).get('ready') is True
             and all(quotes.get(a, {}).get('ready') is True
                     and quotes.get(a, {}).get('return20') is not None for a in ASSETS))
    if not ready:
        warnings.insert(0, {'code': 'market_not_ready', 'title': '매수 판단 보류 · 가정 분석',
                            'message': '데모 또는 미완료 시세 점검 상태입니다. 배분은 시나리오 가정 비교용입니다. '
                                       '네 자산의 최근 가격·완료 일봉·환율을 확인한 뒤 다시 판단하세요.'})
    if raw_total is not None and abs(raw_total - 100) > 0.001:
        warnings.append({'code': 'normalized', 'title': '확률 합계를 100%로 환산',
                         'message': f'입력 합계 {raw_total:g}%를 상대 비율로 사용했습니다.'})
    focus_returns = [row[focus] for row in values]
    focus_expected = sum(p * r for p, r in zip(probs, focus_returns)) if probs is not None else None
    focus_worst = min(focus_returns)
    if focus_worst < -tolerance:
        warnings.append({'code': 'focus_loss', 'title': f'{NAMES[focus]} 집중 투자 점검',
                         'message': f'이 자산에 전액을 넣으면 제시된 경우 중 {focus_worst:.1f}% 손실이 납니다. '
                                    f'설정한 허용 손실 {tolerance:g}%를 넘습니다.'})
    if focus_expected is not None and focus_expected < 0:
        warnings.append({'code': 'focus_expectation', 'title': '선택한 가정과 투자 방향 충돌',
                         'message': f'현재 확률·수익률 가정에서 {NAMES[focus]}의 가중 평균 손익은 '
                                    f'{focus_expected:+.1f}%입니다.'})
    ranked = sorted([{'id': a, 'name': NAMES[a],
                      'expectedReturn': sum(p * row[a] for p, row in zip(probs, values)) if probs is not None else None,
                      'bestReturn': max(row[a] for row in values),
                      'worstReturn': min(row[a] for row in values), 'cap': caps[a]} for a in ASSETS],
                    key=lambda row: row['expectedReturn'] if probs is not None else row['worstReturn'], reverse=True)
    return {'modelVersion': '1.1', 'analysisMode': analysis_mode, 'allocation': allocation, 'caps': caps,
            'expectedReturn': expected, 'bestReturn': max(outcomes), 'worstReturn': worst, 'worstRegret': regret,
            'scenarios': [{**row, 'krwReturns': values[i], 'portfolioReturn': outcomes[i],
                           'benchmarkReturn': best_by_scenario[i], 'regret': best_by_scenario[i] - outcomes[i],
                           'profit': round(budget * outcomes[i] / 100)} for i, row in enumerate(scenarios)],
            'ranking': ranked, 'warnings': warnings, 'marketReady': ready,
            'decision': 'wait' if sum(weights) == 0 else 'diversify',
            'focus': {'id': focus, 'name': NAMES[focus], 'expectedReturn': focus_expected, 'bestReturn': max(focus_returns),
                      'worstReturn': focus_worst, 'exceedsTolerance': focus_worst < -tolerance},
            'policy': {'name': policy['name'], 'cashFloor': reserve, 'downsidePenalty': policy['downside'],
                       'regretPenalty': 1.0 if analysis_mode == 'robust' else 0.08, 'step': 5}, 'budget': budget}
