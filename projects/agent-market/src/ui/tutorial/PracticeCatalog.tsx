"use client";
import { useState } from "react";
import { Search } from "lucide-react";
import { ProductArt } from "../shared";
import { won } from "../types";
import {
  practiceStep,
  searchPractice,
  type Practice,
  type PracticeAction,
} from "./model";

export function PracticeCatalog({
  state,
  dispatch,
}: {
  state: Practice;
  dispatch: (action: PracticeAction) => void;
}) {
  const [query, setQuery] = useState(state.query);
  const products = searchPractice(state.searched ? state.query : "");
  const canSelect = practiceStep(state) === 1;
  const dirty = query.trim() !== state.query;
  return (
    <section className="practice-catalog" aria-label="체험 상품 검색">
      <form
        className="practice-search"
        onSubmit={(e) => {
          e.preventDefault();
          dispatch({ type: "search", query });
        }}
      >
        <label htmlFor="practice-query">상품 검색</label>
        <div>
          <input
            id="practice-query"
            type="search"
            maxLength={100}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="아이폰 16"
            autoComplete="off"
            aria-describedby="practice-search-hint"
          />
          <button className="button primary" type="submit">
            <Search size={17} /> 검색
          </button>
        </div>
        <p id="practice-search-hint">
          검색창에 <strong>아이폰 16</strong>을 입력하고 검색해 보세요.
        </p>
      </form>
      <div className="practice-results" role="status">
        {state.searched
          ? `‘${state.query || "전체"}’ 검색 결과 ${products.length}개`
          : "둘러볼 예시 상품 5개"}
        {canSelect && " · 원하는 색상을 골라 주세요."}
      </div>
      {state.searched && !canSelect && (
        <p className="practice-search-feedback">
          {products.length
            ? "이번 체험은 아이폰 16으로 진행해요."
            : "일치하는 상품이 없어요."}{" "}
          <button
            className="text-button"
            onClick={() => {
              setQuery("아이폰 16");
              document.getElementById("practice-query")?.focus();
            }}
          >
            검색어를 아이폰 16으로 바꾸기
          </button>
        </p>
      )}
      <div className="practice-products">
        {products.map((product) => (
          <article className="practice-product" key={product.id} data-product={product.id}>
            <ProductArt product={product} />
            <div className="practice-product-body">
              <span className="practice-label">체험 상품 · 가상 판매자</span>
              <h3>{product.title}</h3>
              <strong className="product-price">
                {won(product.askingPrice)}
              </strong>
              <p>
                {product.battery
                  ? `배터리 ${product.battery}% · 상태 좋음`
                  : "상태 좋음 · 구성품 포함"}
                <br />
                배송비 무료
              </p>
              <button
                className="button secondary"
                disabled={!canSelect || dirty}
                onClick={() => dispatch({ type: "select", id: product.id })}
              >
                이 상품으로 체험
              </button>
            </div>
          </article>
        ))}
      </div>
    </section>
  );
}
