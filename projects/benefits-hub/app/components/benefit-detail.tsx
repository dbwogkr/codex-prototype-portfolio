'use client';
import { useState } from 'react';
import { type Benefit, getCategory, deadlineLabel } from '../lib/benefits';
import Modal from './modal';
import { Icon } from './icons';
export default function BenefitDetail({ item, saved, busy, today, onClose, onSave, onEdit, onDelete }: { item: Benefit; saved: boolean; busy: boolean; today: string; onClose: () => void; onSave: () => void; onEdit: () => void; onDelete: () => Promise<void> }) {
  const category = getCategory(item.category);
  const [confirm, setConfirm] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [error, setError] = useState('');
  return <Modal title="혜택 자세히 보기" onClose={() => { if (!deleting) onClose(); }}>
    <span className={`badge ${category.color}`}><Icon name={category.icon} size={15} />{category.name}</span>
    <h3 className="detail-title">{item.title}</h3>
    {item.demo && <p className="demo-notice">화면 구성을 위한 예시입니다. 실제 진행 중인 혜택이 아닙니다.</p>}
    <dl className="detail-facts"><div><dt>{item.category === 'deal' ? '가격 / 혜택' : '보상 / 혜택'}</dt><dd>{item.reward || '내용 확인'}</dd></div><div><dt>마감일</dt><dd>{item.deadline || '일정 미정'} <span className="small">{item.deadline && `(${deadlineLabel(item.deadline, today)})`}</span></dd></div><div><dt>시간 / 조건</dt><dd>{item.duration || '내용 확인'}</dd></div></dl>
    <h4 className="detail-subtitle">참여 안내</h4><p className="detail-content">{item.content || '등록된 상세 내용이 없습니다. 원문에서 참여 조건을 확인해 주세요.'}</p>
    {item.category === 'ipo' && <p className="form-hint">일정 확인용 정보입니다. 청약 조건은 해당 증권사 공지에서 확인하세요.</p>}
    <div className="detail-actions"><button className={`button secondary ${saved ? 'saved' : ''}`} onClick={onSave} disabled={busy} aria-pressed={saved}><Icon name="bookmark" size={17} />{saved ? '저장됨' : '저장하기'}</button>{item.url ? <a className="button primary" href={item.url} target="_blank" rel="noopener noreferrer">원문 확인<Icon name="external" size={18} /></a> : <span className="no-link">{item.demo ? '예시에는 참여 링크가 없어요' : '등록된 링크가 없어요'}</span>}</div>
    {!item.demo && <div className="detail-manage"><button className="text-button" onClick={onEdit}><Icon name="edit" size={15} />수정</button><button className="text-button danger" onClick={() => setConfirm(true)}><Icon name="delete" size={15} />삭제</button></div>}
    {confirm && <div className="delete-confirm"><p>이 혜택을 삭제할까요? 삭제 후 복구할 수 없습니다.</p><div className="button-row"><button className="button secondary" disabled={deleting} onClick={() => setConfirm(false)}>취소</button><button className="button danger-fill" disabled={deleting} onClick={async () => { setDeleting(true); try { await onDelete(); } catch (err) { setError((err as Error).message); setDeleting(false); } }}>{deleting ? '삭제 중…' : '삭제하기'}</button></div></div>}
    {error && <p className="form-error" role="alert">{error}</p>}
  </Modal>;
}
