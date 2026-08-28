import type { Badge } from '../types';
import { supabase } from './supabaseClient';
import { toBadge } from './mappers';
import { toLocalDateStr } from '../utils/toLocalDateStr';

/** 사용자의 배지 목록을 가져온다 */
export async function getBadges(userId: string): Promise<Badge[]> {
  const { data, error } = await supabase
    .from('badges')
    .select('*')
    .eq('user_id', userId)
    .order('condition_value', { ascending: true });
  if (error) throw new Error(error.message);

  return (data ?? []).map(toBadge);
}

/** 'YYYY-MM-DD' 문자열의 날짜 차이(일)를 반환한다 */
function diffDays(a: string, b: string): number {
  const [ay, am, ad] = a.split('-').map(Number);
  const [by, bm, bd] = b.split('-').map(Number);
  const da = new Date(ay, am - 1, ad);
  const db = new Date(by, bm - 1, bd);
  return Math.round((da.getTime() - db.getTime()) / (1000 * 60 * 60 * 24));
}

interface DailyStats {
  streak: number;
  totalDays: number;
  dailyGoalAchieved: boolean;
  totalLogs: number;
}

/**
 * 배지·연속일 판정에 필요한 통계를 한 번에 계산한다.
 * getStreak과 배지 판정이 같은 집계를 쓰므로, 기록 1건마다 전체 로그를 두 번 받지 않도록 묶었다.
 */
async function loadDailyStats(userId: string): Promise<DailyStats | null> {
  const [logsRes, profileRes] = await Promise.all([
    supabase.from('drink_logs').select('log_date, amount_ml').eq('user_id', userId),
    supabase.from('profiles').select('daily_goal_ml').eq('user_id', userId).single(),
  ]);

  const logs = logsRes.data;
  const profile = profileRes.data;
  if (!logs || !profile) return null;

  const dailyTotals = new Map<string, number>();
  for (const log of logs) {
    const date = log.log_date as string;
    dailyTotals.set(date, (dailyTotals.get(date) ?? 0) + (log.amount_ml as number));
  }

  const goalMl = profile.daily_goal_ml as number;
  const achievedDates = [...dailyTotals.entries()]
    .filter(([, total]) => total >= goalMl)
    .map(([date]) => date)
    .sort();

  const today = toLocalDateStr();

  let streak = 0;
  if (achievedDates.length > 0) {
    const lastAchieved = achievedDates[achievedDates.length - 1];
    // 마지막 달성일이 오늘도 어제도 아니면 연속 끊김
    if (diffDays(today, lastAchieved) <= 1) {
      streak = 1;
      for (let i = achievedDates.length - 1; i > 0; i--) {
        if (diffDays(achievedDates[i], achievedDates[i - 1]) === 1) streak++;
        else break;
      }
    }
  }

  return {
    streak,
    totalDays: achievedDates.length,
    dailyGoalAchieved: (dailyTotals.get(today) ?? 0) >= goalMl,
    totalLogs: logs.length,
  };
}

/** 연속 달성일(streak)을 조회한다 */
export async function getStreak(userId: string): Promise<number> {
  const stats = await loadDailyStats(userId);
  return stats?.streak ?? 0;
}

/** 사용자의 첫 번째 기록 카테고리를 반환한다 */
export async function getFirstLogCategory(userId: string): Promise<string | null> {
  const { data } = await supabase
    .from('drink_logs')
    .select('category_id')
    .eq('user_id', userId)
    .order('logged_at', { ascending: true })
    .limit(1)
    .single();
  return data?.category_id ?? null;
}

/**
 * 배지 달성 조건을 확인해 갱신하고, 함께 계산한 연속 달성일을 돌려준다.
 * 통계를 한 번만 조회하므로 호출부에서 getStreak을 따로 부를 필요가 없다.
 */
export async function syncBadges(
  userId: string,
): Promise<{ streak: number; newBadges: Badge[] }> {
  const [pendingRes, stats] = await Promise.all([
    supabase.from('badges').select('*').eq('user_id', userId).eq('achieved', false),
    loadDailyStats(userId),
  ]);

  if (pendingRes.error) throw new Error(pendingRes.error.message);
  if (!stats) return { streak: 0, newBadges: [] };

  const pending = pendingRes.data ?? [];
  if (pending.length === 0) return { streak: stats.streak, newBadges: [] };

  const statMap: Record<string, number> = {
    daily_goal: stats.dailyGoalAchieved ? 1 : 0,
    streak: stats.streak,
    total_days: stats.totalDays,
    first_log: stats.totalLogs,
  };

  const nowIso = new Date().toISOString();
  const achieved = pending.filter(
    (badge) => (statMap[badge.condition_type as string] ?? 0) >= (badge.condition_value as number),
  );

  if (achieved.length > 0) {
    await Promise.all(
      achieved.map((badge) =>
        supabase.from('badges').update({ achieved: true, achieved_at: nowIso }).eq('id', badge.id),
      ),
    );
  }

  return {
    streak: stats.streak,
    newBadges: achieved.map((badge) => toBadge({ ...badge, achieved: true, achieved_at: nowIso })),
  };
}
