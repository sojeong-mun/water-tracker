import type { DrinkLog } from '../../../types';
import type { HourlyBar } from '../HourlyChart/HourlyChart';
import type { WeeklyData } from '../WeeklyBarChart/WeeklyBarChart';
import type { CategorySlice } from '../CategoryDonut/CategoryDonut';
import { CATEGORIES } from '../../../constants/categories';

/** 특정 날짜의 로그만 필터 (logDate: 'YYYY-MM-DD') */
export function filterByDate(logs: DrinkLog[], date: string): DrinkLog[] {
  return logs.filter((l) => l.logDate === date);
}

/** 특정 주(월~일)의 로그 필터 */
export function filterByWeek(logs: DrinkLog[], weekStart: Date): DrinkLog[] {
  const start = toDateStr(weekStart);
  const end = toDateStr(addDays(weekStart, 6));
  return logs.filter((l) => l.logDate >= start && l.logDate <= end);
}

/** 시간대별 집계 (가장 많이 마신 카테고리 색상 사용) */
export function aggregateByHour(logs: DrinkLog[]): HourlyBar[] {
  const hourMap = new Map<number, Map<string, number>>();
  for (const log of logs) {
    const hour = new Date(log.loggedAt).getHours();
    if (!hourMap.has(hour)) hourMap.set(hour, new Map());
    const catMap = hourMap.get(hour)!;
    catMap.set(log.categoryId, (catMap.get(log.categoryId) ?? 0) + log.amountMl);
  }

  return Array.from(hourMap.entries())
    .sort(([a], [b]) => a - b)
    .map(([hour, catMap]) => {
      let totalAmount = 0;
      let topCatId = '';
      let topAmount = 0;
      for (const [catId, amount] of catMap) {
        totalAmount += amount;
        if (amount > topAmount) { topAmount = amount; topCatId = catId; }
      }
      const cat = CATEGORIES.find((c) => c.id === topCatId);
      return { hour, amount: totalAmount, color: cat ? `var(${cat.barVar})` : 'var(--cat-water)' };
    });
}

/** 주간 요일별 집계 */
export function aggregateByWeekday(logs: DrinkLog[], weekStart: Date): WeeklyData[] {
  const labels = ['월', '화', '수', '목', '금', '토', '일'];
  const today = toDateStr(new Date());

  return labels.map((label, i) => {
    const date = toDateStr(addDays(weekStart, i));
    const amount = logs
      .filter((l) => l.logDate === date)
      .reduce((s, l) => s + l.amountMl, 0);
    return { label, amount, isToday: date === today };
  });
}

/** 카테고리별 집계 */
export function aggregateByCategory(logs: DrinkLog[]): CategorySlice[] {
  const map = new Map<string, number>();
  for (const log of logs) {
    map.set(log.categoryId, (map.get(log.categoryId) ?? 0) + log.amountMl);
  }

  return Array.from(map.entries()).map(([id, amount]) => {
    const cat = CATEGORIES.find((c) => c.id === id);
    return {
      id,
      label: cat?.label ?? id,
      amount,
      color: cat ? `var(${cat.barVar})` : 'var(--segment-empty)',
    };
  });
}

/** 총 섭취량 */
export function totalAmount(logs: DrinkLog[]): number {
  return logs.reduce((s, l) => s + l.amountMl, 0);
}

/** 전일 대비 변화량 */
export function deltaFromPrev(logs: DrinkLog[], currentDate: string): number {
  const prev = toDateStr(addDays(parseDateStr(currentDate), -1));
  const todayTotal = totalAmount(filterByDate(logs, currentDate));
  const prevTotal = totalAmount(filterByDate(logs, prev));
  return todayTotal - prevTotal;
}

// ── helpers ──

/**
 * 'YYYY-MM-DD'를 로컬 자정으로 파싱한다.
 * new Date('2026-08-31')은 UTC 자정으로 해석되는데 이후 로컬 게터로 읽으면
 * UTC보다 뒤진 지역에서 하루가 밀린다.
 */
function parseDateStr(s: string): Date {
  const [y, m, d] = s.split('-').map(Number);
  return new Date(y, m - 1, d);
}

function toDateStr(d: Date): string {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

function addDays(d: Date, n: number): Date {
  const r = new Date(d);
  r.setDate(r.getDate() + n);
  return r;
}

/** 주의 월요일 구하기 */
export function getMonday(d: Date): Date {
  const copy = new Date(d);
  const day = copy.getDay();
  const diff = day === 0 ? -6 : 1 - day;
  copy.setDate(copy.getDate() + diff);
  copy.setHours(0, 0, 0, 0);
  return copy;
}
