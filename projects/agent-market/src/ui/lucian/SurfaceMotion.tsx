// Lucian UX/UI Prompt #050 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#050
"use client";
import { useEffect } from "react";

// The requested subtle motion is adapted to existing responsive surfaces.
// No news read-state is added: these cards retain their actual market actions.
export function SurfaceMotion({ view }: { view: string }) {
  useEffect(() => {
    const root = document.getElementById("main-content");
    if (!root) return;
    const motion = matchMedia("(prefers-reduced-motion: reduce)");
    const pointer = matchMedia("(hover: hover) and (pointer: fine)");
    const selector =
      ".stat, .product-card, .agent-panel, .next-action, .panel, .context-empty, .approval-card, .transaction-card";
    let active: HTMLElement | null = null;
    let frame = 0;
    const touched = new Set<HTMLElement>();
    function reset() {
      cancelAnimationFrame(frame);
      if (!active) return;
      active.classList.remove("is-live");
      active.style.setProperty("--rx", "0deg");
      active.style.setProperty("--ry", "0deg");
      active = null;
    }
    function move(event: PointerEvent) {
      if (motion.matches || !pointer.matches || event.pointerType === "touch")
        return reset();
      const target = event.target instanceof Element ? event.target : null;
      const surface = target?.closest<HTMLElement>(selector);
      if (
        !surface ||
        !root?.contains(surface) ||
        target?.closest("input, textarea, select, [role=listbox]") ||
        (surface.contains(document.activeElement) &&
          document.activeElement?.matches("input, textarea, select"))
      )
        return reset();
      if (active !== surface) reset();
      active = surface;
      touched.add(surface);
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(() => {
        if (active !== surface) return;
        const r = surface.getBoundingClientRect();
        const x = Math.max(0, Math.min(1, (event.clientX - r.left) / r.width));
        const y = Math.max(0, Math.min(1, (event.clientY - r.top) / r.height));
        surface.classList.add("motion-surface", "is-live");
        surface.style.setProperty("--mx", `${(x * 100).toFixed(1)}%`);
        surface.style.setProperty("--my", `${(y * 100).toFixed(1)}%`);
        surface.style.setProperty("--ry", `${((x - 0.5) * 3.6).toFixed(2)}deg`);
        surface.style.setProperty("--rx", `${((0.5 - y) * 2.8).toFixed(2)}deg`);
      });
    }
    function out(event: PointerEvent) {
      if (
        active &&
        (!(event.relatedTarget instanceof Node) ||
          !active.contains(event.relatedTarget))
      )
        reset();
    }
    root.addEventListener("pointermove", move);
    root.addEventListener("pointerout", out);
    root.addEventListener("focusin", reset);
    root.addEventListener("pointercancel", reset);
    motion.addEventListener("change", reset);
    pointer.addEventListener("change", reset);
    window.addEventListener("blur", reset);
    window.addEventListener("scroll", reset, true);
    return () => {
      reset();
      root.removeEventListener("pointermove", move);
      root.removeEventListener("pointerout", out);
      root.removeEventListener("focusin", reset);
      root.removeEventListener("pointercancel", reset);
      motion.removeEventListener("change", reset);
      pointer.removeEventListener("change", reset);
      window.removeEventListener("blur", reset);
      window.removeEventListener("scroll", reset, true);
      touched.forEach((element) => {
        element.classList.remove("motion-surface", "is-live");
        ["--rx", "--ry", "--mx", "--my"].forEach((key) =>
          element.style.removeProperty(key),
        );
      });
    };
  }, [view]);
  return null;
}
