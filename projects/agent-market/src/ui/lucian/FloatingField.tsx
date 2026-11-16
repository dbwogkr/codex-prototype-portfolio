// Lucian UX/UI Prompt #025 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#025
"use client";
import { useId, useState, type InputHTMLAttributes } from "react";
export function FloatingField({
  label,
  ...props
}: InputHTMLAttributes<HTMLInputElement> & { label: string }) {
  const id = useId();
  const [value, setValue] = useState(""),
    [focus, setFocus] = useState(false),
    [bad, setBad] = useState(false);
  const up = focus || value.length > 0;
  const ok =
    props.type === "email" &&
    /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(value.trim());
  return (
    <div className="ux u025 field-port">
      <label className="control-label" htmlFor={id}>
        {label}
      </label>
      <div
        className={`u025-f ${up ? "is-up" : ""} ${focus ? "is-focus" : ""} ${ok ? "is-ok" : ""} ${bad && !ok ? "is-bad is-shake" : ""}`}
      >
        <div className="u025-box">
          <input
            {...props}
            id={id}
            className="u025-in"
            value={value}
            aria-invalid={(bad && !ok) || undefined}
            aria-describedby={bad && !ok ? `${id}-help` : undefined}
            onChange={(e) => {
              setValue(e.target.value);
              if (!e.target.value) setBad(false);
            }}
            onFocus={() => setFocus(true)}
            onBlur={(e) => {
              setFocus(false);
              setBad(!!e.target.value && !e.target.validity.valid);
            }}
          />
          {props.type === "email" && (
            <span className="u025-ok" aria-hidden="true">
              <svg viewBox="0 0 14 14">
                <path d="M3 7.3l2.7 2.7L11 4.5" />
              </svg>
            </span>
          )}
        </div>
        <div className="u025-help">
          <span id={`${id}-help`} aria-live="polite">
            {bad && !ok
              ? props.type === "email"
                ? "이메일 형식을 확인해 주세요."
                : `${label} 입력 조건을 확인해 주세요.`
              : ""}
          </span>
        </div>
      </div>
    </div>
  );
}
