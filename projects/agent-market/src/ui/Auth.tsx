"use client";
import { useState } from "react";
import { ArrowUpRight, ShieldCheck } from "lucide-react";
import { OrbitMark } from "./OrbitMark";
import { AuthCard } from "./lucian/AuthCard";
import { ThemeMenu } from "./lucian/Theme";
type Profile = { id: string; name: string; email: string; demo: boolean };
export function Auth({
  profiles,
  onLogin,
  busy,
}: {
  profiles: Profile[];
  onLogin: (path: string, body: unknown) => Promise<boolean>;
  busy: boolean;
}) {
  const [register, setRegister] = useState(false);
  return (
    <main id="main-content" tabIndex={-1} className="auth-layout">
      <header className="auth-header">
        <a className="brand" href="#">
          <span className="brand-icon">
            <OrbitMark />
          </span>
          agent<span>market</span>
          <i>BETA</i>
        </a>
        <ThemeMenu />
      </header>
      <aside className="auth-intro">
        <div>
          <p className="auth-kicker">에이전트와 함께하는 중고 거래</p>
          <h2>
            상품을 찾고,
            <br />
            조건을 맞추세요.
          </h2>
          <p>
            원하는 가격과 상태를 알려주면 구매 AI와 판매 AI가 조건을 조율합니다.
            합의된 조건을 확인하고 직접 거래를 승인하세요.
          </p>
          <p className="auth-assurance">
            <ShieldCheck size={18} /> 양측 사용자 승인 후 거래 확정
          </p>
        </div>
      </aside>
      <section className="auth-panel">
        <div className="auth-heading">
          <h1>{register ? "계정 만들기" : "로그인"}</h1>
          <p>
            {register
              ? "거래에 사용할 이름과 이메일을 입력하세요."
              : "이메일로 내 거래를 이어가세요."}
          </p>
        </div>
        <AuthCard
          key={String(register)}
          register={register}
          busy={busy}
          onLogin={onLogin}
        />
        <div className="auth-switch-row">
          <span>{register ? "이미 가입하셨나요?" : "처음 이용하시나요?"}</span>
          <button
            className="text-button auth-toggle"
            disabled={busy}
            onClick={() => setRegister(!register)}
          >
            {register ? "이미 계정이 있어요" : "새 계정 만들기"}
          </button>
        </div>
        <p className="auth-guide-note">
          처음 로그인하면 시작 안내를 볼 수 있어요.
        </p>
        {profiles.length > 0 && (
          <>
            <div className="divider">
              <span>체험 계정</span>
            </div>
            <div className="demo-notice">
              시뮬레이션 · 아래 인물과 초기 상품은 모두 가상입니다.
            </div>
            <div className="profile-grid">
              {profiles.map((p) => (
                <button
                  className="profile-button"
                  key={p.id}
                  disabled={busy}
                  onClick={() => onLogin("auth/demo", { id: p.id })}
                >
                  <span
                    className={`person-avatar ${p.id.includes("seller") ? "amber" : ""}`}
                  >
                    {p.name.slice(0, 1)}
                  </span>
                  <span>
                    <strong>
                      {p.name} · {p.id.includes("seller") ? "판매자" : "구매자"}
                    </strong>
                    <small>
                      {p.id.includes("seller")
                        ? "판매 조건과 승인 확인"
                        : "상품 탐색과 협상 시작"}
                    </small>
                  </span>
                  <ArrowUpRight size={17} />
                </button>
              ))}
            </div>
          </>
        )}
      </section>
      <footer className="auth-footer">
        <span>agent market</span>
        시험 버전 · 규칙 기반 에이전트 · 실제 결제 없음
      </footer>
    </main>
  );
}
