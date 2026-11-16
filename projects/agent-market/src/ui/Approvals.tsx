"use client";
import { ConditionValue } from "./ConditionValue";
import { useState } from "react";
import { Check, ShieldCheck, Pencil, X, ArrowDown, Star } from "lucide-react";
import { MarketState, MarketSession, Mutation, won } from "./types";
import { Badge, ProductArt, Empty, Info } from "./shared";
function ApprovalCard({
  s,
  me,
  busy,
  mutate,
  best,
  onOpen,
}: {
  s: MarketSession;
  me: string;
  busy: boolean;
  mutate: Mutation;
  best: boolean;
  onOpen: (id: string) => void;
}) {
  const [editing, setEditing] = useState(false);
  const mine = s.approvals.some(
    (a) => a.userId === me && a.decision === "APPROVE",
  );
  return (
    <article className="panel approval-card">
      <div className="approval-card-top">
        <ProductArt product={s.listing} compact />
        <div>
          <div className="approval-card-tags">
            <Badge>{s.buyerId === me ? "구매 승인" : "판매 승인"}</Badge>
            {best && (
              <span className="recommended">
                <Star size={13} /> 이 요청의 최저 합의가
              </span>
            )}
          </div>
          <h2>{s.listing.title}</h2>
          <p className="muted">
            {s.buyerName} ↔ {s.sellerName} · 조건 v{s.termsVersion}
          </p>
        </div>
        <Badge status={s.status} />
      </div>
      <div className="approval-body">
        <div className="approval-price">
          <span>잠정 합의 금액</span>
          <strong>{won(s.agreedPrice || 0)}</strong>
          <small>
            최초 희망가 <s>{won(s.originalPrice)}</s>
          </small>
          <span className="saving">
            <ArrowDown size={14} />{" "}
            {won(s.originalPrice - (s.agreedPrice || 0))} 조정
          </span>
        </div>
        <dl className="terms-list">
          <div>
            <dt>상품 상태</dt>
            <dd>
              {s.listing.battery
                ? `배터리 ${s.listing.battery}%`
                : "등록 설명 참조"}
            </dd>
          </div>
          <div>
            <dt>거래 방식 · 장소</dt>
            <dd>{s.delivery === "SHIPPING" ? "배송" : s.region + " 직거래"}</dd>
          </div>
          <div>
            <dt>배송비</dt>
            <dd>{won(s.shippingCost)}</dd>
          </div>
          <div>
            <dt>최종 총액</dt>
            <dd>
              <strong>{won((s.agreedPrice || 0) + s.shippingCost)}</strong>
            </dd>
          </div>
          <div>
            <dt>협상 요약</dt>
            <dd>
              {s.turnCount}턴 ·{" "}
              <button className="text-button" onClick={() => onOpen(s.id)}>
                대화 기록 보기
              </button>
            </dd>
          </div>
          {s.sellerId === me && (
            <>
              <div>
                <dt>
                  판매 수수료 {s.feeMode !== "OFF" ? "(테스트)" : "(청구 없음)"}
                </dt>
                <dd>
                  {won(s.feeAmount)} · {s.feeBps / 100}%
                </dd>
              </div>
              <div>
                <dt>수수료 차감 후 상품 금액</dt>
                <dd>
                  <strong>{won((s.agreedPrice || 0) - s.feeAmount)}</strong>
                </dd>
              </div>
            </>
          )}
        </dl>
      </div>
      <ConditionValue assessment={s.valuation} />
      {s.sellerId === me && (
        <p className="muted billing-note">
          판매 최저가는 수수료 전 상품 금액입니다. 배송비는 수수료 계산에서
          제외됩니다.{" "}
          {s.feeMode === "OFF"
            ? "이 거래에는 수수료가 없습니다."
            : "아래 승인에는 표시된 테스트 수수료가 포함되며, 거래 완료 후 별도 청구 내역이 생깁니다. 실제 청구는 없습니다."}
        </p>
      )}
      <div className="approval-status-row">
        {[
          [s.buyerId, s.buyerName + " (구매자)"],
          [s.sellerId, s.sellerName + " (판매자)"],
        ].map(([id, name]) => (
          <div key={id}>
            <ShieldCheck size={17} />
            <span>{name}</span>
            <strong>
              {s.approvals.some(
                (a) => a.userId === id && a.decision === "APPROVE",
              )
                ? "승인 완료"
                : "승인 대기"}
            </strong>
          </div>
        ))}
      </div>
      {editing && (
        <form
          className="revision-form"
          key={s.termsVersion}
          onSubmit={async (e) => {
            e.preventDefault();
            const f = new FormData(e.currentTarget);
            const result = await mutate(
              `negotiations/${s.id}/terms`,
              {
                version: s.termsVersion,
                price: Number(f.get("price")),
                shippingCost: Number(f.get("shippingCost")),
                delivery: f.get("delivery"),
                region: f.get("region"),
              },
              "POST",
              "조건이 변경되었습니다. 양측 승인을 다시 받아야 합니다.",
            );
            if (result) setEditing(false);
          }}
        >
          <Info>
            변경하면 양측의 기존 승인이 무효화됩니다. 새 조건도 최초 위임 범위
            안에 있어야 합니다.
          </Info>
          <div className="form-grid">
            <label>
              상품 금액 (원)
              <input
                name="price"
                type="number"
                min={1000}
                required
                defaultValue={s.agreedPrice || 0}
              />
            </label>
            <label>
              배송비 (원)
              <input
                name="shippingCost"
                type="number"
                min={0}
                max={100000}
                required
                defaultValue={s.shippingCost}
              />
            </label>
            <label>
              거래 방식
              <select name="delivery" defaultValue={s.delivery}>
                <option value="MEETUP">직거래</option>
                {s.listing.shipping && <option value="SHIPPING">배송</option>}
              </select>
            </label>
            <label>
              거래 지역
              <input
                name="region"
                minLength={2}
                maxLength={60}
                required
                defaultValue={s.region}
              />
            </label>
          </div>
          <div className="form-actions">
            <button
              type="button"
              className="button secondary"
              onClick={() => setEditing(false)}
            >
              닫기
            </button>
            <button className="button primary" disabled={busy}>
              새 조건 제안
            </button>
          </div>
        </form>
      )}
      <div className="approval-actions">
        <button
          className="text-button"
          disabled={busy}
          onClick={() => setEditing(!editing)}
        >
          <Pencil size={15} /> 조건 변경 요청
        </button>
        <div>
          <button
            className="button secondary danger"
            disabled={busy}
            onClick={() => {
              if (confirm("이 거래를 거절하고 협상을 종료할까요?"))
                void mutate(
                  `negotiations/${s.id}/approve`,
                  { version: s.termsVersion, decision: "REJECT" },
                  "POST",
                  "거래를 거절했습니다.",
                );
            }}
          >
            <X size={16} /> 거절
          </button>
          <button
            className="button primary"
            disabled={busy || mine}
            onClick={() =>
              void mutate(
                `negotiations/${s.id}/approve`,
                { version: s.termsVersion, decision: "APPROVE" },
                "POST",
                "현재 거래 조건에 승인했습니다.",
              )
            }
          >
            <Check size={17} />
            {mine ? "내 승인 완료" : "이 조건으로 승인"}
          </button>
        </div>
      </div>
    </article>
  );
}
export function Approvals({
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
  const pending = data.sessions.filter((s) => s.status === "PENDING");
  return (
    <>
      <div className="page-heading">
        <div>
          <p className="eyebrow">합의안 확인</p>
          <h1>
            승인 대기함 <span className="count">{pending.length}</span>
          </h1>
          <p>AI가 조율한 조건을 확인하세요. 두 사람이 승인해야 확정됩니다.</p>
        </div>
        <ShieldCheck size={30} className="teal-text" />
      </div>
      <Info>
        승인은 결제를 실행하지 않습니다. 거래 확정 후 결제와 상품 인도 확인은
        거래 내역에서 별도로 진행합니다.
      </Info>
      <div className="approval-stack">
        {pending.length ? (
          pending.map((s) => (
            <ApprovalCard
              key={s.id}
              s={s}
              me={data.me.id}
              mutate={mutate}
              busy={busy}
              onOpen={onOpen}
              best={
                s.buyerId === data.me.id &&
                !pending.some(
                  (o) =>
                    o.requestId === s.requestId &&
                    (o.agreedPrice || 0) + o.shippingCost <
                      (s.agreedPrice || 0) + s.shippingCost,
                )
              }
            />
          ))
        ) : (
          <Empty kind="approval" title="지금은 확인할 합의안이 없어요">
            협상이 성립하면 여기에 양측 승인 요청이 도착합니다.
          </Empty>
        )}
      </div>
    </>
  );
}
