import Modal from './modal';
import { Icon } from './icons';
export default function ConnectionGuide({ onClose, onPaste }: { onClose: () => void; onPaste: () => void }) {
  return <Modal title="카톡에서 혜택모아로" onClose={onClose}>
    <div className="connection-header"><span className="category-icon green"><Icon name="phone" size={28} /></span><div><h3>안드로이드 자동 수집</h3><span className="status-label">아직 연결되지 않음</span></div></div>
    <p className="guide-intro">지금은 메시지를 직접 붙여넣어 등록할 수 있어요. 자동 수집에는 안드로이드 알림을 전달하는 별도 앱 연결이 필요합니다.</p>
    <ol className="connection-steps"><li><span>1</span><div><strong>카톡 메시지 복사</strong><p>공유 가능한 혜택 정보 한 개를 복사하세요.</p></div></li><li><span>2</span><div><strong>내용 붙여넣고 확인</strong><p>분류·링크·보상 초안을 확인하고 마감일을 입력하세요.</p></div></li><li><span>3</span><div><strong>혜택 보드에 등록</strong><p>바로 게시하거나 검토 대기로 저장할 수 있어요.</p></div></li></ol>
    <div className="integration-note"><strong>다음 연결 단계</strong><p>전용 안드로이드 앱에서 대상 채팅방의 알림을 받아 이 사이트로 전달하는 작업이 남아 있어요. 현재 카카오톡을 읽거나 데이터를 전송하지 않습니다.</p></div>
    <button className="button primary full" onClick={onPaste}><Icon name="plus" size={17} />혜택 직접 등록하기</button>
  </Modal>;
}
