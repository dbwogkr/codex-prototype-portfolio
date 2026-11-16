// Lucian UX/UI Prompt #039 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#039
"use client";
import {
  useId,
  useLayoutEffect,
  useRef,
  useState,
  type CSSProperties,
} from "react";
export function PillTabs({
  labels,
  selected,
  onSelect,
  children,
}: {
  labels: string[];
  selected: number;
  onSelect: (index: number) => void;
  children: React.ReactNode;
}) {
  const id = useId(),
    tabs = useRef<HTMLDivElement>(null),
    panel = useRef<HTMLDivElement>(null),
    previous = useRef(selected);
  const [pill, setPill] = useState({ x: 5, w: 80 });
  useLayoutEffect(() => {
    const move = () => {
      const el =
        tabs.current?.querySelectorAll<HTMLButtonElement>("[role=tab]")[
          selected
        ];
      if (el) setPill({ x: el.offsetLeft, w: el.offsetWidth });
    };
    move();
    const observer = new ResizeObserver(move);
    if (tabs.current) observer.observe(tabs.current);
    return () => observer.disconnect();
  }, [selected]);
  useLayoutEffect(() => {
    const dir = selected > previous.current ? 1 : -1,
      changed = selected !== previous.current;
    previous.current = selected;
    if (!changed || matchMedia("(prefers-reduced-motion: reduce)").matches)
      return;
    const animations = Array.from(
      panel.current?.querySelectorAll(".transaction-card, .context-empty") || [],
    ).map((el, i) =>
      el.animate(
        [
          { transform: `translateX(${dir * 70}%)`, opacity: 0 },
          { transform: "none", opacity: 1 },
        ],
        {
          duration: 550,
          easing: "cubic-bezier(.34,1.45,.64,1)",
          delay: i * 45,
          fill: "backwards",
        },
      ),
    );
    return () => animations.forEach((a) => a.cancel());
  }, [selected]);
  return (
    <div className="ux u039 tabs-port">
      <div
        className="u039-tabs"
        ref={tabs}
        role="tablist"
        aria-label="거래 유형"
      >
        <span
          className="u039-pill"
          aria-hidden="true"
          style={
            { "--x": `${pill.x}px`, "--w": `${pill.w}px` } as CSSProperties
          }
        />
        {labels.map((label, i) => (
          <button
            type="button"
            className="u039-tab"
            role="tab"
            key={label}
            id={`${id}-${i}`}
            aria-controls={`${id}-panel`}
            aria-selected={selected === i}
            tabIndex={selected === i ? 0 : -1}
            onClick={() => onSelect(i)}
            onKeyDown={(e) => {
              let next = i;
              if (e.key === "ArrowRight") next = (i + 1) % labels.length;
              else if (e.key === "ArrowLeft")
                next = (i + labels.length - 1) % labels.length;
              else if (e.key === "Home") next = 0;
              else if (e.key === "End") next = labels.length - 1;
              else return;
              e.preventDefault();
              onSelect(next);
              tabs.current
                ?.querySelectorAll<HTMLButtonElement>("[role=tab]")
                [next].focus();
            }}
          >
            {label}
          </button>
        ))}
      </div>
      <div
        className="u039-panel"
        ref={panel}
        role="tabpanel"
        id={`${id}-panel`}
        aria-labelledby={`${id}-${selected}`}
        tabIndex={0}
      >
        {children}
      </div>
    </div>
  );
}
