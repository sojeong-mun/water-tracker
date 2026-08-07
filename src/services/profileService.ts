import type { UserProfile } from '../types';

/** 사용자 프로필을 가져온다 */
export async function getProfile(_userId: string): Promise<UserProfile | null> {
  // TODO: Supabase select
  return null;
}

/** 사용자 프로필을 업데이트한다 */
export async function updateProfile(
  _userId: string,
  _data: Partial<UserProfile>,
): Promise<UserProfile> {
  // TODO: Supabase update
  throw new Error('Not implemented');
}

/** 일일 목표를 자동 계산한다 (체중 기반) */
export function calcDailyGoal(weightKg: number): number {
  return Math.round(weightKg * 33);
}
