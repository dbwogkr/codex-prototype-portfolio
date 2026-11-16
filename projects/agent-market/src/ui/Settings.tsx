"use client";
import { useState } from "react";
import { HelpAccordion } from "./lucian/HelpAccordion";
import { ShieldCheck, Network, PlugZap } from "lucide-react";
import { MarketState, Mutation, strategies } from "./types";
import { AgentAvatar, Info, Badge } from "./shared";
import { AccountSecurity } from "./AccountSecurity";
import { ThemePicker } from "./lucian/Theme";
import { Billing } from "./Billing";
export function Settings({
  data,
  mutate,
  busy,
}: {
  data: MarketState;
  mutate: Mutation;
  busy: boolean;
}) {
  const [tab, setTab] = useState("general");
  const tabs = [
    { id: "general", label: "에이전트·계정" },
    { id: "billing", label: "구독·수수료" },
    { id: "faq", label: "자주 묻는 질문" },
  ];
  return (
    <>
      <div className="page-heading">
        <div>
          <p className="eyebrow">환경 설정</p>
          <h1>설정</h1>
          <p>에이전트, 계정, 화면 설정과 이용 안내를 확인하세요.</p>
        </div>
      </div>
      <div className="settings-tabs" role="tablist" aria-label="설정 메뉴">
        {tabs.map(({ id, label }) => (
          <button
            key={id}
            type="button"
            role="tab"
            id={"settings-tab-" + id}
            aria-controls={"settings-panel-" + id}
            aria-selected={tab === id}
            tabIndex={tab === id ? 0 : -1}
            onClick={() => setTab(id)}
            onKeyDown={(event) => {
              if (
                !["ArrowLeft", "ArrowRight", "Home", "End"].includes(event.key)
              )
                return;
              event.preventDefault();
              const index = tabs.findIndex((item) => item.id === tab);
              const next =
                tabs[
                  event.key === "Home"
                    ? 0
                    : event.key === "End"
                      ? tabs.length - 1
                      : (index +
                          (event.key === "ArrowRight" ? 1 : -1) +
                          tabs.length) %
                        tabs.length
                ].id;
              setTab(next);
              document.getElementById("settings-tab-" + next)?.focus();
            }}
          >
            {label}
          </button>
        ))}
      </div>
      <div
        role="tabpanel"
        id="settings-panel-general"
        aria-labelledby="settings-tab-general"
        hidden={tab !== "general"}
      >
        <div className="settings-grid">
          {data.me.agents.map((a) => (
            <section className="panel" key={a.id}>
              <div className="agent-identity">
                <AgentAvatar seller={a.role === "SELLER"} />
                <div>
                  <h2>{a.role === "BUYER" ? "구매 AI" : "판매 AI"}</h2>
                  <span>규칙 기반 협상 엔진</span>
                </div>
                <Badge>활성</Badge>
              </div>
              <form
                className="form-stack"
                key={a.name + a.strategy + a.defaultBudget}
                onSubmit={(e) => {
                  e.preventDefault();
                  const f = new FormData(e.currentTarget);
                  void mutate(
                    `agents/${a.role}`,
                    {
                      name: f.get("name"),
                      strategy: f.get("strategy"),
                      defaultBudget: Number(f.get("defaultBudget")),
                      openingPercent: Number(f.get("openingPercent")),
                      region: f.get("region"),
                      maxTurns: Number(f.get("maxTurns")),
                    },
                    "PATCH",
                    "에이전트 설정을 저장했습니다. 새 요청부터 적용됩니다.",
                  );
                }}
              >
                <label>
                  에이전트 이름
                  <input
                    name="name"
                    required
                    minLength={2}
                    maxLength={30}
                    defaultValue={a.name}
                  />
                </label>
                <label>
                  기본 협상 성향
                  <select name="strategy" defaultValue={a.strategy}>
                    {Object.entries(strategies).map(([k, v]) => (
                      <option key={k} value={k}>
                        {v}
                      </option>
                    ))}
                  </select>
                </label>
                <label>
                  기본 구매 예산 (원)
                  <input
                    name="defaultBudget"
                    type="number"
                    min={1000}
                    max={100000000}
                    required
                    defaultValue={a.defaultBudget}
                  />
                  <small>구매 요청마다 확인 후 저장됩니다.</small>
                </label>
                <label>
                  첫 구매 제안 비율 (%)
                  <input
                    name="openingPercent"
                    type="number"
                    min={50}
                    max={100}
                    required
                    defaultValue={a.openingPercent}
                  />
                </label>
                <label>
                  기본 거래 지역
                  <input
                    name="region"
                    required
                    minLength={2}
                    maxLength={60}
                    defaultValue={a.region}
                  />
                </label>
                <label>
                  세션당 최대 메시지 수
                  <select name="maxTurns" defaultValue={a.maxTurns}>
                    {[4, 6, 8, 10, 12].map((n) => (
                      <option key={n} value={n}>
                        {n}턴
                      </option>
                    ))}
                  </select>
                </label>
                <button className="button primary" disabled={busy}>
                  {a.role === "BUYER" ? "구매" : "판매"} AI 설정 저장
                </button>
              </form>
            </section>
          ))}
        </div>
        <Info>
          진행 중인 협상에는 생성 당시의 권한이 유지됩니다. 판매 최저가와 상품별
          성향은 판매 관리에서 설정합니다.
        </Info>
        {!data.me.demo && <AccountSecurity mutate={mutate} busy={busy} />}
        <section className="panel appearance-panel">
          <div>
            <h2>화면 테마</h2>
            <p className="muted">
              밝은 화면과 어두운 화면을 선택하세요. 이 기기에 설정을 기억합니다.
            </p>
          </div>
          <ThemePicker />
        </section>
        <section className="panel integration-panel">
          <h2>네트워크 및 외부 연동</h2>
          <div>
            <Network />
            <span>
              <strong>Agent Market 내부 네트워크</strong>
              <small>실제 DB 메시징 · agent-market/1.0</small>
            </span>
            <Badge>연결됨</Badge>
          </div>
          <div>
            <PlugZap />
            <span>
              <strong>가상 외부 플랫폼 어댑터</strong>
              <small>시뮬레이션만 지원 · 실제 게시 없음</small>
            </span>
            <Badge>시뮬레이션</Badge>
          </div>
          <div>
            <ShieldCheck />
            <span>
              <strong>LLM · 상품 대금 결제 · 외부 A2A</strong>
              <small>
                미연동 · 구독과 서비스 이용료는 구독·수수료 탭에서 확인
              </small>
            </span>
            <Badge>미연동</Badge>
          </div>
        </section>
      </div>
      <div
        role="tabpanel"
        id="settings-panel-billing"
        aria-labelledby="settings-tab-billing"
        hidden={tab !== "billing"}
      >
        <Billing data={data} mutate={mutate} busy={busy} />
      </div>
      <div
        role="tabpanel"
        id="settings-panel-faq"
        aria-labelledby="settings-tab-faq"
        hidden={tab !== "faq"}
      >
        <HelpAccordion />
      </div>
    </>
  );
}
