import { useState, useEffect, useMemo } from 'react';
import { AppShell } from '../components/AppShell/AppShell';
import { Card } from '../components/Card/Card';
import { SectionTitle } from '../components/SectionTitle/SectionTitle';
import { PeriodToggle } from '../components/PeriodToggle/PeriodToggle';
import { InfoBanner } from '../components/InfoBanner/InfoBanner';
import { AlertCircleIcon } from '../components/icons/AlertCircleIcon';
import { DateStepper } from '../features/report/DateStepper/DateStepper';
import { HourlyChart } from '../features/report/HourlyChart/HourlyChart';
import { WeeklyBarChart } from '../features/report/WeeklyBarChart/WeeklyBarChart';
import { CategoryDonut } from '../features/report/CategoryDonut/CategoryDonut';
import { ChartEmptyState } from '../features/report/ChartEmptyState/ChartEmptyState';
import { useAuth } from '../contexts/AuthContext';
import { getDrinkLogsByDateRange } from '../services/drinkService';
import {
  aggregateByHour,
  aggregateByWeekday,
  aggregateByCategory,
  totalAmount,
} from '../features/report/utils/aggregate';
import { CATEGORY_DEFAULT_CAFFEINE } from '../constants/subtypes';
import type { DrinkLog } from '../types';
import './Report.css';

function useMediaQuery(query: string): boolean {
  const [matches, setMatches] = useState(() => window.matchMedia(query).matches);
  useEffect(() => {
    const mql = window.matchMedia(query);
    const handler = (e: MediaQueryListEvent) => setMatches(e.matches);
    mql.addEventListener('change', handler);
    return () => mql.removeEventListener('change', handler);
  }, [query]);
  return matches;
}

type Period = 'day' | 'week';

const PERIOD_OPTIONS = [
  { value: 'day' as const, label: '일간' },
  { value: 'week' as const, label: '주간' },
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
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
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

function calcAvgInterval(logs: DrinkLog[]): string {
  if (logs.length < 2) return '-';
  const times = logs.map((l) => new Date(l.loggedAt).getTime()).sort((a, b) => a - b);
  let totalGap = 0;
  for (let i = 1; i < times.length; i++) totalGap += times[i] - times[i - 1];
  const avgMs = totalGap / (times.length - 1);
  const hours = Math.floor(avgMs / 3600000);
  const mins = Math.round((avgMs % 3600000) / 60000);
  if (hours === 0) return `${mins}분`;
  return `${hours}시간 ${mins}분`;
}

function peakHour(logs: DrinkLog[]): number {
  const map = new Map<number, number>();
  for (const log of logs) {
    const h = new Date(log.loggedAt).getHours();
    map.set(h, (map.get(h) ?? 0) + log.amountMl);
  }
  let maxH = 0;
  let maxAmt = 0;
  for (const [h, amt] of map) {
    if (amt > maxAmt) { maxAmt = amt; maxH = h; }
  }
  return maxH;
}

export function Report() {
  const { user } = useAuth();
  const [period, setPeriod] = useState<Period>('day');
  const [baseDate, setBaseDate] = useState(() => new Date());
  const [logs, setLogs] = useState<DrinkLog[]>([]);
  const [prevDayLogs, setPrevDayLogs] = useState<DrinkLog[]>([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState(false);
  const [reloadKey, setReloadKey] = useState(0);
  const isMobile = useMediaQuery('(max-width: 900px)');

  const goal = user?.dailyGoalMl ?? 2000;
  const today = new Date();
  const dateStr = toDateStr(baseDate);
  const monday = getMonday(baseDate);
  const mondayStr = toDateStr(monday);
  const isToday = toDateStr(today) === dateStr;
  const isThisWeek = toDateStr(getMonday(today)) === mondayStr;

  const handlePrev = () => setBaseDate((d) => addDays(d, period === 'day' ? -1 : -7));
  const handleNext = () => setBaseDate((d) => addDays(d, period === 'day' ? 1 : 7));
  const disableNext = period === 'day' ? isToday : isThisWeek;
  const dateLabel = period === 'day' ? formatDateLabel(baseDate) : formatWeekLabel(monday);

  // 데이터 fetch. 날짜를 연타하면 응답 순서가 뒤집힐 수 있어 지난 요청 결과는 버린다
  useEffect(() => {
    if (!user) return;
    let cancelled = false;
    setLoading(true);

    const isDay = period === 'day';
    const rangeStart = isDay
      ? toDateStr(addDays(new Date(dateStr), -1))
      : toDateStr(addDays(new Date(mondayStr), -7));
    const rangeEnd = isDay ? dateStr : toDateStr(addDays(new Date(mondayStr), 6));

    getDrinkLogsByDateRange(user.userId, rangeStart, rangeEnd)
      .then((allLogs) => {
        if (cancelled) return;
        if (isDay) {
          setLogs(allLogs.filter((l) => l.logDate === dateStr));
          setPrevDayLogs(allLogs.filter((l) => l.logDate === rangeStart));
        } else {
          setLogs(allLogs.filter((l) => l.logDate >= mondayStr && l.logDate <= rangeEnd));
          setPrevDayLogs(allLogs.filter((l) => l.logDate >= rangeStart && l.logDate < mondayStr));
        }
        setLoadError(false);
      })
      .catch((err) => {
        if (cancelled) return;
        console.error('리포트 데이터 조회 실패:', err);
        setLogs([]);
        setPrevDayLogs([]);
        setLoadError(true);
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });

    return () => {
      cancelled = true;
    };
  }, [user, period, dateStr, mondayStr, reloadKey]);

  const isEmpty = logs.length === 0;

  // 카페인 섭취량 (mg) 계산 — 카테고리별 평균 카페인 함유량 기준
  const calcTotalCaffeine = (items: DrinkLog[]) =>
    items.reduce((sum, l) => {
      const per100 = CATEGORY_DEFAULT_CAFFEINE[l.categoryId] ?? 0;
      return sum + Math.round((per100 / 100) * l.amountMl);
    }, 0);

  // ── 일간 계산 ──
  const dailyTotal = totalAmount(logs);
  const prevTotal = totalAmount(prevDayLogs);
  const dailyDelta = dailyTotal - prevTotal;
  const dailyDeltaPct = prevTotal > 0 ? Math.round(Math.abs(dailyDelta) / prevTotal * 100) : 0;
  const dailyGaugePct = Math.min(100, Math.round((dailyTotal / goal) * 100));

  const hourlyData = useMemo(() => aggregateByHour(logs), [logs]);
  const hourlyStats = useMemo(() => ({
    count: logs.length,
    avgInterval: calcAvgInterval(logs),
    peakHour: peakHour(logs),
  }), [logs]);

  const dailyCaffeine = calcTotalCaffeine(logs);
  const prevDayCaffeine = calcTotalCaffeine(prevDayLogs);
  const dailyCaffeineDelta = dailyCaffeine - prevDayCaffeine;

  const dailyCatData = useMemo(() => aggregateByCategory(logs), [logs]);
  const dailyWaterPct = useMemo(() => {
    const waterAmt = dailyCatData.find((c) => c.id === 'water')?.amount ?? 0;
    return dailyTotal > 0 ? Math.round((waterAmt / dailyTotal) * 100) : 0;
  }, [dailyCatData, dailyTotal]);

  // ── 주간 계산 ──
  const weeklyData = useMemo(() => aggregateByWeekday(logs, monday), [logs, monday]);
  const weeklyAmounts = weeklyData.map((d) => d.amount);
  const weeklyStats = useMemo(() => ({
    dailyAvg: Math.round(weeklyAmounts.reduce((a, b) => a + b, 0) / 7),
    goalDays: weeklyAmounts.filter((a) => a >= goal).length,
    totalDays: 7,
    maxAmount: Math.max(...weeklyAmounts, 0),
  }), [weeklyAmounts, goal]);

  const weeklyTotal = totalAmount(logs);
  const prevWeekTotal = totalAmount(prevDayLogs);
  const weeklyDelta = weeklyTotal - prevWeekTotal;
  const weeklyDeltaPct = prevWeekTotal > 0 ? Math.round(Math.abs(weeklyDelta) / prevWeekTotal * 100) : 0;

  const weeklyCaffeine = calcTotalCaffeine(logs);
  const prevWeekCaffeine = calcTotalCaffeine(prevDayLogs);
  const caffeineDelta = weeklyCaffeine - prevWeekCaffeine;

  const weeklyCatData = useMemo(() => aggregateByCategory(logs), [logs]);
  const weeklyWaterPct = useMemo(() => {
    const waterAmt = weeklyCatData.find((c) => c.id === 'water')?.amount ?? 0;
    return weeklyTotal > 0 ? Math.round((waterAmt / weeklyTotal) * 100) : 0;
  }, [weeklyCatData, weeklyTotal]);

  return (
    <AppShell active="report">
      <div className="report">
        {/* Header */}
        <div className="report__header">
          <h1 className="report__title">리포트</h1>
          <PeriodToggle options={PERIOD_OPTIONS} value={period} onChange={setPeriod} />
        </div>

        {loadError && (
          <InfoBanner icon={<AlertCircleIcon size={16} />} role="status">
            리포트를 불러오지 못했어요.{' '}
            <button
              type="button"
              className="report__retry"
              onClick={() => setReloadKey((k) => k + 1)}
            >
              다시 시도
            </button>
          </InfoBanner>
        )}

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
                  <span className="report__daily-big">{dailyTotal.toLocaleString()}</span>
                  <span className="report__daily-goal">/ {goal.toLocaleString()} ml</span>
                </div>
                <div className="report__gauge">
                  <div className="report__gauge-track">
                    <div className="report__gauge-fill" style={{ width: `${dailyGaugePct}%` }} />
                  </div>
                </div>
              </div>
            </Card>

            {/* Daily summary cards (어제 대비 + 카페인) */}
            {isMobile ? (
              <Card>
                <div className="report__weekly-cards">
                  <div className="report__weekly-card">
                    <span className="report__wc-label">어제 대비</span>
                    <div className="report__wc-row">
                      <span className={`report__wc-value ${dailyDelta >= 0 ? 'report__wc-value--positive' : 'report__wc-value--negative'}`}>
                        {dailyDelta >= 0 ? '+' : ''}{dailyDelta}
                      </span>
                      <span className="report__wc-unit">ml</span>
                      <span className={`report__wc-badge ${dailyDelta >= 0 ? 'report__wc-badge--positive' : 'report__wc-badge--negative'}`}>
                        {dailyDelta >= 0 ? '▲' : '▼'} {dailyDeltaPct}%
                      </span>
                    </div>
                  </div>
                  <div className="report__weekly-card">
                    <span className="report__wc-label">카페인 섭취</span>
                    <div className="report__wc-row">
                      <span className={`report__wc-value ${dailyCaffeineDelta <= 0 ? 'report__wc-value--negative' : 'report__wc-value--positive'}`}>
                        {dailyCaffeineDelta >= 0 ? '+' : '−'}{Math.abs(dailyCaffeineDelta)}
                      </span>
                      <span className="report__wc-unit">mg</span>
                      <span className={`report__wc-badge ${dailyCaffeineDelta <= 0 ? 'report__wc-badge--negative' : 'report__wc-badge--positive'}`}>
                        {dailyCaffeineDelta <= 0 ? '▼' : '▲'} {Math.abs(dailyCaffeineDelta)}mg
                      </span>
                    </div>
                  </div>
                </div>
              </Card>
            ) : (
              <div className="report__weekly-cards">
                <Card className="report__weekly-card">
                  <span className="report__wc-label">어제 대비</span>
                  <div className="report__wc-row">
                    <span className={`report__wc-value ${dailyDelta >= 0 ? 'report__wc-value--positive' : 'report__wc-value--negative'}`}>
                      {dailyDelta >= 0 ? '+' : ''}{dailyDelta}
                    </span>
                    <span className="report__wc-unit">ml</span>
                    <span className={`report__wc-badge ${dailyDelta >= 0 ? 'report__wc-badge--positive' : 'report__wc-badge--negative'}`}>
                      {dailyDelta >= 0 ? '▲' : '▼'} {dailyDeltaPct}%
                    </span>
                  </div>
                </Card>
                <Card className="report__weekly-card">
                  <span className="report__wc-label">카페인 섭취</span>
                  <div className="report__wc-row">
                    <span className={`report__wc-value ${dailyCaffeineDelta <= 0 ? 'report__wc-value--negative' : 'report__wc-value--positive'}`}>
                      {dailyCaffeineDelta >= 0 ? '+' : '−'}{Math.abs(dailyCaffeineDelta)}
                    </span>
                    <span className="report__wc-unit">mg</span>
                    <span className={`report__wc-badge ${dailyCaffeineDelta <= 0 ? 'report__wc-badge--negative' : 'report__wc-badge--positive'}`}>
                      {dailyCaffeineDelta <= 0 ? '▼' : '▲'} {Math.abs(dailyCaffeineDelta)}mg
                    </span>
                  </div>
                </Card>
              </div>
            )}

            {/* Hourly chart */}
            <Card>
              <div className="report__section-head">
                <SectionTitle>시간대별 섭취</SectionTitle>
                <span className="report__chart-legend">누적 라인 · 회색 = 어제</span>
              </div>
              <div className="report__chart-area">
                {loading ? (
                  <ChartEmptyState message="불러오는 중…" />
                ) : isEmpty ? (
                  <ChartEmptyState />
                ) : (
                  <HourlyChart data={hourlyData} stats={hourlyStats} />
                )}
              </div>
            </Card>

            {/* Category donut */}
            <Card>
              {loading ? (
                <ChartEmptyState message="불러오는 중…" />
              ) : isEmpty ? (
                <ChartEmptyState message="음료를 기록하면 비율을 볼 수 있어요" />
              ) : (
                <CategoryDonut
                  title="오늘 카테고리 비중"
                  data={dailyCatData}
                  displayMode="ml"
                  waterPct={dailyWaterPct}
                />
              )}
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
            {isMobile ? (
              <Card>
                <div className="report__weekly-cards">
                  <div className="report__weekly-card">
                    <span className="report__wc-label">전주 대비</span>
                    <div className="report__wc-row">
                      <span className={`report__wc-value ${weeklyDelta >= 0 ? 'report__wc-value--positive' : 'report__wc-value--negative'}`}>
                        {weeklyDelta >= 0 ? '+' : ''}{weeklyDelta}
                      </span>
                      <span className="report__wc-unit">ml</span>
                      <span className={`report__wc-badge ${weeklyDelta >= 0 ? 'report__wc-badge--positive' : 'report__wc-badge--negative'}`}>
                        {weeklyDelta >= 0 ? '▲' : '▼'} {weeklyDeltaPct}%
                      </span>
                    </div>
                  </div>
                  <div className="report__weekly-card">
                    <span className="report__wc-label">카페인 섭취</span>
                    <div className="report__wc-row">
                      <span className={`report__wc-value ${caffeineDelta <= 0 ? 'report__wc-value--negative' : 'report__wc-value--positive'}`}>
                        {caffeineDelta >= 0 ? '+' : '−'}{Math.abs(caffeineDelta)}
                      </span>
                      <span className="report__wc-unit">mg</span>
                      <span className={`report__wc-badge ${caffeineDelta <= 0 ? 'report__wc-badge--negative' : 'report__wc-badge--positive'}`}>
                        {caffeineDelta <= 0 ? '▼' : '▲'} {Math.abs(caffeineDelta)}mg
                      </span>
                    </div>
                  </div>
                </div>
              </Card>
            ) : (
              <div className="report__weekly-cards">
                <Card className="report__weekly-card">
                  <span className="report__wc-label">전주 대비</span>
                  <div className="report__wc-row">
                    <span className={`report__wc-value ${weeklyDelta >= 0 ? 'report__wc-value--positive' : 'report__wc-value--negative'}`}>
                      {weeklyDelta >= 0 ? '+' : ''}{weeklyDelta}
                    </span>
                    <span className="report__wc-unit">ml</span>
                    <span className={`report__wc-badge ${weeklyDelta >= 0 ? 'report__wc-badge--positive' : 'report__wc-badge--negative'}`}>
                      {weeklyDelta >= 0 ? '▲' : '▼'} {weeklyDeltaPct}%
                    </span>
                  </div>
                </Card>
                <Card className="report__weekly-card">
                  <span className="report__wc-label">카페인 섭취</span>
                  <div className="report__wc-row">
                    <span className={`report__wc-value ${caffeineDelta <= 0 ? 'report__wc-value--negative' : 'report__wc-value--positive'}`}>
                      {caffeineDelta >= 0 ? '+' : '−'}{Math.abs(caffeineDelta)}
                    </span>
                    <span className="report__wc-unit">mg</span>
                    <span className={`report__wc-badge ${caffeineDelta <= 0 ? 'report__wc-badge--negative' : 'report__wc-badge--positive'}`}>
                      {caffeineDelta <= 0 ? '▼' : '▲'} {Math.abs(caffeineDelta)}mg
                    </span>
                  </div>
                </Card>
              </div>
            )}

            {/* Weekly bar chart */}
            <Card>
              <div className="report__section-head">
                <SectionTitle>주간 섭취량</SectionTitle>
                <span className="report__chart-legend">
                  <span className="report__chart-legend-dash" />
                  목표 {goal.toLocaleString()} ml
                </span>
              </div>
              <div className="report__chart-area">
                {loading ? (
                  <ChartEmptyState message="불러오는 중…" />
                ) : isEmpty ? (
                  <ChartEmptyState />
                ) : (
                  <WeeklyBarChart data={weeklyData} goal={goal} stats={weeklyStats} />
                )}
              </div>
            </Card>

            {/* Category donut */}
            <Card>
              {loading ? (
                <ChartEmptyState message="불러오는 중…" />
              ) : isEmpty ? (
                <ChartEmptyState message="음료를 기록하면 비율을 볼 수 있어요" />
              ) : (
                <CategoryDonut
                  title="카테고리 비중"
                  data={weeklyCatData}
                  displayMode="pct"
                  waterPct={weeklyWaterPct}
                />
              )}
            </Card>
          </>
        )}
      </div>
    </AppShell>
  );
}
