/* Prices and conditions reviewed from the linked official sources, 2026-10-08. USD. */
(() => {
  const additions = [
    { id: 'tavily', name: 'Tavily Search', provider: 'Tavily', mark: 'search', color: 'blue', category: 'dev',
      description: 'AI 에이전트를 위한 웹 검색과 페이지 추출. 무료 크레딧으로 시작하세요.',
      tags: ['검색', '웹', 'RAG', 'AI'], auth: 'personal', free: '월간 무료 크레딧',
      quota: '1,000 크레딧 / 월', quotaDetail: 'Basic 검색은 요청당 1, Advanced 검색은 2크레딧. 매월 1,000크레딧 무료이며 카드 없이 시작할 수 있습니다.',
      condition: '검색·추출·크롤링의 크레딧 계산이 다릅니다. 무료 크레딧을 넘겨 사용하려면 유료 플랜 또는 종량제 설정이 필요합니다.',
      docs: 'https://docs.tavily.com/documentation/quickstart', source: 'https://docs.tavily.com/documentation/api-credits', issue: 'https://app.tavily.com/',
      steps: ['Tavily 계정을 만듭니다.', '대시보드에서 키를 발급합니다.', '검색 깊이와 크레딧 사용량을 확인합니다.'],
      pricing: { kind: 'usage', label: '$0.008 / 크레딧', note: '종량제 기준. Basic 검색 1,000회는 $8, 무료 할당 적용 전입니다.' }
    },
    { id: 'brave-search', name: 'Brave Search API', provider: 'Brave', mark: 'search', color: 'coral', category: 'dev',
      description: '독립 웹 인덱스를 활용하는 검색 API. 매월 무료 크레딧이 제공됩니다.',
      tags: ['검색', '뉴스', 'RAG', '웹'], auth: 'personal', free: '월간 무료 크레딧',
      quota: '$5 크레딧 / 월', quotaDetail: 'Search 상품은 1,000요청당 $5이며 매월 $5 무료 크레딧이 제공됩니다. Search만 사용하면 1,000요청에 해당합니다.',
      condition: 'Answers는 별도 요청·토큰 요금입니다. 플랜 활성화와 결제 조건을 확인하고, 무료 크레딧을 초과하면 사용량 요금이 발생할 수 있습니다.',
      docs: 'https://api-dashboard.search.brave.com/documentation/guides/authentication', source: 'https://brave.com/search/api/', issue: 'https://api-dashboard.search.brave.com/',
      steps: ['공식 대시보드에서 Search 플랜을 활성화합니다.', 'API Keys에서 키를 생성합니다.', 'X-Subscription-Token 헤더로 서버에서 호출합니다.'],
      pricing: { kind: 'usage', label: '$5 / 1,000 요청', note: 'Search 기준. 월 $5 무료 크레딧 적용 후 초과 사용량에 과금.' }
    },
    { id: 'weatherapi', name: 'WeatherAPI.com', provider: 'WeatherAPI.com', mark: 'sun', color: 'amber', category: 'weather',
      description: '현재 날씨와 3일 예보를 무료로. 더 긴 예보가 필요하면 소액 플랜으로 확장하세요.',
      tags: ['날씨', '예보', '상업 이용', 'weather'], auth: 'personal', free: '무료 요금제',
      quota: '100,000회 / 월', quotaDetail: 'Free는 월 100,000회, 3일 예보. Starter는 월 300만 회와 7일 예보를 제공합니다.',
      condition: '무료 플랜도 상업 이용이 가능합니다. 유료 14일 체험과 상시 무료 플랜을 구분하고 기능별 제공 범위를 확인하세요.',
      docs: 'https://www.weatherapi.com/docs/', source: 'https://www.weatherapi.com/pricing.aspx', issue: 'https://www.weatherapi.com/signup.aspx',
      steps: ['계정을 만들고 Free 플랜을 선택합니다.', '대시보드에서 API 키를 확인합니다.', '예보 일수와 월간 호출량을 확인합니다.'],
      pricing: { kind: 'monthly', label: '$7 / 월', monthly: 7, note: 'Starter 월 결제. 연 결제 $75는 별도 옵션이며 무료 플랜도 유지됩니다.' }
    },
    { id: 'geoapify', name: 'Geoapify', provider: 'Geoapify', mark: 'pin', color: 'green', category: 'weather',
      description: '지도, 지오코딩, 경로 탐색을 무료 일일 크레딧으로 연결하세요.',
      tags: ['지도', '좌표', '경로', '지오코딩'], auth: 'personal', free: '일일 무료 크레딧',
      quota: '3,000 크레딧 / 일', quotaDetail: 'Free는 일 3,000크레딧, 최대 초당 5요청. API와 옵션에 따라 요청당 크레딧 사용량이 다릅니다.',
      condition: '무료 상업 이용이 가능하지만 Geoapify와 원본 데이터 출처 표시가 필요합니다. 기능과 경로 길이 등의 플랜 제한을 확인하세요.',
      docs: 'https://apidocs.geoapify.com/', source: 'https://www.geoapify.com/pricing/', issue: 'https://myprojects.geoapify.com/',
      steps: ['MyProjects에서 무료 계정을 만듭니다.', '프로젝트에 키를 생성합니다.', '크레딧 계산과 출처 표시 규칙을 확인합니다.']
    },
    { id: 'unsplash', name: 'Unsplash API', provider: 'Unsplash', mark: 'palette', color: 'slate', category: 'content',
      description: '사진 검색과 이미지 메타데이터. Demo 앱으로 시작하고 운영 승인을 신청하세요.',
      tags: ['사진', '이미지', '검색', 'photo'], auth: 'personal', free: '무료 Demo 앱',
      quota: '50회 / 시간', quotaDetail: 'Demo 앱은 시간당 50회. 공식 문서의 운영 승인 후 한도는 시간당 1,000회이며 JSON API 요청에 적용됩니다.',
      condition: '사진가와 Unsplash 출처 표시, 이미지 핫링크와 다운로드 추적 등 API 가이드가 적용됩니다. 운영용 앱은 승인을 받아야 합니다.',
      docs: 'https://unsplash.com/documentation', source: 'https://unsplash.com/documentation', issue: 'https://unsplash.com/oauth/applications',
      steps: ['개발자 계정에서 New Application을 선택합니다.', '본인 앱의 Access Key를 발급합니다.', 'API 가이드를 적용하고 운영 시 Production 승인을 신청합니다.']
    },
    { id: 'newsapi', name: 'NewsAPI', provider: 'NewsAPI.org', mark: 'book', color: 'blue', category: 'content',
      description: '뉴스 기사 검색을 개발 환경에서 시험하는 무료 Developer 플랜.',
      tags: ['뉴스', '검색', '개발용', 'news'], auth: 'personal', free: '개발·테스트 무료',
      quota: '100회 / 일', quotaDetail: 'Developer는 일 100회, 기사 24시간 지연, 최근 한 달 검색. 브라우저 CORS는 localhost에 한합니다.',
      condition: '무료 플랜은 개발과 테스트용입니다. 배포한 서비스의 운영 이용에는 유료 플랜이 필요하며 기사 원문 재사용 권한도 확인해야 합니다.',
      docs: 'https://newsapi.org/docs', source: 'https://newsapi.org/pricing', issue: 'https://newsapi.org/register',
      steps: ['Developer 계정을 만듭니다.', '본인 API 키를 확인합니다.', '개발 환경에서 테스트하고 운영 전에 플랜을 변경합니다.']
    },
    { id: 'alphavantage', name: 'Alpha Vantage', provider: 'Alpha Vantage', mark: 'exchange', color: 'green', category: 'public',
      description: '주식, 환율, 경제 지표의 지원 데이터셋을 무료 키로 조회하세요.',
      tags: ['금융', '주식', '환율', '경제'], auth: 'personal', free: '무료 API 키',
      quota: '25회 / 일', quotaDetail: '표준 무료 한도는 일 25회이며 대부분의 지원 데이터셋에 적용됩니다. 일부 기능은 Premium 전용입니다.',
      condition: '실시간·15분 지연 미국 주식 데이터와 일부 API는 유료입니다. 데이터 종류별 권한과 시장 데이터 이용 조건을 확인하세요.',
      docs: 'https://www.alphavantage.co/documentation/', source: 'https://www.alphavantage.co/premium/', issue: 'https://www.alphavantage.co/support/#api-key',
      steps: ['공식 페이지에서 무료 키를 신청합니다.', '무료 지원 API 함수를 선택합니다.', '일일 한도를 관리하고 유료 데이터셋 여부를 확인합니다.']
    },
    { id: 'resend', name: 'Resend', provider: 'Resend', mark: 'arrow', color: 'slate', category: 'dev',
      description: '회원가입 확인과 알림 메일을 보내는 이메일 API의 무료 플랜.',
      tags: ['이메일', '알림', '메일', 'email'], auth: 'personal', free: '무료 요금제',
      quota: '3,000통 / 월 · 100통 / 일', quotaDetail: 'Transactional Free는 월 3,000통과 일 100통입니다. 월간 한도에 여유가 있어도 일일 한도가 적용됩니다.',
      condition: '발신 도메인 검증과 이메일 이용 정책이 적용됩니다. 마케팅 이메일 상품과 트랜잭션 이메일 플랜은 별도로 확인하세요.',
      docs: 'https://resend.com/docs/introduction', source: 'https://resend.com/pricing', issue: 'https://resend.com/api-keys',
      steps: ['계정을 만들고 발신 도메인을 검증합니다.', '최소 권한으로 API 키를 생성합니다.', '일일 발송량과 수신 동의 등 서비스 정책을 적용합니다.']
    },
    { id: 'deepl', name: 'DeepL API Free', provider: 'DeepL', mark: 'exchange', color: 'blue', category: 'ai',
      description: '텍스트 번역을 월간 무료 문자 한도로 시작하세요.',
      tags: ['번역', '언어', '한국어', 'translation'], auth: 'personal', free: '무료 요금제',
      quota: '500,000자 / 월', quotaDetail: 'API Free는 월 500,000자 번역 한도입니다. 토큰이나 단어 수가 아닌 문자 수로 계산합니다.',
      condition: '지원 국가와 가입·결제 정보 요구사항을 확인하세요. API Free와 웹 번역기 구독은 별개이며 Pro에는 기본료와 문자 사용료가 적용됩니다.',
      docs: 'https://developers.deepl.com/docs', source: 'https://developers.deepl.com/docs/resources/usage-limits', issue: 'https://www.deepl.com/pro-api',
      steps: ['API Free 가입 가능 여부를 확인합니다.', '계정의 API Keys에서 본인 키를 생성합니다.', 'Free용 API 주소와 문자 사용량을 확인합니다.']
    },
    { id: 'openrouter', name: 'OpenRouter Free', provider: 'OpenRouter', mark: 'spark', color: 'coral', category: 'ai',
      description: '한 개의 개인 키로 여러 무료 언어 모델을 탐색하세요.',
      tags: ['AI', 'LLM', '무료 모델', '라우터'], auth: 'personal', free: '무료 모델 한정',
      quota: '기본 50회 / 일', quotaDetail: 'Free 플랜의 기본 일일 한도는 50회입니다. 모델 가용성과 계정 한도는 공식 모델 목록과 /api/v1/key 응답에서 확인하세요.',
      condition: '무료 변형 또는 openrouter/free를 선택해야 합니다. 일반 유료 모델과 유료 도구를 사용하면 비용이 발생하고 무료 모델 구성은 바뀔 수 있습니다.',
      docs: 'https://openrouter.ai/docs/quickstart', source: 'https://openrouter.ai/pricing/', issue: 'https://openrouter.ai/settings/keys',
      steps: ['계정을 만들고 API 키를 발급합니다.', '공식 무료 모델 목록에서 모델을 선택합니다.', '남은 호출량과 제공자의 데이터 정책을 확인합니다.']
    },
    { id: 'opendart', name: 'OpenDART', provider: '금융감독원', mark: 'database', color: 'green', category: 'public',
      description: '국내 기업의 공시와 재무 정보를 무료 인증키로 조회하세요.',
      tags: ['한국', '공시', '재무', '기업'], auth: 'personal', free: '무료 공공 API',
      quota: '계정별 요청 제한', quotaDetail: '가이드에는 일반적으로 20,000건 이상 요청 시 제한 오류가 발생한다고 안내합니다. 실제 계정별 설정은 다를 수 있습니다.',
      condition: '공식 서비스는 원칙적으로 무료입니다. 본인 인증키와 이용약관을 적용하고, 재무 데이터의 공시 시점·정정 여부를 확인하세요.',
      docs: 'https://opendart.fss.or.kr/guide/detail.do?apiGrpCd=DS001&apiId=2019001', source: 'https://opendart.fss.or.kr/intro/terms.do', issue: 'https://opendart.fss.or.kr/uss/umt/EgovMberInsertView.do',
      steps: ['OpenDART에서 인증키를 신청합니다.', '신청 결과와 승인된 키를 확인합니다.', '공시 고유번호와 보고서 기간을 지정해 조회합니다.']
    },
    { id: 'worldbank', name: 'World Bank Indicators', provider: 'World Bank', mark: 'globe', color: 'blue', category: 'public',
      description: '국가별 인구와 경제·개발 지표를 키 없이 조회하는 공개 데이터 API.',
      tags: ['통계', '인구', '경제', '국가'], auth: 'none', free: '무료 공개 데이터',
      quota: '공식 고정 한도 미명시', quotaDetail: 'API 키나 인증이 필요 없는 v2 조회 API입니다. 공식 문서에서 이용자별 고정 호출 한도는 확인되지 않습니다.',
      condition: '지표별 원본 데이터와 라이선스 조건을 확인하고 출처를 표시하세요. 데이터 갱신 주기가 다르므로 연도와 결측값을 함께 확인하세요.',
      docs: 'https://datahelpdesk.worldbank.org/knowledgebase/articles/898581-api-basic-call-structures', source: 'https://datahelpdesk.worldbank.org/knowledgebase/articles/889392-about-the-indicators-api',
      steps: ['국가 코드와 지표 코드를 선택합니다.', 'v2 주소에 format=json을 지정합니다.', '기간·페이지 수·결측값과 데이터 출처를 확인합니다.'],
      example: 'https://api.worldbank.org/v2/country/KOR/indicator/SP.POP.TOTL?format=json&date=2023'
    },
    { id: 'deepseek-flash', name: 'DeepSeek V4.1 Flash', provider: 'DeepSeek', mark: 'bolt', color: 'blue', category: 'ai',
      description: '추론과 멀티모달 기능을 사용량에 따라 결제하는 언어 모델 API.',
      tags: ['AI', 'LLM', '종량제', '추론'], auth: 'personal', free: '유료 종량제', hasFree: false,
      quota: '충전 잔액 · 계정 한도', quotaDetail: 'deepseek-flash 모델. 캐시 미적중 기준 입력 $0.15~0.30, 출력 $0.60~1.20 / 100만 토큰입니다.',
      condition: '피크·비피크 시간에 가격이 다릅니다. 계산기는 피크·캐시 미적중 단가를 사용하며 충전 잔액에서 사용료가 차감됩니다.',
      docs: 'https://api-docs.deepseek.com/en/', source: 'https://api-docs.deepseek.com/quick_start/pricing/', issue: 'https://platform.deepseek.com/',
      steps: ['공식 플랫폼 계정을 만듭니다.', 'API 키와 사용 잔액을 준비합니다.', 'deepseek-flash 모델의 시간대·캐시 단가를 확인합니다.'],
      pricing: { kind: 'tokens', model: 'deepseek-flash', input: .30, output: 1.20, label: '입력 $0.15~0.30 · 출력 $0.60~1.20 / 1M', note: '피크: 평일 UTC 01–04시·06–10시(중국 공휴일 제외). 비피크는 절반. 캐시 할인은 계산에서 제외.' }
    },
    { id: 'ministral-3b', name: 'Ministral 3 3B', provider: 'Mistral AI', mark: 'spark', color: 'amber', category: 'ai',
      description: '작은 언어·비전 모델의 저가 종량제 API.',
      tags: ['AI', 'LLM', '비전', '종량제'], auth: 'personal', free: '유료 종량제', hasFree: false,
      quota: '계정별 제한', quotaDetail: 'Standard USD 단가: 입력·출력 각각 100만 토큰당 $0.10. 계정별 호출 제한이 적용됩니다.',
      condition: '유료 Standard 추론 기준입니다. 별도 무료 체험 할당은 포함하지 않았습니다.',
      docs: 'https://docs.mistral.ai/models/ministral-3-3b-25-12', source: 'https://docs.mistral.ai/inference/pricing', issue: 'https://console.mistral.ai/',
      steps: ['Mistral 콘솔에서 키를 발급합니다.', '결제 설정과 한도를 확인합니다.', 'ministral-3b-2512 모델을 선택합니다.'],
      pricing: { kind: 'tokens', model: 'ministral-3b-2512', input: .1, output: .1, label: '입력 $0.10 · 출력 $0.10 / 1M', note: 'Standard USD. 캐시·Batch·지역별 옵션은 제외.' }
    },
    { id: 'mistral-small', name: 'Mistral Small 4', provider: 'Mistral AI', mark: 'spark', color: 'coral', category: 'ai',
      description: '범용 언어 모델을 저가 종량제로 연결하세요.',
      tags: ['AI', 'LLM', '종량제', '범용'], auth: 'personal', free: '유료 종량제', hasFree: false,
      quota: '계정별 제한', quotaDetail: 'Standard USD 단가: 입력 $0.15, 출력 $0.60 / 100만 토큰.',
      condition: '유료 Standard 추론 기준입니다. 모델과 결제 설정을 확인하세요.',
      docs: 'https://docs.mistral.ai/models/mistral-small-4-0-26-03', source: 'https://docs.mistral.ai/inference/pricing', issue: 'https://console.mistral.ai/',
      steps: ['콘솔에서 키를 발급합니다.', '결제 설정을 확인합니다.', 'mistral-small-2603을 선택합니다.'],
      pricing: { kind: 'tokens', model: 'mistral-small-2603', input: .15, output: .60, label: '입력 $0.15 · 출력 $0.60 / 1M', note: 'Standard USD. 할인 옵션 제외.' }
    },
    { id: 'voxtral-transcribe', name: 'Voxtral Mini Transcribe 2', provider: 'Mistral AI', mark: 'play', color: 'green', category: 'ai',
      description: '녹음 파일을 텍스트로 바꾸는 분당 과금 음성 인식 API.',
      tags: ['음성', '전사', 'STT', 'AI'], auth: 'personal', free: '유료 종량제', hasFree: false,
      quota: '계정별 제한', quotaDetail: 'Standard USD 단가: 오디오 1분당 $0.003. 60분은 $0.18입니다.',
      condition: '전사용 모델입니다. 계정별 한도와 오디오 파일 제한을 확인하세요.',
      docs: 'https://docs.mistral.ai/models/voxtral-mini-transcribe-26-02', source: 'https://docs.mistral.ai/inference/pricing', issue: 'https://console.mistral.ai/',
      steps: ['콘솔에서 키를 발급합니다.', '오디오를 준비합니다.', 'voxtral-mini-2602로 전사를 요청합니다.'],
      pricing: { kind: 'minute', minute: .003, label: '$0.003 / 분', note: 'Standard USD 오디오 전사 단가.' }
    }
  ];
  API_ATLAS.apis.push(...additions);
  const gemini = API_ATLAS.apis.find(api => api.id === 'gemini');
  gemini.pricing = { kind: 'tokens', model: 'gemini-3.1-flash-lite', input: .25, output: 1.50, label: '입력 $0.25 · 출력 $1.50 / 1M', note: '3.1 Flash-Lite Standard 텍스트 기준. 오디오·검색·캐시 저장료와 할인은 제외.' };
  for (const api of API_ATLAS.apis) {
    api.checked = API_ATLAS.checked;
    api.hasFree ??= true;
    api.lowCost = !!api.pricing;
  }
  API_ATLAS.notices = [
    { name: 'Pexels', text: '공식 페이지에 신규 API 키 발급 중단이 안내되어 새로 발급 가능한 목록에서 제외했습니다.', url: 'https://www.pexels.com/api/' },
    { name: '네이버 검색 API', text: '기존 Search API의 종료·API HUB 이관 공지가 있어, 과거 무료 한도를 그대로 등록하지 않았습니다.', url: 'https://developers.naver.com/notice/article/32530' },
    { name: 'DeepSeek', text: '현재 Flash 모델과 피크·비피크 요금을 반영했습니다. 이전 모델명·과거 단가와 구분하세요.', url: 'https://api-docs.deepseek.com/quick_start/pricing/' }
  ];
})();
