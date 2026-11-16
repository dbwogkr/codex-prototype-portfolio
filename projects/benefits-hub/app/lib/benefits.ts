import { z } from 'zod';
export const categories = [
  { id: 'survey', name: '경품있는 설문', short: '설문', icon: 'clipboard', color: 'blue', description: '의견을 나누고 경품까지' },
  { id: 'ipo', name: '공모주', short: '공모주', icon: 'chart', color: 'violet', description: '청약 일정을 한눈에' },
  { id: 'apptech', name: '앱테크', short: '앱테크', icon: 'coins', color: 'green', description: '차곡차곡 쌓이는 포인트' },
  { id: 'event', name: '앱이벤트', short: '앱이벤트', icon: 'gift', color: 'orange', description: '앱 속 놓치기 아까운 기회' },
  { id: 'deal', name: '핫딜', short: '핫딜', icon: 'tag', color: 'pink', description: '필요한 것을 좋은 가격에' },
] as const;
export type Category = typeof categories[number]['id'];
export type Benefit = {
  id: string; title: string; category: Category; reward: string; duration: string;
  deadline: string; url: string; content: string; status: 'published' | 'draft';
  source: 'manual' | 'paste'; createdAt: number; updatedAt: number; demo?: boolean;
};
export const benefitSchema = z.object({
  title: z.string().trim().min(2, '제목을 2자 이상 입력해 주세요.').max(120),
  category: z.enum(['survey', 'ipo', 'apptech', 'event', 'deal']),
  reward: z.string().trim().max(100).default(''),
  duration: z.string().trim().max(50).default(''),
  deadline: z.string().refine(v => !v || (/^\d{4}-\d{2}-\d{2}$/.test(v) && !Number.isNaN(Date.parse(v)) && new Date(v).toISOString().slice(0, 10) === v), '마감일을 확인해 주세요.').default(''),
  url: z.string().trim().max(2048).refine(v => {
    if (!v) return true;
    try { const u = new URL(v); return ['http:', 'https:'].includes(u.protocol) && !u.username && !u.password; } catch { return false; }
  }, 'http 또는 https로 시작하는 링크를 입력해 주세요.').default(''),
  content: z.string().trim().max(12000).default(''),
  status: z.enum(['published', 'draft']),
  source: z.enum(['manual', 'paste']).default('manual'),
});
export function koreaDate(now = new Date()) { return new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' }).format(now); }
export function daysLeft(deadline: string, today = koreaDate()) {
  if (!deadline) return null;
  return Math.round((Date.parse(deadline) - Date.parse(today)) / 86400000);
}
export function deadlineLabel(deadline: string, today?: string) {
  const days = daysLeft(deadline, today);
  return days === null ? '상시 / 일정 미정' : days < 0 ? '마감' : days === 0 ? '오늘 마감' : `D-${days}`;
}
export function getCategory(id: string) { return categories.find(c => c.id === id) || categories[0]; }
export function normalizeUrl(value: string) {
  if (!value) return '';
  const url = new URL(value); url.hash = '';
  for (const key of [...url.searchParams.keys()]) if (/^(utm_|fbclid$|gclid$)/i.test(key)) url.searchParams.delete(key);
  url.searchParams.sort(); return url.toString().replace(/\/$/, '');
}
export function parseMessage(text: string) {
  const url = text.match(/https?:\/\/[^\s<>]+/)?.[0]?.replace(/[)\]}>.,!?]+$/, '') || '';
  const lines = text.split('\n').map(s => s.trim()).filter(Boolean);
  const category: Category = /공모주|청약|상장/.test(text) ? 'ipo' : /설문|리서치|조사 참여/.test(text) ? 'survey' : /핫딜|할인|최저가|무료배송/.test(text) ? 'deal' : /출석|만보기|포인트 적립|앱테크/.test(text) ? 'apptech' : 'event';
  const reward = text.match(/(?:\d[\d,]*\s*(?:원|포인트|P)|기프티콘|커피 쿠폰)/i)?.[0] || '';
  const duration = text.match(/\d+\s*분/)?.[0] || '';
  const deadline = text.match(/(?:마감|까지)[^\n\d]*(\d{4}-\d{2}-\d{2})/)?.[1] || text.match(/(\d{4}-\d{2}-\d{2})[^\n]*(?:마감|까지)/)?.[1] || '';
  return { title: (lines.find(s => !s.startsWith('http')) || '').slice(0, 120), category, reward, duration, deadline, url, content: text.slice(0, 12000), source: 'paste' as const };
}
export function demoBenefits(today: string): Benefit[] {
  const date = (offset: number) => new Date(Date.parse(today) + offset * 86400000).toISOString().slice(0, 10);
  const examples: [Category, string, string, string, number | null, string][] = [
    ['survey', '나의 작은 소비 습관, 3분 설문', '커피 쿠폰 추첨', '3분', 0, '일상 속 소비 습관에 관한 설문입니다. 참여자 중 추첨으로 커피 쿠폰을 제공하는 형태의 예시입니다.'],
    ['apptech', '하루 한 번 출석하고 포인트 모으기', '최대 100P', '1분', null, '매일 출석하고 포인트를 적립하는 앱테크 게시물 예시입니다. 실제 적립 조건은 원문에서 확인하도록 구성했습니다.'],
    ['deal', '책상 위 작은 여유, 무선 미니 가습기', '19,900원', '무료배송', 2, '상품 가격과 배송 조건을 함께 기록하는 핫딜 예시입니다. 표시 가격은 화면 구성을 위한 가상 정보입니다.'],
    ['event', '가을맞이 룰렛, 오늘의 행운을 돌려요', '랜덤 포인트', '1분', 1, '앱에서 룰렛에 참여하는 이벤트 형식의 예시입니다. 참여 제한과 유효 기간을 상세 내용에 기록할 수 있습니다.'],
    ['ipo', '모아테크 공모주 청약 일정', '청약 일정 확인', '일정 예시', 3, '모아테크는 화면 설명을 위한 가상의 기업입니다. 실제 청약 정보나 투자 추천이 아닙니다. 증권사, 청약 기간, 환불일 등을 기록할 수 있습니다.'],
    ['survey', '새로운 간식 취향을 알려주세요', '편의점 쿠폰 추첨', '5분', 4, '간식 선호도와 새로운 맛에 대한 설문 예시입니다. 경품 제공 방식은 추첨 또는 전원 지급으로 구분해 기재할 수 있습니다.'],
    ['deal', '매일 쓰는 생필품, 알뜰하게 장보기', '묶음 할인', '배송비 확인', 1, '생필품 할인 정보를 정리한 예시입니다. 옵션별 가격과 쿠폰 적용 조건을 원문과 비교해 보세요.'],
    ['apptech', '가볍게 걷고 차곡차곡 포인트 쌓기', '걸음 수 포인트', '매일', null, '걷기 활동을 포인트로 연결하는 앱테크 예시입니다. 적립 기준과 사용 조건을 메모할 수 있습니다.'],
    ['event', '처음 만나는 앱, 웰컴 쿠폰 챙기기', '신규 가입 쿠폰', '2분', 6, '신규 가입자 대상 이벤트 예시입니다. 기존 회원 참여 가능 여부, 지급 시점, 쿠폰 유효 기간을 확인해 등록하세요.'],
  ];
  return examples.map(([category, title, reward, duration, offset, content], i) => ({ id: `demo-${i + 1}`, category, title, reward, duration, deadline: offset === null ? '' : date(offset), content, url: '', demo: true, status: 'published', source: 'manual', createdAt: Date.parse(today) - i * 1800000, updatedAt: Date.parse(today) }));
}
