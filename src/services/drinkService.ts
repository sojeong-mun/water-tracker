import type { DrinkLog, SubTypeSnapshot } from '../types';
import { supabase } from './supabaseClient';
import { toDrinkLog } from './mappers';
import { toLocalDateStr } from '../utils/toLocalDateStr';

/** 사용자에게 그대로 보여줘도 되는 오류. 그 외에는 화면이 일반 문구로 대체한다 */
export class DrinkLogError extends Error {}

/** CHECK 제약 위반 (PostgreSQL) */
const CHECK_VIOLATION = '23514';

/**
 * 저장 실패를 사용자에게 보일 오류로 바꾼다.
 *
 * 기록 범위는 코드(MAX_AMOUNT_ML)와 DB CHECK 양쪽에 정의돼 있다. 두 값이 어긋나면
 * 화면에서는 막히지 않는데 DB가 거절하는 상태가 되는데, 일반 문구로만 안내하면
 * 원인을 알 수 없다. 제약 위반만 따로 구분해 어디가 문제인지 드러낸다.
 */
function toUserError(
  error: { code?: string; message?: string } | null,
  fallback: string,
): Error {
  if (error?.code === CHECK_VIOLATION) {
    return new DrinkLogError('기록할 수 있는 범위를 벗어났어요. 양을 다시 확인해 주세요.');
  }
  return new Error(error?.message ?? fallback);
}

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
  if (error || !data) throw toUserError(error, '기록 추가 실패');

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
  if (error || !data) throw toUserError(error, '기록 수정 실패');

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
