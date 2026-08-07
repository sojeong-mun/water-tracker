import type { DrinkLog } from '../types';

/** 음료 섭취 기록을 추가한다 */
export async function addDrinkLog(
  _userId: string,
  _categoryId: string,
  _amountMl: number,
  _effectiveMl: number,
): Promise<DrinkLog> {
  // TODO: Supabase insert
  throw new Error('Not implemented');
}

/** 특정 날짜의 음료 섭취 기록 목록을 가져온다 */
export async function getDrinkLogsByDate(
  _userId: string,
  _date: string,
): Promise<DrinkLog[]> {
  // TODO: Supabase select where logDate = date
  return [];
}

/** 음료 섭취 기록을 삭제한다 */
export async function deleteDrinkLog(_logId: string): Promise<void> {
  // TODO: Supabase delete
}

/** 날짜 범위의 음료 섭취 기록을 가져온다 (리포트용) */
export async function getDrinkLogsByDateRange(
  _userId: string,
  _startDate: string,
  _endDate: string,
): Promise<DrinkLog[]> {
  // TODO: Supabase select where logDate between
  return [];
}
