import './CupGauge.css';

interface CupGaugeProps {
  current: number;
  goal: number;
  size?: 'sm' | 'lg';
}

export function CupGauge({ current, goal, size = 'sm' }: CupGaugeProps) {
  const pct = Math.min(100, Math.max(0, (current / goal) * 100));
  const w = size === 'sm' ? 130 : 154;
  const h = size === 'sm' ? 162 : 194;
  const goalLineTop = `${100 - pct}%`;

  return (
    <div
      className={`cup-gauge cup-gauge--${size}`}
      role="progressbar"
      aria-valuenow={current}
      aria-valuemin={0}
      aria-valuemax={goal}
      aria-label="오늘 수분 섭취 진행률"
      style={{ width: w, height: h }}
    >
      <div className="cup-gauge__shell">
        {/* goal line at 100% mark */}
        <div className="cup-gauge__goal-line" style={{ top: `${100 - 100}%` }} />
        {/* fill */}
        <div className="cup-gauge__fill" style={{ height: `${pct}%` }}>
          <div className="cup-gauge__crest" />
        </div>
        {/* label */}
        <div className="cup-gauge__label">
          <span className="cup-gauge__current">{current.toLocaleString()}</span>
          <span className="cup-gauge__of">/ {goal.toLocaleString()} ml</span>
        </div>
      </div>
    </div>
  );
}
