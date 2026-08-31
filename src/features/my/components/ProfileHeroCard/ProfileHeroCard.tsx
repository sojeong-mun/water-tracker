import { DropletIcon } from '../../../../components/icons/DropletIcon';
import { TrophyIcon } from '../../../../components/icons/TrophyIcon';
import { getTitle } from '../../../../constants/titles';
import './ProfileHeroCard.css';

interface ProfileHeroCardProps {
  nickname: string;
  earnedCount: number;
  totalCount: number;
  isMobile: boolean;
}

export function ProfileHeroCard({ nickname, earnedCount, totalCount, isMobile }: ProfileHeroCardProps) {
  const title = getTitle(earnedCount);
  // 소셜 로그인은 닉네임을 못 받아올 수 있다. 그때는 타이틀을 주 텍스트로 올린다
  const name = nickname.trim();

  return (
    <div className="profile-hero">
      <div className="profile-hero__avatar">
        <DropletIcon size={30} />
      </div>
      <div className="profile-hero__info">
        {name ? (
          <>
            <span className="profile-hero__title">
              <TrophyIcon size={13} />
              {title}
            </span>
            <span className="profile-hero__name">{name}</span>
          </>
        ) : (
          <>
            <span className="profile-hero__label">현재 타이틀</span>
            <span className="profile-hero__name">{title}</span>
          </>
        )}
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
