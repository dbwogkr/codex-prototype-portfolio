"use client";
import { useState } from "react";
import { ArrowRight, Search, ShieldCheck, Bot, Check } from "lucide-react";
import { MarketState, Mutation, conditions, strategies, won } from "./types";
import { Info, Empty, ProductCard } from "./shared";
type Intent = {
  keywords: string[];
  suggestedBudget: number | null;
  minBattery: number;
  minCondition: string;
  delivery: string;
};
export function Buy({
  data,
  mutate,
  api,
  busy,
  start,
  initialPrompt = "",
}: {
  data: MarketState;
  mutate: Mutation;
  api: (path: string, body: unknown) => Promise<unknown>;
  busy: boolean;
  start: (requestId: string, listingId: string) => void;
  initialPrompt?: string;
}) {
  const agent = data.me.agents.find((a) => a.role === "BUYER")!;
  const [prompt, setPrompt] = useState(initialPrompt),
    [intent, setIntent] = useState<Intent | null>(null),
    [analyzing, setAnalyzing] = useState(false),
    [error, setError] = useState(""),
    [selected, setSelected] = useState(data.requests[0]?.id || "");
  const active =
    data.requests.find((r) => r.id === selected) || data.requests[0];
  async function analyze() {
    setError("");
    setAnalyzing(true);
    try {
      setIntent((await api("intent", { prompt })) as Intent);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setAnalyzing(false);
    }
  }
  return (
    <>
      <div className="page-heading">
        <div>
          <h1>구매 요청</h1>
          <p>
            상품과 예산을 입력하면, 조건에 맞는 매물을 찾아 가격을 제안합니다.
          </p>
        </div>
        <span className="privacy-label">
          <ShieldCheck size={16} /> 예산은 나만 볼 수 있어요
        </span>
      </div>
      <section className="buy-composer panel">
        <div className="composer-label">
          <h2>찾는 상품과 조건</h2>
          <span className="rule-label">자연어 규칙 분석</span>
        </div>
        <label className="sr-only" htmlFor="buy-prompt">
          원하는 상품
        </label>
        <textarea
          id="buy-prompt"
          value={prompt}
          onChange={(e) => {
            setPrompt(e.target.value);
            setIntent(null);
          }}
          placeholder="아이폰 16을 60만원 정도에 사고 싶어. 배터리가 좋고 큰 흠집 없는 상품을 찾아줘."
          maxLength={1000}
          rows={3}
        />
        <div className="composer-bottom">
          <div className="suggestions">
            {[
              "아이폰 16 62만원 배터리 90% 이상",
              "맥북 에어 100만원 이하",
              "에어팟 Pro 20만원 이하",
            ].map((x) => (
              <button
                key={x}
                onClick={() => {
                  setPrompt(x);
                  setIntent(null);
                }}
              >
                {x}
              </button>
            ))}
          </div>
          <button
            className="button primary"
            aria-busy={analyzing}
            disabled={prompt.trim().length < 2 || analyzing || busy}
            onClick={analyze}
          >
            {analyzing ? "조건 분석 중…" : "구매 조건 분석"}
            {analyzing ? (
              <span className="control-spinner" aria-hidden="true" />
            ) : (
              <ArrowRight size={17} />
            )}
          </button>
        </div>
        {error && (
          <p role="alert" className="inline-error">
            {error}
          </p>
        )}
      </section>
      {intent && (
        <section className="panel permission-panel">
          <div className="section-heading">
            <div>
              <h2>AI에게 맡길 범위를 확인해 주세요</h2>
              <p className="muted">
                분석 결과를 수정할 수 있어요. 예산에는 배송비가 포함됩니다.
              </p>
            </div>
            <ShieldCheck size={23} />
          </div>
          <form
            onSubmit={async (e) => {
              e.preventDefault();
              const f = new FormData(e.currentTarget);
              const result = (await mutate(
                "requests",
                {
                  prompt,
                  keywords: String(f.get("keywords"))
                    .split(/[,\s]+/)
                    .filter(Boolean),
                  maxBudget: Number(f.get("maxBudget")),
                  openingPercent: Number(f.get("openingPercent")),
                  minBattery: Number(f.get("minBattery")),
                  minCondition: f.get("minCondition"),
                  region: f.get("region"),
                  delivery: f.get("delivery"),
                  strategy: f.get("strategy"),
                },
                "POST",
                "구매 요청과 추천 상품을 저장했습니다.",
              )) as { id: string } | null;
              if (result) {
                setSelected(result.id);
                setIntent(null);
              }
            }}
          >
            <div className="form-grid">
              <label>
                상품 키워드
                <input
                  name="keywords"
                  aria-label="상품 키워드"
                  aria-describedby="buy-keywords-help"
                  required
                  defaultValue={intent.keywords.join(" ")}
                  key={intent.keywords.join(" ")}
                />
                <small id="buy-keywords-help">
                  공백으로 구분 · 모든 키워드가 상품명과 일치해야 해요
                </small>
              </label>
              <label>
                총 구매 한도 (원)
                <input
                  name="maxBudget"
                  type="number"
                  min={1000}
                  max={100000000}
                  step={1000}
                  required
                  defaultValue={intent.suggestedBudget || agent.defaultBudget}
                />
              </label>
              <label>
                첫 제안 비율 (%)
                <input
                  name="openingPercent"
                  type="number"
                  min={50}
                  max={100}
                  defaultValue={agent.openingPercent}
                  required
                />
              </label>
              <label>
                배터리 최소 상태 (%)
                <input
                  name="minBattery"
                  type="number"
                  min={0}
                  max={100}
                  defaultValue={intent.minBattery}
                  required
                />
              </label>
              <label>
                상품 상태
                <select name="minCondition" defaultValue={intent.minCondition}>
                  {Object.entries(conditions).map(([k, v]) => (
                    <option key={k} value={k}>
                      {v}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                거래 방식
                <select name="delivery" defaultValue={intent.delivery}>
                  <option value="ANY">직거래 또는 배송</option>
                  <option value="MEETUP">직거래만</option>
                  <option value="SHIPPING">배송만</option>
                </select>
              </label>
              <label>
                희망 지역
                <input
                  name="region"
                  defaultValue={agent.region}
                  maxLength={60}
                />
              </label>
              <label>
                협상 성향
                <select name="strategy" defaultValue={agent.strategy}>
                  {Object.entries(strategies).map(([k, v]) => (
                    <option key={k} value={k}>
                      {v}
                    </option>
                  ))}
                </select>
              </label>
            </div>
            <div className="form-actions">
              <span>
                <Check size={16} /> 협상은 최대 5개 상품 · 최종 거래는 별도 승인
              </span>
              <button className="button primary" disabled={busy}>
                <Search size={17} /> 이 조건으로 매칭하기
              </button>
            </div>
          </form>
        </section>
      )}
      <div className="section-heading recommendation-heading">
        <div>
          <p className="eyebrow">내 구매 요청</p>
          <h2>
            조건에 맞는 상품{" "}
            {active && (
              <span className="count">{active.candidates.length}</span>
            )}
          </h2>
        </div>
        {data.requests.length > 0 && (
          <select
            aria-label="구매 요청 선택"
            value={active?.id || ""}
            onChange={(e) => setSelected(e.target.value)}
            className="request-select"
          >
            {data.requests.map((r) => (
              <option key={r.id} value={r.id}>
                {r.prompt.slice(0, 35)} · {won(r.maxBudget)}
              </option>
            ))}
          </select>
        )}
      </div>
      {active && (
        <div className="request-summary">
          <Bot size={18} />
          <strong>{active.keywords.split("|").join(" · ")}</strong>
          <span>총 예산 {won(active.maxBudget)}</span>
          <span>상태 {conditions[active.minCondition]}</span>
          <small>공개 가격·상태 기반 추천 / 최종 금액은 협상 후 결정</small>
        </div>
      )}
      {!active ? (
        <Empty title="원하는 상품을 한 문장으로 알려주세요">
          조건을 확인하면 등록된 상품을 비교해 드려요.
        </Empty>
      ) : active.candidates.length === 0 ? (
        <Empty
          title="조건에 맞는 등록 상품이 없어요"
          action={
            <button
              className="button secondary"
              onClick={() => document.getElementById("buy-prompt")?.focus()}
            >
              검색 조건 바꾸기 <ArrowRight size={15} />
            </button>
          }
        >
          다른 키워드나 조건으로 새 구매 요청을 만들어 보세요.
        </Empty>
      ) : (
        <div className="product-grid">
          {active.candidates.map((c) => (
            <ProductCard
              key={c.id}
              product={c.listing}
              score={c.score}
              reason={c.reason}
              action={
                c.listing.status === "AVAILABLE" ? "AI 협상 시작" : "거래 불가"
              }
              onClick={
                c.listing.status === "AVAILABLE" && !busy
                  ? () => start(active.id, c.listing.id)
                  : undefined
              }
            />
          ))}
        </div>
      )}
      <Info>
        추천 순위는 공개 정보로 계산합니다. 여러 상품과 각각 협상할 수 있으며,
        한 요청에서 여러 거래를 승인하면 각각 별도의 구매가 됩니다.
      </Info>
    </>
  );
}
