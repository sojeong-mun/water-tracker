import type { Badge, BadgeConditionType } from '../../../types';

export interface BadgeStats {
  dailyGoalAchieved: boolean;
  streak: number;
  totalDays: number;
  totalLogs?: number;
}

/**
 * 배지 획득 여부를 판정하는 순수 함수.
 * 홈의 목표 달성 축하 모달에서도 재사용 가능.
 */
export function evaluateBadge(badge: Badge, stats: BadgeStats): boolean {
  const statMap: Record<BadgeConditionType, number> = {
    daily_goal: stats.dailyGoalAchieved ? 1 : 0,
    streak: stats.streak,
    total_days: stats.totalDays,
    first_log: stats.totalLogs ?? 0,
  };
  return statMap[badge.conditionType] >= badge.conditionValue;
}

/** 배지 목록에서 획득/미획득 수를 반환 */
export function countBadges(badges: Badge[]): { earned: number; total: number } {
  const earned = badges.filter((b) => b.achieved).length;
  return { earned, total: badges.length };
}

/** 배지에 사용할 카테고리 색상 인덱스를 순환 반환 */
const BADGE_COLOR_CYCLE = [
  { tint: '--cat-water-tint', border: '--cat-water-line', ink: '--cat-water-ink' },
  { tint: '--cat-coffee-tint', border: '--cat-coffee-line', ink: '--cat-coffee' },
  { tint: '--cat-tea-tint', border: '--cat-tea-line', ink: '--cat-tea' },
  { tint: '--cat-drink-tint', border: '--cat-drink-line', ink: '--cat-drink' },
  { tint: '--color-accent-tint', border: '--color-accent-tint-border', ink: '--color-accent' },
  { tint: '--color-success', border: '--color-success', ink: '--color-success-ink' },
] as const;

export function getBadgeColor(index: number) {
  return BADGE_COLOR_CYCLE[index % BADGE_COLOR_CYCLE.length];
}
