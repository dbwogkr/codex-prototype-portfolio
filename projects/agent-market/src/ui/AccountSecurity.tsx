"use client";
import { useState } from "react";
import type { Mutation } from "./types";
import { PasswordField } from "./lucian/PasswordField";

export function AccountSecurity({
  mutate,
  busy,
}: {
  mutate: Mutation;
  busy: boolean;
}) {
  const [error, setError] = useState("");
  return (
    <section className="panel account-security">
      <h2>계정 보안</h2>
      <p>
        비밀번호를 변경하면 PC와 휴대폰을 포함한 모든 기기에서 로그아웃됩니다.
      </p>
      <form
        className="form-stack"
        onSubmit={async (e) => {
          e.preventDefault();
          setError("");
          const form = new FormData(e.currentTarget);
          if (form.get("newPassword") !== form.get("confirmPassword")) {
            setError("새 비밀번호가 일치하지 않습니다.");
            return;
          }
          await mutate("auth/password", {
            currentPassword: form.get("currentPassword"),
            newPassword: form.get("newPassword"),
          });
        }}
      >
        <PasswordField
          label="현재 비밀번호"
          name="currentPassword"
          required
          maxLength={128}
          autoComplete="current-password"
          disabled={busy}
        />
        <PasswordField
          label="새 비밀번호"
          name="newPassword"
          required
          minLength={12}
          maxLength={128}
          autoComplete="new-password"
          strength
          disabled={busy}
        />
        <PasswordField
          label="새 비밀번호 확인"
          name="confirmPassword"
          required
          minLength={12}
          maxLength={128}
          autoComplete="new-password"
          disabled={busy}
        />
        {error && <p role="alert">{error}</p>}
        <button className="button primary" disabled={busy}>
          비밀번호 변경 및 모든 기기 로그아웃
        </button>
      </form>
    </section>
  );
}
