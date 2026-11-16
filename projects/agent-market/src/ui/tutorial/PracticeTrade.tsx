"use client";
import { useEffect, useState } from "react";
import { Check, Play, SkipForward } from "lucide-react";
import { ProductArt } from "../shared";
import { won } from "../types";
import { assessCondition } from "../../domain/valuation";
import { ConditionValue } from "../ConditionValue";
import {
  conversationFor,
  practiceProducts,
  practiceStep,
  type Practice,
  type PracticeAction,
} from "./model";

export function PracticeTrade({
  state,
  dispatch,
}: {
  state: Practice;
  dispatch: (action: PracticeAction) => void;
}) {
  const [running, setRunning] = useState(false);
  const [checked, setChecked] = useState(false);
  const product = practiceProducts.find((p) => p.id === state.selectedId)!;
  const offers = conversationFor(state);
  const step = practiceStep(state);
  const price = offers.at(-1)?.price ?? product.askingPrice;
  useEffect(() => {
    if (!running || step !== 2) {
      setRunning(false);
      return;
    }
    const timer = setTimeout(() => dispatch({ type: "turn" }), 650);
    return () => clearTimeout(timer);
  }, [running, state.turns, step, dispatch]);
  return (
    <section className="practice-trade" aria-label="체험 거래">
      <div className="practice-selected" data-product={product.id}>
        <ProductArt product={product} compact />
        <div>
          <span className="practice-label">선택한 체험 상품</span>
          <h2>{product.title}</h2>
          <p>배터리 {product.battery}% · 상태 좋음 · 무료 배송</p>
        </div>
      </div>
      {state.pricingVersion && (
        <ConditionValue assessment={assessCondition(product)} />
      )}
      {step === 2 && (
        <>
          <div className="practice-budget">
            <span>
              내 최대 예산 <strong>{won(620000)}</strong>
            </span>
            <span>
              판매 희망가 <strong>{won(product.askingPrice)}</strong>
            </span>
            <p>
              구매 AI는 상품 상태·배터리·구성품과 최대 예산을 함께 고려합니다.
              실제 거래에서도 내 예산은 상대에게 공개되지 않아요.
            </p>
          </div>
          <div
            className="practice-messages"
            role="log"
            aria-label="체험 협상 메시지"
            aria-live="polite"
          >
            {!offers.length && (
              <p className="muted">
                ‘한 단계 진행’을 눌러 구매 AI의 첫 제안을 확인하세요.
              </p>
            )}
            {offers.map((offer, i) => (
              <div
                className={`practice-message ${offer.role === "SELLER" ? "seller" : ""}`}
                key={i}
              >
                <span>
                  {offer.role === "BUYER" ? "내 구매 AI" : "체험 판매 AI"} ·{" "}
                  {i + 1}번째 제안
                </span>
                <strong>{won(offer.price)}</strong>
                <p>
                  {offer.kind === "ACCEPT"
                    ? "이 금액으로 잠정 합의합니다."
                    : "이 금액으로 거래를 제안합니다."}
                </p>
              </div>
            ))}
          </div>
          <div className="practice-actions">
            <button
              className="button secondary"
              disabled={running}
              onClick={() => dispatch({ type: "turn" })}
            >
              <SkipForward size={16} /> 한 단계 진행
            </button>
            <button
              className="button primary"
              disabled={running}
              aria-busy={running}
              onClick={() => setRunning(true)}
            >
              <Play size={16} />
              {running ? "AI가 협상하는 중…" : "자동 진행"}
            </button>
          </div>
          <button
            className="text-button"
            disabled={running}
            onClick={() => dispatch({ type: "search", query: state.query })}
          >
            다른 예시 상품 선택
          </button>
        </>
      )}
      {step >= 3 && (
        <>
          <div className="practice-agreement">
            <span>AI 잠정 합의 금액</span>
            <strong>{won(price)}</strong>
            <p>배송비 0원 포함 · 무료 배송 · 상태 좋음</p>
          </div>
          <details className="practice-offer-summary">
            <summary>협상 대화 {offers.length}개 확인</summary>
            <ol>
              {offers.map((offer, i) => (
                <li key={i}>
                  {offer.role === "BUYER" ? "구매 AI" : "판매 AI"} ·{" "}
                  {won(offer.price)} ·{" "}
                  {offer.kind === "ACCEPT" ? "잠정 합의" : "제안"}
                </li>
              ))}
            </ol>
          </details>
        </>
      )}
      {step === 3 && (
        <>
          <p className="practice-seller-status">
            <Check size={18} /> 체험 판매자가 같은 조건에 승인했어요.{" "}
            <small>체험을 위한 자동 응답</small>
          </p>
          <label className="practice-check">
            <input
              type="checkbox"
              checked={checked}
              onChange={(e) => setChecked(e.target.checked)}
            />{" "}
            상품·금액·배송 조건을 확인했어요
          </label>
          <button
            className="button primary"
            disabled={!checked}
            onClick={() => dispatch({ type: "approve" })}
          >
            이 조건으로 승인
          </button>
          <p className="muted">
            실제 거래에서는 판매자와 구매자가 각각 승인해야 확정됩니다.
          </p>
        </>
      )}
      {step === 4 && (
        <>
          <ol className="practice-fulfillment">
            <li className="done">
              <Check size={18} />
              <div>
                <strong>양측 승인 완료</strong>
                <p>합의한 조건으로 체험 거래가 확정됐어요.</p>
              </div>
            </li>
            <li className={state.paid ? "done" : ""}>
              <span>{state.paid ? <Check size={18} /> : "2"}</span>
              <div>
                <strong>지급 확인</strong>
                <p>
                  {state.paid
                    ? "가상 판매자가 지급을 확인하고 상품을 발송했어요."
                    : "아래 버튼으로 지급 확인을 연습해 보세요."}
                </p>
              </div>
            </li>
            <li>
              <span>3</span>
              <div>
                <strong>상품 수령 확인</strong>
                <p>
                  {state.paid
                    ? "예시 상품을 받은 상황이에요. 수령을 확인하면 첫 거래가 끝나요."
                    : "지급 확인 후 수령 확인을 할 수 있어요."}
                </p>
              </div>
            </li>
          </ol>
          <div className="practice-actions">
            <button
              className="button secondary"
              disabled={state.paid}
              onClick={() => dispatch({ type: "pay" })}
            >
              {state.paid ? "체험 지급 확인됨" : "체험 지급 확인"}
            </button>
            <button
              className="button primary"
              disabled={!state.paid}
              onClick={() => dispatch({ type: "receive" })}
            >
              상품 받았어요 · 체험 거래 완료
            </button>
          </div>
          <p className="practice-label">
            실제 돈이 결제되거나 상품이 발송되지 않습니다.
          </p>
        </>
      )}
    </section>
  );
}
