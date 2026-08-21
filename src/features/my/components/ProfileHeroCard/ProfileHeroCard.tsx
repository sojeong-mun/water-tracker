import { DropletIcon } from '../../../../components/icons/DropletIcon';
import './ProfileHeroCard.css';

interface ProfileHeroCardProps {
  currentTitle: string;
  earnedCount: number;
  totalCount: number;
  isMobile: boolean;
}

export function ProfileHeroCard({ currentTitle, earnedCount, totalCount, isMobile }: ProfileHeroCardProps) {
  return (
    <div className="profile-hero">
      <div className="profile-hero__avatar">
        <DropletIcon size={30} />
      </div>
      <div className="profile-hero__info">
        <span className="profile-hero__label">현재 타이틀</span>
        <span className="profile-hero__title">
          {earnedCount > 0 ? (currentTitle || '초보 마심이') : '미획득'}
        </span>
      </div>
      <div className="profile-hero__badge-count">
        <span className="profile-hero__badge-label">획득 배지</span>
        <span className="profile-hero__badge-value">
          {isMobile ? `${earnedCount}/${totalCount}` : `${earnedCount} / ${totalCount}`}
        </span>
      </div>
    </div>
  );
}
