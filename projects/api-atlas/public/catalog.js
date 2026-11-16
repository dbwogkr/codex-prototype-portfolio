/* Official provider documentation reviewed on 2026-10-08 (Asia/Seoul). */
globalThis.API_ATLAS = {
  checked: '2026-10-08',
  categories: [
    { id: 'ai', name: 'AI · 머신러닝', icon: 'spark' },
    { id: 'weather', name: '날씨 · 지도', icon: 'globe' },
    { id: 'public', name: '데이터 · 공공', icon: 'database' },
    { id: 'dev', name: '개발 · 도구', icon: 'code' },
    { id: 'content', name: '콘텐츠 · 교육', icon: 'book' }
  ],
  apis: [
    {
      id: 'open-meteo', name: 'Open-Meteo', provider: 'Open-Meteo', mark: 'sun', color: 'amber', category: 'weather',
      description: '전 세계 기상 예보를 키 없이. 서울의 현재 기온부터 시간별 예보까지.',
      tags: ['날씨', '기온', '예보', 'weather'], auth: 'none', free: '비상업 무료',
      quota: '10,000회 / 일', quotaDetail: '분당 600회 · 시간당 5,000회 · 일 10,000회 · 월 300,000회. 변수와 기간에 따라 한 요청이 여러 호출로 계산될 수 있습니다.',
      condition: '무료 공개 서버는 비상업용입니다. 상업 서비스는 유료 라이선스가 필요하고, 데이터 출처를 표시해야 합니다.',
      docs: 'https://open-meteo.com/en/docs', source: 'https://open-meteo.com/en/pricing',
      steps: ['공식 문서에서 좌표와 날씨 변수를 선택합니다.', '생성된 HTTPS 주소로 GET 요청합니다.', '출처를 표시하고 응답을 캐시합니다.'],
      example: 'https://api.open-meteo.com/v1/forecast?latitude=37.57&longitude=126.98&current=temperature_2m', demo: true, featured: true
    },
    {
      id: 'gemini', name: 'Gemini API', provider: 'Google AI Studio', mark: 'spark', color: 'blue', category: 'ai',
      description: '텍스트와 이미지를 이해하는 AI. 지원 모델의 무료 요금제로 시작하세요.',
      tags: ['생성형 AI', 'LLM', '멀티모달', '구글'], auth: 'personal', free: '무료 요금제',
      quota: '모델 · 계정별 상이', quotaDetail: '일부 모델에 무료 입력·출력 토큰이 제공됩니다. RPM, TPM, 일일 한도와 모델 접근 가능 여부는 AI Studio에서 확인하세요.',
      condition: '모든 모델과 기능이 무료인 것은 아닙니다. 무료 요금제의 콘텐츠는 제품 개선에 사용될 수 있으며 지역·계정 제한이 적용됩니다.',
      docs: 'https://ai.google.dev/gemini-api/docs', source: 'https://ai.google.dev/gemini-api/docs/pricing', issue: 'https://aistudio.google.com/apikey',
      steps: ['Google AI Studio에 로그인합니다.', '프로젝트를 선택하고 본인 API 키를 발급합니다.', '무료 지원 모델과 계정 한도를 확인하고 키를 서버 환경변수에 보관합니다.']
    },
    {
      id: 'github', name: 'GitHub REST API', provider: 'GitHub', mark: 'code', color: 'slate', category: 'dev',
      description: '공개 저장소, 이슈, 개발자 데이터를 가져와 나만의 개발 도구를 만드세요.',
      tags: ['저장소', '오픈소스', '개발자', 'repository'], auth: 'none', free: '무료 공개 조회',
      quota: '60회 / 시간', quotaDetail: '공개 데이터 비인증 요청은 IP당 시간당 60회. 일반적인 개인 인증 요청은 시간당 5,000회이며 검색과 보조 한도는 별도입니다.',
      condition: '키 없는 접근은 공개 조회에 한합니다. 비공개 데이터와 쓰기 작업에는 별도 권한이 필요합니다. 응답의 rate-limit 헤더를 확인하세요.',
      docs: 'https://docs.github.com/en/rest', source: 'https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api',
      steps: ['공개 조회용 REST 엔드포인트를 선택합니다.', 'Accept 헤더와 API 버전 등 공식 가이드를 확인합니다.', '응답의 남은 호출량을 확인하고 캐시합니다.'],
      example: 'https://api.github.com/repos/octocat/Hello-World', demo: true
    },
    {
      id: 'groq', name: 'Groq', provider: 'GroqCloud', mark: 'bolt', color: 'coral', category: 'ai',
      description: '빠른 언어 모델 추론과 음성 인식. 무료 플랜으로 AI 기능을 시험해 보세요.',
      tags: ['LLM', '추론', '음성', 'AI'], auth: 'personal', free: '무료 요금제',
      quota: '모델별 한도', quotaDetail: '분당·일일 요청 수, 토큰 수, 음성 길이 등에 각각 한도가 있습니다. 조직 단위로 적용되며 콘솔의 Limits 화면이 기준입니다.',
      condition: '모델에 따라 무료 한도가 다릅니다. 어느 한도든 넘으면 429 응답이 발생할 수 있으므로 재시도 간격을 적용하세요.',
      docs: 'https://console.groq.com/docs/overview', source: 'https://console.groq.com/docs/rate-limits', issue: 'https://console.groq.com/keys',
      steps: ['GroqCloud 계정을 만듭니다.', 'API Keys에서 본인 키를 생성합니다.', '모델의 무료 한도를 확인하고 서버에서 요청합니다.']
    },
    {
      id: 'nasa', name: 'NASA Open APIs', provider: 'NASA', mark: 'orbit', color: 'blue', category: 'public',
      description: '우주와 소행성 데이터를 탐색하세요. 공식 공개 데모 키로 먼저 시작할 수 있어요.',
      tags: ['우주', '소행성', '과학', 'space'], auth: 'demo', free: '공식 데모 키',
      quota: '30회 / 시간 · 50회 / 일', quotaDetail: 'DEMO_KEY는 IP당 시간당 30회, 일 50회입니다. 개인 발급 키의 기본 한도는 시간당 1,000회이며 API에 따라 다를 수 있습니다.',
      condition: 'DEMO_KEY는 NASA가 공개한 시험용 키입니다. 실제 서비스에는 개인 키를 발급하고 데이터·이미지별 이용 조건을 확인하세요.',
      docs: 'https://api.nasa.gov/', source: 'https://api.nasa.gov/assets/html/authentication.html', issue: 'https://api.nasa.gov/',
      steps: ['공식 DEMO_KEY로 예시 요청을 확인합니다.', '꾸준히 사용할 경우 NASA에서 본인 키를 신청합니다.', 'API별 데이터 이용 조건과 호출량을 확인합니다.'],
      example: 'https://api.nasa.gov/neo/rest/v1/neo/browse?api_key=DEMO_KEY', publicKey: 'DEMO_KEY'
    },
    {
      id: 'jsonplaceholder', name: 'JSONPlaceholder', provider: 'Typicode', mark: 'braces', color: 'green', category: 'dev',
      description: '게시글과 사용자 샘플 데이터. 프런트엔드 프로토타입에 바로 연결하세요.',
      tags: ['테스트', '목업', 'REST', '가짜 데이터'], auth: 'none', free: '무료 공개 API',
      quota: '공식 고정 한도 미명시', quotaDetail: '가입과 키가 필요 없는 무료 API입니다. 공식 페이지에 이용자별 고정 호출 한도는 명시되어 있지 않습니다.',
      condition: '실제 서비스 데이터가 아닌 샘플 데이터입니다. POST·PUT·DELETE의 결과는 시뮬레이션되며 영구 저장되지 않습니다.',
      docs: 'https://jsonplaceholder.typicode.com/guide/', source: 'https://jsonplaceholder.typicode.com/',
      steps: ['샘플 리소스와 경로를 선택합니다.', 'GET 요청으로 샘플 데이터를 불러옵니다.', '쓰기 응답은 테스트용이며 저장되지 않는다는 점을 확인합니다.'],
      example: 'https://jsonplaceholder.typicode.com/posts/1', demo: true
    },
    {
      id: 'cloudflare-ai', name: 'Workers AI', provider: 'Cloudflare', mark: 'cloud', color: 'amber', category: 'ai',
      description: '서버리스 AI 추론. 사용량 단위인 Neurons 기준으로 매일 무료 할당이 있어요.',
      tags: ['서버리스', 'LLM', 'AI', '추론'], auth: 'personal', free: '일일 무료 할당',
      quota: '10,000 Neurons / 일', quotaDetail: '하루 10,000 Neurons 무료. 00:00 UTC에 초기화됩니다. 토큰 수나 요청 수와 같은 단위가 아니며 모델별로 소모량이 다릅니다.',
      condition: '일부 모델에는 유료 결제 수단이 필요합니다. Free 플랜은 할당 초과 시 요청이 실패하며, Paid 플랜은 초과 사용이 과금됩니다.',
      docs: 'https://developers.cloudflare.com/workers-ai/', source: 'https://developers.cloudflare.com/workers-ai/platform/pricing/', issue: 'https://dash.cloudflare.com/',
      steps: ['Cloudflare 계정을 만듭니다.', 'Workers AI 대시보드에서 사용할 모델을 확인합니다.', 'REST API용 최소 권한 토큰과 Account ID를 준비하거나 Workers 바인딩을 사용합니다.']
    },
    {
      id: 'openweather', name: 'OpenWeather', provider: 'OpenWeather', mark: 'cloud', color: 'coral', category: 'weather',
      description: '현재 날씨와 5일 예보를 개인 키로 조회하는 무료 날씨 API.',
      tags: ['날씨', '대기오염', '예보', 'weather'], auth: 'personal', free: '무료 요금제',
      quota: '60회 / 분 · 100만 회 / 월', quotaDetail: 'Free Weather API의 현재 날씨 등 지원 제품 기준으로 분당 60회, 월 1,000,000회입니다.',
      condition: 'One Call은 별도 구독과 과금 구조를 사용합니다. 이 항목의 무료 한도는 Current Weather 등 Free Weather API에만 해당합니다.',
      docs: 'https://openweathermap.org/current', source: 'https://openweathermap.org/price', issue: 'https://home.openweathermap.org/api_keys',
      steps: ['OpenWeather 계정을 만듭니다.', 'API Keys에서 개인 키를 확인합니다.', 'Free Weather API 제품을 선택하고 해당 키로 요청합니다.']
    },
    {
      id: 'kakao-map', name: '카카오맵 API', provider: 'Kakao Developers', mark: 'pin', color: 'yellow', category: 'weather',
      description: '국내 지도와 장소 검색. 도메인을 등록한 앱 키로 지도를 연결하세요.',
      tags: ['한국', '지도', '장소', '카카오'], auth: 'personal', free: '조건부 무료 쿼터',
      quota: 'Web SDK 30만 건 / 일', quotaDetail: '지도 Web SDK 일 300,000건. 주소 변환·장소 검색 REST API는 종류별 일 100,000건. 월간 전체 API 쿼터와 추가 요금 정책도 확인하세요.',
      condition: '개발자 계정에서 첫 번째로 활성화한 카카오맵 앱에만 무료 쿼터가 제공됩니다. 추가 쿼터는 과금될 수 있습니다.',
      docs: 'https://apis.map.kakao.com/web/guide/', source: 'https://developers.kakao.com/docs/ko/getting-started/quota', issue: 'https://developers.kakao.com/',
      steps: ['Kakao Developers에서 개발자 등록 후 앱을 생성합니다.', '플랫폼 키에서 JavaScript 키와 사용할 도메인을 등록합니다.', '카카오맵 활성화·무료 쿼터 적용 조건을 확인합니다.']
    },
    {
      id: 'kma', name: '기상청 단기예보', provider: '공공데이터포털', mark: 'globe', color: 'blue', category: 'public',
      description: '국내 초단기 실황과 예보. 공공데이터포털에서 활용신청 후 무료로 사용하세요.',
      tags: ['한국', '공공데이터', '기상청', '날씨'], auth: 'personal', free: '무료 공공 API',
      quota: '개발계정 10,000건', quotaDetail: '공식 페이지에 개발계정 신청 가능 트래픽 10,000건으로 안내됩니다. 계정별 일일 허용량은 승인 내역에서 확인하고 운영계정 증설을 신청할 수 있습니다.',
      condition: '활용신청과 인증키가 필요합니다. 출처표시가 필요한 공공저작물 제1유형이며 발표 시각과 격자 좌표를 맞춰 요청해야 합니다.',
      docs: 'https://www.data.go.kr/data/15084084/openapi.do', source: 'https://www.data.go.kr/data/15084084/openapi.do', issue: 'https://www.data.go.kr/data/15084084/openapi.do',
      steps: ['공공데이터포털에 로그인하고 이 서비스의 활용신청을 합니다.', '승인 후 마이페이지에서 인증키와 허용 트래픽을 확인합니다.', '가이드의 발표일·시각·격자 좌표로 요청하고 출처를 표시합니다.']
    },
    {
      id: 'frankfurter', name: 'Frankfurter', provider: 'Frankfurter', mark: 'exchange', color: 'green', category: 'public',
      description: '중앙은행 등 공식 기관의 기준 환율. 간단한 GET 요청으로 환율을 가져오세요.',
      tags: ['환율', '금융', '통화', 'exchange'], auth: 'none', free: '무료 공개 API',
      quota: '일 · 월 쿼터 없음', quotaDetail: '일일·월간 쿼터는 없지만 남용을 막는 요청 속도 제한은 있습니다. 대량 사용에는 캐싱이나 자체 호스팅을 권장합니다.',
      condition: '상업 이용 가능한 API입니다. 환율 원본은 각 제공기관의 이용 조건을 따르며 실시간 거래용 데이터가 아닙니다.',
      docs: 'https://frankfurter.dev/', source: 'https://frankfurter.dev/',
      steps: ['v2 문서에서 기준 통화와 대상 통화를 선택합니다.', '키 없이 HTTPS 요청합니다.', '기준 환율의 날짜와 원본 제공기관 조건을 확인합니다.'],
      example: 'https://api.frankfurter.dev/v2/rate/EUR/USD', demo: true
    },
    {
      id: 'pokeapi', name: 'PokéAPI', provider: 'PokéAPI', mark: 'ball', color: 'coral', category: 'content',
      description: '포켓몬의 능력치, 타입, 기술 데이터. 학습용 프로젝트에 잘 어울려요.',
      tags: ['포켓몬', '게임', '교육', 'pokemon'], auth: 'none', free: '무료 공개 API',
      quota: '고정 호출 제한 없음', quotaDetail: '정적 호스팅 전환 후 고정 속도 제한은 제거되었지만, 공정 이용 규칙과 로컬 캐싱을 지켜야 합니다.',
      condition: 'GET 조회 전용 API입니다. 과도한 트래픽은 차단될 수 있고 포켓몬 관련 이미지·상표 권리는 별도로 확인해야 합니다.',
      docs: 'https://pokeapi.co/docs/v2', source: 'https://pokeapi.co/docs/v2',
      steps: ['v2 문서에서 리소스를 선택합니다.', '포켓몬 이름이나 ID로 GET 요청합니다.', '응답을 로컬 캐시하고 공정 이용 정책을 따릅니다.'],
      example: 'https://pokeapi.co/api/v2/pokemon/pikachu/', demo: true
    },
    {
      id: 'openlibrary', name: 'Open Library', provider: 'Internet Archive', mark: 'book', color: 'amber', category: 'content',
      description: '책, 저자, 표지 데이터를 검색해 독서 도구와 교육 프로젝트를 만드세요.',
      tags: ['책', '도서', '검색', 'library'], auth: 'none', free: '무료 공개 조회',
      quota: '기본 1회 / 초', quotaDetail: '일반 비식별 요청은 초당 1회. 앱 이름과 연락처를 User-Agent에 명시한 식별 요청은 초당 3회입니다.',
      condition: '교육·연구와 도서 검색 목적을 우선합니다. 고트래픽 상업 서비스의 데이터 백엔드나 대량 수집 용도로 사용하지 마세요.',
      docs: 'https://openlibrary.org/developers/api', source: 'https://openlibrary.org/developers/api',
      steps: ['도서 검색 등 공개 조회 API를 선택합니다.', '서버 요청에는 앱을 식별하는 User-Agent를 설정합니다.', '검색 결과를 캐시하고 대량 데이터는 공식 덤프를 이용합니다.'],
      example: 'https://openlibrary.org/search.json?q=tolkien&limit=1'
    },
    {
      id: 'trivia', name: 'Open Trivia DB', provider: 'Open Trivia Database', mark: 'question', color: 'blue', category: 'content',
      description: '다양한 주제의 퀴즈 문제를 불러와 퀴즈 게임과 학습 앱에 연결하세요.',
      tags: ['퀴즈', '교육', '게임', 'trivia'], auth: 'none', free: '무료 공개 API',
      quota: 'IP당 5초에 1회', quotaDetail: '한 IP에서 5초마다 한 번 요청할 수 있고, 한 요청에서 최대 50개 문제를 가져올 수 있습니다.',
      condition: '데이터는 CC BY-SA 4.0 라이선스를 따릅니다. 응답의 HTML 엔티티와 인코딩 설정을 확인하세요.',
      docs: 'https://opentdb.com/api_config.php', source: 'https://opentdb.com/api_config.php',
      steps: ['공식 설정 페이지에서 주제와 문제 수를 선택합니다.', '생성된 URL로 GET 요청합니다.', '5초 간격을 지키고 데이터의 라이선스를 표시합니다.'],
      example: 'https://opentdb.com/api.php?amount=1&encode=url3986'
    },
    {
      id: 'dog-ceo', name: 'Dog CEO', provider: 'Dog CEO', mark: 'paw', color: 'green', category: 'content',
      description: '견종별 강아지 사진과 무작위 이미지를 불러오는 간단한 이미지 API.',
      tags: ['이미지', '동물', '강아지', 'dog'], auth: 'none', free: '무료 공개 API',
      quota: '공식 고정 한도 미명시', quotaDetail: '무료 공개 서비스입니다. 공식 문서에서 고정 호출 한도를 확인할 수 없으므로 응답을 캐시하고 적정한 빈도로 요청하세요.',
      condition: '이미지 원본과 데이터셋별 이용 조건을 확인하세요. 고정 한도가 명시되지 않았다는 것이 무제한 사용을 보장하지는 않습니다.',
      docs: 'https://dog.ceo/dog-api/documentation/', source: 'https://dog.ceo/dog-api/about',
      steps: ['견종 목록 또는 무작위 이미지 경로를 선택합니다.', '키 없이 GET 요청합니다.', '이미지 사용 조건을 확인하고 응답을 캐시합니다.'],
      example: 'https://dog.ceo/api/breeds/image/random', demo: true
    },
    {
      id: 'artic', name: 'Art Institute API', provider: 'Art Institute of Chicago', mark: 'palette', color: 'slate', category: 'content',
      description: '시카고 미술관의 작품과 컬렉션 데이터로 새로운 전시 경험을 만드세요.',
      tags: ['미술', '작품', '컬렉션', 'art'], auth: 'none', free: '무료 공개 API',
      quota: '60회 / 분', quotaDetail: '비인증 이용자는 IP별 분당 60회로 제한됩니다. 프로젝트와 연락처를 담은 AIC-User-Agent 헤더 사용을 권장합니다.',
      condition: '작품별 저작권과 공개 도메인 여부를 확인하세요. API 데이터 접근 가능 여부와 이미지 재사용 권한은 다를 수 있습니다.',
      docs: 'https://api.artic.edu/docs/', source: 'https://api.artic.edu/docs/',
      steps: ['공식 문서에서 작품 조회 리소스를 선택합니다.', 'HTTPS 요청하고 적정한 호출 간격을 유지합니다.', '작품별 공개 도메인·저작권 정보를 확인합니다.'],
      example: 'https://api.artic.edu/api/v1/artworks?limit=1&fields=id,title', demo: true
    }
  ]
};
