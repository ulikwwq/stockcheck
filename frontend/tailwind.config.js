/** @type {import('tailwindcss').Config} */

// Every colour, radius and shadow points at a CSS variable declared in
// src/index.css (:root). The default Tailwind palette is replaced, not
// extended, so a stray `slate-500` or `emerald-600` simply does not exist.
const v = (name) => `var(--${name})`;

export default {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  theme: {
    colors: {
      transparent: "transparent",
      current: "currentColor",
      inherit: "inherit",
      canvas: v("color-canvas"),
      surface: {
        DEFAULT: v("color-surface"),
        2: v("color-surface-2"),
      },
      night: {
        DEFAULT: v("color-night"),
        2: v("color-night-2"),
      },
      overlay: v("color-overlay"),
      rule: {
        DEFAULT: v("color-rule"),
        strong: v("color-rule-strong"),
      },
      ink: {
        DEFAULT: v("color-ink"),
        2: v("color-ink-2"),
        on: v("color-on-night"),
        "on-muted": v("color-on-night-muted"),
      },
      muted: v("color-muted"),
      accent: {
        DEFAULT: v("color-accent"),
        hover: v("color-accent-hover"),
        soft: v("color-accent-soft"),
        ink: v("color-accent-ink"),
      },
      focus: v("color-focus"),
      success: {
        DEFAULT: v("color-success"),
        soft: v("color-success-soft"),
        line: v("color-success-line"),
      },
      warning: {
        DEFAULT: v("color-warning"),
        soft: v("color-warning-soft"),
        line: v("color-warning-line"),
      },
      danger: {
        DEFAULT: v("color-danger"),
        hover: v("color-danger-hover"),
        soft: v("color-danger-soft"),
        line: v("color-danger-line"),
      },
      chart: {
        cost: v("color-chart-cost"),
      },
    },
    fontFamily: {
      sans: v("font-body"),
    },
    // Type scale, ratio 1.2 around a 16px body.
    fontSize: {
      xs: ["0.75rem", { lineHeight: "1rem" }],
      sm: ["0.875rem", { lineHeight: "1.25rem" }],
      base: ["1rem", { lineHeight: "1.5rem" }],
      lg: ["1.2rem", { lineHeight: "1.65rem" }],
      xl: ["1.44rem", { lineHeight: "1.9rem", letterSpacing: "-0.01em" }],
      "2xl": ["1.728rem", { lineHeight: "2.15rem", letterSpacing: "-0.015em" }],
      "3xl": ["2.074rem", { lineHeight: "2.45rem", letterSpacing: "-0.02em" }],
      "4xl": ["2.488rem", { lineHeight: "2.85rem", letterSpacing: "-0.022em" }],
    },
    borderRadius: {
      none: "0",
      inner: v("radius-inner"),
      control: v("radius-control"),
      card: v("radius-card"),
      sheet: v("radius-sheet"),
      full: v("radius-pill"),
    },
    boxShadow: {
      none: "none",
      1: v("shadow-1"),
      2: v("shadow-2"),
      3: v("shadow-3"),
    },
    extend: {
      borderColor: {
        DEFAULT: v("color-rule"),
      },
      transitionDuration: {
        micro: v("dur-micro"),
        short: v("dur-short"),
      },
      transitionTimingFunction: {
        out: v("ease-out"),
      },
      maxWidth: {
        content: "72rem",
      },
    },
  },
  plugins: [],
};
