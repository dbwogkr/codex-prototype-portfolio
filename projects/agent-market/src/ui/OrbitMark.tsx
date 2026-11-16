/** Original Agent Market orbit mark: two agents on one shared orbit. */
export function OrbitMark() {
  return (
    <svg
      className="orbit-mark"
      viewBox="0 0 40 40"
      fill="none"
      aria-hidden="true"
    >
      <circle cx="20" cy="20" r="7" fill="currentColor" />
      <ellipse
        cx="20"
        cy="20"
        rx="18"
        ry="8"
        transform="rotate(-32 20 20)"
        stroke="currentColor"
        strokeWidth="2"
      />
      <circle cx="34.8" cy="10.8" r="3.2" className="orbit-satellite" />
      <path
        d="M8 5v5M5.5 7.5h5"
        stroke="currentColor"
        strokeWidth="1.7"
        strokeLinecap="round"
      />
    </svg>
  );
}
