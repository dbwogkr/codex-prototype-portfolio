// Lucian UX/UI Prompt #021 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#021
"use client";
import { createContext, useContext, useEffect, useId, useState } from "react";
import { SunMoon } from "lucide-react";
type Theme = "light" | "dark";
const KEY = "agent-market:theme";
const ThemeContext = createContext({
  theme: "light" as Theme,
  toggle: () => {},
});
export function ThemeProvider({ children }: { children: React.ReactNode }) {
  const [theme, setTheme] = useState<Theme>("light");
  useEffect(() => {
    const media = matchMedia("(prefers-color-scheme: dark)");
    const sync = () => {
      let saved: string | null = null;
      try {
        saved = localStorage.getItem(KEY);
      } catch {
        /* Private browsing. */
      }
      const next =
        saved === "light" || saved === "dark"
          ? saved
          : media.matches
            ? "dark"
            : "light";
      document.documentElement.dataset.theme = next;
      setTheme(next);
    };
    sync();
    media.addEventListener("change", sync);
    window.addEventListener("storage", sync);
    return () => {
      media.removeEventListener("change", sync);
      window.removeEventListener("storage", sync);
    };
  }, []);
  const toggle = () => {
    const next = theme === "light" ? "dark" : "light";
    document.documentElement.dataset.theme = next;
    setTheme(next);
    try {
      localStorage.setItem(KEY, next);
    } catch {
      /* Theme still works for this visit. */
    }
  };
  return (
    <ThemeContext.Provider value={{ theme, toggle }}>
      {children}
    </ThemeContext.Provider>
  );
}
export function ThemePicker() {
  const { theme, toggle } = useContext(ThemeContext);
  return (
    <div className={`ux u021 ${theme === "dark" ? "is-night" : ""}`}>
      <button
        className="u021-sw"
        type="button"
        role="switch"
        aria-checked={theme === "dark"}
        aria-label="어두운 화면"
        onClick={toggle}
      >
        <span className="u021-halo" aria-hidden="true">
          <i />
          <i />
          <i />
        </span>
        <span className="u021-stars" aria-hidden="true">
          {[
            [30, 20, 0, 4],
            [58, 56, -0.6, 3],
            [86, 26, -1.2, 4],
            [44, 72, -1.8, 3],
            [110, 60, -0.9, 2],
            [20, 46, -1.5, 2],
          ].map(([left, top, delay, size], i) => (
            <i
              key={i}
              style={{
                left,
                top,
                animationDelay: `${delay}s`,
                width: size,
                height: size,
              }}
            />
          ))}
        </span>
        <span className="u021-clouds" aria-hidden="true">
          <i />
          <i />
        </span>
        <span className="u021-knob" aria-hidden="true">
          <span className="u021-moon">
            <i />
            <i />
            <i />
          </span>
        </span>
      </button>
      <p className="u021-lab" aria-hidden="true">
        <span>밝은 화면</span>
        <span>어두운 화면</span>
      </p>
    </div>
  );
}
export function ThemeMenu() {
  const id = useId();
  return (
    <div className="theme-menu">
      <button
        className="icon-button"
        aria-label="화면 테마 설정"
        title="화면 테마 설정"
        popoverTarget={id}
      >
        <SunMoon size={19} />
      </button>
      <div id={id} popover="auto" className="theme-popover">
        <h2>화면 테마</h2>
        <ThemePicker />
        <p>이 기기에 선택한 테마를 기억해요.</p>
      </div>
    </div>
  );
}
