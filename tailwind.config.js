/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    "./app/**/*.{js,jsx,ts,tsx}",
    "./components/**/*.{js,jsx,ts,tsx}",
    "./screens/**/*.{js,jsx,ts,tsx}",
  ],
  presets: [require("nativewind/preset")],
  theme: {
    extend: {
      colors: {
        flick: {
          bg: "#0A0A0F",
          card: "#14141F",
          surface: "#1C1C2E",
          accent: "#E50914",
          accentSoft: "#FF2D55",
          gold: "#F5C518",
          muted: "#8E8E93",
          border: "rgba(255,255,255,0.08)",
        },
      },
      fontFamily: {
        sans: ["System"],
      },
    },
  },
  plugins: [],
};
