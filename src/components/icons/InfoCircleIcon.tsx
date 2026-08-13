export function InfoCircleIcon({ size = 18 }: { size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="currentColor"
      aria-hidden="true"
    >
      <circle cx="12" cy="12" r="10" />
      <circle cx="12" cy="7.5" r="1.2" fill="#fff" />
      <line x1="12" y1="11" x2="12" y2="17" stroke="#fff" strokeWidth="2.2" strokeLinecap="round" />
    </svg>
  );
}
