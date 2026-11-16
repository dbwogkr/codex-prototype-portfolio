// Lucian UX/UI Prompt #090 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#090
"use client";
import { useRef, useState } from "react";
export function ConnectionIssue({
  retry,
  disabled,
}: {
  retry: () => Promise<void>;
  disabled: boolean;
}) {
  const [trying, setTrying] = useState(false),
    [failed, setFailed] = useState(false);
  const lock = useRef(false);
  return (
    <div
      className={`ux u090 connection-port ${failed ? "zap" : ""}`}
      data-s={trying ? "try" : "wait"}
      onAnimationEnd={() => setFailed(false)}
    >
      <div className="u090-h">
        <b>거래 네트워크</b>
        <span className="u090-pill" role="status">
          {trying ? "다시 연결 중" : "연결 확인 필요"}
        </span>
      </div>
      <div className="u090-stage">
        <div className="u090-err">
          <svg className="u090-plug" viewBox="0 0 220 70" aria-hidden="true">
            <g className="u090-L">
              <path className="u090-cord" d="M-14 54C24 54 40 35 72 35" />
              <path className="u090-pr" d="M100 28h14M100 42h14" />
              <rect
                className="u090-bd"
                x="68"
                y="19"
                width="34"
                height="32"
                rx="8"
              />
            </g>
            <g className="u090-spark">
              <path d="M121 20l-2-7M129 24l5-5M113 24l-5-5M121 50l-2 7M129 46l5 5M113 46l-5 5" />
            </g>
            <g className="u090-R">
              <rect
                className="u090-bd"
                x="124"
                y="17"
                width="38"
                height="36"
                rx="9"
              />
              <path className="u090-hole" d="M124 28h6M124 42h6" />
              <circle className="u090-led" cx="153" cy="25" r="3" />
              <path className="u090-cord" d="M162 35C188 35 194 16 236 16" />
            </g>
          </svg>
          <h2 className="u090-t">최신 정보를 확인할 수 없습니다.</h2>
          <p className="u090-s">
            표시된 정보는 이전 상태일 수 있습니다. 연결이 복구될 때까지 거래
            변경을 잠시 멈춥니다.
          </p>
          <p className="u090-s">화면이 열려 있으면 자동으로 다시 확인해요.</p>
        </div>
      </div>
      <button
        type="button"
        className="u090-go"
        disabled={disabled || trying}
        aria-busy={trying}
        onClick={async () => {
          if (lock.current) return;
          lock.current = true;
          setTrying(true);
          setFailed(false);
          try {
            await retry();
          } catch {
            setFailed(true);
          } finally {
            setTrying(false);
            lock.current = false;
          }
        }}
      >
        <svg className="u090-ring" viewBox="0 0 20 20" aria-hidden="true">
          <circle cx="10" cy="10" r="8" />
          <circle cx="10" cy="10" r="8" pathLength="100" />
        </svg>
        <span>연결 다시 확인</span>
      </button>
    </div>
  );
}
