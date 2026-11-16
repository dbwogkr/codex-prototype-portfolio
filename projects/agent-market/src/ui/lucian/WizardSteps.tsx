// Lucian UX/UI Prompt #042 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#042
"use client";
import type { CSSProperties } from "react";
export function WizardSteps({
  step,
  onStep,
}: {
  step: number;
  onStep: (step: number) => void;
}) {
  return (
    <ol className="u042-steps" aria-label="안내 단계">
      <li
        className="u042-line"
        aria-hidden="true"
        style={{ "--p": step / 2 } as CSSProperties}
      >
        <i />
      </li>
      {["내 조건", "AI 협상", "최종 승인"].map((label, i) => (
        <li
          key={label}
          className={`u042-st ${i < step ? "done" : i === step ? "cur" : ""}`}
        >
          <button
            type="button"
            className="u042-dot"
            aria-current={i === step ? "step" : undefined}
            aria-label={`${i + 1}단계 ${label}${i < step ? ", 완료. 눌러서 돌아가기" : i === step ? ", 현재 단계" : ""}`}
            aria-disabled={i >= step}
            tabIndex={i < step ? 0 : -1}
            onClick={() => {
              if (i < step) onStep(i);
            }}
          >
            <span>{i + 1}</span>
            <svg viewBox="0 0 16 16" aria-hidden="true">
              <path d="M3.5 8.4l3 3 6-6.4" />
            </svg>
          </button>
          <small>{label}</small>
        </li>
      ))}
    </ol>
  );
}
