import { useState } from 'react';
import { AppShell } from '../components/AppShell/AppShell';
import { Card } from '../components/Card/Card';
import { SectionTitle } from '../components/SectionTitle/SectionTitle';
import { PeriodToggle } from '../components/PeriodToggle/PeriodToggle';
import { DateStepper } from '../features/report/DateStepper/DateStepper';
import { HourlyChart, type HourlyBar } from '../features/report/HourlyChart/HourlyChart';
import { WeeklyBarChart, type WeeklyData } from '../features/report/WeeklyBarChart/WeeklyBarChart';
import { CategoryDonut, type CategorySlice } from '../features/report/CategoryDonut/CategoryDonut';
import './Report.css';

type Period = 'day' | 'week';

const PERIOD_OPTIONS = [
  { value: 'day' as const, label: '일간' },
  { value: 'week' as const, label: '주간' },
];

const GOAL = 2000;

// ── Dummy data (일간) ──
const DAILY_TOTAL = 1850;
const DAILY_YESTERDAY = 1530;
const DAILY_DELTA = DAILY_TOTAL - DAILY_YESTERDAY;
const DAILY_DELTA_PCT = Math.round((DAILY_DELTA / DAILY_YESTERDAY) * 100);
const DAILY_GAUGE_PCT = Math.min(100, Math.round((DAILY_TOTAL / GOAL) * 100));

const DAILY_HOURLY: HourlyBar[] = [
  { hour: 7, amount: 150, color: 'var(--cat-water)' },
  { hour: 9, amount: 250, color: 'var(--cat-coffee-bar)' },
  { hour: 11, amount: 200, color: 'var(--cat-water)' },
  { hour: 13, amount: 400, color: 'var(--cat-water)' },
  { hour: 15, amount: 220, color: 'var(--cat-tea-bar)' },
  { hour: 17, amount: 350, color: 'var(--cat-water)' },
  { hour: 19, amount: 180, color: 'var(--cat-drink-bar)' },
  { hour: 21, amount: 100, color: 'var(--segment-empty)' },
];

const DAILY_STATS = { count: 8, avgInterval: '1시간 42분', peakHour: 13 };

const DAILY_CATEGORIES: CategorySlice[] = [
  { id: 'water', label: '물', amount: 1150, color: 'var(--cat-water)' },
  { id: 'coffee', label: '커피', amount: 330, color: 'var(--cat-coffee-bar)' },
  { id: 'tea', label: '차', amount: 220, color: 'var(--cat-tea-bar)' },
  { id: 'juice', label: '주스', amount: 150, color: 'var(--cat-drink-bar)' },
];

// ── Dummy data (주간) ──
const WEEKLY_DATA: WeeklyData[] = [
  { label: '월', amount: 1300 },
  { label: '화', amount: 2200 },
  { label: '수', amount: 1700 },
  { label: '목', amount: 2600, isToday: true },
  { label: '금', amount: 2050 },
  { label: '토', amount: 1050 },
  { label: '일', amount: 2400 },
];

const WEEKLY_AMOUNTS = WEEKLY_DATA.map((d) => d.amount);
const WEEKLY_STATS = {
  dailyAvg: Math.round(WEEKLY_AMOUNTS.reduce((a, b) => a + b, 0) / 7),
  goalDays: WEEKLY_AMOUNTS.filter((a) => a >= GOAL).length,
  totalDays: 7,
  maxAmount: Math.max(...WEEKLY_AMOUNTS),
};

const WEEKLY_CATEGORIES: CategorySlice[] = [
  { id: 'water', label: '물', amount: 5800, color: 'var(--cat-water)' },
  { id: 'coffee', label: '커피', amount: 1800, color: 'var(--cat-coffee-bar)' },
  { id: 'tea', label: '차', amount: 1200, color: 'var(--cat-tea-bar)' },
  { id: 'juice', label: '주스', amount: 800, color: 'var(--cat-drink-bar)' },
  { id: 'drink', label: '음료', amount: 400, color: 'var(--cat-drink-icon)' },
];

function formatDateLabel(d: Date): string {
  const m = d.getMonth() + 1;
  const day = d.getDate();
  const weekday = ['일', '월', '화', '수', '목', '금', '토'][d.getDay()];
  return `${m}월 ${day}일 (${weekday})`;
}

function addDays(d: Date, n: number): Date {
  const r = new Date(d);
  r.setDate(r.getDate() + n);
  return r;
}

function toDateStr(d: Date): string {
  return d.toISOString().slice(0, 10);
}

function getMonday(d: Date): Date {
  const copy = new Date(d);
  const day = copy.getDay();
  copy.setDate(copy.getDate() - (day === 0 ? 6 : day - 1));
  copy.setHours(0, 0, 0, 0);
  return copy;
}

function formatWeekLabel(monday: Date): string {
  const sun = addDays(monday, 6);
  const m1 = monday.getMonth() + 1;
  const d1 = monday.getDate();
  const m2 = sun.getMonth() + 1;
  const d2 = sun.getDate();
  return `${m1}월 ${d1}일 – ${m2}월 ${d2}일`;
}

export function Report() {
  const [period, setPeriod] = useState<Period>('day');
  const [baseDate, setBaseDate] = useState(() => new Date());

  const today = new Date();
  const dateStr = toDateStr(baseDate);
  const monday = getMonday(baseDate);
  const isToday = toDateStr(today) === dateStr;
  const isThisWeek = toDateStr(getMonday(today)) === toDateStr(monday);

  const handlePrev = () => setBaseDate((d) => addDays(d, period === 'day' ? -1 : -7));
  const handleNext = () => setBaseDate((d) => addDays(d, period === 'day' ? 1 : 7));
  const disableNext = period === 'day' ? isToday : isThisWeek;
  const dateLabel = period === 'day' ? formatDateLabel(baseDate) : formatWeekLabel(monday);

  return (
    <AppShell active="report">
      <div className="report">
        {/* Header */}
        <div className="report__header">
          <h1 className="report__title">리포트</h1>
          <PeriodToggle options={PERIOD_OPTIONS} value={period} onChange={setPeriod} />
        </div>

        {period === 'day' ? (
          <>
            {/* Date navigation */}
            <Card padding="10px 14px">
              <DateStepper
                label={dateLabel}
                onPrev={handlePrev}
                onNext={handleNext}
                disableNext={disableNext}
              />
            </Card>

            {/* Daily summary with gauge */}
            <Card>
              <div className="report__daily-summary">
                <span className="report__daily-label">오늘 총 섭취량</span>
                <div className="report__daily-amount">
                  <span className="report__daily-big">{DAILY_TOTAL.toLocaleString()}</span>
                  <span className="report__daily-goal">/ {GOAL.toLocaleString()} ml</span>
                </div>
                {/* Gauge bar */}
                <div className="report__gauge">
                  <div className="report__gauge-track">
                    <div
                      className="report__gauge-fill"
                      style={{ width: `${DAILY_GAUGE_PCT}%` }}
                    />
                  </div>
                </div>
                <div className="report__daily-bottom">
                  <div className="report__daily-delta">
                    <span>어제 대비</span>
                    <span className="report__daily-delta-value">+{DAILY_DELTA}</span>
                    <span>ml</span>
                    <span className="report__daily-delta-sub">(어제 {DAILY_YESTERDAY.toLocaleString()} ml)</span>
                  </div>
                  <span className="report__daily-pct-badge">▲ {DAILY_DELTA_PCT}%</span>
                </div>
              </div>
            </Card>

            {/* Hourly chart */}
            <Card>
              <div className="report__section-head">
                <SectionTitle>시간대별 섭취</SectionTitle>
                <span className="report__chart-legend">누적 라인 · 회색 = 어제</span>
              </div>
              <div className="report__chart-area">
                <HourlyChart data={DAILY_HOURLY} stats={DAILY_STATS} />
              </div>
            </Card>

            {/* Category donut */}
            <Card>
              <CategoryDonut title="오늘 카테고리 비중" data={DAILY_CATEGORIES} displayMode="ml" waterPct={62} />
            </Card>
          </>
        ) : (
          <>
            {/* Date navigation (week) */}
            <Card padding="10px 14px">
              <DateStepper
                label={dateLabel}
                onPrev={handlePrev}
                onNext={handleNext}
                disableNext={disableNext}
              />
            </Card>

            {/* Weekly summary cards */}
            <div className="report__weekly-cards">
              <Card className="report__weekly-card">
                <span className="report__wc-label">어제 대비</span>
                <div className="report__wc-row">
                  <span className="report__wc-value report__wc-value--positive">+320</span>
                  <span className="report__wc-unit">ml</span>
                  <span className="report__wc-badge report__wc-badge--positive">▲ 21%</span>
                </div>
              </Card>
              <Card className="report__weekly-card">
                <span className="report__wc-label">카페인 섭취</span>
                <div className="report__wc-row">
                  <span className="report__wc-value report__wc-value--negative">−80</span>
                  <span className="report__wc-unit">ml</span>
                  <span className="report__wc-badge report__wc-badge--negative">▼ 12%</span>
                </div>
              </Card>
            </div>

            {/* Weekly bar chart */}
            <Card>
              <div className="report__section-head">
                <SectionTitle>주간 섭취량</SectionTitle>
                <span className="report__chart-legend">
                  <span className="report__chart-legend-dash" />
                  목표 {GOAL.toLocaleString()} ml
                </span>
              </div>
              <div className="report__chart-area">
                <WeeklyBarChart data={WEEKLY_DATA} goal={GOAL} stats={WEEKLY_STATS} />
              </div>
            </Card>

            {/* Category donut */}
            <Card>
              <CategoryDonut title="카테고리 비중" data={WEEKLY_CATEGORIES} displayMode="pct" waterPct={58} />
            </Card>
          </>
        )}
      </div>
    </AppShell>
  );
}
