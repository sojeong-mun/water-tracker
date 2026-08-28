import type { DrinkLog } from '../types';
import { supabase } from './supabaseClient';
import { toDrinkLog } from './mappers';
import { toLocalDateStr } from '../utils/toLocalDateStr';

/** 음료 섭취 기록을 추가한다 (loggedAt 미지정 시 현재 시각) */
export async function addDrinkLog(
  userId: string,
  categoryId: string,
  amountMl: number,
  effectiveMl: number,
  loggedAt?: string,
): Promise<DrinkLog> {
  const parsed = loggedAt ? new Date(loggedAt) : new Date();
  const at = Number.isNaN(parsed.getTime()) ? new Date() : parsed;

  const { data, error } = await supabase
    .from('drink_logs')
    .insert({
      user_id: userId,
      category_id: categoryId,
      amount_ml: amountMl,
      effective_ml: effectiveMl,
      logged_at: at.toISOString(),
      log_date: toLocalDateStr(at),
    })
    .select()
    .single();
  if (error || !data) throw new Error(error?.message ?? '기록 추가 실패');

  return toDrinkLog(data);
}

/** 특정 날짜의 음료 섭취 기록 목록을 가져온다 (logged_at 오름차순) */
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

/**
 * 음료 섭취 기록을 수정한다.
 *
 * RLS UPDATE 정책이 없어 INSERT + DELETE로 대체한다. DELETE를 먼저 하면 INSERT 실패 시
 * 기록이 복구 불가능하게 사라지므로 순서를 뒤집고, DELETE가 실패하면 방금 넣은 행을 되돌려
 * 중복을 막는다. 근본 해결은 drink_logs에 UPDATE 정책을 추가하고 일반 update로 돌리는 것.
 */
export async function updateDrinkLog(
  userId: string,
  logId: string,
  updates: { categoryId: string; amountMl: number; effectiveMl: number; loggedAt: string },
): Promise<DrinkLog> {
  const { data: existing, error: fetchError } = await supabase
    .from('drink_logs')
    .select('log_date')
    .eq('id', logId)
    .eq('user_id', userId)
    .single();
  if (fetchError || !existing) throw new Error(fetchError?.message ?? '기존 기록 조회 실패');

  const { data: inserted, error: insertError } = await supabase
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
  if (insertError || !inserted) throw new Error(insertError?.message ?? '기록 수정 실패');

  const { error: deleteError } = await supabase
    .from('drink_logs')
    .delete()
    .eq('id', logId)
    .eq('user_id', userId);
  if (deleteError) {
    await supabase.from('drink_logs').delete().eq('id', inserted.id).eq('user_id', userId);
    throw new Error(deleteError.message);
  }

  return toDrinkLog(inserted);
}

/** 음료 섭취 기록을 삭제한다 */
export async function deleteDrinkLog(userId: string, logId: string): Promise<void> {
  const { error } = await supabase
    .from('drink_logs')
    .delete()
    .eq('id', logId)
    .eq('user_id', userId);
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
