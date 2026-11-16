import type { ReactNode } from "react";

// Agent Market's own 24px navigation and category marks.
const marks = {
  home: (
    <>
      <path className="market-icon-fill" d="M3 10 12 3l9 7v10H3Z" />
      <path d="m3 10 9-7 9 7M5 9v11h14V9M10 20v-7h4v7" />
    </>
  ),
  buy: (
    <>
      <circle className="market-icon-fill" cx="10" cy="10" r="7" />
      <circle cx="10" cy="10" r="6" />
      <path d="M10 7v6M7 10h6m2 5 6 6m-5 0h5v-5" />
    </>
  ),
  explore: (
    <>
      <rect
        className="market-icon-fill"
        x="3"
        y="3"
        width="8"
        height="8"
        rx="2"
      />
      <rect x="3" y="3" width="7" height="7" rx="1.5" />
      <path d="M15 4h5v6h-5zM4 15h6v5H4z" />
      <circle cx="17.5" cy="17.5" r="3.5" />
    </>
  ),
  sell: (
    <>
      <path className="market-icon-fill" d="M3 4h10l8 8-9 9-9-9Z" />
      <path d="M11 3H4a1 1 0 0 0-1 1v7l9 10 9-9-6-6M7 7h.01M18 2v6m-3-3h6" />
    </>
  ),
  negotiations: (
    <>
      <path className="market-icon-fill" d="M3 4h13v10H8l-5 4Z" />
      <path d="M16 10V5a1 1 0 0 0-1-1H4a1 1 0 0 0-1 1v12l5-4h3m1 0h8a1 1 0 0 1 1 1v7l-4-3h-5zM7 8h5" />
    </>
  ),
  approvals: (
    <>
      <path className="market-icon-fill" d="M5 3h11l4 4v14H5Z" />
      <path d="M15 3H6a1 1 0 0 0-1 1v16a1 1 0 0 0 1 1h13V7l-4-4v5h4m-11 6 3 3 5-6" />
    </>
  ),
  history: (
    <>
      <circle className="market-icon-fill" cx="13" cy="12" r="8" />
      <path d="M4 9a8.5 8.5 0 1 1 0 6M3 4v5h5m5-2v5l3 2" />
    </>
  ),
  settings: (
    <>
      <path className="market-icon-fill" d="M3 5h18v14H3Z" />
      <path d="M3 6h7m4 0h7M3 12h12m4 0h2M3 18h3m4 0h11M10 3v6m5 0v6M6 15v6" />
    </>
  ),
  DIGITAL: (
    <>
      <rect
        className="market-icon-fill"
        x="6"
        y="2"
        width="12"
        height="20"
        rx="2"
      />
      <rect x="6" y="2" width="12" height="20" rx="2" />
      <path d="M10 5h4m-3 14h2" />
    </>
  ),
  AUDIO: (
    <>
      <path className="market-icon-fill" d="M3 12h4v8H3zm14 0h4v8h-4z" />
      <path d="M4 13V9a8 8 0 0 1 16 0v4M3 12h4v8H3zm14 0h4v8h-4z" />
    </>
  ),
  GAMING: (
    <>
      <path
        className="market-icon-fill"
        d="M6 7h12l3 11-4 1-3-3h-4l-3 3-4-1Z"
      />
      <path d="M8 6h8c3 0 4 5 5 11 0 3-3 3-6-1H9c-3 4-6 4-6 1 1-6 2-11 5-11ZM7 9v5m-2-2h4m6-2h.01m3 3h.01" />
    </>
  ),
  LIFESTYLE: (
    <>
      <path className="market-icon-fill" d="M6 4h12v11H6z" />
      <path d="M6 13V6a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v7M3 10v7h18v-7M6 17v4m12-4v4M3 13h18" />
    </>
  ),
} satisfies Record<string, ReactNode>;

export type MarketIconName = keyof typeof marks;

export function MarketIcon({
  name,
  size = 24,
}: {
  name: MarketIconName;
  size?: number;
}) {
  return (
    <svg
      className="market-icon"
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.65"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      {marks[name]}
    </svg>
  );
}
