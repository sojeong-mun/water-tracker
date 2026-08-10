import type { DrinkLog } from '../types';
import { supabase } from './supabaseClient';
import { toDrinkLog } from './mappers';

/** 음료 섭취 기록을 추가한다 */
export async function addDrinkLog(
  userId: string,
  categoryId: string,
  amountMl: number,
  effectiveMl: number,
): Promise<DrinkLog> {
  const now = new Date();
  const logDate = now.toISOString().slice(0, 10);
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
