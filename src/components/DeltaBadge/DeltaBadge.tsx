import './DeltaBadge.css';

interface DeltaBadgeProps {
  value: number;
  unit?: string;
}

export function DeltaBadge({ value, unit = 'ml' }: DeltaBadgeProps) {
  if (value === 0) return null;

  const isPositive = value > 0;
  const modifier = isPositive ? 'positive' : 'negative';
  const arrow = isPositive ? '↑' : '↓';
  const display = Math.abs(value).toLocaleString();

  return (
    <span className={`delta-badge delta-badge--${modifier}`}>
      {arrow} {display}{unit}
    </span>
  );
}
