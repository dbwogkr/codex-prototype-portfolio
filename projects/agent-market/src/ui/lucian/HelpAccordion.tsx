// Lucian UX/UI Prompt #044 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#044
"use client";
import { useId, useRef, useState } from "react";
const answers = [
  [
    "AI가 합의하면 바로 거래되나요?",
    "승인 대기함에서 같은 조건에 구매자와 판매자가 모두 승인해야 거래가 확정돼요. 금액이나 거래 방식이 바뀌면 다시 승인해야 해요.",
  ],
  [
    "내 예산과 최저가가 공개되나요?",
    "구매자의 최대 예산과 판매자의 최저가는 상대방에게 공개되지 않아요. 에이전트는 각자 위임받은 범위 안에서 공개 제안만 주고받아요.",
  ],
  [
    "결제와 배송도 자동으로 되나요?",
    "현재 앱은 실제 결제나 배송을 실행하지 않아요. 거래 내역의 결제·입금·인도·수령 확인은 각 사용자가 직접 남기는 기록이에요.",
  ],
  [
    "휴대폰에서도 이어서 쓸 수 있나요?",
    "PC와 휴대폰에서 같은 주소와 계정으로 로그인하면 실제 거래 데이터를 이어서 볼 수 있어요. 첫 거래 체험의 진행·완료와 화면 테마는 브라우저별로 기억해요. 체험은 예시 상품 검색부터 수령 확인까지 이어지며 상단 물음표로 다시 열 수 있어요.",
  ],
];
export function HelpAccordion() {
  const id = useId(),
    buttons = useRef<(HTMLButtonElement | null)[]>([]);
  const [open, setOpen] = useState<number | null>(0);
  return (
    <section className="market-help" aria-labelledby={`${id}-title`}>
      <div className="section-heading">
        <div>
          <p className="eyebrow">거래 전 알아두세요</p>
          <h2 id={`${id}-title`}>자주 묻는 질문</h2>
        </div>
      </div>
      <div className="ux u044 accordion-port">
        {answers.map(([question, answer], index) => (
          <div
            key={question}
            className={`u044-it ${open === index ? "open" : ""}`}
          >
            <button
              ref={(element) => {
                buttons.current[index] = element;
              }}
              id={`${id}-q${index}`}
              className="u044-q"
              type="button"
              aria-expanded={open === index}
              aria-controls={`${id}-a${index}`}
              onClick={() => setOpen(open === index ? null : index)}
              onKeyDown={(event) => {
                const next =
                  event.key === "ArrowDown"
                    ? index + 1
                    : event.key === "ArrowUp"
                      ? index - 1
                      : event.key === "Home"
                        ? 0
                        : event.key === "End"
                          ? answers.length - 1
                          : null;
                if (next === null) return;
                event.preventDefault();
                buttons.current[
                  (next + answers.length) % answers.length
                ]?.focus();
              }}
            >
              <span className="u044-n" aria-hidden="true">
                {String(index + 1).padStart(2, "0")}
              </span>
              <span className="u044-t">{question}</span>
              <span className="u044-pm" aria-hidden="true" />
            </button>
            <div
              id={`${id}-a${index}`}
              className="u044-body"
              role="region"
              aria-labelledby={`${id}-q${index}`}
              aria-hidden={open !== index}
              inert={open !== index}
            >
              <div>
                <div className="u044-a">
                  <p>{answer}</p>
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}
