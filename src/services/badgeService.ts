import type { Badge } from '../types';

/** 사용자의 배지 목록을 가져온다 */
export async function getBadges(_userId: string): Promise<Badge[]> {
  // TODO: Supabase select
  return [];
}

/** 배지 달성 조건을 확인하고 갱신한다 */
export async function checkAndUpdateBadges(_userId: string): Promise<Badge[]> {
  // TODO: 조건 체크 로직 + Supabase update
  return [];
}
