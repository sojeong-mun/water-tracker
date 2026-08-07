import type { UserProfile } from '../types';
import { supabase } from './supabaseClient';
import { toProfile, profileToRow } from './mappers';

/** 사용자 프로필을 가져온다 */
export async function getProfile(userId: string): Promise<UserProfile | null> {
  const { data, error } = await supabase
    .from('profiles')
    .select('*')
    .eq('user_id', userId)
    .single();
  if (error || !data) return null;

  return toProfile(data);
}

/** 사용자 프로필을 업데이트한다 */
export async function updateProfile(
  userId: string,
  updates: Partial<UserProfile>,
): Promise<UserProfile> {
  const row = profileToRow(updates);

  const { data, error } = await supabase
    .from('profiles')
    .update(row)
    .eq('user_id', userId)
    .select()
    .single();
  if (error || !data) throw new Error(error?.message ?? '프로필 업데이트 실패');

  return toProfile(data);
}

/** 일일 목표를 자동 계산한다 (체중 기반) */
export function calcDailyGoal(weightKg: number): number {
  return Math.round(weightKg * 33);
}
