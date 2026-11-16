// Lucian UX/UI Prompt #008 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#008
"use client";
import { useEffect, useRef, useState } from "react";
export function CopyInfo({ text }: { text: string }) {
  const [copied, setCopied] = useState(false),
    [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined),
    mounted = useRef(false);
  useEffect(() => {
    mounted.current = true;
    return () => {
      mounted.current = false;
      clearTimeout(timer.current);
    };
  }, []);
  async function copy() {
    if (busy) return;
    setBusy(true);
    setError("");
    setCopied(false);
    clearTimeout(timer.current);
    try {
      await navigator.clipboard.writeText(text);
      if (!mounted.current) return;
      setCopied(true);
      timer.current = setTimeout(() => setCopied(false), 1800);
    } catch {
      if (mounted.current)
        setError(
          "복사 권한을 확인해 주세요. 아래 상품 정보를 직접 선택해 복사할 수도 있어요.",
        );
    } finally {
      if (mounted.current) setBusy(false);
    }
  }
  return (
    <div className={`ux u008 copy-port ${copied ? "is-copied" : ""}`}>
      <div className="u008-box">
        <span className="u008-code">상품 정보 복사</span>
        <button
          className="u008-btn"
          type="button"
          aria-label="상품 정보 복사"
          disabled={busy}
          aria-busy={busy}
          onClick={() => void copy()}
        >
          <svg className="u008-cp" viewBox="0 0 24 24" aria-hidden="true">
            <rect x="8.5" y="8.5" width="11" height="11" rx="2.5" />
            <path d="M15.5 8.5V6.5a2 2 0 0 0-2-2h-7a2 2 0 0 0-2 2v7a2 2 0 0 0 2 2h2" />
          </svg>
          <svg className="u008-ok" viewBox="0 0 24 24" aria-hidden="true">
            <path d="M5.5 12.5l4.2 4.2L18.5 8" />
          </svg>
        </button>
        <span className="u008-tip" role="status">
          {copied ? "복사됨" : ""}
        </span>
      </div>
      {error && (
        <div className="copy-error">
          <p role="alert">{error}</p>
          <textarea
            aria-label="직접 복사할 상품 정보"
            readOnly
            value={text}
            onFocus={(event) => event.currentTarget.select()}
          />
        </div>
      )}
    </div>
  );
}
