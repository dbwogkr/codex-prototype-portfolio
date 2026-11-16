// Lucian UX/UI Prompt #092 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#092
"use client";
import type { CSSProperties } from "react";
export type FilterSuggestion = {
  key: string;
  label: string;
  count: number;
  remove: () => void;
};
export function FilterEmpty({
  suggestions,
  reset,
  total,
}: {
  suggestions: FilterSuggestion[];
  reset: () => void;
  total: number;
}) {
  const options = suggestions
    .filter((s) => s.count > 0)
    .sort((a, b) => b.count - a.count)
    .slice(0, 2);
  return (
    <div className="ux u092 empty filter-empty-port">
      <div className="u092-area">
        <div className="u092-none">
          <div className="u092-art" aria-hidden="true">
            <svg viewBox="0 0 150 92">
              <path className="u092-shelf" d="M8 30h134M8 56h134M8 82h134" />
              <g className="u092-lens">
                <circle cx="34" cy="38" r="20" />
                <path className="gl" d="M24 30a12 12 0 0 1 8-5" />
                <path d="M48 52l14 14" />
              </g>
            </svg>
          </div>
          <h3 className="u092-nt">검색 결과가 없어요</h3>
          <p className="u092-ns">
            {options.length
              ? "조건 하나를 풀면 상품을 찾을 수 있어요."
              : total
                ? "검색어나 가격 조건을 바꿔보세요."
                : "아직 공개된 상품이 없어요."}
          </p>
          <div className="u092-sgs">
            {options.map((s, i) => (
              <button
                key={s.key}
                className="u092-sg"
                style={{ "--i": i } as CSSProperties}
                onClick={s.remove}
                aria-label={`${s.label} 조건을 빼면 ${s.count}개`}
              >
                <s>{s.label}</s>
                <span>
                  빼면 <b>{s.count}개</b>
                </span>
                <svg viewBox="0 0 15 15" aria-hidden="true">
                  <path d="M3 7.5h9M8.5 4l3.5 3.5L8.5 11" />
                </svg>
              </button>
            ))}
          </div>
          {suggestions.length > 0 && (
            <button className="u092-rs" onClick={reset}>
              조건 모두 초기화 · {total}개
            </button>
          )}
        </div>
      </div>
    </div>
  );
}
