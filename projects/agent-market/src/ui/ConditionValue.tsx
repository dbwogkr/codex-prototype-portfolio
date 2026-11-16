import type { ConditionAssessment } from "../domain/valuation";
import { won } from "./types";
import "./condition-value.css";
export function ConditionValue({
  assessment,
  expanded = false,
}: {
  assessment: ConditionAssessment | null;
  expanded?: boolean;
}) {
  if (!assessment) return null;
  return (
    <details className="condition-value" open={expanded || undefined}>
      <summary>상태 기반 가격 근거</summary>
      <div className="condition-value-body">
        <p className="condition-range">
          <strong>
            {won(assessment.lower)} ~ {won(assessment.upper)}
          </strong>
          <span>상품 금액 협상 참고 범위 · 배송비 별도</span>
        </p>
        <dl>
          <div>
            <dt>판매 희망가 기준</dt>
            <dd>{won(assessment.referencePrice)}</dd>
          </div>
          {assessment.factors.map((factor) => (
            <div key={factor.label}>
              <dt>{factor.label}</dt>
              <dd>{factor.bps ? `−${factor.bps / 100}%` : "추가 조정 없음"}</dd>
            </div>
          ))}
          <div>
            <dt>합산 조정률 (최대 45%)</dt>
            <dd>{assessment.adjustmentBps ? `−${assessment.adjustmentBps / 100}%` : "0%"}</dd>
          </div>
        </dl>
        {assessment.warnings.length > 0 && (
          <ul>
            {assessment.warnings.map((warning) => (
              <li key={warning}>{warning}</li>
            ))}
          </ul>
        )}
        <p className="condition-disclaimer">
          판매자 입력에 적용한 시험용 협상 규칙입니다. 실거래 시세·검수
          결과·수리 견적이 아닙니다. 등록가에 이미 상태가 반영됐다면 중복 할인일
          수 있으므로 가격 근거를 함께 확인하세요. 최종 조건은 양측이
          승인합니다.
        </p>
      </div>
    </details>
  );
}
