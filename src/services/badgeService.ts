import type { Badge } from '../types';
import { supabase } from './supabaseClient';
import { toBadge } from './mappers';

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

/** 연속 달성일(streak)을 조회한다 */
export async function getStreak(userId: string): Promise<number> {
  const { data: logs } = await supabase
    .from('drink_logs')
    .select('log_date, effective_ml')
    .eq('user_id', userId);

  const { data: profile } = await supabase
    .from('profiles')
    .select('daily_goal_ml')
    .eq('user_id', userId)
    .single();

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

  if (achievedDates.length === 0) return 0;

  let streak = 1;
  for (let i = achievedDates.length - 1; i > 0; i--) {
    const curr = new Date(achievedDates[i]);
    const prev = new Date(achievedDates[i - 1]);
    const diff = (curr.getTime() - prev.getTime()) / (1000 * 60 * 60 * 24);
    if (diff === 1) streak++;
    else break;
  }
  return streak;
}

/** 배지 달성 조건을 확인하고 갱신한다 */
export async function checkAndUpdateBadges(userId: string): Promise<Badge[]> {
  // 미달성 배지만 조회
  const { data: pending, error: fetchError } = await supabase
    .from('badges')
    .select('*')
    .eq('user_id', userId)
    .eq('achieved', false);
  if (fetchError) throw new Error(fetchError.message);
  if (!pending || pending.length === 0) return [];

  // 통계 조회: 오늘 목표 달성 여부, 연속일, 총 기록일
  const { data: logs } = await supabase
    .from('drink_logs')
    .select('log_date, effective_ml')
    .eq('user_id', userId);

  const { data: profile } = await supabase
    .from('profiles')
    .select('daily_goal_ml')
    .eq('user_id', userId)
    .single();

  if (!logs || !profile) return [];

  // 날짜별 실효 수분량 합산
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

  const totalDays = achievedDates.length;

  // 연속 달성일 계산
  let streak = 0;
  if (achievedDates.length > 0) {
    streak = 1;
    for (let i = achievedDates.length - 1; i > 0; i--) {
      const curr = new Date(achievedDates[i]);
      const prev = new Date(achievedDates[i - 1]);
      const diff = (curr.getTime() - prev.getTime()) / (1000 * 60 * 60 * 24);
      if (diff === 1) streak++;
      else break;
    }
  }

  // 오늘 목표 달성 여부
  const today = new Date().toISOString().slice(0, 10);
  const todayTotal = dailyTotals.get(today) ?? 0;
  const dailyGoalAchieved = todayTotal >= goalMl;

  const stats = { daily_goal: dailyGoalAchieved ? 1 : 0, streak, total_days: totalDays };
  const nowIso = new Date().toISOString();
  const newlyAchieved: Badge[] = [];

  for (const badge of pending) {
    const type = badge.condition_type as keyof typeof stats;
    const value = badge.condition_value as number;
    if (stats[type] >= value) {
      await supabase
        .from('badges')
        .update({ achieved: true, achieved_at: nowIso })
        .eq('id', badge.id);
      newlyAchieved.push(toBadge({ ...badge, achieved: true, achieved_at: nowIso }));
    }
  }

  return newlyAchieved;
}
