export function CoffeeIcon({ size = 24 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d="M4 4h13v6a6 6 0 0 1-12 0z" />
      <path d="M18 5h2a3 3 0 0 1 0 6h-2z" />
      <rect x="3" y="20" width="16" height="2" rx="1" />
    </svg>
  );
}
