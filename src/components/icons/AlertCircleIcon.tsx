interface AlertCircleIconProps {
  size?: number;
}

export function AlertCircleIcon({ size = 18 }: AlertCircleIconProps) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor">
      <circle cx="12" cy="12" r="10" />
      <line x1="12" y1="8" x2="12" y2="13" stroke="#fff" strokeWidth="2.2" strokeLinecap="round" />
      <circle cx="12" cy="16.5" r="1.2" fill="#fff" />
    </svg>
  );
}
