import './HourlyChart.css';

export interface HourlyBar {
  hour: number;
  amount: number;
  color: string;
}

export interface HourlyChartProps {
  data: HourlyBar[];
  stats: {
    count: number;
    avgInterval: string;
    peakHour: number;
  };
}

export function HourlyChart({ data, stats }: HourlyChartProps) {
  const maxAmount = Math.max(...data.map((d) => d.amount), 1);
  const summary = `시간대별 섭취량. ${data
    .map((d) => `${d.hour}시 ${d.amount}ml`)
    .join(', ')}`;

  return (
    <div className="hourly-chart">
      <div className="hourly-chart__bars" role="img" aria-label={summary}>
        {data.map((d) => {
          const heightPct = (d.amount / maxAmount) * 100;
          return (
            <div key={d.hour} className="hourly-chart__col">
              <div className="hourly-chart__bar-track">
                <div
                  className="hourly-chart__bar-fill"
                  style={{ height: `${heightPct}%`, background: d.color }}
                />
              </div>
              <span className="hourly-chart__label">
                {String(d.hour).padStart(2, '0')}
              </span>
            </div>
          );
        })}
      </div>
      <div className="hourly-chart__stats">
        <div className="hourly-chart__stat">
          <span className="hourly-chart__stat-label">기록 횟수</span>
          <span className="hourly-chart__stat-value">{stats.count}회</span>
        </div>
        <div className="hourly-chart__stat">
          <span className="hourly-chart__stat-label">평균 간격</span>
          <span className="hourly-chart__stat-value">{stats.avgInterval}</span>
        </div>
        <div className="hourly-chart__stat">
          <span className="hourly-chart__stat-label">가장 많이 마신 때</span>
          <span className="hourly-chart__stat-value hourly-chart__stat-value--accent">
            {stats.peakHour}시
          </span>
        </div>
      </div>
    </div>
  );
}
