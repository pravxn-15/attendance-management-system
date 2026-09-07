export default {
  content: ['./index.html', './src/**/*.{js,jsx}'],
  theme: {
    extend: {
      colors: {
        primary:   { 50:'#EFF6FF', 100:'#DBEAFE', 500:'#3B82F6', 600:'#2563EB', 700:'#1D4ED8' },
        success:   { 50:'#F0FDF4', 500:'#16A34A', 600:'#15803D' },
        warning:   { 50:'#FFFBEB', 500:'#F59E0B', 600:'#D97706' },
        danger:    { 50:'#FEF2F2', 500:'#DC2626', 600:'#B91C1C' },
        ink:       { 900:'#0F172A', 700:'#334155', 500:'#64748B', 300:'#CBD5E1' },
        surface:   { DEFAULT:'#FFFFFF', muted:'#F8FAFC' },
        border:    { DEFAULT:'#E2E8F0' },
      },
      borderRadius: { sm:'6px', md:'8px', lg:'12px', xl:'16px' },
      fontFamily: { sans:['Inter','system-ui','sans-serif'] },
      boxShadow: { card:'0 1px 2px 0 rgba(15,23,42,0.04), 0 1px 3px 0 rgba(15,23,42,0.06)' },
    },
  },
  plugins: [],
};
