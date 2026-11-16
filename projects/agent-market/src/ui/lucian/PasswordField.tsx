// Lucian UX/UI Prompt #036 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#036
"use client";
import {
  useId,
  useState,
  type CSSProperties,
  type InputHTMLAttributes,
} from "react";
export function PasswordField({
  label,
  strength = false,
  ...props
}: InputHTMLAttributes<HTMLInputElement> & {
  label: string;
  strength?: boolean;
}) {
  const id = useId();
  const [value, setValue] = useState(""),
    [show, setShow] = useState(false),
    [caps, setCaps] = useState(false);
  const rules = [
    [
      value.length >= (props.minLength || 12),
      `${props.minLength || 12}자 이상`,
    ],
    [/[A-Z]/.test(value), "대문자 포함"],
    [/\d/.test(value), "숫자 포함"],
    [/[^A-Za-z0-9]/.test(value), "특수문자 포함"],
  ] as const;
  const count = rules.filter(([ok]) => ok).length;
  const colors = [
    "var(--ux-accent)",
    "var(--ux-danger)",
    "var(--ux-warn)",
    "var(--ux-accent)",
    "var(--ux-mint)",
  ];
  return (
    <div
      className={`ux u036 field-port ${show ? "is-show" : ""}`}
      style={
        {
          "--lv": strength ? colors[count] : "var(--ux-accent)",
        } as CSSProperties
      }
    >
      <label className="u036-lab" htmlFor={id}>
        {label}
      </label>
      <div className="u036-box">
        <input
          {...props}
          id={id}
          className="u036-in"
          type={show ? "text" : "password"}
          value={value}
          onChange={(e) => setValue(e.target.value)}
          onKeyUp={(e) => setCaps(e.getModifierState("CapsLock"))}
          onBlur={() => setCaps(false)}
          aria-describedby={strength ? `${id}-rules ${id}-help` : undefined}
        />
        <button
          className="u036-eye"
          type="button"
          aria-label={`${label} ${show ? "숨기기" : "보기"}`}
          aria-pressed={show}
          onClick={() => setShow(!show)}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true">
            <g className="u036-lid">
              <path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z" />
            </g>
            <circle className="u036-pupil" cx="12" cy="12" r="3" />
            <path className="u036-slash" d="M4 4l16 16" />
          </svg>
        </button>
      </div>
      {caps && <small role="status">Caps Lock이 켜져 있어요.</small>}
      {strength && (
        <>
          <div className="u036-meter" aria-hidden="true">
            {rules.map((_, i) => (
              <i key={i} className={i < count ? "on" : ""} />
            ))}
          </div>
          <p className="u036-lv">
            <span>비밀번호 권장 조건</span>
            <b aria-live="polite">{count} / 4 충족</b>
          </p>
          <ul className="u036-rules" id={`${id}-rules`}>
            {rules.map(([ok, text]) => (
              <li className={`u036-r ${ok ? "ok" : ""}`} key={text}>
                <i aria-hidden="true">
                  <svg viewBox="0 0 20 20">
                    <path d="M5.5 10.5l3 3 6-6.5" />
                  </svg>
                </i>
                <span>
                  <span className="sr-only">{ok ? "충족: " : "미충족: "}</span>
                  {text}
                </span>
              </li>
            ))}
          </ul>
          <small className="password-help" id={`${id}-help`}>
            {props.minLength || 12}자 이상은 필수이며, 나머지는 권장 조건이에요.
          </small>
        </>
      )}
    </div>
  );
}
