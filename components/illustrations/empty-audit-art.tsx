/** Empty audit trail illustration */
export function EmptyAuditArt({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 200 140"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      role="img"
      aria-label="Empty audit log illustration with timeline nodes"
    >
      <defs>
        <linearGradient id="eaGrad" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0%" stopColor="#0B5FFF" />
          <stop offset="100%" stopColor="#00C2A8" />
        </linearGradient>
      </defs>
      <path
        d="M40 70h120"
        stroke="url(#eaGrad)"
        strokeWidth="2"
        strokeLinecap="round"
        opacity="0.4"
      />
      {[50, 100, 150].map((x, i) => (
        <g key={x}>
          <circle cx={x} cy="70" r="10" fill="url(#eaGrad)" opacity={0.3 + i * 0.25} />
          <rect
            x={x - 22}
            y={i % 2 === 0 ? 28 : 88}
            width="44"
            height="24"
            rx="6"
            stroke="#0B5FFF"
            strokeOpacity="0.3"
            fill="white"
            fillOpacity="0.8"
          />
        </g>
      ))}
    </svg>
  );
}
