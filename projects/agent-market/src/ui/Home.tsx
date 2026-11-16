"use client";
import { ArrowRight, Plus, SlidersHorizontal } from "lucide-react";
import { Badge, ProductArt, ProductCard, Stat } from "./shared";
import { MarketState, View, won } from "./types";
import { EmptyFolder } from "./lucian/EmptyFolder";
import { MarketIcon } from "./MarketIcon";

export function Home({
  data,
  navigate,
  openSession,
}: {
  data: MarketState;
  navigate: (v: View) => void;
  openSession: (id: string) => void;
}) {
  const active = data.sessions.filter((s) => s.status === "NEGOTIATING");
  const pending = data.sessions.filter((s) => s.status === "PENDING");
  const buyer = data.me.agents.find((a) => a.role === "BUYER");
  const saved = data.sessions
    .filter(
      (s) =>
        ["CONFIRMED", "COMPLETED"].includes(s.status) &&
        s.buyerId === data.me.id,
    )
    .reduce(
      (sum, s) => sum + s.originalPrice - (s.agreedPrice || s.originalPrice),
      0,
    );

  return (
    <div className="trade-overview">
      <div className="page-heading">
        <div>
          <h1>내 거래</h1>
          <p>{data.me.name}님의 구매·판매 현황</p>
        </div>
        <div className="heading-actions">
          <button className="button secondary" onClick={() => navigate("sell")}>
            <Plus size={17} /> 상품 등록
          </button>
          <button className="button primary" onClick={() => navigate("buy")}>
            구매 요청 만들기 <ArrowRight size={17} />
          </button>
        </div>
      </div>
      <div className="overview-columns">
        <section className="overview-trades">
          {pending.length > 0 && (
            <button
              className="review-callout"
              onClick={() => navigate("approvals")}
            >
              <span>
                <strong>승인을 기다리는 거래 {pending.length}건</strong>
                <small>상품과 합의 금액을 확인하세요.</small>
              </span>
              <span>
                승인 대기함 <ArrowRight size={17} />
              </span>
            </button>
          )}
          <div className="section-heading">
            <h2>
              <MarketIcon name="negotiations" />
              최근 협상 <span className="count">{data.sessions.length}</span>
            </h2>
            <button
              className="text-button"
              onClick={() => navigate("negotiations")}
            >
              전체 보기 <ArrowRight size={15} />
            </button>
          </div>
          {data.sessions.length === 0 ? (
            <div className="overview-empty">
              <EmptyFolder title="첫 협상을 시작해 보세요">
                구매 요청을 만들면 판매 AI와 연결할 수 있어요.
              </EmptyFolder>
              <button
                className="button secondary"
                onClick={() => navigate("buy")}
              >
                구매 요청 만들기
              </button>
            </div>
          ) : (
            <div className="overview-trade-list">
              <div className="trade-list-labels" aria-hidden="true">
                <span>상품 / 거래 상대</span>
                <span>현재 금액 · 상태</span>
              </div>
              {data.sessions.slice(0, 5).map((s) => (
                <button
                  className="session-row"
                  key={s.id}
                  onClick={() => openSession(s.id)}
                >
                  <ProductArt product={s.listing} compact />
                  <div className="session-row-main">
                    <strong>{s.listing.title}</strong>
                    <small>
                      {s.buyerId === data.me.id
                        ? `${s.sellerName}에게 구매`
                        : `${s.buyerName}에게 판매`}{" "}
                      · 제안 {s.turnCount}개
                    </small>
                  </div>
                  <div className="session-row-end">
                    <strong>
                      {won(
                        s.agreedPrice ||
                          s.offers.at(-1)?.price ||
                          s.originalPrice,
                      )}
                    </strong>
                    <Badge status={s.status} />
                  </div>
                  <ArrowRight className="session-row-arrow" size={16} />
                </button>
              ))}
            </div>
          )}
          <section className="overview-activity">
            <h2>최근 활동</h2>
            {data.audits.length === 0 ? (
              <p className="muted">거래를 시작하면 여기에 기록됩니다.</p>
            ) : (
              <ol>
                {data.audits.slice(0, 3).map((a) => (
                  <li key={a.id}>
                    <p>{a.detail}</p>
                    <time dateTime={a.createdAt}>
                      {new Date(a.createdAt).toLocaleString("ko-KR", {
                        month: "numeric",
                        day: "numeric",
                        hour: "2-digit",
                        minute: "2-digit",
                        timeZone: "Asia/Seoul",
                      })}
                    </time>
                  </li>
                ))}
              </ol>
            )}
          </section>
        </section>
        <aside className="overview-aside">
          <section
            className="overview-summary"
            aria-labelledby="trade-summary-title"
          >
            <h2 id="trade-summary-title">거래 요약</h2>
            <div className="stats-grid">
              <Stat
                label="협상 중"
                value={active.length}
                detail="가격을 조율하고 있어요"
              />
              <Stat
                label="승인 대기"
                value={pending.length}
                detail="양측 확인 후 거래 확정"
              />
              <Stat
                label="확정된 거래"
                value={
                  data.transactions.filter((t) => t.status !== "CANCELLED")
                    .length
                }
                detail="지급·수령 상태를 확인하세요"
              />
              <Stat
                label="구매 절약액"
                value={won(saved)}
                detail="확정된 구매의 최초가 대비"
              />
            </div>
          </section>
          <section className="buyer-brief">
            <div className="section-heading">
              <h2>내 구매 기준</h2>
              <button
                className="icon-button"
                aria-label="설정 열기"
                onClick={() => navigate("settings")}
              >
                <SlidersHorizontal size={17} />
              </button>
            </div>
            <dl>
              <div>
                <dt>기본 예산</dt>
                <dd>{won(buyer?.defaultBudget || 0)}</dd>
              </div>
              <div>
                <dt>거래 지역</dt>
                <dd>{buyer?.region || "미설정"}</dd>
              </div>
            </dl>
            <p>
              새 구매 요청에 적용됩니다.
              <br />
              최대 예산은 상대에게 공개되지 않아요.
            </p>
          </section>
        </aside>
      </div>
      <section className="overview-catalog">
        <div className="section-heading">
          <h2>
            <MarketIcon name="explore" />
            새로 올라온 상품
          </h2>
          <button className="text-button" onClick={() => navigate("explore")}>
            상품 탐색 <ArrowRight size={15} />
          </button>
        </div>
        {data.listings.length === 0 ? (
          <p className="catalog-empty">
            아직 등록된 상품이 없습니다. 상품이 올라오면 여기에서 확인할 수
            있어요.
          </p>
        ) : (
          <div className="product-grid home-products">
            {data.listings.slice(0, 4).map((p) => (
              <ProductCard
                product={p}
                key={p.id}
                action="탐색하기"
                onClick={() => navigate("explore")}
              />
            ))}
          </div>
        )}
      </section>
    </div>
  );
}
