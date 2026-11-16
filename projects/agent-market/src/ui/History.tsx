"use client";
import { useState } from "react";
import { PillTabs } from "./lucian/PillTabs";
import { Check, PackageCheck, CreditCard, X } from "lucide-react";
import { MarketState, Mutation, won } from "./types";
import { Badge, Empty, Info } from "./shared";
export function History({
  data,
  mutate,
  busy,
  onOpen,
}: {
  data: MarketState;
  mutate: Mutation;
  busy: boolean;
  onOpen: (id: string) => void;
}) {
  const [filter, setFilter] = useState(0);
  const transactions = data.transactions.filter(
    (t) =>
      filter === 0 ||
      (filter === 1 ? t.buyerId === data.me.id : t.sellerId === data.me.id),
  );
  return (
    <>
      <div className="page-heading">
        <div>
          <h1>거래 내역</h1>
          <p>확정된 금액과 지급·수령 확인 상태를 살펴보세요.</p>
        </div>
      </div>
      <Info>
        결제·배송 연동이 없는 MVP입니다. 아래 확인은 사용자의 직접 신고이며 외부
        결제기관이나 배송사의 확인을 의미하지 않습니다.
      </Info>
      <PillTabs
        labels={["전체 거래", "구매", "판매"]}
        selected={filter}
        onSelect={setFilter}
      >
        <div className="transaction-stack">
          {transactions.length ? (
            transactions.map((t) => {
              const buyer = t.buyerId === data.me.id;
              return (
                <article className="panel transaction-card" key={t.id}>
                  <div className="section-heading">
                    <div>
                      <span className="eyebrow">
                        {buyer ? "구매" : "판매"} ·{" "}
                        {new Date(t.createdAt).toLocaleDateString("ko-KR", {
                          timeZone: "Asia/Seoul",
                        })}
                      </span>
                      <h2>{t.title}</h2>
                    </div>
                    <Badge status={t.status} />
                  </div>
                  <div className="transaction-total">
                    <strong>{won(t.price + t.shippingCost)}</strong>
                    <span>
                      {t.delivery === "SHIPPING"
                        ? "배송"
                        : t.region + " 직거래"}{" "}
                      · 배송비 {won(t.shippingCost)} 포함
                    </span>
                    <button
                      className="text-button"
                      onClick={() => onOpen(t.sessionId)}
                    >
                      협상 기록
                    </button>
                  </div>
                  {!buyer && (
                    <div className="billing-fee-details">
                      <p>
                        판매 수수료{" "}
                        {t.feeMode === "OFF" ? "(청구 없음)" : "(테스트)"}{" "}
                        <strong>{won(t.feeAmount)}</strong> · {t.feeBps / 100}%
                      </p>
                      <p>
                        수수료 차감 후 상품 금액{" "}
                        <strong>{won(t.price - t.feeAmount)}</strong> · 배송비
                        별도
                      </p>
                      {t.feeMode !== "OFF" && (
                        <small>
                          상품 대금에서 자동 공제하지 않습니다. 거래 완료 후
                          설정 → 구독·수수료에서 별도 테스트 결제를 확인하세요.
                        </small>
                      )}
                    </div>
                  )}
                  <div className="fulfillment-steps">
                    {[
                      [t.buyerPaid, "구매자 결제 신고"],
                      [t.sellerPaid, "판매자 입금 확인"],
                      [t.sellerHanded, "판매자 인도 확인"],
                      [t.buyerReceived, "구매자 수령 확인"],
                    ].map(([checked, label]) => (
                      <div
                        key={String(label)}
                        className={checked ? "done" : ""}
                      >
                        <span>{checked ? <Check size={16} /> : <span />}</span>
                        <strong>{label}</strong>
                        <small>{checked ? "확인됨" : "대기 중"}</small>
                      </div>
                    ))}
                  </div>
                  {t.status === "CONFIRMED" && (
                    <div className="transaction-actions">
                      <button
                        className="button secondary"
                        disabled={busy || (buyer ? t.buyerPaid : t.sellerPaid)}
                        onClick={() => {
                          if (
                            confirm(
                              buyer
                                ? "실제로 결제했음을 확인할까요? 앱이 결제를 실행하지는 않습니다."
                                : "실제 입금을 확인하셨나요?",
                            )
                          )
                            void mutate(
                              `transactions/${t.id}`,
                              { action: "PAID" },
                              "POST",
                              "결제 확인을 기록했습니다.",
                            );
                        }}
                      >
                        <CreditCard size={16} />
                        {buyer ? "결제했어요" : "입금 확인했어요"}
                      </button>
                      <button
                        className="button secondary"
                        disabled={
                          busy || (buyer ? t.buyerReceived : t.sellerHanded)
                        }
                        onClick={() => {
                          if (
                            confirm(
                              buyer
                                ? "실제로 상품을 받았나요?"
                                : "실제로 상품을 전달했나요?",
                            )
                          )
                            void mutate(
                              `transactions/${t.id}`,
                              { action: "DELIVERED" },
                              "POST",
                              "인도 확인을 기록했습니다.",
                            );
                        }}
                      >
                        <PackageCheck size={16} />
                        {buyer ? "상품 받았어요" : "상품 전달했어요"}
                      </button>
                      <button
                        className="text-button danger-text"
                        disabled={
                          busy ||
                          t.buyerPaid ||
                          t.sellerPaid ||
                          t.sellerHanded ||
                          t.buyerReceived
                        }
                        onClick={() => {
                          if (
                            confirm(
                              "결제와 인도 전 거래를 취소하고 상품 예약을 해제할까요?",
                            )
                          )
                            void mutate(
                              `transactions/${t.id}`,
                              { action: "CANCEL" },
                              "POST",
                              "거래를 취소했습니다.",
                            );
                        }}
                      >
                        <X size={14} /> 거래 취소
                      </button>
                    </div>
                  )}
                </article>
              );
            })
          ) : (
            <Empty kind="receipt" title="확정된 거래가 아직 없어요">
              양측 사용자가 합의안에 승인하면 거래 내역이 만들어집니다.
            </Empty>
          )}
        </div>
      </PillTabs>
      <section className="panel closed-sessions">
        <div className="section-heading">
          <h2>종료된 협상</h2>
        </div>
        {data.sessions
          .filter((s) => ["FAILED", "REJECTED", "CANCELLED"].includes(s.status))
          .map((s) => (
            <button
              className="closed-row"
              key={s.id}
              onClick={() => onOpen(s.id)}
            >
              <span>
                <strong>{s.listing.title}</strong>
                <small>{s.reason}</small>
              </span>
              <Badge status={s.status} />
            </button>
          ))}
        {!data.sessions.some((s) =>
          ["FAILED", "REJECTED", "CANCELLED"].includes(s.status),
        ) && <p className="muted">종료된 협상이 없습니다.</p>}
      </section>
    </>
  );
}
