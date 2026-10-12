import { supabase } from './supabaseClient';
import { toLocalDateStr } from '../utils/toLocalDateStr';
import { calcStreak } from '../utils/streak';

/** 연속 달성일(streak)을 조회한다 */
export async function getStreak(userId: string): Promise<number> {
  const [logsRes, profileRes] = await Promise.all([
    supabase.from('drink_logs').select('log_date, effective_ml').eq('user_id', userId),
    supabase.from('profiles').select('daily_goal_ml').eq('user_id', userId).single(),
  ]);

  const logs = logsRes.data;
  const profile = profileRes.data;
  if (!logs || !profile) return 0;

  const dailyTotals = new Map<string, number>();
  for (const log of logs) {
    const date = log.log_date as string;
    dailyTotals.set(date, (dailyTotals.get(date) ?? 0) + (log.effective_ml as number));
  }

  const goalMl = profile.daily_goal_ml as number;
  const achievedDates = [...dailyTotals.entries()]
    .filter(([, total]) => total >= goalMl)
    .map(([date]) => date)
    .sort();

  return calcStreak(achievedDates, toLocalDateStr());
}
