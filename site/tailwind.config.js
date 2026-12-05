/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ["./index.html", "./404.html"],
  darkMode: "class",
  // `hidden` is applied by the catalog filter at runtime.
  safelist: ["hidden"],
  theme: {
    extend: {
      colors: {
        primary: "#22d3ee",
        "background-dark": "#0b1416",
        "background-light": "#f6f8f8",
        accent: "#a78bfa",
        success: "#34d399",
        surface: "#101f22",
      },
      fontFamily: {
        display: ['"Public Sans"', "system-ui", "sans-serif"],
        mono: ['"JetBrains Mono"', "ui-monospace", "monospace"],
      },
      borderRadius: {
        DEFAULT: "0.25rem",
        lg: "0.5rem",
        xl: "0.75rem",
        full: "9999px",
      },
      keyframes: {
        "fade-up": {
          "0%": { opacity: "0", transform: "translateY(12px)" },
          "100%": { opacity: "1", transform: "translateY(0)" },
        },
        blink: {
          "0%, 100%": { opacity: "1" },
          "50%": { opacity: "0" },
        },
      },
      animation: {
        "fade-up": "fade-up 0.6s ease-out both",
        blink: "blink 1.1s step-end infinite",
      },
    },
  },
  plugins: [],
};
