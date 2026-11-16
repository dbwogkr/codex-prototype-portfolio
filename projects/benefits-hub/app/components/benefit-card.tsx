import { type Benefit, getCategory, deadlineLabel, daysLeft } from '../lib/benefits';
import { Icon } from './icons';
export default function BenefitCard({ item, saved, busy, today, onOpen, onSave }: { item: Benefit; saved: boolean; busy: boolean; today: string; onOpen: () => void; onSave: () => void }) {
  const category = getCategory(item.category);
  const days = daysLeft(item.deadline, today);
  return <article className={`benefit-card ${days !== null && days < 0 ? 'expired' : ''}`}>
    <button className="card-main" onClick={onOpen}>
      <span className={`benefit-symbol ${category.color}`}><Icon name={category.icon} size={26} /></span>
      <span className="card-copy"><span className="card-label">{category.name}<span>·</span>{item.demo ? '예시 혜택' : item.status === 'draft' ? '검토 대기' : '등록된 혜택'}</span><h3>{item.title}</h3><strong className="card-reward">{item.reward || '혜택 상세 확인'}</strong><span className="card-bottom"><span className={days !== null && days >= 0 && days <= 1 ? 'deadline urgent' : 'deadline'}>{deadlineLabel(item.deadline, today)}</span><span>{item.duration || '조건 확인'}</span></span></span>
    </button>
    <button className={`icon-button bookmark-button ${saved ? 'is-saved' : ''}`} aria-label={`${item.title} ${saved ? '저장 해제' : '저장'}`} aria-pressed={saved} disabled={busy} onClick={onSave}><Icon name="bookmark" size={21} /></button>
  </article>;
}
