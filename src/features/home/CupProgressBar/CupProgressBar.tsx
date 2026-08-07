import { getCategoryById } from '../../../constants/categories';
import './CupProgressBar.css';

interface ProgressEntry {
  categoryId: string;
  amount: number;
}

interface CupProgressBarProps {
  entries: ProgressEntry[];
  unit?: number;
  slots?: number;
}

export function CupProgressBar({ entries, unit = 200, slots = 10 }: CupProgressBarProps) {
  const filled: { barVar: string }[] = [];
  for (const entry of entries) {
    const cat = getCategoryById(entry.categoryId);
    const slotCount = Math.floor(entry.amount / unit);
    for (let i = 0; i < slotCount; i++) {
      if (filled.length < slots) {
        filled.push({ barVar: cat?.barVar ?? '--cat-water' });
      }
    }
  }

  return (
    <div className="cup-progress">
      {Array.from({ length: slots }, (_, i) => {
        const f = filled[i];
        return (
          <span
            key={i}
            className={`cup-progress__slot ${f ? 'cup-progress__slot--filled' : ''}`}
            style={f ? { background: `var(${f.barVar})` } as React.CSSProperties : undefined}
          />
        );
      })}
    </div>
  );
}
