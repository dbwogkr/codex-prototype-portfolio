'use client';
import { useCallback, useEffect, useMemo, useState } from 'react';
import { categories, demoBenefits, daysLeft, deadlineLabel, getCategory, koreaDate, type Benefit, type Category } from '../lib/benefits';
import { Icon, Clover } from './icons';
import BenefitCard from './benefit-card';
import BenefitEditor, { type BenefitInput } from './benefit-editor';
import BenefitDetail from './benefit-detail';
import ConnectionGuide from './connection-guide';

type View = 'explore' | 'saved' | 'manage';
async function mutation(payload: unknown) {
  const res = await fetch('/api/benefits', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
  const result = await res.json() as { error?: string };
  if (!res.ok) throw new Error(result.error || '요청을 처리하지 못했습니다.');
}
export default function BenefitBoard({ signedIn, initialDate }: { signedIn: boolean; initialDate: string }) {
  const [today, setToday] = useState(initialDate);
  const [items, setItems] = useState<Benefit[]>([]);
  const [saved, setSaved] = useState<string[]>([]);
  const [loading, setLoading] = useState(signedIn);
  const [error, setError] = useState('');
  const [view, setView] = useState<View>('explore');
  const [category, setCategory] = useState<Category | 'all'>('all');
  const [query, setQuery] = useState('');
  const [sort, setSort] = useState('newest');
  const [endingOnly, setEndingOnly] = useState(false);
  const [hideExpired, setHideExpired] = useState(true);
  const [includeDemo, setIncludeDemo] = useState(true);
  const [selected, setSelected] = useState<Benefit | null>(null);
  const [editor, setEditor] = useState<Benefit | 'new' | null>(null);
  const [guide, setGuide] = useState(false);
  const [busyIds, setBusyIds] = useState<string[]>([]);
  const [notice, setNotice] = useState('');
  const [draftOnly, setDraftOnly] = useState(false);

  const refresh = useCallback(async () => {
    if (!signedIn) return;
    try {
      const res = await fetch('/api/benefits', { cache: 'no-store' });
      const data = await res.json() as { error?: string; items: Benefit[]; saved: string[] };
      if (!res.ok) throw new Error(data.error || '불러오지 못했습니다.');
      setItems(data.items); setSaved(data.saved); setError('');
    } catch (err) { setError((err as Error).message); }
    finally { setLoading(false); }
  }, [signedIn]);
  useEffect(() => { void refresh(); const timer = setInterval(() => { setToday(koreaDate()); if (!document.hidden) void refresh(); }, 30000); return () => clearInterval(timer); }, [refresh]);
  useEffect(() => { if (!notice) return; const timer = setTimeout(() => setNotice(''), 4000); return () => clearTimeout(timer); }, [notice]);
  const demos = useMemo(() => demoBenefits(today), [today]);
  const all = useMemo(() => [...items, ...(includeDemo && view !== 'manage' ? demos : [])], [items, includeDemo, view, demos]);
  const publicItems = all.filter(p => p.status === 'published');
  const visible = all.filter(p => {
    const left = daysLeft(p.deadline, today);
    return (view === 'manage' || p.status === 'published') && (view !== 'saved' || saved.includes(p.id)) && (!draftOnly || view !== 'manage' || p.status === 'draft') && (category === 'all' || p.category === category) && (!hideExpired || left === null || left >= 0) && (!endingOnly || (left !== null && left >= 0 && left <= 1)) && `${p.title} ${p.reward} ${p.content} ${getCategory(p.category).name}`.toLowerCase().includes(query.toLowerCase().trim());
  }).sort((a, b) => sort === 'deadline' ? (daysLeft(a.deadline, today) ?? Infinity) - (daysLeft(b.deadline, today) ?? Infinity) : b.createdAt - a.createdAt);
  const ending = publicItems.filter(p => { const d = daysLeft(p.deadline, today); return d !== null && d >= 0; }).sort((a, b) => (daysLeft(a.deadline, today) ?? 0) - (daysLeft(b.deadline, today) ?? 0)).slice(0, 3);
  const activeCount = publicItems.filter(p => (daysLeft(p.deadline, today) ?? 0) >= 0).length;
  const draftCount = items.filter(p => p.status === 'draft').length;
  const switchView = (v: View) => { setView(v); setCategory('all'); setEndingOnly(false); setDraftOnly(false); setQuery(''); window.scrollTo({ top: 0, behavior: 'instant' }); };
  const register = () => { if (!signedIn) { setNotice('로그인하면 혜택을 등록할 수 있어요.'); return; } setEditor('new'); };
  async function toggleSave(item: Benefit) {
    if (!signedIn) { setNotice('로그인하면 저장한 혜택이 계정에 보관돼요.'); return; }
    if (busyIds.includes(item.id)) return;
    const value = !saved.includes(item.id); setBusyIds(b => [...b, item.id]);
    try { await mutation({ action: 'bookmark', id: item.id, saved: value }); setSaved(s => value ? [...new Set([...s, item.id])] : s.filter(id => id !== item.id)); setNotice(value ? '저장한 혜택에 담았어요.' : '저장을 해제했어요.'); }
    catch (err) { setNotice((err as Error).message); } finally { setBusyIds(b => b.filter(id => id !== item.id)); }
  }
  async function saveItem(item: BenefitInput, id?: string) { await mutation({ action: id ? 'update' : 'create', item, id }); await refresh(); setEditor(null); setNotice(item.status === 'draft' ? '검토 대기에 저장했어요.' : '혜택을 등록했어요.'); if (item.status === 'draft') switchView('manage'); }
  const reset = () => { setCategory('all'); setQuery(''); setEndingOnly(false); setHideExpired(false); setDraftOnly(false); };
  const dateLabel = new Intl.DateTimeFormat('ko-KR', { month: 'long', day: 'numeric', weekday: 'long', timeZone: 'Asia/Seoul' }).format(new Date(today));

  return <>
    <a href="#benefits" className="skip-link">혜택 목록으로 건너뛰기</a>
    <header className="site-header"><div className="header-inner"><button className="brand" onClick={() => switchView('explore')} aria-label="혜택모아 홈"><span className="brand-mark"><Clover /></span>혜택모아<span className="beta">BETA</span></button><nav className="primary-nav" aria-label="주 메뉴"><button className={view === 'explore' ? 'active' : ''} onClick={() => switchView('explore')}>둘러보기</button><button className={view === 'saved' ? 'active' : ''} onClick={() => switchView('saved')}>저장한 혜택{saved.length > 0 && <span className="nav-count">{saved.length}</span>}</button><button className={view === 'manage' ? 'active' : ''} onClick={() => switchView('manage')}>관리{draftCount > 0 && <span className="nav-count">{draftCount}</span>}</button></nav><div className="header-actions"><button className="icon-button connection-button" onClick={() => setGuide(true)} aria-label="카톡 연결 안내"><Icon name="phone" /></button>{signedIn ? <button className="button primary register-top" onClick={register}><Icon name="plus" size={17} /><span>혜택 등록</span></button> : <a className="button primary" href="/signin-with-chatgpt?return_to=%2F" target="_top">로그인</a>}</div></div></header>
    <main className="page-shell">
      <div className="page-meta"><span>나를 위한 작은 이득</span><span>{dateLabel}</span></div>
      {view === 'explore' && <div className="overview-grid">
        <section className="hero" aria-label="혜택모아 소개">
          <div className="hero-copy"><span className="eyebrow">오늘도 하나씩, 차곡차곡</span><h1>놓치기 아까운 혜택,<br />한곳에 모았어요</h1><p>설문부터 핫딜까지, 내게 필요한 혜택만 쏙.</p><a className="hero-link" href="#benefits">진행 중인 혜택 <strong>{activeCount}개</strong><Icon name="chevron" size={18} /></a></div>
          <div className="hero-gift" aria-hidden="true"><div className="gift-orbit"/><span className="gift-box"><Icon name="gift" size={66} /></span><span className="gift-coin">P</span><span className="gift-spark">✦</span></div>
        </section>
        <section className="quick-save"><div className="quick-save-heading"><span>내가 모은 혜택</span><span className="save-symbol"><Icon name="bookmark" size={25} /></span></div><h2>{saved.length}<span>개</span></h2><p>마음에 드는 혜택을 저장해 보세요.</p><button className="button primary" onClick={() => switchView('saved')}>저장한 혜택 보기<Icon name="chevron" size={17} /></button></section>
      </div>}
      {view !== 'explore' && <section className="view-intro"><span className="eyebrow">{view === 'saved' ? '필요할 때 바로 꺼내보세요' : '새로운 혜택을 차곡차곡'}</span><h1>{view === 'saved' ? '내가 모은 혜택' : '내 혜택 관리'}</h1><p>{view === 'saved' ? '마음에 드는 혜택은 여기에서 다시 만나요.' : '등록한 정보를 수정하고, 게시 전 초안을 확인하세요.'}</p></section>}
      <section className="category-grid" aria-label="혜택 카테고리">{categories.map(c => <button key={c.id} className={`category-tile ${category === c.id ? 'selected' : ''}`} aria-pressed={category === c.id} onClick={() => setCategory(category === c.id ? 'all' : c.id)}><span className={`category-icon ${c.color}`}><Icon name={c.icon} size={24} /></span><span><strong>{c.name}</strong><small>{c.description}</small></span><Icon name="chevron" size={15} /></button>)}</section>
      <div className="content-layout"><section id="benefits" className="benefits-section"><div className="section-heading"><div><h2>{view === 'saved' ? '저장한 혜택' : view === 'manage' ? '내가 등록한 혜택' : '오늘의 혜택'}<span>{visible.length}</span></h2><p>{view === 'manage' ? '등록한 내용은 언제든 수정할 수 있어요.' : '취향에 맞게 고르고, 마음에 들면 저장하세요.'}</p></div><label className="sort-select"><span className="sr-only">정렬</span><select value={sort} onChange={e => setSort(e.target.value)}><option value="newest">최신 등록순</option><option value="deadline">마감 임박순</option></select></label></div>
        <div className="filter-bar"><div className="category-tabs" aria-label="카테고리 필터"><button className={category === 'all' ? 'active' : ''} aria-pressed={category === 'all'} onClick={() => setCategory('all')}>전체</button>{categories.map(c => <button key={c.id} className={category === c.id ? 'active' : ''} aria-pressed={category === c.id} onClick={() => setCategory(c.id)}>{c.short}</button>)}</div><div className="search-box"><Icon name="search" size={18} /><input aria-label="혜택 검색" type="search" value={query} onChange={e => setQuery(e.target.value)} placeholder="어떤 혜택을 찾으세요?" /></div></div>
        <div className="filter-options"><div className="option-group"><button className={`filter-pill ${endingOnly ? 'on' : ''}`} aria-pressed={endingOnly} onClick={() => setEndingOnly(!endingOnly)}><Icon name="clock" size={14} />마감 임박</button><label className="checkbox-label"><input type="checkbox" checked={hideExpired} onChange={e => setHideExpired(e.target.checked)} />마감 제외</label>{view === 'manage' && <label className="checkbox-label"><input type="checkbox" checked={draftOnly} onChange={e => setDraftOnly(e.target.checked)} />검토 대기만</label>}</div>{view !== 'manage' && <label className="checkbox-label demo-toggle"><input type="checkbox" checked={includeDemo} onChange={e => setIncludeDemo(e.target.checked)} />예시 보기</label>}</div>
        {!signedIn && <div className="inline-note"><Icon name="bookmark" size={18} /><span><a href="/signin-with-chatgpt?return_to=%2F" target="_top">로그인</a>하면 혜택을 등록하고 여러 기기에서 저장 목록을 볼 수 있어요.</span></div>}
        {error && <div className="error-banner" role="alert"><span>{error}</span><button className="text-button" onClick={() => { setLoading(true); void refresh(); }}><Icon name="refresh" size={15} />다시 시도</button></div>}
        {loading ? <div className="benefit-grid" aria-busy="true" aria-label="혜택 불러오는 중">{[1, 2, 3, 4, 5, 6].map(n => <div className="skeleton-card" key={n}><i /><i /><i /></div>)}</div> : visible.length ? <div className="benefit-grid">{visible.map(p => <BenefitCard key={p.id} item={p} saved={saved.includes(p.id)} busy={busyIds.includes(p.id)} today={today} onOpen={() => setSelected(p)} onSave={() => void toggleSave(p)} />)}</div> : <div className="empty-state"><span><Icon name={view === 'saved' ? 'bookmark' : 'inbox'} size={30} /></span><h3>{view === 'saved' ? '아직 담아둔 혜택이 없어요' : view === 'manage' && !items.length ? '첫 번째 혜택을 등록해 보세요' : '조건에 맞는 혜택이 없어요'}</h3><p>{view === 'saved' ? '마음에 드는 혜택의 책갈피를 눌러보세요.' : '새 혜택을 등록하거나 검색 조건을 바꿔보세요.'}</p><button className="button secondary" onClick={view === 'saved' ? () => switchView('explore') : view === 'manage' && !items.length ? register : reset}>{view === 'saved' ? '혜택 둘러보기' : view === 'manage' && !items.length ? '혜택 등록' : '필터 초기화'}</button></div>}
        {includeDemo && view !== 'manage' && <p className="sample-footnote"><Icon name="help" size={14} />‘예시 혜택’은 화면 미리보기용이며 실제 행사·가격·청약 정보가 아닙니다.</p>}
      </section><aside className="right-rail"><section className="deadline-panel"><div className="rail-heading"><h2><Icon name="clock" size={18} />놓치기 전에</h2><span>마감 체크</span></div><p className="rail-subtitle">마감이 가까운 혜택부터 확인하세요.</p>{ending.length ? <div className="deadline-list">{ending.map((p, i) => <button key={p.id} onClick={() => setSelected(p)}><span className={`deadline-number ${i === 0 ? 'first' : ''}`}>{String(i + 1).padStart(2, '0')}</span><span><small>{p.demo ? '예시 · ' : ''}{deadlineLabel(p.deadline, today)}</small><strong>{p.title}</strong></span><Icon name="chevron" size={14} /></button>)}</div> : <p className="rail-empty">다가오는 마감 일정이 없어요.</p>}<button className="text-button rail-more" onClick={() => { setView('explore'); setSort('deadline'); setCategory('all'); setQuery(''); setEndingOnly(true); }}>마감 임박 혜택 보기<Icon name="arrow" size={15} /></button></section>
        <section className="collection-panel"><span className="collection-symbol"><Icon name="bookmark" size={26} /></span><h2>좋은 혜택은<br />미리 담아두세요</h2><p>발견했을 때 저장하면<br />필요할 때 바로 찾을 수 있어요.</p><button className="text-button" onClick={() => switchView('saved')}>내 저장 목록 보기<Icon name="chevron" size={17} /></button></section>
        <section className="connection-panel"><div><Icon name="phone" size={21} /><strong>카톡 연결 준비</strong><span className="connection-dot" /></div><p>지금은 직접 등록으로 시작해요.<br />안드로이드 자동 수집은 연결 전입니다.</p><button className="text-button" onClick={() => setGuide(true)}>연결 방법 알아보기<Icon name="external" size={14} /></button></section>
        <p className="rail-summary">게시된 혜택 {publicItems.length}개 · 진행 중 {activeCount}개{includeDemo && view !== 'manage' ? ' (예시 포함)' : ''}</p>
      </aside></div>
      <section className="bottom-invite"><div><span className="invite-icon"><Icon name="plus" size={24} /></span><div><h2>발견한 혜택이 있나요?</h2><p>카톡 내용을 붙여넣어 간편하게 등록해 보세요.</p></div></div><button className="button secondary" onClick={register}>새 혜택 등록<Icon name="arrow" size={17} /></button></section>
      <footer className="site-footer"><span className="footer-brand"><Clover />혜택모아</span><p>작은 이득을 모으는 나만의 공간.</p><span>혜택 조건은 원문에서 확인해 주세요.</span></footer>
    </main>
    <nav className="mobile-nav" aria-label="모바일 주 메뉴"><button aria-current={view === 'explore' ? 'page' : undefined} onClick={() => switchView('explore')}><Icon name="grid" size={23} /><span>혜택</span></button><button aria-current={view === 'saved' ? 'page' : undefined} onClick={() => switchView('saved')}><Icon name="bookmark" size={23} /><span>저장</span></button><button aria-current={view === 'manage' ? 'page' : undefined} onClick={() => switchView('manage')}><Icon name="filter" size={23} /><span>관리</span></button><button onClick={register}><Icon name="plus" size={23} /><span>등록</span></button></nav>
    {notice && <div role="status" className="toast"><Icon name="check" size={17} />{notice}</div>}
    {editor && <BenefitEditor item={editor === 'new' ? undefined : editor} onClose={() => setEditor(null)} onSubmit={saveItem} />}
    {selected && <BenefitDetail item={selected} saved={saved.includes(selected.id)} busy={busyIds.includes(selected.id)} today={today} onClose={() => setSelected(null)} onSave={() => void toggleSave(selected)} onEdit={() => { setEditor(selected); setSelected(null); }} onDelete={async () => { await mutation({ action: 'delete', id: selected.id }); setSelected(null); await refresh(); setNotice('혜택을 삭제했어요.'); }} />}
    {guide && <ConnectionGuide onClose={() => setGuide(false)} onPaste={() => { setGuide(false); register(); }} />}
  </>;
}
