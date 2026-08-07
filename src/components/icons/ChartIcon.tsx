export function ChartIcon({ size = 20 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M4 20h3V10H4z" />
      <path d="M10.5 20h3V4h-3z" />
      <path d="M17 20h3v-8h-3z" />
    </svg>
  );
}
