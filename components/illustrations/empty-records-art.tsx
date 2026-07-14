/** Empty vault illustration — locked document + network nodes */
export function EmptyRecordsArt({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 200 140"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      role="img"
      aria-label="Empty vault illustration showing a locked medical document"
    >
      <defs>
        <linearGradient id="erGrad" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#0B5FFF" />
          <stop offset="100%" stopColor="#00C2A8" />
        </linearGradient>
      </defs>
      <ellipse cx="100" cy="120" rx="70" ry="12" fill="#0B5FFF" fillOpacity="0.08" />
      <rect
        x="62"
        y="28"
        width="76"
        height="88"
        rx="12"
        stroke="url(#erGrad)"
        strokeWidth="2"
        fill="white"
        fillOpacity="0.9"
      />
      <path
        d="M78 52h44M78 64h36M78 76h40"
        stroke="#0B5FFF"
        strokeOpacity="0.35"
        strokeWidth="2"
        strokeLinecap="round"
      />
      <circle cx="100" cy="96" r="12" fill="url(#erGrad)" />
      <path
        d="M100 90v8M96 94h8"
        stroke="white"
        strokeWidth="1.75"
        strokeLinecap="round"
      />
      <circle cx="40" cy="50" r="6" stroke="#00C2A8" strokeWidth="1.5" fill="none" />
      <circle cx="160" cy="60" r="6" stroke="#0B5FFF" strokeWidth="1.5" fill="none" />
      <path
        d="M46 52l40 20M154 62l-30 18"
        stroke="#0B5FFF"
        strokeOpacity="0.25"
        strokeWidth="1.5"
        strokeDasharray="3 3"
      />
    </svg>
  );
}
