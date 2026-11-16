(() => {
  const checked = '2026-10-08';
  const plans = API_ATLAS.apis.filter(api => ['tokens','minute'].includes(api.pricing?.kind)).map(api => ({
    id: api.id, name: api.id === 'gemini' ? 'Gemini 3.1 Flash-Lite' : api.name, provider: api.provider, family: api.pricing.kind === 'tokens' ? 'ai' : 'audio',
    ...api.pricing, source: api.source, checked,
    note: api.pricing.note + (api.pricing.kind === 'tokens' ? ' 무료 토큰 할당은 모델·계정별이므로 차감하지 않습니다.' : ' 무료 체험과 할당은 차감하지 않습니다.')
  }));
  const gemini = 'https://ai.google.dev/gemini-api/docs/pricing';
  const mistral = 'https://docs.mistral.ai/inference/pricing';
  const tavily = 'https://docs.tavily.com/documentation/api-credits';
  const weather = 'https://www.weatherapi.com/pricing.aspx';
  const resend = 'https://resend.com/pricing';
  const news = 'https://newsapi.org/pricing';
  plans.push(
    {id:'gemini-38',name:'Gemini 3.8 Flash',provider:'Google',family:'ai',kind:'tokens',model:'gemini-3.8-flash',input:.75,output:3.75,label:'입력 $0.75 · 출력 $3.75 / 1M',note:'Standard 텍스트. 2026.12.31까지의 단가이며 이후 재확인이 필요합니다. 무료 할당·검색 도구·할인 제외.',validUntil:'2026-12-31',source:gemini},
    {id:'gemini-35',name:'Gemini 3.5 Flash',provider:'Google',family:'ai',kind:'tokens',model:'gemini-3.5-flash',input:1.5,output:9,label:'입력 $1.50 · 출력 $9 / 1M',note:'Standard 텍스트. 출력에는 생각 토큰이 포함됩니다. 무료 할당·검색 도구·할인 제외.',source:gemini},
    {id:'mistral-large-3',name:'Mistral Large 3',provider:'Mistral AI',family:'ai',kind:'tokens',input:.5,output:1.5,label:'입력 $0.50 · 출력 $1.50 / 1M',note:'Standard USD 단가. 캐시·Batch·Priority 할인과 지역 옵션 제외.',source:mistral},
    {id:'mistral-medium-35',name:'Mistral Medium 3.5',provider:'Mistral AI',family:'ai',kind:'tokens',input:1.5,output:7.5,label:'입력 $1.50 · 출력 $7.50 / 1M',note:'Standard USD 단가. 캐시·Batch·Priority 할인과 지역 옵션 제외.',source:mistral},
    {id:'brave-search-plan',name:'Brave Search · Search',provider:'Brave',family:'search',kind:'requests',rate:.005,credit:5,label:'$5 / 1,000 요청',note:'매월 $5 무료 크레딧. Search 요금이며 Answers는 별도입니다.',source:'https://brave.com/search/api/'},
    {id:'brave-answers-plan',name:'Brave Search · Answers',provider:'Brave',family:'search',kind:'hybrid',rate:.004,input:5,output:5,label:'$4 / 1,000 요청 + 입력·출력 각 $5 / 1M',note:'요청료와 토큰 사용료를 더합니다. Answers 무료 크레딧 적용 여부를 별도로 확인해야 하므로 차감하지 않습니다.',source:'https://brave.com/search/api/'},
    {id:'tavily-payg',name:'Tavily · Pay as you go',provider:'Tavily',family:'search',kind:'requests',rate:.008,allowance:1000,credits:true,label:'$0.008 / 크레딧',note:'Basic 검색 1, Advanced 검색 2크레딧. 매월 무료 1,000크레딧 이후 종량제 사용 가정.',source:tavily},
    ...[
      ['free','Researcher',0,1000],['project','Project',30,4000],['bootstrap','Bootstrap',100,15000],['startup','Startup',220,38000],['growth','Growth',500,100000]
    ].map(([id,name,monthly,capacity])=>({id:'tavily-'+id,name:'Tavily · '+name,provider:'Tavily',family:'search',kind:'monthly',monthly,capacity,quantity:'requests',credits:true,label:`$${monthly} / 월 · ${capacity.toLocaleString('en-US')} 크레딧`,note:'Basic 1 · Advanced 2크레딧/검색. 이 비교는 포함 한도까지의 월정액입니다. 한도 초과 시 PAYG 플랜의 별도 비용을 확인하세요.',source:tavily})),
    ...[
      ['free','Free',0,100000],['starter','Starter',7,3000000],['pro','Pro+',25,5000000],['business','Business',65,10000000]
    ].map(([id,name,monthly,capacity])=>({id:'weather-'+id,name:'WeatherAPI · '+name,provider:'WeatherAPI.com',family:'weather',kind:'monthly',monthly,capacity,quantity:'requests',label:`$${monthly} / 월 · ${capacity.toLocaleString('en-US')} 요청`,note:'월 결제 기준. 예보·과거 데이터 등 기능은 플랜별로 다릅니다. 연 결제 할인과 14일 체험은 제외.',source:weather})),
    {id:'weather-enterprise',name:'WeatherAPI · Enterprise',provider:'WeatherAPI.com',family:'weather',kind:'quote',label:'별도 견적',note:'맞춤 호출량과 기능에 따라 공식 견적을 요청하세요.',source:weather},
    {id:'resend-free',name:'Resend · Free',provider:'Resend',family:'email',kind:'monthly',monthly:0,capacity:3000,quantity:'emails',label:'$0 / 월 · 3,000통',note:'Transactional 기준. 일 100통 제한도 별도로 적용됩니다. 월 합계만으로 일일 한도 충족을 보장하지 않습니다.',source:resend},
    {id:'resend-pro',name:'Resend · Pro',provider:'Resend',family:'email',kind:'monthly',monthly:20,capacity:50000,quantity:'emails',overage:{rate:.9,unit:1000,ceil:true},label:'$20 / 월 · 50,000통 + 초과 $0.90 / 1,000통',note:'Transactional 초과 사용을 켠 경우를 가정합니다. 추가 1,000통 묶음 단위로 올림 과금. 도메인·IP·SSO 부가 요금 제외.',source:resend},
    {id:'resend-scale',name:'Resend · Scale',provider:'Resend',family:'email',kind:'monthly',monthly:90,capacity:100000,quantity:'emails',overage:{rate:.9,unit:1000,ceil:true},label:'$90 / 월 · 100,000통 + 초과 $0.90 / 1,000통',note:'Transactional 초과 사용을 켠 경우를 가정합니다. 추가 1,000통 묶음 단위로 올림 과금. 부가 요금 제외.',source:resend},
    {id:'resend-enterprise',name:'Resend · Enterprise',provider:'Resend',family:'email',kind:'quote',label:'별도 견적',note:'계약별 월간 사용량과 지원 범위를 확인하세요.',source:resend},
    {id:'news-business',name:'NewsAPI · Business',provider:'NewsAPI.org',family:'news',kind:'monthly',monthly:449,capacity:250000,quantity:'requests',overage:{rate:.0018,unit:1},label:'$449 / 월 · 250,000요청 + 초과 $0.0018 / 요청',note:'월 결제와 초과 사용 허용을 가정합니다. 개발용 무료 플랜은 운영 환경에 사용할 수 없습니다.',source:news},
    {id:'news-advanced',name:'NewsAPI · Advanced',provider:'NewsAPI.org',family:'news',kind:'monthly',monthly:1749,capacity:2000000,quantity:'requests',overage:{rate:.0009,unit:1},label:'$1,749 / 월 · 2,000,000요청 + 초과 $0.0009 / 요청',note:'월 결제와 초과 사용 허용을 가정합니다. 연 결제 할인은 제외.',source:news},
    {id:'news-enterprise',name:'NewsAPI · Enterprise',provider:'NewsAPI.org',family:'news',kind:'quote',label:'별도 견적',note:'맞춤 데이터와 지원 범위에 따른 계약 요금입니다.',source:news}
  );
  for (const plan of plans) plan.checked = checked;
  API_ATLAS.costPlans = plans;
})();
