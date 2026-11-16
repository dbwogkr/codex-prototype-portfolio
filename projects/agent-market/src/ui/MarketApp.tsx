"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import {
  LogOut,
  ChevronRight,
  Bell,
  RefreshCw,
  CircleHelp,
} from "lucide-react";
import { OrbitMark } from "./OrbitMark";
import { MarketIcon } from "./MarketIcon";
import { SurfaceMotion } from "./lucian/SurfaceMotion";
import { MarketState, View } from "./types";
import { Auth } from "./Auth";
import { Home } from "./Home";
import { Buy } from "./Buy";
import { Explore } from "./Explore";
import { Sell } from "./Sell";
import { Negotiations } from "./Negotiations";
import { Approvals } from "./Approvals";
import { History } from "./History";
import { Settings } from "./Settings";
import { Tutorial } from "./Tutorial";
import { usePractice } from "./tutorial/usePractice";
import { practiceStep } from "./tutorial/model";
import { ThemeProvider, ThemeMenu } from "./lucian/Theme";
import { ToastStack } from "./lucian/ToastStack";
import { LoadingCard } from "./lucian/Loading";
import { ConnectionIssue } from "./lucian/ConnectionIssue";
const navigation = [
  { id: "home", name: "대시보드" },
  { id: "buy", name: "구매 AI" },
  { id: "explore", name: "상품 탐색" },
  { id: "sell", name: "판매 관리" },
  { id: "negotiations", name: "AI 협상 센터" },
  { id: "approvals", name: "승인 대기함" },
  { id: "history", name: "거래 내역" },
  { id: "settings", name: "설정" },
] as const;
type Profiles = {
  demo: boolean;
  profiles: { id: string; name: string; email: string; demo: boolean }[];
};
class ApiError extends Error {
  constructor(
    public status: number,
    message: string,
  ) {
    super(message);
  }
}
async function call(
  path: string,
  body?: unknown,
  method = body === undefined ? "GET" : "POST",
) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 30000);
  try {
    const response = await fetch(`/api/${path}`, {
      signal: controller.signal,
      method,
      headers:
        body !== undefined ? { "Content-Type": "application/json" } : undefined,
      body: body !== undefined ? JSON.stringify(body) : undefined,
      cache: "no-store",
    });
    const json = await response.json().catch(() => {
      throw new Error("서버 응답을 확인할 수 없습니다.");
    });
    if (!response.ok)
      throw new ApiError(
        response.status,
        json.error + (json.details ? " " + json.details.join(" / ") : ""),
      );
    return json;
  } catch (e) {
    if (e instanceof ApiError) throw e;
    throw new ApiError(
      0,
      method === "GET"
        ? "서버에 연결할 수 없습니다. 연결 상태를 확인하고 새로고침해 주세요."
        : "요청 결과를 확인할 수 없습니다. 새로고침으로 처리 결과를 확인한 뒤 다시 시도해 주세요.",
    );
  } finally {
    clearTimeout(timeout);
  }
}
export function MarketApp() {
  return (
    <ThemeProvider>
      <MarketAppContent />
    </ThemeProvider>
  );
}
function MarketAppContent() {
  const [data, setData] = useState<MarketState | null>(null),
    [profiles, setProfiles] = useState<Profiles>({ demo: false, profiles: [] }),
    [loading, setLoading] = useState(true),
    [busy, setBusy] = useState(false),
    [view, setView] = useState<View>("home"),
    [selected, setSelected] = useState(""),
    [buyPrompt, setBuyPrompt] = useState(""),
    [notice, setNotice] = useState<{ text: string; error: boolean } | null>(
      null,
    );
  const epoch = useRef(0);
  const refreshSequence = useRef(0);
  const mutating = useRef(false);
  const [stale, setStale] = useState(false);
  const {
    progress,
    dispatch: practiceDispatch,
    storageError,
  } = usePractice(data?.me.id);
  const initializedTutorial = useRef("");
  const tutorialReturnView = useRef<View>("home");
  const completedTutorialTrade = useRef("");
  const hasCompletedTrade =
    data?.transactions.some((t) => t.status === "COMPLETED") ?? false;
  const refresh = useCallback(async () => {
    const generation = epoch.current;
    const sequence = ++refreshSequence.current;
    try {
      const next = (await call("state")) as MarketState;
      if (
        generation === epoch.current &&
        sequence === refreshSequence.current
      ) {
        setData(next);
        setStale(false);
      }
    } catch (e) {
      if (
        generation === epoch.current &&
        sequence === refreshSequence.current
      ) {
        setStale(true);
        if (e instanceof ApiError && e.status === 401) setData(null);
      }
      throw e;
    }
  }, []);
  useEffect(() => {
    const v = location.hash.slice(1);
    if (v === "tutorial" || navigation.some((n) => n.id === v))
      setView(v as View);
    void call("auth/profiles")
      .then(setProfiles)
      .catch((e) => setNotice({ text: e.message, error: true }));
    void refresh()
      .catch((e) => {
        if (e.status !== 401) setNotice({ text: e.message, error: true });
      })
      .finally(() => setLoading(false));
  }, [refresh]);
  useEffect(() => {
    if (!data?.me.id) {
      initializedTutorial.current = "";
      completedTutorialTrade.current = "";
      return;
    }
    if (!progress) return;
    if (hasCompletedTrade && completedTutorialTrade.current !== data.me.id) {
      completedTutorialTrade.current = data.me.id;
      practiceDispatch({ type: "real-complete" });
    }
    if (initializedTutorial.current === data.me.id) return;
    initializedTutorial.current = data.me.id;
    if (progress.status === "active" && !hasCompletedTrade) {
      const previousView = location.hash.slice(1);
      tutorialReturnView.current = navigation.some((n) => n.id === previousView)
        ? (previousView as View)
        : "home";
      setView("tutorial");
      history.replaceState(null, "", "#tutorial");
    } else if (location.hash === "#tutorial") {
      setView("home");
      history.replaceState(null, "", "#home");
    }
  }, [data?.me.id, progress, hasCompletedTrade, practiceDispatch]);
  useEffect(() => {
    if (!data) return;
    const interval = setInterval(() => {
      if (document.visibilityState === "visible" && !busy)
        void refresh().catch(() => {
          /* Persistent connection banner handles polling errors. */
        });
    }, 5000);
    return () => clearInterval(interval);
  }, [data?.me.id, busy, refresh]);
  const navigate = (next: View) => {
    setView(next);
    history.replaceState(null, "", `#${next}`);
    window.scrollTo({ top: 0 });
    requestAnimationFrame(() =>
      document.getElementById("main-content")?.focus(),
    );
  };
  const openTutorial = () => {
    if (view !== "tutorial") tutorialReturnView.current = view;
    practiceDispatch({
      type: progress?.status === "done" ? "reset" : "resume",
    });
    navigate("tutorial");
  };
  const pauseTutorial = () => {
    practiceDispatch({ type: "pause" });
    navigate(tutorialReturnView.current);
  };
  const mutate = async (
    path: string,
    body: unknown,
    method = "POST",
    message = "",
  ) => {
    if (mutating.current || stale) return null;
    mutating.current = true;
    setBusy(true);
    setNotice(null);
    try {
      const result = await call(path, body, method);
      if (path === "auth/password") {
        epoch.current++;
        setData(null);
        setStale(false);
        setNotice({
          text: "비밀번호를 변경했습니다. 모든 기기에서 다시 로그인해 주세요.",
          error: false,
        });
        return result;
      }
      try {
        await refresh();
        if (message) setNotice({ text: message, error: false });
      } catch {
        setNotice({
          text: "저장은 완료됐지만 화면을 갱신하지 못했습니다. 다시 저장하지 말고 새로고침해 주세요.",
          error: true,
        });
      }
      return result;
    } catch (e) {
      if (e instanceof ApiError && e.status === 0) setStale(true);
      setNotice({ text: (e as Error).message, error: true });
      return null;
    } finally {
      setBusy(false);
      mutating.current = false;
    }
  };
  async function login(path: string, body: unknown) {
    epoch.current++;
    setData(null);
    setStale(false);
    setBusy(true);
    setNotice(null);
    try {
      await call(path, body);
      setSelected("");
      setBuyPrompt("");
      await refresh();
      navigate("home");
      return true;
    } catch (e) {
      setNotice({ text: (e as Error).message, error: true });
      return false;
    } finally {
      setBusy(false);
    }
  }
  async function logout() {
    if (busy) return;
    epoch.current++;
    setBusy(true);
    try {
      await call("auth/logout", {});
      setData(null);
      setStale(false);
    } catch (e) {
      setNotice({ text: (e as Error).message, error: true });
    } finally {
      setBusy(false);
    }
  }
  const openSession = (id: string) => {
    setSelected(id);
    navigate("negotiations");
  };
  const start = async (requestId: string, listingId: string) => {
    const s = (await mutate("negotiations", { requestId, listingId })) as {
      id: string;
    } | null;
    if (s) openSession(s.id);
  };
  const pending =
    data?.sessions.filter(
      (s) =>
        s.status === "PENDING" &&
        !s.approvals.some(
          (a) => a.userId === data.me.id && a.decision === "APPROVE",
        ),
    ).length || 0;
  return (
    <>
      <a className="skip-link" href="#main-content">
        본문으로 건너뛰기
      </a>
      <ToastStack notice={notice} />
      {loading ? (
        <div className="loading-screen" role="status" aria-busy="true">
          <span className="brand-icon">
            <OrbitMark />
          </span>
          <h1>agent market</h1>
          <p>거래 네트워크를 불러오는 중…</p>
          <LoadingCard />
        </div>
      ) : !data ? (
        <Auth profiles={profiles.profiles} busy={busy} onLogin={login} />
      ) : (
        <div className="app-shell">
          <aside className="sidebar">
            <a className="brand" href="#home" onClick={() => navigate("home")}>
              <span className="brand-icon">
                <OrbitMark />
              </span>
              agent<span>market</span>
              <i>BETA</i>
            </a>
            <div className="workspace-label">마켓과 거래</div>
            <nav aria-label="주 메뉴">
              {navigation.map(({ id, name }) => (
                <button
                  key={id}
                  aria-label={name}
                  className={view === id ? "active" : ""}
                  aria-current={view === id ? "page" : undefined}
                  onClick={() => navigate(id)}
                >
                  <MarketIcon name={id} />
                  <span>{name}</span>
                  {id === "approvals" && pending > 0 && <b>{pending}</b>}
                </button>
              ))}
            </nav>
            <div className="sidebar-bottom">
              <div className="sidebar-profile">
                <span className="person-avatar">
                  {data.me.name.slice(0, 1)}
                </span>
                <div>
                  <strong>{data.me.name}</strong>
                  <small>{data.me.demo ? "시뮬레이션 계정" : "내 계정"}</small>
                </div>
                <button
                  className="icon-button"
                  aria-label="로그아웃"
                  onClick={logout}
                  disabled={busy}
                >
                  <LogOut size={17} />
                </button>
              </div>
            </div>
          </aside>
          <div className="app-main">
            <header className="topbar">
              <a
                className="mobile-brand"
                href="#home"
                aria-label="Agent Market 홈"
                onClick={() => navigate("home")}
              >
                <OrbitMark />
              </a>
              <div className="breadcrumb">
                <span>내 계정</span> <ChevronRight size={13} />
                <strong>
                  {view === "tutorial"
                    ? "첫 거래 체험"
                    : navigation.find((n) => n.id === view)?.name}
                </strong>
              </div>
              <div className="topbar-actions">
                <ThemeMenu />
                <button
                  className="icon-button tutorial-trigger"
                  aria-label="시작 안내 다시 보기"
                  title="시작 안내 다시 보기"
                  onClick={openTutorial}
                >
                  <CircleHelp size={20} />
                </button>
                {profiles.demo && (
                  <label className="profile-switch">
                    <span>체험 계정</span>
                    <select
                      aria-label="데모 계정 전환"
                      value={data.me.demo ? data.me.id : ""}
                      disabled={busy}
                      onChange={(e) => {
                        if (e.target.value)
                          void login("auth/demo", { id: e.target.value });
                      }}
                    >
                      {!data.me.demo && <option value="">내 계정</option>}
                      {profiles.profiles.map((p) => (
                        <option key={p.id} value={p.id}>
                          {p.name} · {p.id.includes("seller") ? "판매" : "구매"}
                        </option>
                      ))}
                    </select>
                  </label>
                )}
                <button
                  className="icon-button refresh-button"
                  aria-label="새로고침"
                  disabled={busy}
                  onClick={() =>
                    void refresh().catch((e) =>
                      setNotice({ text: e.message, error: true }),
                    )
                  }
                >
                  <RefreshCw size={17} />
                </button>
                <button
                  className="icon-button notification-button"
                  aria-label={`승인 대기 ${pending}건`}
                  onClick={() => navigate("approvals")}
                >
                  <Bell size={19} />
                  {pending > 0 && <i />}
                </button>
                <button
                  className="icon-button mobile-logout"
                  aria-label="계정 로그아웃"
                  onClick={logout}
                  disabled={busy}
                >
                  <LogOut size={19} />
                </button>
              </div>
            </header>
            <div className="simulation-banner">
              <span className="simulation-dot" />
              <strong>{profiles.demo ? "로컬 데모" : "시험 운영"}</strong>
              <span>
                {profiles.demo ? "초기 계정·상품은 시뮬레이션입니다. " : ""}규칙
                기반 AI 협상 · 실제 결제 및 외부 게시 없음
              </span>
            </div>
            <main id="main-content" tabIndex={-1}>
              <SurfaceMotion view={view} />
              {stale && <ConnectionIssue retry={refresh} disabled={busy} />}
              {progress &&
                progress.status !== "done" &&
                view !== "tutorial" && (
                  <div
                    className="practice-resume"
                    role="region"
                    aria-label="첫 거래 체험 이어하기"
                  >
                    <span>
                      첫 거래 체험 · {practiceStep(progress) + 1}/5 단계
                    </span>
                    <button className="text-button" onClick={openTutorial}>
                      체험 이어하기 <ChevronRight size={16} />
                    </button>
                  </div>
                )}
              {view === "tutorial" && progress && (
                <Tutorial
                  state={progress}
                  dispatch={practiceDispatch}
                  storageError={storageError}
                  onPause={pauseTutorial}
                  onExplore={() => navigate("explore")}
                />
              )}
              {view === "home" && (
                <Home
                  data={data}
                  navigate={navigate}
                  openSession={openSession}
                />
              )}
              {view === "buy" && (
                <Buy
                  data={data}
                  mutate={mutate}
                  api={call}
                  busy={busy || stale}
                  start={start}
                  initialPrompt={buyPrompt}
                />
              )}
              {view === "explore" && (
                <Explore
                  data={data}
                  onBuy={(prompt) => {
                    setBuyPrompt(prompt);
                    navigate("buy");
                  }}
                />
              )}
              {view === "sell" && (
                <Sell data={data} mutate={mutate} busy={busy || stale} />
              )}
              {view === "negotiations" && (
                <Negotiations
                  data={data}
                  selectedId={selected}
                  onSelect={setSelected}
                  mutate={mutate}
                  busy={busy || stale}
                  onApprove={() => navigate("approvals")}
                  onBuy={() => navigate("buy")}
                />
              )}
              {view === "approvals" && (
                <Approvals
                  data={data}
                  mutate={mutate}
                  busy={busy || stale}
                  onOpen={openSession}
                />
              )}
              {view === "history" && (
                <History
                  data={data}
                  mutate={mutate}
                  busy={busy || stale}
                  onOpen={openSession}
                />
              )}
              {view === "settings" && (
                <Settings data={data} mutate={mutate} busy={busy || stale} />
              )}
              <footer className="page-footer">
                <span>
                  agent market <b>·</b> 거래 확정 전 양측 승인을 확인하세요
                </span>
                <span>MVP / v0.2</span>
              </footer>
            </main>
          </div>
        </div>
      )}
    </>
  );
}
