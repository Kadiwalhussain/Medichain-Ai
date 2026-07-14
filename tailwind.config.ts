import type { Config } from "tailwindcss";
import tailwindcssAnimate from "tailwindcss-animate";

/**
 * MediChain design tokens — typography scale pairs size + line-height + tracking.
 * Use only these text-* utilities for type; avoid ad-hoc font sizes.
 */
const config: Config = {
  darkMode: ["class"],
  content: [
    "./pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        border: "hsl(var(--border))",
        input: "hsl(var(--input))",
        ring: "hsl(var(--ring))",
        background: "hsl(var(--background))",
        foreground: "hsl(var(--foreground))",
        primary: {
          DEFAULT: "hsl(var(--primary))",
          foreground: "hsl(var(--primary-foreground))",
        },
        secondary: {
          DEFAULT: "hsl(var(--secondary))",
          foreground: "hsl(var(--secondary-foreground))",
        },
        destructive: {
          DEFAULT: "hsl(var(--destructive))",
          foreground: "hsl(var(--destructive-foreground))",
        },
        muted: {
          DEFAULT: "hsl(var(--muted))",
          foreground: "hsl(var(--muted-foreground))",
        },
        accent: {
          DEFAULT: "hsl(var(--accent))",
          foreground: "hsl(var(--accent-foreground))",
        },
        popover: {
          DEFAULT: "hsl(var(--popover))",
          foreground: "hsl(var(--popover-foreground))",
        },
        card: {
          DEFAULT: "hsl(var(--card))",
          foreground: "hsl(var(--card-foreground))",
        },
        medical: {
          50: "#eef5ff",
          100: "#d9e8ff",
          200: "#bcd8ff",
          300: "#8ebfff",
          400: "#599cff",
          500: "#0b5fff",
          600: "#004eeb",
          700: "#003fd1",
          800: "#0435aa",
          900: "#0a3185",
          950: "#0a1f52",
        },
        teal: {
          50: "#edfffb",
          100: "#c2fff4",
          200: "#84ffea",
          300: "#3ffada",
          400: "#0be6c4",
          500: "#00c2a8",
          600: "#009c8a",
          700: "#007c70",
          800: "#02625a",
          900: "#06514b",
          950: "#003230",
        },
      },
      borderRadius: {
        lg: "var(--radius)",
        md: "calc(var(--radius) - 2px)",
        sm: "calc(var(--radius) - 4px)",
        soft: "0.75rem",
        pill: "9999px",
        xl: "1rem",
        "2xl": "1.25rem",
        "3xl": "1.5rem",
      },
      boxShadow: {
        glass: "0 8px 32px 0 rgba(11, 95, 255, 0.08)",
        "glass-dark": "0 8px 32px 0 rgba(0, 0, 0, 0.35)",
        soft: "0 2px 12px 0 rgba(11, 95, 255, 0.06), 0 1px 3px 0 rgba(0, 0, 0, 0.04)",
        "soft-lg":
          "0 12px 40px -8px rgba(11, 95, 255, 0.12), 0 4px 16px -4px rgba(0, 0, 0, 0.06)",
        glow: "0 0 24px -4px rgba(0, 194, 168, 0.35)",
        "glow-primary": "0 0 24px -4px rgba(11, 95, 255, 0.4)",
      },
      fontFamily: {
        sans: ["var(--font-inter)", "system-ui", "sans-serif"],
        display: ["var(--font-sora)", "var(--font-inter)", "system-ui", "sans-serif"],
        mono: ["var(--font-jetbrains)", "ui-monospace", "monospace"],
      },
      fontSize: {
        xs: [
          "0.75rem",
          { lineHeight: "1rem", letterSpacing: "0.01em" },
        ],
        sm: [
          "0.875rem",
          { lineHeight: "1.375rem", letterSpacing: "0.005em" },
        ],
        base: [
          "1rem",
          { lineHeight: "1.625rem", letterSpacing: "0" },
        ],
        lg: [
          "1.125rem",
          { lineHeight: "1.75rem", letterSpacing: "-0.01em" },
        ],
        xl: [
          "1.25rem",
          { lineHeight: "1.75rem", letterSpacing: "-0.015em" },
        ],
        "2xl": [
          "1.5rem",
          { lineHeight: "2rem", letterSpacing: "-0.02em" },
        ],
        "3xl": [
          "1.875rem",
          { lineHeight: "2.25rem", letterSpacing: "-0.025em" },
        ],
        "4xl": [
          "2.25rem",
          { lineHeight: "2.5rem", letterSpacing: "-0.03em" },
        ],
        "5xl": [
          "3rem",
          { lineHeight: "1.15", letterSpacing: "-0.03em" },
        ],
      },
      maxWidth: {
        prose: "70ch",
        "prose-sm": "60ch",
      },
      backgroundImage: {
        "gradient-medical":
          "linear-gradient(135deg, hsl(var(--primary)) 0%, hsl(var(--accent)) 100%)",
        "gradient-soft":
          "linear-gradient(180deg, hsl(var(--background)) 0%, hsl(var(--muted)) 100%)",
      },
      keyframes: {
        "accordion-down": {
          from: { height: "0" },
          to: { height: "var(--radix-accordion-content-height)" },
        },
        "accordion-up": {
          from: { height: "var(--radix-accordion-content-height)" },
          to: { height: "0" },
        },
      },
      animation: {
        "accordion-down": "accordion-down 0.2s ease-out",
        "accordion-up": "accordion-up 0.2s ease-out",
      },
    },
  },
  plugins: [tailwindcssAnimate],
};

export default config;
