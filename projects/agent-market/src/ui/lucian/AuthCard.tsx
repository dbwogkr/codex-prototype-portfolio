// Lucian UX/UI Prompt #062 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#062
"use client";
import { useState } from "react";
import { FloatingField } from "./FloatingField";
import { PasswordField } from "./PasswordField";
export function AuthCard({
  register,
  busy,
  onLogin,
}: {
  register: boolean;
  busy: boolean;
  onLogin: (path: string, body: unknown) => Promise<boolean>;
}) {
  const [shake, setShake] = useState(false);
  return (
    <div
      className={`ux u062 auth-card-port ${shake ? "shake" : ""}`}
      onAnimationEnd={() => setShake(false)}
    >
      <form
        className="u062-pane u062-login"
        aria-busy={busy}
        onSubmit={async (e) => {
          e.preventDefault();
          const body = Object.fromEntries(new FormData(e.currentTarget));
          const ok = await onLogin(
            register ? "auth/register" : "auth/login",
            body,
          );
          if (!ok) setShake(true);
        }}
      >
        {register && (
          <FloatingField
            label="이름"
            name="name"
            minLength={2}
            maxLength={30}
            required
            autoComplete="name"
            disabled={busy}
          />
        )}
        <FloatingField
          label="이메일"
          name="email"
          type="email"
          required
          autoComplete="email"
          disabled={busy}
        />
        <PasswordField
          label="비밀번호"
          name="password"
          required
          minLength={8}
          maxLength={128}
          autoComplete={register ? "new-password" : "current-password"}
          strength={register}
          disabled={busy}
        />
        <button
          className={`u062-go button primary ${busy ? "busy" : ""}`}
          type="submit"
          disabled={busy}
          aria-busy={busy}
          aria-label={busy ? "확인하는 중" : undefined}
        >
          <span>
            {busy ? "확인하는 중…" : register ? "계정 만들기" : "로그인"}
          </span>
          <i aria-hidden="true" />
        </button>
      </form>
    </div>
  );
}
