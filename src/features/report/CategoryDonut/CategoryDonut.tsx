import './CategoryDonut.css';

export interface CategorySlice {
  id: string;
  label: string;
  amount: number;
  color: string;
}

interface CategoryDonutProps {
  title: string;
  data: CategorySlice[];
  displayMode?: 'ml' | 'pct';
  waterPct: number;
}

export function CategoryDonut({ title, data, displayMode = 'ml', waterPct }: CategoryDonutProps) {
  const total = data.reduce((s, d) => s + d.amount, 0) || 1;
  const sorted = [...data].sort((a, b) => b.amount - a.amount);

  let accumulated = 0;
  const stops: string[] = [];
  for (const slice of sorted) {
    const pct = (slice.amount / total) * 100;
    stops.push(`${slice.color} ${accumulated}% ${accumulated + pct}%`);
    accumulated += pct;
  }
  if (accumulated < 100) {
    stops.push(`var(--segment-empty) ${accumulated}% 100%`);
  }

  const gradient = `conic-gradient(from -90deg, ${stops.join(', ')})`;

  return (
    <div className="cat-donut">
      <div
        className="cat-donut__ring"
        style={{ background: gradient }}
        role="img"
        aria-label={`카테고리 비중. 순수 물 ${waterPct}%`}
      >
        <div className="cat-donut__hole">
          <span className="cat-donut__center-pct">{waterPct}%</span>
          <span className="cat-donut__center-label">순수 물</span>
        </div>
      </div>
      <div className="cat-donut__right">
        <h2 className="cat-donut__title">{title}</h2>
        <div className="cat-donut__legend">
          {sorted.map((s) => {
            const pct = Math.round((s.amount / total) * 100);
            return (
              <div key={s.id} className="cat-donut__legend-item">
                <span className="cat-donut__dot" style={{ background: s.color }} />
                <span className="cat-donut__legend-label">{s.label}</span>
                <span className="cat-donut__legend-value">
                  {displayMode === 'ml' ? `${s.amount.toLocaleString()} ml` : `${pct}%`}
                </span>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}
