// Lucian UX/UI Prompt #031 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#031
"use client";
import { useEffect, useId, useRef, useState, type CSSProperties } from "react";

type Option = { value: string; label: string; detail: string; icon: string };
export function SelectMenu({
  label,
  value,
  options,
  onChange,
}: {
  label: string;
  value: string;
  options: Option[];
  onChange: (value: string) => void;
}) {
  const id = useId(),
    root = useRef<HTMLDivElement>(null),
    button = useRef<HTMLButtonElement>(null),
    list = useRef<HTMLUListElement>(null),
    text = useRef<HTMLSpanElement>(null);
  const selected = Math.max(
    0,
    options.findIndex((option) => option.value === value),
  );
  const [open, setOpen] = useState(false),
    [active, setActive] = useState(selected);
  const typed = useRef(""),
    timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined),
    motion = useRef<Animation | undefined>(undefined);
  useEffect(() => {
    if (!open) return;
    list.current?.focus({ preventScroll: true });
    const outside = (event: PointerEvent) => {
      if (!root.current?.contains(event.target as Node)) setOpen(false);
    };
    document.addEventListener("pointerdown", outside);
    return () => document.removeEventListener("pointerdown", outside);
  }, [open]);
  useEffect(
    () => () => {
      clearTimeout(timer.current);
      motion.current?.cancel();
    },
    [],
  );
  const close = (refocus: boolean) => {
    setOpen(false);
    typed.current = "";
    clearTimeout(timer.current);
    if (refocus) button.current?.focus({ preventScroll: true });
  };
  const show = () => {
    setActive(selected);
    setOpen(true);
  };
  const choose = (index: number) => {
    onChange(options[index].value);
    close(true);
    motion.current?.cancel();
    if (!matchMedia("(prefers-reduced-motion: reduce)").matches)
      motion.current = text.current?.animate(
        [
          { transform: "translateY(8px)", opacity: 0 },
          { transform: "none", opacity: 1 },
        ],
        { duration: 380, easing: "cubic-bezier(.34,1.45,.64,1)" },
      );
  };
  const icon = (option: Option) => (
    <span
      className="u031-flag"
      style={{ "--c": "var(--ux-accent)" } as CSSProperties}
      aria-hidden="true"
    >
      {option.icon}
    </span>
  );
  return (
    <div
      ref={root}
      className={`ux u031 select-port ${open ? "is-open" : ""}`}
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) close(false);
      }}
    >
      <div className="u031-f">
        <span className="u031-lab" id={`${id}-label`}>
          {label}
        </span>
        <button
          ref={button}
          type="button"
          className="u031-btn"
          aria-label={label}
          aria-describedby={`${id}-value`}
          aria-haspopup="listbox"
          aria-expanded={open}
          aria-controls={id}
          onClick={() => (open ? close(true) : show())}
          onKeyDown={(event) => {
            if (["ArrowDown", "ArrowUp"].includes(event.key)) {
              event.preventDefault();
              show();
            }
          }}
        >
          {icon(options[selected])}
          <span className="u031-v" ref={text} id={`${id}-value`}>
            <b>{options[selected].label}</b>
            <small>{options[selected].detail}</small>
          </span>
          <svg className="u031-car" viewBox="0 0 18 18" aria-hidden="true">
            <path d="M4.5 7l4.5 4.5L13.5 7" />
          </svg>
        </button>
        <ul
          id={id}
          ref={list}
          className={`u031-list ${open ? "is-open" : ""}`}
          role="listbox"
          tabIndex={-1}
          aria-labelledby={`${id}-label`}
          aria-hidden={!open}
          inert={!open}
          aria-activedescendant={`${id}-${active}`}
          onKeyDown={(event) => {
            const key = event.key;
            if (
              [
                "ArrowDown",
                "ArrowUp",
                "Home",
                "End",
                "Enter",
                " ",
                "Escape",
              ].includes(key)
            )
              event.preventDefault();
            if (key === "ArrowDown")
              setActive(Math.min(options.length - 1, active + 1));
            else if (key === "ArrowUp") setActive(Math.max(0, active - 1));
            else if (key === "Home") setActive(0);
            else if (key === "End") setActive(options.length - 1);
            else if (key === "Enter" || key === " ") choose(active);
            else if (key === "Escape") {
              event.stopPropagation();
              close(true);
            } else if (key === "Tab") close(false);
            else if (key.length === 1) {
              typed.current += key.toLowerCase();
              clearTimeout(timer.current);
              timer.current = setTimeout(() => {
                typed.current = "";
              }, 600);
              const hit = options.findIndex((option) =>
                option.label.toLowerCase().startsWith(typed.current),
              );
              if (hit >= 0) setActive(hit);
            }
          }}
        >
          <li
            className="u031-hl"
            role="presentation"
            aria-hidden="true"
            style={{ "--i": active } as CSSProperties}
          />
          {options.map((option, index) => (
            <li
              key={option.value}
              id={`${id}-${index}`}
              className="u031-o"
              role="option"
              aria-label={option.label}
              aria-selected={selected === index}
              onPointerMove={() => setActive(index)}
              onClick={() => choose(index)}
            >
              {icon(option)}
              {option.label}
              <svg className="u031-ck" viewBox="0 0 18 18" aria-hidden="true">
                <path d="M4 9.5l3.5 3.5L14 6" />
              </svg>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}
