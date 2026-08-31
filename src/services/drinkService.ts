import type { DrinkLog, SubTypeSnapshot } from '../types';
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
  subType?: SubTypeSnapshot | null,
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
      sub_type_id: subType?.id ?? null,
      sub_type_label: subType?.label ?? null,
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
 * log_date는 갱신하지 않는다. 시각만 바꿨는데 날짜가 넘어가면 그 기록이 오늘 목록에서
 * 사라져 사용자가 삭제된 것으로 오해하기 때문이다. 기록이 속한 날짜는 최초 기록 시점을 따른다.
 */
export async function updateDrinkLog(
  userId: string,
  logId: string,
  updates: {
    categoryId: string;
    amountMl: number;
    effectiveMl: number;
    loggedAt: string;
    /** 생략하면 기존 종류를 유지하고, null이면 비운다 */
    subType?: SubTypeSnapshot | null;
  },
): Promise<DrinkLog> {
  const row: Record<string, unknown> = {
    category_id: updates.categoryId,
    amount_ml: updates.amountMl,
    effective_ml: updates.effectiveMl,
    logged_at: updates.loggedAt,
  };
  if (updates.subType !== undefined) {
    row.sub_type_id = updates.subType?.id ?? null;
    row.sub_type_label = updates.subType?.label ?? null;
  }

  const { data, error } = await supabase
    .from('drink_logs')
    .update(row)
    .eq('id', logId)
    .eq('user_id', userId)
    .select()
    .single();
  if (error || !data) throw new Error(error?.message ?? '기록 수정 실패');

  return toDrinkLog(data);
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
