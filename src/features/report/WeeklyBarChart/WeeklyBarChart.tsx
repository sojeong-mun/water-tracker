import './WeeklyBarChart.css';

export interface WeeklyData {
  label: string;
  amount: number;
  isToday?: boolean;
}

interface WeeklyBarChartProps {
  data: WeeklyData[];
  goal: number;
  stats: {
    dailyAvg: number;
    goalDays: number;
    totalDays: number;
    maxAmount: number;
  };
}

export function WeeklyBarChart({ data, goal, stats }: WeeklyBarChartProps) {
  const maxVal = Math.max(...data.map((d) => d.amount), goal, 1);
  const goalPct = (goal / maxVal) * 100;
  const summary = `요일별 섭취량, 목표 ${goal.toLocaleString()}ml. ${data
    .map((d) => `${d.label} ${d.amount}ml${d.amount >= goal ? ' 목표 달성' : ''}`)
    .join(', ')}`;

  return (
    <div className="weekly-bar">
      {/* Bar tracks area (goal line is relative to this) */}
      {/* Amount labels (above bars) */}
      <div className="weekly-bar__amounts">
        {data.map((d) => {
          const reached = d.amount >= goal;
          return (
            <span key={d.label} className={`weekly-bar__amount ${reached ? 'weekly-bar__amount--reached' : ''}`}>
              {d.amount > 0 ? d.amount.toLocaleString() : ''}
            </span>
          );
        })}
      </div>
      {/* Bar tracks area (goal line is relative to this) */}
      <div className="weekly-bar__track-area" role="img" aria-label={summary}>
        <div className="weekly-bar__goal-line" style={{ bottom: `${goalPct}%` }}>
          <span className="weekly-bar__goal-dash" />
        </div>
        <div className="weekly-bar__tracks">
          {data.map((d) => {
            const heightPct = (d.amount / maxVal) * 100;
            const reached = d.amount >= goal;
            return (
              <div key={d.label} className="weekly-bar__col">
                <div
                  className={`weekly-bar__fill ${reached ? 'weekly-bar__fill--reached' : ''}`}
                  style={{ height: `${heightPct}%` }}
                />
              </div>
            );
          })}
        </div>
      </div>

      {/* Day labels row */}
      <div className="weekly-bar__labels">
        {data.map((d) => (
          <span
            key={d.label}
            className={`weekly-bar__label ${d.isToday ? 'weekly-bar__label--today' : ''}`}
          >
            {d.label}
          </span>
        ))}
      </div>

      {/* Bottom stats */}
      <div className="weekly-bar__stats">
        <div className="weekly-bar__stat">
          <span className="weekly-bar__stat-label">일 평균</span>
          <span className="weekly-bar__stat-value">{stats.dailyAvg.toLocaleString()} ml</span>
        </div>
        <div className="weekly-bar__stat">
          <span className="weekly-bar__stat-label">목표 달성</span>
          <span className="weekly-bar__stat-value weekly-bar__stat-value--accent">{stats.goalDays} / {stats.totalDays}일</span>
        </div>
        <div className="weekly-bar__stat">
          <span className="weekly-bar__stat-label">최고 기록</span>
          <span className="weekly-bar__stat-value">{stats.maxAmount.toLocaleString()} ml</span>
        </div>
      </div>
    </div>
  );
}
