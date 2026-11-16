// Lucian UX/UI Prompt #070 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#070
"use client";
import {
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type CSSProperties,
} from "react";
type Notice = { text: string; error: boolean };
type Item = Notice & { id: number; left: number };
export function ToastStack({ notice }: { notice: Notice | null }) {
  const [items, setItems] = useState<Item[]>([]),
    [hover, setHover] = useState(false),
    [focused, setFocused] = useState(false),
    [expanded, setExpanded] = useState(false),
    [heights, setHeights] = useState<number[]>([]);
  const previous = useRef<Notice | null>(null),
    seq = useRef(0),
    zone = useRef<HTMLDivElement>(null);
  const open = hover || focused || expanded;
  useEffect(() => {
    // Removing the focused last toast unmounts the region without a blur event.
    if (!items.length) {
      setHover(false);
      setFocused(false);
      setExpanded(false);
    }
  }, [items.length]);
  useEffect(() => {
    if (notice && notice !== previous.current) {
      const item = { ...notice, id: ++seq.current, left: 4500 };
      setItems((old) => [item, ...old].slice(0, 3));
    }
    previous.current = notice;
  }, [notice]);
  const identity = items.map((i) => i.id).join(",");
  useLayoutEffect(() => {
    const measure = () => {
      const next = Array.from(
        zone.current?.querySelectorAll<HTMLElement>(".u070-t") || [],
      ).map((el) => el.offsetHeight);
      setHeights((old) => (old.join() === next.join() ? old : next));
    };
    measure();
    const obs = new ResizeObserver(measure);
    zone.current?.querySelectorAll(".u070-t").forEach((el) => obs.observe(el));
    return () => obs.disconnect();
  }, [identity]);
  useEffect(() => {
    if (!items.length || items[0].error || open) return;
    let last = performance.now();
    const timer = setInterval(() => {
      const now = performance.now(),
        delta = now - last;
      last = now;
      if (document.hidden) return;
      setItems((old) =>
        old.map((item, i) =>
          i === 0 && !item.error
            ? { ...item, left: Math.max(0, item.left - delta) }
            : item,
        ),
      );
    }, 100);
    return () => clearInterval(timer);
  }, [items[0]?.id, items[0]?.error, open]);
  function dismiss(id: number) {
    const active = zone.current?.contains(document.activeElement);
    setItems((old) => old.filter((i) => i.id !== id));
    if (active) zone.current?.focus();
  }
  if (!items.length) return null;
  let offset = 0;
  return (
    <div className="ux u070 toast-port">
      <div
        ref={zone}
        className="u070-zone"
        role="region"
        aria-label="알림"
        tabIndex={-1}
        style={{
          height: open
            ? heights.reduce((a, b) => a + b + 8, 0)
            : (heights[0] || 68) + (items.length - 1) * 14,
        }}
        onPointerEnter={(e) => {
          if (e.pointerType === "mouse") setHover(true);
        }}
        onPointerLeave={() => setHover(false)}
        onFocus={() => setFocused(true)}
        onBlur={(e) => {
          if (!e.currentTarget.contains(e.relatedTarget)) setFocused(false);
        }}
      >
        {items.map((item, i) => {
          const y = open ? -offset : -i * 14;
          offset += (heights[i] || 68) + 8;
          return (
            <Toast
              key={item.id}
              item={item}
              back={!open && i > 0}
              style={
                {
                  "--y": `${y}px`,
                  "--s": open ? 1 : 1 - i * 0.06,
                  zIndex: 50 - i,
                } as CSSProperties
              }
              dismiss={() => dismiss(item.id)}
              expand={() => setExpanded(!expanded)}
            />
          );
        })}
      </div>
    </div>
  );
}
function Toast({
  item,
  back,
  style,
  dismiss,
  expand,
}: {
  item: Item;
  back: boolean;
  style: CSSProperties;
  dismiss: () => void;
  expand: () => void;
}) {
  const start = useRef<number | null>(null),
    dx = useRef(0),
    [drag, setDrag] = useState<number | null>(null);
  const [leaving, setLeaving] = useState<number | null>(null),
    remove = useRef(dismiss);
  useLayoutEffect(() => {
    remove.current = dismiss;
  });
  useEffect(() => {
    if (item.left === 0) setLeaving(0);
  }, [item.left]);
  useEffect(() => {
    if (leaving === null) return;
    const timer = setTimeout(
      () => remove.current(),
      matchMedia("(prefers-reduced-motion: reduce)").matches ? 0 : 450,
    );
    return () => clearTimeout(timer);
  }, [leaving]);
  const finish = (cancel = false) => {
    if (start.current === null) return;
    start.current = null;
    setDrag(null);
    if (!cancel && Math.abs(dx.current) > 90)
      setLeaving(dx.current > 0 ? 1 : -1);
  };
  return (
    <div
      className={`u070-t ${back ? "back" : ""} ${drag !== null ? "drag" : ""} ${leaving !== null ? `leave ${leaving ? "side" : ""}` : ""}`}
      inert={back}
      role={item.error ? "alert" : "status"}
      style={
        {
          ...style,
          "--dir": leaving || 1,
          "--c": item.error ? "var(--ux-danger)" : "var(--ux-mint)",
          "--dx": `${drag || 0}px`,
          "--o": drag === null ? 1 : Math.max(0.2, 1 - Math.abs(drag) / 260),
          "--left": item.left / 4500,
        } as CSSProperties
      }
      onPointerDown={(e) => {
        if ((e.target as HTMLElement).closest("button")) return;
        start.current = e.clientX;
        dx.current = 0;
        setDrag(0);
        e.currentTarget.setPointerCapture(e.pointerId);
      }}
      onPointerMove={(e) => {
        if (start.current !== null) {
          dx.current = e.clientX - start.current;
          setDrag(dx.current);
        }
      }}
      onPointerUp={() => {
        const click = Math.abs(dx.current) < 5;
        finish();
        if (click) expand();
      }}
      onPointerCancel={() => finish(true)}
    >
      <span className="u070-ic" aria-hidden="true">
        <svg viewBox="0 0 18 18">
          <path d={item.error ? "M9 5v5M9 13h.01" : "M4 9.4l3.2 3.2L14 5.6"} />
        </svg>
      </span>
      <span className="u070-tx">
        <b>{item.text}</b>
      </span>
      <button
        type="button"
        className="u070-x"
        aria-label="알림 닫기"
        onClick={() => setLeaving(0)}
      >
        <svg viewBox="0 0 14 14" aria-hidden="true">
          <path d="M3.5 3.5l7 7M10.5 3.5l-7 7" />
        </svg>
      </button>
      {!item.error && <span className="u070-bar" aria-hidden="true" />}
    </div>
  );
}
