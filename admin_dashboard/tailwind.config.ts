import type { Config } from "tailwindcss";

const config: Config = {
  content: [
    "./app/**/*.{ts,tsx}",
    "./components/**/*.{ts,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        navy: {
          50: "#eef2f6",
          100: "#d5dfe9",
          200: "#aabfd3",
          300: "#7f9fbd",
          400: "#4d729a",
          500: "#2c527a",
          600: "#1E3A5F",
          700: "#182f4d",
          800: "#12233a",
          900: "#0c1827",
        },
        amber: {
          50: "#fef8ec",
          100: "#fdecc8",
          200: "#fbd68d",
          300: "#f9bd52",
          400: "#f59e0b",
          500: "#e08a00",
          600: "#b96e00",
        },
      },
      fontFamily: {
        sans: ["Inter", "system-ui", "sans-serif"],
      },
    },
  },
  plugins: [],
};

export default config;
