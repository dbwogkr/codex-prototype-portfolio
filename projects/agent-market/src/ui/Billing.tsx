"use client";
import { useRef, useState } from "react";
import { MarketState, Mutation, won } from "./types";
import { feeAmount } from "../domain/billing";
import { openTossCheckout, type Checkout } from "./billing-client";
import { Info } from "./shared";
import "./billing.css";

const date = (value: string) =>
  new Date(value).toLocaleString("ko-KR", {
    timeZone: "Asia/Seoul",
    dateStyle: "medium",
    timeStyle: "short",
  });
const orderStatus: Record<string, string> = {
  READY: "결제 대기",
  PROCESSING: "확인 중",
  REVIEW: "결제사 확인 필요",
  PAID: "테스트 결제 완료",
  FAILED: "결제 실패",
  REFUNDED: "환불됨",
  VOID: "취소됨",
};
export function Billing({
  data,
  mutate,
  busy,
}: {
  data: MarketState;
  mutate: Mutation;
  busy: boolean;
}) {
  const b = data.billing,
    p = b.policy;
  const [consent, setConsent] = useState(false),
    [volume, setVolume] = useState("600000");
  const [error, setError] = useState(""),
    [opening, setOpening] = useState(false);
  const working = useRef(false);
  const amount = Number(volume);
  const valid =
    volume !== "" &&
    Number.isSafeInteger(amount) &&
    amount >= 0 &&
    amount <= 100000000;
  const freeFee = valid ? feeAmount(amount, p.standardFeeBps) : 0;
  const proFee = valid ? feeAmount(amount, p.proFeeBps) : 0;
  async function checkout(id?: string) {
    if (working.current) return;
    working.current = true;
    setOpening(true);
    setError("");
    try {
      const order = (await mutate(
        id ? "billing/checkout" : "billing/subscribe",
        id ? { orderId: id } : { consent, policyVersion: p.version },
      )) as Checkout | null;
      if (!order) return;
      if (order.status === "PAID") return;
      if (["PROCESSING", "REVIEW"].includes(order.status)) {
        await mutate(
          "billing/reconcile",
          { orderId: order.orderId },
          "POST",
          "결제 결과를 확인했습니다.",
        );
        return;
      }
      if (order.mode === "SIMULATION")
        await mutate(
          "billing/pay",
          { orderId: order.orderId },
          "POST",
          "시뮬레이션 결제를 기록했습니다. 실제 청구는 없습니다.",
        );
      else await openTossCheckout(order);
    } catch (e) {
      setError(e instanceof Error ? e.message : "결제창을 열지 못했습니다.");
    } finally {
      working.current = false;
      setOpening(false);
    }
  }
  return (
    <div className="billing-stack">
      <Info>
        {b.ready
          ? b.mode === "SIMULATION"
            ? "로컬 시뮬레이션입니다. 실제 카드 등록과 청구는 없습니다."
            : "토스 테스트 결제입니다. 실제 금액은 청구되지 않습니다."
          : "결제 준비 중입니다. 현재 이용료와 거래 수수료는 청구되지 않습니다. 아래는 테스트 요금입니다."}
      </Info>
      <section
        className="panel billing-membership"
        aria-labelledby="billing-title"
      >
        <div className="section-heading">
          <div>
            <h2 id="billing-title">구독·수수료</h2>
            <p className="muted">
              판매 규모에 맞춰 선택하세요. 구매자의 기본 이용료는 무료입니다.
            </p>
          </div>
          <span className="billing-plan-label">
            {b.pro ? "Pro · 테스트" : "기본 요금제"}
          </span>
        </div>
        <div className="billing-table-wrap">
          <table className="billing-plan-table">
            <caption className="sr-only">요금제 비교</caption>
            <thead>
              <tr>
                <th scope="col">제공 항목</th>
                <th scope="col">기본</th>
                <th scope="col">판매자 Pro</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <th scope="row">월 이용료</th>
                <td>무료</td>
                <td>
                  <strong>{won(p.proMonthly)}</strong>
                </td>
              </tr>
              <tr>
                <th scope="row">판매 수수료</th>
                <td>{p.standardFeeBps / 100}%</td>
                <td>
                  <strong>{p.proFeeBps / 100}%</strong>
                </td>
              </tr>
              <tr>
                <th scope="row">상품 등록·AI 협상</th>
                <td>이용 가능</td>
                <td>이용 가능</td>
              </tr>
              <tr>
                <th scope="row">수수료 기준</th>
                <td colSpan={2}>배송비를 제외한 상품 금액 · 원 미만 올림</td>
              </tr>
            </tbody>
          </table>
        </div>
        <p className="muted billing-note">
          Pro의 현재 혜택은 판매 수수료 우대입니다. 요율은 협상 시작 때
          고정되며, 구독 변경은 새 협상부터 적용됩니다.
        </p>
        {(b.pro || b.subscription?.status === "EXPIRED") &&
        b.subscription?.periodEnd ? (
          <div className="billing-current">
            <p>
              <strong>
                {!b.pro
                  ? "갱신 대기 중"
                  : b.subscription.cancelAtPeriodEnd
                    ? "해지 예약됨"
                    : "Pro 이용 중"}
              </strong>
              <br />
              {date(b.subscription.periodEnd)}
              {!b.pro
                ? "에 이용 기간이 끝났습니다. 아직 시작하지 않은 갱신 결제를 중단할 수 있습니다."
                : b.subscription.cancelAtPeriodEnd
                  ? "까지 이용 후 종료됩니다."
                  : `에 ${won(b.subscription.monthlyAmount)}으로 다음 이용 기간을 갱신합니다.`}
            </p>
            <button
              type="button"
              className="button secondary"
              disabled={busy || opening}
              onClick={() =>
                void mutate(
                  "billing/subscription",
                  { cancel: !b.subscription!.cancelAtPeriodEnd },
                  "POST",
                  b.subscription!.cancelAtPeriodEnd
                    ? "해지 예약을 취소했습니다."
                    : b.pro
                      ? "현재 이용 기간까지 사용 후 종료됩니다."
                      : "갱신 결제를 중단했습니다.",
                )
              }
            >
              {!b.pro
                ? "갱신 결제 중단"
                : b.subscription.cancelAtPeriodEnd
                  ? "해지 예약 취소"
                  : "다음 결제부터 해지"}
            </button>
          </div>
        ) : (
          <div className="billing-enroll">
            {b.subscription?.status === "PAST_DUE" && (
              <p role="status">
                결제가 완료되지 않아 기본 요금제를 이용 중입니다.
              </p>
            )}
            <label className="billing-consent">
              <input
                type="checkbox"
                checked={consent}
                disabled={!b.ready || busy || opening}
                onChange={(e) => setConsent(e.target.checked)}
              />
              <span>
                월 {won(p.proMonthly)} 정기결제에 동의합니다. 가입 시 첫 결제 후
                매월 갱신되며, 해지하면 현재 이용 기간까지 사용할 수 있습니다.
                지금은 테스트이며 실제 청구는 없습니다.
              </span>
            </label>
            <button
              type="button"
              className="button primary"
              disabled={!b.ready || !consent || busy || opening}
              onClick={() => void checkout()}
            >
              {opening
                ? "결제 준비 중…"
                : b.ready
                  ? "Pro 테스트 가입"
                  : "결제 연결 준비 중"}
            </button>
          </div>
        )}
        <p className="muted billing-note">
          해지 예약은 다음 갱신을 중단합니다. 이미 결제한 기간의 환불과는
          별도입니다.
        </p>
        {error && (
          <p role="alert" className="danger-text">
            {error}
          </p>
        )}
      </section>
      <section
        className="panel billing-calculator"
        aria-labelledby="fee-calculator-title"
      >
        <h2 id="fee-calculator-title">판매 금액으로 비교하기</h2>
        <label>
          월 판매 상품 금액 합계 (원)
          <input
            type="number"
            inputMode="numeric"
            min={0}
            max={100000000}
            step={1}
            value={volume}
            onChange={(e) => setVolume(e.target.value)}
            aria-invalid={!valid}
          />
        </label>
        {valid ? (
          <>
            <dl className="billing-calculations">
              <div>
                <dt>기본 · 수수료</dt>
                <dd>{won(freeFee)}</dd>
              </div>
              <div>
                <dt>Pro · 수수료 + 구독료</dt>
                <dd>{won(proFee + p.proMonthly)}</dd>
              </div>
              <div>
                <dt>
                  {freeFee > proFee + p.proMonthly
                    ? "Pro 예상 절감액"
                    : "기본 요금제 대비 Pro 추가 비용"}
                </dt>
                <dd>{won(Math.abs(freeFee - proFee - p.proMonthly))}</dd>
              </div>
            </dl>
            <p className="muted">
              거래별 원 단위 올림으로 실제 합계는 조금 다를 수 있습니다. 월
              290만 원 판매 시 두 요금제의 비용이 같습니다.
            </p>
          </>
        ) : (
          <p role="status" className="danger-text">
            0원부터 1억 원까지 정수로 입력해 주세요.
          </p>
        )}
      </section>
      <section className="panel" aria-labelledby="billing-history-title">
        <h2 id="billing-history-title">청구 내역</h2>
        <p className="muted">
          구독료와 판매 수수료의 테스트 기록입니다. 상품 대금
          결제·에스크로·판매대금 정산은 포함하지 않습니다.
        </p>
        {b.orders.length ? (
          <ul className="billing-orders">
            {b.orders.map((o) => (
              <li key={o.id}>
                <div>
                  <strong>
                    {o.kind === "SUBSCRIPTION"
                      ? "Pro 월 구독료"
                      : "판매 수수료"}
                  </strong>
                  <small>{date(o.createdAt)}</small>
                  <small>
                    {orderStatus[o.status] || o.status} ·{" "}
                    {o.mode === "SIMULATION" ? "시뮬레이션" : "토스 테스트"}
                  </small>
                </div>
                <strong>{won(o.amount)}</strong>
                {o.status === "READY" && (
                  <button
                    type="button"
                    className="button secondary"
                    disabled={busy || opening}
                    onClick={() => void checkout(o.id)}
                  >
                    테스트 결제
                  </button>
                )}
                {["PROCESSING", "REVIEW", "PAID"].includes(o.status) &&
                  o.mode === "TOSS_TEST" && (
                    <button
                      type="button"
                      className="button secondary"
                      disabled={busy || opening}
                      onClick={() =>
                        void mutate(
                          "billing/reconcile",
                          { orderId: o.id },
                          "POST",
                          "결제 결과를 확인했습니다.",
                        )
                      }
                    >
                      {o.status === "PAID" ? "결제 상태 확인" : "결과 다시 확인"}
                    </button>
                  )}
                {o.receiptUrl && (
                  <a
                    className="text-button"
                    href={o.receiptUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    영수증
                  </a>
                )}
              </li>
            ))}
          </ul>
        ) : (
          <p className="billing-empty">아직 청구 내역이 없습니다.</p>
        )}
      </section>
    </div>
  );
}
