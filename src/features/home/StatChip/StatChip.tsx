import './StatChip.css';

interface StatChipProps {
  label: string;
  tone?: 'accent' | 'neutral';
}

export function StatChip({ label, tone = 'accent' }: StatChipProps) {
  return <span className={`stat-chip stat-chip--${tone}`}>{label}</span>;
}
