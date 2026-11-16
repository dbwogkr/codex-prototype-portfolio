'use client';
import { useState, type FormEvent } from 'react';
import { categories, benefitSchema, parseMessage, type Benefit, type Category } from '../lib/benefits';
import Modal from './modal';
import { Icon } from './icons';
export type BenefitInput = Omit<Benefit, 'id' | 'createdAt' | 'updatedAt' | 'demo'>;
export default function BenefitEditor({ item, onClose, onSubmit }: { item?: Benefit; onClose: () => void; onSubmit: (item: BenefitInput, id?: string) => Promise<void> }) {
  const [mode, setMode] = useState<'form' | 'paste'>('form');
  const [paste, setPaste] = useState('');
  const [values, setValues] = useState<BenefitInput>(item || { title: '', category: 'survey', reward: '', duration: '', deadline: '', url: '', content: '', status: 'published', source: 'manual' });
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const [extracted, setExtracted] = useState(false);
  function update(field: keyof BenefitInput, value: string) { setValues(v => ({ ...v, [field]: value })); }
  async function submit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault(); if (busy) return;
    const parsed = benefitSchema.safeParse(values);
    if (!parsed.success) { setError(parsed.error.issues[0].message); return; }
    setError(''); setBusy(true);
    try { await onSubmit(parsed.data, item?.id); } catch (err) { setError((err as Error).message); setBusy(false); }
  }
  return <Modal title={item ? '혜택 수정' : '새로운 혜택 등록'} onClose={() => { if (!busy) onClose(); }} wide>
    {!item && <div className="editor-tabs"><button className={mode === 'form' ? 'active' : ''} onClick={() => setMode('form')}><Icon name="edit" size={16} />직접 입력</button><button className={mode === 'paste' ? 'active' : ''} onClick={() => setMode('paste')}><Icon name="copy" size={16} />카톡 내용 붙여넣기</button></div>}
    {mode === 'paste' ? <div className="paste-panel"><p>등록할 혜택 메시지 한 개를 붙여넣으세요.</p><label htmlFor="paste-content">메시지 내용</label><textarea id="paste-content" value={paste} onChange={e => setPaste(e.target.value)} maxLength={12000} rows={9} placeholder={'예: 소비 습관 설문 참여 이벤트\n참여 시간 3분 / 커피 쿠폰 추첨\n마감 2026-10-31\nhttps://...'} /><p className="form-hint">닉네임과 개인 대화는 제외해 주세요. 키워드로 분류·링크 등을 채우며, 내용을 확인한 후 등록합니다.</p><button className="button primary full" disabled={!paste.trim()} onClick={() => { setValues(v => ({ ...v, ...parseMessage(paste), status: 'draft' })); setExtracted(true); setMode('form'); }}><Icon name="sparkles" size={17} />내용 정리하기</button></div> : <form onSubmit={submit} className="editor-form">
      {extracted && <div className="inline-note"><Icon name="check" size={18} /><span>초안을 채웠어요. 경품 조건과 마감일을 확인해 주세요.</span></div>}
      <label>제목 <span className="required">*</span><input value={values.title} onChange={e => update('title', e.target.value)} required minLength={2} maxLength={120} placeholder="어떤 혜택인지 알려주세요" /></label>
      <div className="form-row"><label>카테고리<select value={values.category} onChange={e => update('category', e.target.value as Category)}>{categories.map(c => <option key={c.id} value={c.id}>{c.name}</option>)}</select></label><label>게시 상태<select value={values.status} onChange={e => update('status', e.target.value)}><option value="published">게시하기</option><option value="draft">검토 대기</option></select></label></div>
      <div className="form-row"><label>보상 / 가격<input value={values.reward} onChange={e => update('reward', e.target.value)} maxLength={100} placeholder="예: 커피 쿠폰 50명 추첨" /></label><label>소요 시간 / 조건<input value={values.duration} onChange={e => update('duration', e.target.value)} maxLength={50} placeholder="예: 3분, 신규 회원" /></label></div>
      <div className="form-row"><label>마감일<input type="date" value={values.deadline} onChange={e => update('deadline', e.target.value)} /><span className="form-hint">한국 시간 기준 · 없으면 상시 / 일정 미정</span></label><label>원문 / 참여 링크<input type="url" value={values.url} onChange={e => update('url', e.target.value)} maxLength={2048} placeholder="https://" /></label></div>
      <label>상세 내용<textarea value={values.content} onChange={e => update('content', e.target.value)} maxLength={12000} rows={5} placeholder="참여 방법, 경품 지급 조건, 유의사항을 적어주세요." /></label>
      {error && <p className="form-error" role="alert">{error}</p>}
      <div className="form-actions"><button type="button" className="button secondary" disabled={busy} onClick={onClose}>취소</button><button className="button primary" disabled={busy}>{busy ? '저장 중…' : values.status === 'draft' ? '초안 저장' : item ? '수정 저장' : '혜택 등록'}<Icon name="arrow" size={17} /></button></div>
    </form>}
  </Modal>;
}
