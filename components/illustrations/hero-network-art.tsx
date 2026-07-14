/**
 * Custom SVG illustration: patient vault as hub → providers as nodes.
 * Brand palette: medical blue + teal. Line-art / soft isometric.
 */
export function HeroNetworkArt({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 480 400"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      role="img"
      aria-label="Illustration of a patient-owned health record connected securely to hospital, lab, and doctor nodes"
    >
      <defs>
        <linearGradient id="mcGrad" x1="0%" y1="0%" x2="100%" y2="100%">
          <stop offset="0%" stopColor="#0B5FFF" />
          <stop offset="100%" stopColor="#00C2A8" />
        </linearGradient>
        <linearGradient id="mcSoft" x1="0%" y1="0%" x2="0%" y2="100%">
          <stop offset="0%" stopColor="#0B5FFF" stopOpacity="0.12" />
          <stop offset="100%" stopColor="#00C2A8" stopOpacity="0.06" />
        </linearGradient>
        <filter id="softGlow" x="-20%" y="-20%" width="140%" height="140%">
          <feGaussianBlur stdDeviation="8" result="b" />
          <feMerge>
            <feMergeNode in="b" />
            <feMergeNode in="SourceGraphic" />
          </feMerge>
        </filter>
      </defs>

      {/* Soft ground plane */}
      <ellipse
        cx="240"
        cy="340"
        rx="160"
        ry="28"
        fill="url(#mcSoft)"
      />

      {/* Connection lines */}
      <path
        d="M240 200 L120 110 M240 200 L360 110 M240 200 L110 280 M240 200 L370 280"
        stroke="url(#mcGrad)"
        strokeWidth="2"
        strokeLinecap="round"
        opacity="0.45"
        strokeDasharray="6 6"
      />

      {/* Outer provider nodes */}
      {[
        { x: 120, y: 110, label: "Hospital" },
        { x: 360, y: 110, label: "Lab" },
        { x: 110, y: 280, label: "Doctor" },
        { x: 370, y: 280, label: "Specialist" },
      ].map((n) => (
        <g key={n.label}>
          <rect
            x={n.x - 36}
            y={n.y - 28}
            width="72"
            height="56"
            rx="14"
            fill="white"
            stroke="#0B5FFF"
            strokeOpacity="0.25"
            className="dark:fill-[#0f1729]"
          />
          <circle cx={n.x} cy={n.y - 4} r="10" fill="url(#mcGrad)" />
          <text
            x={n.x}
            y={n.y + 18}
            textAnchor="middle"
            fill="currentColor"
            fontSize="10"
            fontFamily="var(--font-inter), system-ui, sans-serif"
            opacity="0.7"
          >
            {n.label}
          </text>
        </g>
      ))}

      {/* Center patient vault */}
      <g filter="url(#softGlow)">
        <rect
          x="188"
          y="148"
          width="104"
          height="104"
          rx="24"
          fill="url(#mcGrad)"
        />
        {/* Document + lock */}
        <rect
          x="214"
          y="172"
          width="52"
          height="60"
          rx="6"
          fill="white"
          fillOpacity="0.95"
        />
        <path
          d="M222 186h36M222 196h28M222 206h32"
          stroke="#0B5FFF"
          strokeWidth="2"
          strokeLinecap="round"
          opacity="0.5"
        />
        <circle cx="240" cy="226" r="8" fill="#00C2A8" />
        <path
          d="M240 222v5M237 224.5h6"
          stroke="white"
          strokeWidth="1.5"
          strokeLinecap="round"
        />
      </g>

      <text
        x="240"
        y="278"
        textAnchor="middle"
        fill="currentColor"
        fontSize="12"
        fontWeight="600"
        fontFamily="var(--font-sora), system-ui, sans-serif"
      >
        Your vault
      </text>
    </svg>
  );
}
