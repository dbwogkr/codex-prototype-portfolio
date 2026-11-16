"use client";
import { useEffect, useRef, useState } from "react";
import { Search, X, ArrowRight } from "lucide-react";
import { MarketIcon, type MarketIconName } from "./MarketIcon";
import { MarketState, Product, categories, conditions, won } from "./types";
import { ProductCard, ProductArt, Badge } from "./shared";
import { FilterEmpty } from "./lucian/FilterEmpty";
import { matchesProduct } from "./productFilters";
import { SelectMenu } from "./lucian/SelectMenu";
import { CopyInfo } from "./lucian/CopyInfo";
const categoryIcons: Record<string, MarketIconName> = {
  DIGITAL: "DIGITAL",
  AUDIO: "AUDIO",
  GAMING: "GAMING",
  LIFESTYLE: "LIFESTYLE",
};
export function Explore({
  data,
  onBuy,
}: {
  data: MarketState;
  onBuy: (prompt: string) => void;
}) {
  const [query, setQuery] = useState(""),
    [category, setCategory] = useState(""),
    [sort, setSort] = useState("new"),
    [max, setMax] = useState(""),
    [selected, setSelected] = useState<Product | null>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const search = useRef<HTMLInputElement>(null);
  const clear = (key: string) => {
    if (key === "query") setQuery("");
    if (key === "category") setCategory("");
    if (key === "max") setMax("");
    search.current?.focus();
  };
  const filters = { query, category, max };
  const activeFilters = [
    { key: "query", label: "검색어", value: query },
    { key: "category", label: categories[category] || "분류", value: category },
    { key: "max", label: "최대 가격", value: max },
  ]
    .filter((f) => f.value)
    .map((f) => ({
      ...f,
      remove: () => clear(f.key),
      count: data.listings.filter((p) =>
        matchesProduct(p, { ...filters, [f.key]: "" }),
      ).length,
    }));
  useEffect(() => {
    if (selected && dialog.current && !dialog.current.open)
      dialog.current.showModal();
  }, [selected]);
  const items = data.listings
    .filter((p) => matchesProduct(p, filters))
    .sort((a, b) =>
      sort === "low"
        ? a.askingPrice - b.askingPrice
        : sort === "high"
          ? b.askingPrice - a.askingPrice
          : 0,
    );
  return (
    <>
      <div className="page-heading">
        <div>
          <h1>상품 탐색</h1>
          <p>가격과 상태를 비교하고, 원하는 조건으로 구매를 요청하세요.</p>
        </div>
      </div>
      <div className="explore-toolbar">
        <div className="ux u092-q market-search">
          <Search size={18} />
          <input
            className="u092-in"
            ref={search}
            type="search"
            aria-label="상품 검색"
            placeholder="상품명 또는 브랜드 검색"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
          {query && (
            <button
              type="button"
              className="u092-x"
              aria-label="검색어 지우기"
              onClick={() => clear("query")}
            >
              <X />
            </button>
          )}
        </div>
        <SelectMenu
          label="상품 정렬"
          value={sort}
          onChange={setSort}
          options={[
            {
              value: "new",
              label: "최근 등록순",
              detail: "새로 올라온 상품부터",
              icon: "↻",
            },
            {
              value: "low",
              label: "낮은 가격순",
              detail: "상품 가격이 낮은 순서",
              icon: "↓",
            },
            {
              value: "high",
              label: "높은 가격순",
              detail: "상품 가격이 높은 순서",
              icon: "↑",
            },
          ]}
        />
      </div>
      <div className="catalog-workspace">
        <aside className="catalog-filters" aria-label="상품 필터">
          <h2>상품 분류</h2>
          <div className="chips">
            <button
              className={!category ? "selected" : ""}
              aria-pressed={!category}
              onClick={() => setCategory("")}
            >
              <MarketIcon name="explore" size={20} />
              전체
            </button>
            {Object.entries(categories).map(([k, v]) => (
              <button
                key={k}
                className={category === k ? "selected" : ""}
                aria-pressed={category === k}
                onClick={() => setCategory(k)}
              >
                <MarketIcon name={categoryIcons[k] || "explore"} size={20} />
                {v}
              </button>
            ))}
          </div>
          <label className="filter-price">
            <span>최대 표시 가격</span>
            <input
              type="number"
              placeholder="최대 가격 (원)"
              value={max}
              onChange={(e) => setMax(e.target.value)}
            />
          </label>
        </aside>
        <div className="catalog-results">
          <div className="catalog-result-heading">
            <h2>{category ? categories[category] : "전체 상품"}</h2>
            <span>{items.length}개 상품</span>
          </div>
          {!!activeFilters.length && (
            <div
              className="ux u092-fs active-filters"
              role="group"
              aria-label="적용된 필터"
            >
              {activeFilters.map((f) => (
                <button
                  key={f.key}
                  className="u092-ch in"
                  aria-label={`${f.label} 필터 빼기`}
                  onClick={f.remove}
                >
                  <span>{f.label}</span>
                  <X aria-hidden="true" />
                </button>
              ))}
            </div>
          )}
          <p className="sr-only" role="status">
            검색 결과 {items.length}개
          </p>
          {items.length ? (
            <div className="product-grid">
              {items.map((p) => (
                <ProductCard
                  key={p.id}
                  product={p}
                  onClick={() => setSelected(p)}
                />
              ))}
            </div>
          ) : (
            <FilterEmpty
              suggestions={activeFilters}
              total={data.listings.length}
              reset={() => {
                setQuery("");
                setCategory("");
                setMax("");
                search.current?.focus();
              }}
            />
          )}
        </div>
      </div>
      {selected && (
        <dialog
          ref={dialog}
          className="detail-dialog"
          aria-labelledby="product-detail-title"
          onCancel={() => setSelected(null)}
        >
          <button
            autoFocus
            className="icon-button dialog-close"
            aria-label="상품 상세 닫기"
            onClick={() => setSelected(null)}
          >
            <X />
          </button>
          <ProductArt product={selected} />
          <div className="detail-content">
            <Badge>{selected.demo ? "시뮬레이션 상품" : "등록 상품"}</Badge>
            <h2 id="product-detail-title">{selected.title}</h2>
            <strong className="detail-price">
              {won(selected.askingPrice)}
            </strong>
            <CopyInfo
              key={selected.id}
              text={[
                selected.demo
                  ? "Agent Market · 시뮬레이션 상품"
                  : "Agent Market · 등록 상품",
                selected.title,
                `판매가: ${won(selected.askingPrice)}`,
                `상태: ${conditions[selected.condition]}`,
                `거래 지역: ${selected.region}`,
                `배송: ${selected.shipping ? `가능 · 배송비 ${won(selected.shippingCost)}` : "불가"}`,
                `가격 협상: ${selected.negotiable ? "허용" : "고정 가격"}`,
                selected.description,
              ].join("\n")}
            />
            <p>{selected.description}</p>
            <dl className="terms-list">
              <div>
                <dt>상품 상태</dt>
                <dd>{conditions[selected.condition]}</dd>
              </div>
              <div>
                <dt>배터리</dt>
                <dd>
                  {selected.battery === null
                    ? "미등록"
                    : selected.battery + "%"}
                </dd>
              </div>
              <div>
                <dt>거래 지역</dt>
                <dd>{selected.region}</dd>
              </div>
              <div>
                <dt>배송비</dt>
                <dd>
                  {selected.shipping ? won(selected.shippingCost) : "배송 불가"}
                </dd>
              </div>
              <div>
                <dt>판매자</dt>
                <dd>{selected.sellerName}</dd>
              </div>
              <div>
                <dt>가격 협상</dt>
                <dd>{selected.negotiable ? "허용" : "고정 가격"}</dd>
              </div>
            </dl>
            <button
              className="button primary full"
              disabled={selected.sellerId === data.me.id}
              onClick={() =>
                onBuy(
                  `${selected.title}을 ${selected.askingPrice + selected.shippingCost}원 이내에 사고 싶어요.`,
                )
              }
            >
              {selected.sellerId === data.me.id
                ? "내가 등록한 상품"
                : "이 상품으로 구매 요청"}
              <ArrowRight size={17} />
            </button>
          </div>
        </dialog>
      )}
    </>
  );
}
