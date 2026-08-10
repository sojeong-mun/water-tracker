import type { Badge } from '../../../../types';
import { LockIcon } from '../../../../components/icons/LockIcon';
import { getBadgeColor } from '../../utils/badges';
import './BadgeGrid.css';

interface BadgeGridProps {
  badges: Badge[];
  onBadgeClick: (badge: Badge) => void;
}

/** 조건 타입에 따른 이모지 */
function badgeEmoji(badge: Badge): string {
  if (!badge.achieved) return '';
  const map: Record<string, string> = {
    daily_goal: '🎯',
    streak: '🔥',
    total_days: '⭐',
  };
  return map[badge.conditionType] ?? '🏅';
}

const DEFAULT_COUNT = 6;

export function BadgeGrid({ badges, onBadgeClick }: BadgeGridProps) {
  // 배지가 없으면 잠김 플레이스홀더 표시
  const displayBadges: (Badge | null)[] =
    badges.length > 0
      ? badges
      : Array.from({ length: DEFAULT_COUNT }, () => null);

  return (
    <div className="badge-grid">
      {displayBadges.map((badge, i) => {
        const color = getBadgeColor(i);
        const earned = badge?.achieved ?? false;

        return (
          <button
            key={badge?.id ?? `placeholder-${i}`}
            type="button"
            className={`badge-item ${earned ? 'badge-item--earned' : 'badge-item--locked'}`}
            onClick={() => badge && onBadgeClick(badge)}
            aria-label={earned ? badge!.label : badge ? `${badge.label} — 미획득` : '미획득 배지'}
          >
            <span
              className="badge-item__circle"
              style={
                earned
                  ? {
                      '--badge-tint': `var(${color.tint})`,
                      '--badge-border': `var(${color.border})`,
                    } as React.CSSProperties
                  : undefined
              }
            >
              <span className="badge-item__icon">
                {earned ? badgeEmoji(badge!) : <LockIcon size={22} />}
              </span>
            </span>
            <span
              className="badge-item__label"
              style={
                earned
                  ? { '--badge-ink': `var(${color.ink})` } as React.CSSProperties
                  : undefined
              }
            >
              {earned ? badge!.label : '잠김'}
            </span>
          </button>
        );
      })}
    </div>
  );
}
