/** @type {import('tailwindcss').Config} */
export default {
  darkMode: 'class',
  content: [
    './index.html',
    './src/**/*.{js,ts,jsx,tsx}',
  ],
  theme: {
    extend: {
      colors: {
        gold: {
          50: '#FFFBF0',
          100: '#FFF1D6',
          200: '#FFE4A8',
          300: '#FFD170',
          400: '#FFB838',
          500: '#FF9F0F',
          600: '#E68A00',
          700: '#B36A00',
          800: '#804C00',
          900: '#4D2E00',
        },
        buy: '#10B981',
        sell: '#EF4444',
        'tv-bg': '#0B0E11',
        'tv-panel': '#131722',
        'tv-border': '#2A2E39',
        'tv-text': '#D1D4DC',
        'tv-muted': '#787B86',
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
      animation: {
        'pulse-fast': 'pulse 1s cubic-bezier(0.4, 0, 0.6, 1) infinite',
        'glow': 'glow 2s ease-in-out infinite alternate',
        'ticker': 'ticker 40s linear infinite',
        'slide-in': 'slideIn 0.3s ease-out',
        'slide-up': 'slideUp 0.4s ease-out',
      },
      keyframes: {
        glow: {
          '0%': { boxShadow: '0 0 5px rgba(255, 159, 15, 0.5)' },
          '100%': { boxShadow: '0 0 20px rgba(255, 159, 15, 0.8)' },
        },
        ticker: {
          '0%': { transform: 'translateX(0)' },
          '100%': { transform: 'translateX(-50%)' },
        },
        slideIn: {
          '0%': { transform: 'translateX(-20px)', opacity: '0' },
          '100%': { transform: 'translateX(0)', opacity: '1' },
        },
        slideUp: {
          '0%': { transform: 'translateY(20px)', opacity: '0' },
          '100%': { transform: 'translateY(0)', opacity: '1' },
        },
      },
    },
  },
  plugins: [],
}
