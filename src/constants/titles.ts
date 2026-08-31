export interface TitleTier {
  /** 이 타이틀을 받기 위한 최소 획득 배지 수 */
  minBadges: number;
  label: string;
}

/**
 * 획득 배지 수에 따른 타이틀. minBadges 내림차순으로 둔다.
 *
 * 배지 6종 기준으로 4번 승급하도록 잡았다. **배지를 추가하면 이 구간도 함께
 * 조정해야 한다** — 그러지 않으면 최고 타이틀에 도달한 뒤 배지만 늘어난다.
 * 배지 목록은 DB의 badge_templates가 원본이다 (supabase/seed-badge-templates.sql).
 */
export const TITLE_TIERS: TitleTier[] = [
  { minBadges: 6, label: '수분 마스터' },
  { minBadges: 5, label: '프로 마심이' },
  { minBadges: 3, label: '열심 마심이' },
  { minBadges: 1, label: '초보 마심이' },
  { minBadges: 0, label: '물 새내기' },
];

/**
 * 획득 배지 수로 현재 타이틀을 구한다.
 *
 * 타이틀은 DB에 저장하지 않고 배지 수에서 매번 파생한다. 저장해두면 배지와
 * 어긋날 수 있고, 그 어긋남은 화면상 정상으로 보여 발견하기 어렵다.
 */
export function getTitle(earnedCount: number): string {
  const tier = TITLE_TIERS.find((t) => earnedCount >= t.minBadges);
  return tier?.label ?? TITLE_TIERS[TITLE_TIERS.length - 1].label;
}
