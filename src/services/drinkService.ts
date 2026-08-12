import type { DrinkLog } from '../types';
import { supabase } from './supabaseClient';
import { toDrinkLog } from './mappers';
import { toLocalDateStr } from '../utils/toLocalDateStr';

/** 음료 섭취 기록을 추가한다 */
export async function addDrinkLog(
  userId: string,
  categoryId: string,
  amountMl: number,
  effectiveMl: number,
): Promise<DrinkLog> {
  const now = new Date();
  const logDate = toLocalDateStr(now);
  const loggedAt = now.toISOString();

  const { data, error } = await supabase
    .from('drink_logs')
    .insert({
      user_id: userId,
      category_id: categoryId,
      amount_ml: amountMl,
      effective_ml: effectiveMl,
      logged_at: loggedAt,
      log_date: logDate,
    })
    .select()
    .single();
  if (error || !data) throw new Error(error?.message ?? '기록 추가 실패');

  return toDrinkLog(data);
}

/** 특정 날짜의 음료 섭취 기록 목록을 가져온다 */
export async function getDrinkLogsByDate(userId: string, date: string): Promise<DrinkLog[]> {
  const { data, error } = await supabase
    .from('drink_logs')
    .select('*')
    .eq('user_id', userId)
    .eq('log_date', date)
    .order('logged_at', { ascending: true });
  if (error) throw new Error(error.message);

  return (data ?? []).map(toDrinkLog);
}

/** 음료 섭취 기록을 수정한다 (DELETE + INSERT 방식 — RLS UPDATE 정책 미설정 우회) */
export async function updateDrinkLog(
  userId: string,
  logId: string,
  updates: { categoryId: string; amountMl: number; effectiveMl: number; loggedAt: string },
): Promise<DrinkLog> {
  // 기존 기록 조회 (log_date 보존용)
  const { data: existing, error: fetchError } = await supabase
    .from('drink_logs')
    .select('*')
    .eq('id', logId)
    .eq('user_id', userId)
    .single();
  if (fetchError || !existing) throw new Error(fetchError?.message ?? '기존 기록 조회 실패');

  // 삭제
  const { error: deleteError } = await supabase
    .from('drink_logs')
    .delete()
    .eq('id', logId);
  if (deleteError) throw new Error(deleteError.message);

  // 새로 삽입
  const { data, error: insertError } = await supabase
    .from('drink_logs')
    .insert({
      user_id: userId,
      category_id: updates.categoryId,
      amount_ml: updates.amountMl,
      effective_ml: updates.effectiveMl,
      logged_at: updates.loggedAt,
      log_date: existing.log_date,
    })
    .select()
    .single();
  if (insertError || !data) throw new Error(insertError?.message ?? '기록 재삽입 실패');

  return toDrinkLog(data);
}

/** 음료 섭취 기록을 삭제한다 */
export async function deleteDrinkLog(logId: string): Promise<void> {
  const { error } = await supabase.from('drink_logs').delete().eq('id', logId);
  if (error) throw new Error(error.message);
}

/** 날짜 범위의 음료 섭취 기록을 가져온다 (리포트용) */
export async function getDrinkLogsByDateRange(
  userId: string,
  startDate: string,
  endDate: string,
): Promise<DrinkLog[]> {
  const { data, error } = await supabase
    .from('drink_logs')
    .select('*')
    .eq('user_id', userId)
    .gte('log_date', startDate)
    .lte('log_date', endDate)
    .order('logged_at', { ascending: true });
  if (error) throw new Error(error.message);

  return (data ?? []).map(toDrinkLog);
}
