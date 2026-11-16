// Lucian UX/UI Prompt #079 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#079
"use client";
import { useLayoutEffect, useRef } from "react";
export function LoadingCard() {
  const root = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    const align = () => {
      const box = root.current?.getBoundingClientRect();
      if (!box) return;
      root.current
        ?.querySelectorAll<HTMLElement>(".u079-sk")
        .forEach((el) =>
          el.style.setProperty(
            "--sx",
            `${box.left - el.getBoundingClientRect().left}px`,
          ),
        );
    };
    align();
    const observer = new ResizeObserver(align);
    if (root.current) observer.observe(root.current);
    return () => observer.disconnect();
  }, []);
  return (
    <div ref={root} className="ux u079 is-loading" aria-hidden="true">
      <div className="u079-head">
        <div className="u079-av u079-s">
          <span className="u079-sk" />
        </div>
        <div className="u079-nm">
          <div className="u079-s">
            <span className="u079-sk" />
          </div>
          <div className="u079-s">
            <span className="u079-sk" />
          </div>
        </div>
      </div>
      <div className="u079-img u079-s">
        <span className="u079-sk" />
      </div>
      <div className="u079-acts">
        {[0, 1, 2].map((i) => (
          <div className="u079-s" key={i}>
            <span className="u079-sk" />
          </div>
        ))}
      </div>
      <div className="u079-tx">
        {[0, 1, 2].map((i) => (
          <div className="u079-s" key={i}>
            <span className="u079-sk" />
          </div>
        ))}
      </div>
    </div>
  );
}
