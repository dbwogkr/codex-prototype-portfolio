"use client";
import { useEffect, useRef } from "react";
import { Check, ArrowRight } from "lucide-react";
import { PracticeCatalog } from "./tutorial/PracticeCatalog";
import { PracticeTrade } from "./tutorial/PracticeTrade";
import {
  conversationFor,
  practiceProducts,
  practiceStep,
  type Practice,
  type PracticeAction,
} from "./tutorial/model";
import { won } from "./types";
const steps = ["상품 검색", "상품 선택", "AI 협상", "조건 승인", "거래 완료"];
const guidance = [
  [
    "아이폰 16을 검색해 보세요",
    "아래에 예시 상품 5개를 준비했어요. 검색창에 아이폰 16을 입력하고 검색을 눌러 보세요.",
  ],
  [
    "마음에 드는 아이폰을 골라 보세요",
    "검색한 아이폰 16이 나왔어요. 배터리와 가격을 비교하고 ‘이 상품으로 체험’을 누르세요.",
  ],
  [
    "구매 AI의 첫 제안을 확인해 보세요",
    "‘한 단계 진행’으로 제안을 하나씩 보거나 ‘자동 진행’으로 잠정 합의까지 진행하세요. 안내는 계속 이어집니다.",
  ],
  [
    "합의한 조건을 확인하고 승인해 보세요",
    "AI의 합의만으로 거래가 확정되지는 않아요. 상품·금액·배송 조건을 확인한 후 직접 승인하세요.",
  ],
  [
    "상품을 받으면 첫 거래가 끝나요",
    "먼저 ‘체험 지급 확인’을 누르세요. 가상 판매자의 발송 후 ‘상품 받았어요’를 누르면 안내가 완료됩니다.",
  ],
];
export function Tutorial({
  state,
  dispatch,
  onPause,
  onExplore,
  storageError,
}: {
  state: Practice;
  dispatch: (action: PracticeAction) => void;
  onPause: () => void;
  onExplore: () => void;
  storageError: boolean;
}) {
  const step = practiceStep(state);
  const heading = useRef<HTMLHeadingElement>(null);
  const done = state.status === "done";
  useEffect(() => {
    heading.current?.focus();
  }, [step, done]);
  const product = practiceProducts.find((p) => p.id === state.selectedId);
  return (
    <div className="practice-workspace">
      <div className="practice-heading">
        <div>
          <p className="practice-label">
            첫 거래 체험 · 예시 상품과 가상 판매자
          </p>
          <h1>직접 해보는 첫 거래</h1>
        </div>
        {!done && (
          <button className="text-button" onClick={onPause}>
            건너뛰기
          </button>
        )}
      </div>
      {storageError && (
        <p role="alert">
          브라우저 저장 공간을 사용할 수 없어, 창을 닫으면 체험 진행이 초기화될
          수 있어요.
        </p>
      )}
      {done ? (
        <section className="practice-complete" aria-label="체험 완료">
          <span className="practice-complete-mark">
            <Check size={28} />
          </span>
          <h2 ref={heading} tabIndex={-1}>
            첫 거래를 완료했어요
          </h2>
          <p>시작 안내는 여기서 끝나요. 이제 직접 거래를 시작할 수 있어요.</p>
          {product && (
            <dl>
              <div>
                <dt>체험 상품</dt>
                <dd>{product.title}</dd>
              </div>
              <div>
                <dt>체험 거래 금액</dt>
                <dd>{won(conversationFor(state).at(-1)?.price ?? 0)}</dd>
              </div>
            </dl>
          )}
          <p>도움이 필요하면 상단 물음표에서 다시 체험할 수 있어요.</p>
          <button className="button primary" onClick={onExplore}>
            실제 상품 둘러보기 <ArrowRight size={17} />
          </button>
        </section>
      ) : (
        <>
          <ol className="practice-progress" aria-label="첫 거래 체험 단계">
            {steps.map((label, i) => (
              <li
                key={label}
                aria-current={i === step ? "step" : undefined}
                className={i < step ? "done" : ""}
              >
                <span>{i < step ? <Check size={14} /> : i + 1}</span>
                <strong>{label}</strong>
              </li>
            ))}
          </ol>
          <div className="practice-layout">
            <aside className="practice-coach" aria-label="현재 체험 안내">
              <span>{step + 1} / 5 단계</span>
              <h2 ref={heading} tabIndex={-1}>
                {guidance[step][0]}
              </h2>
              <p>{guidance[step][1]}</p>
              <small>
                첫 거래 완료까지 함께할게요.
                <br />
                중간에 나가도 이 브라우저에서 이어갈 수 있어요.
              </small>
            </aside>
            {step < 2 ? (
              <PracticeCatalog state={state} dispatch={dispatch} />
            ) : (
              <PracticeTrade state={state} dispatch={dispatch} />
            )}
          </div>
          <p className="practice-footnote">
            이 공간은 연습용입니다. 예시 상품과 체험 기록은 실제 상품·거래
            내역에 추가되지 않아요.
          </p>
        </>
      )}
    </div>
  );
}
