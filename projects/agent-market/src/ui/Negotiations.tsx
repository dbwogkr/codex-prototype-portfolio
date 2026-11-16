"use client";
import { ConditionValue } from "./ConditionValue";
import { useEffect, useRef, useState } from "react";
import {
  ArrowRight,
  ChevronRight,
  Play,
  SkipForward,
  ShieldCheck,
  MessagesSquare,
  CheckCheck,
  ArrowRightLeft,
  Activity,
} from "lucide-react";
import { MarketState, MarketSession, Mutation, won } from "./types";
import { AgentAvatar, Badge, Empty, ProductArt } from "./shared";
function PriceChart({ session: s }: { session: MarketSession }) {
  const offers = s.offers.filter((o) => o.kind !== "DECLINE");
  if (!offers.length)
    return (
      <p className="muted chart-empty">
        첫 제안을 보내면 가격 변화가 표시됩니다.
      </p>
    );
  const values = offers.map((o) => o.price),
    low = Math.min(...values) * 0.97,
    high = Math.max(...values) * 1.03;
  const points = (role: string) =>
    offers
      .filter((o) => o.role === role)
      .map(
        (o) =>
          `${24 + ((o.sequence - 1) / Math.max(1, s.maxTurns - 1)) * 248},${100 - ((o.price - low) / (high - low)) * 78}`,
      )
      .join(" ");
  return (
    <div className="price-chart">
      <div className="chart-legend">
        <span>
          <i /> 구매 AI
        </span>
        <span>
          <i /> 판매 AI
        </span>
      </div>
      <svg
        role="img"
        aria-label="턴별 구매·판매 AI 가격 제안 추이"
        viewBox="0 0 296 126"
      >
        <path d="M24 24H278M24 62H278M24 100H278" className="chart-grid" />
        <polyline points={points("BUYER")} className="buyer-line" />
        <polyline points={points("SELLER")} className="seller-line" />
        {offers.map((o) => (
          <circle
            key={o.id}
            cx={24 + ((o.sequence - 1) / Math.max(1, s.maxTurns - 1)) * 248}
            cy={100 - ((o.price - low) / (high - low)) * 78}
            r="3.5"
            className={o.role === "BUYER" ? "buyer-dot" : "seller-dot"}
          >
            <title>
              {o.sequence}턴 {won(o.price)}
            </title>
          </circle>
        ))}
        <text x="24" y="121">
          1턴
        </text>
        <text x="257" y="121">
          {s.maxTurns}턴
        </text>
      </svg>
      <div className="chart-range">
        <span>최저 제안 {won(Math.min(...values))}</span>
        <span>최고 {won(Math.max(...values))}</span>
      </div>
    </div>
  );
}
export function Negotiations({
  data,
  selectedId,
  onSelect,
  mutate,
  busy,
  onApprove,
  onBuy,
}: {
  data: MarketState;
  selectedId: string;
  onSelect: (id: string) => void;
  mutate: Mutation;
  busy: boolean;
  onApprove: () => void;
  onBuy: () => void;
}) {
  const [filter, setFilter] = useState("ALL");
  const thread = useRef<HTMLDivElement>(null);
  const sessions = data.sessions.filter(
    (s) => filter === "ALL" || s.status === filter,
  );
  const selected = sessions.find((s) => s.id === selectedId) || sessions[0];
  useEffect(() => {
    if (thread.current) thread.current.scrollTop = thread.current.scrollHeight;
  }, [selected?.id, selected?.offers.length]);
  return (
    <>
      <div className="page-heading">
        <div>
          <h1>AI 협상 센터</h1>
          <p>제안 금액과 조건을 확인하고 다음 협상을 진행하세요.</p>
        </div>
      </div>
      <div className="negotiation-workspace">
        <aside className="negotiation-inbox">
          <div className="inbox-title">
            <h2>
              내 협상 <span>{data.sessions.length}</span>
            </h2>
            <MessagesSquare size={18} />
          </div>
          <div className="inbox-filters">
            {[
              ["ALL", "전체"],
              ["NEGOTIATING", "진행 중"],
              ["PENDING", "승인 대기"],
            ].map(([v, l]) => (
              <button
                key={v}
                className={filter === v ? "selected" : ""}
                onClick={() => setFilter(v)}
              >
                {l}
              </button>
            ))}
          </div>
          <div className="inbox-items">
            {sessions.map((s) => (
              <button
                key={s.id}
                className={`inbox-item ${selected?.id === s.id ? "active" : ""}`}
                onClick={() => onSelect(s.id)}
              >
                <div className="inbox-item-top">
                  <ProductArt product={s.listing} compact />
                  <Badge status={s.status} />
                </div>
                <strong>{s.listing.title}</strong>
                <span>
                  {s.buyerName} AI ↔ {s.sellerName} AI
                </span>
                <div className="inbox-item-bottom">
                  <b>
                    {won(
                      s.agreedPrice ||
                        s.offers.at(-1)?.price ||
                        s.originalPrice,
                    )}
                  </b>
                  <small>{s.turnCount}개 메시지</small>
                </div>
              </button>
            ))}
          </div>
          {!sessions.length && (
            <Empty kind="conversation" title="협상이 없어요">
              추천 상품에서 협상을 시작할 수 있어요.
              <button className="text-button" onClick={onBuy}>
                구매 AI 열기 <ArrowRight size={14} />
              </button>
            </Empty>
          )}
          <div className="inbox-foot">
            <ShieldCheck size={14} /> 소유자별 독립된 에이전트
          </div>
        </aside>
        {selected ? (
          <div className="negotiation-main">
            <div className="conversation-header">
              <div>
                <span className="eyebrow">
                  SESSION {selected.id.slice(-6).toUpperCase()}
                </span>
                <h2>{selected.listing.title}</h2>
              </div>
              <Badge status={selected.status} />
            </div>
            <div className="negotiation-body">
              <section className="conversation">
                <div className="agent-pair">
                  <div>
                    <AgentAvatar small />
                    <span>
                      <strong>{selected.buyerName}의 구매 AI</strong>
                      <small>
                        {selected.buyerId === data.me.id
                          ? "내 에이전트"
                          : "상대 에이전트"}
                      </small>
                    </span>
                  </div>
                  <ArrowRightLeft size={19} />
                  <div>
                    <AgentAvatar seller small />
                    <span>
                      <strong>{selected.sellerName}의 판매 AI</strong>
                      <small>
                        {selected.sellerId === data.me.id
                          ? "내 에이전트"
                          : "상대 에이전트"}
                      </small>
                    </span>
                  </div>
                </div>
                <div
                  className="thread"
                  ref={thread}
                  tabIndex={0}
                  role="log"
                  aria-label="협상 메시지"
                  aria-live="polite"
                >
                  <div className="thread-system">
                    <ShieldCheck size={13} /> 예산과 최저가는 공유하지 않습니다
                  </div>
                  {selected.offers.map((o) => (
                    <div
                      className={`message ${o.role === "SELLER" ? "from-seller" : ""}`}
                      key={o.id}
                    >
                      <div className="message-label">
                        <AgentAvatar seller={o.role === "SELLER"} small />
                        <span>{o.role === "BUYER" ? "구매" : "판매"} AI</span>
                        <small>제 {o.sequence}턴</small>
                      </div>
                      <div
                        className={`message-bubble ${o.kind === "ACCEPT" ? "accepted" : ""}`}
                      >
                        <div className="offer-label">
                          {o.kind === "ACCEPT" ? (
                            <>
                              <CheckCheck size={14} /> 잠정 합의
                            </>
                          ) : o.kind === "DECLINE" ? (
                            "협상 종료"
                          ) : (
                            "가격 제안"
                          )}
                        </div>
                        {o.kind !== "DECLINE" && (
                          <strong>{won(o.price)}</strong>
                        )}
                        <p>{o.text}</p>
                      </div>
                      <small className="message-time">
                        {new Date(o.createdAt).toLocaleTimeString("ko-KR", {
                          hour: "2-digit",
                          minute: "2-digit",
                          second: "2-digit",
                          timeZone: "Asia/Seoul",
                        })}{" "}
                        · DB 기록됨
                      </small>
                    </div>
                  ))}
                  {selected.offers.length === 0 && (
                    <Empty
                      kind="conversation"
                      title="두 에이전트가 연결되었습니다"
                    >
                      아래 ‘한 단계 진행’을 눌러 첫 제안을 보내세요.
                    </Empty>
                  )}
                  {selected.status === "PENDING" && (
                    <div className="agreement-strip">
                      <CheckCheck size={18} />
                      <div>
                        <strong>에이전트가 잠정 합의했어요</strong>
                        <span>두 사용자의 승인을 기다립니다.</span>
                      </div>
                      <button className="text-button" onClick={onApprove}>
                        조건 확인 <ChevronRight size={15} />
                      </button>
                    </div>
                  )}
                  {["FAILED", "CANCELLED", "REJECTED"].includes(
                    selected.status,
                  ) && (
                    <div className="end-strip">
                      {selected.reason || "협상이 종료되었습니다."}
                    </div>
                  )}
                </div>
                <div className="conversation-controls">
                  <div>
                    <span className="turn-progress">
                      {selected.turnCount}{" "}
                      <small>/ {selected.maxTurns}턴</small>
                    </span>
                    <small>
                      서버 검증 · API 호출 {selected.apiCalls}/
                      {selected.maxApiCalls}
                    </small>
                  </div>
                  <div>
                    <button
                      className="button secondary"
                      disabled={busy || selected.status !== "NEGOTIATING"}
                      onClick={() =>
                        void mutate(`negotiations/${selected.id}/step`, {
                          turn: selected.turnCount,
                        })
                      }
                    >
                      <SkipForward size={16} /> 한 단계 진행
                    </button>
                    <button
                      className="button primary"
                      disabled={busy || selected.status !== "NEGOTIATING"}
                      onClick={() =>
                        void mutate(`negotiations/${selected.id}/run`, {})
                      }
                    >
                      <Play size={15} /> 자동 진행
                    </button>
                  </div>
                </div>
              </section>
              <aside className="negotiation-details">
                {selected.valuation && (
                  <div className="detail-section condition-detail-section">
                    <ConditionValue assessment={selected.valuation} expanded />
                  </div>
                )}
                <div className="detail-section">
                  <span className="eyebrow">가격 제안 흐름</span>
                  <h3>제안 가격의 변화</h3>
                  <PriceChart session={selected} />
                </div>
                <div className="detail-section">
                  <span className="eyebrow">현재 거래 조건</span>
                  <h3>거래 조건</h3>
                  <dl className="terms-list">
                    <div>
                      <dt>최초 판매 희망가</dt>
                      <dd>{won(selected.originalPrice)}</dd>
                    </div>
                    <div>
                      <dt>
                        {selected.agreedPrice ? "잠정 합의가" : "최근 제안가"}
                      </dt>
                      <dd className="teal-text">
                        {won(
                          selected.agreedPrice ||
                            selected.offers.at(-1)?.price ||
                            selected.originalPrice,
                        )}
                      </dd>
                    </div>
                    <div>
                      <dt>거래 방식</dt>
                      <dd>
                        {selected.delivery === "SHIPPING" ? "배송" : "직거래"}
                      </dd>
                    </div>
                    <div>
                      <dt>배송비</dt>
                      <dd>{won(selected.shippingCost)}</dd>
                    </div>
                    <div>
                      <dt>거래 지역</dt>
                      <dd>{selected.region}</dd>
                    </div>
                  </dl>
                </div>
                <div className="detail-section">
                  <h3>인간 승인</h3>
                  {[
                    ["BUYER", selected.buyerName, selected.buyerId],
                    ["SELLER", selected.sellerName, selected.sellerId],
                  ].map(([role, name, id]) => (
                    <div className="approval-person" key={role}>
                      <AgentAvatar seller={role === "SELLER"} small />
                      <span>{name}</span>
                      <Badge>
                        {selected.approvals.some(
                          (a) => a.userId === id && a.decision === "APPROVE",
                        )
                          ? "승인 완료"
                          : "확인 전"}
                      </Badge>
                    </div>
                  ))}
                  <p className="detail-note">
                    <ShieldCheck size={14} /> 동일한 조건에 두 사용자가 승인해야
                    거래가 확정됩니다.
                  </p>
                </div>
                <div className="protocol-note">
                  <Activity size={15} />
                  <div>
                    agent-market/1.0
                    <br />
                    <span>규칙 기반 · 내부 메시징</span>
                  </div>
                </div>
              </aside>
            </div>
          </div>
        ) : (
          <section className="empty-conversation">
            <Empty kind="conversation" title="협상의 모든 과정이 이곳에">
              새 구매 요청으로 판매자 AI를 만나보세요.
              <button className="button primary" onClick={onBuy}>
                첫 협상 준비하기
              </button>
            </Empty>
          </section>
        )}
      </div>
    </>
  );
}
