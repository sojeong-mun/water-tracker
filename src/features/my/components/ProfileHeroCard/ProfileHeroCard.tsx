import { DropletIcon } from '../../../../components/icons/DropletIcon';
import { TrophyIcon } from '../../../../components/icons/TrophyIcon';
import { getTitle } from '../../../../constants/titles';
import './ProfileHeroCard.css';

interface ProfileHeroCardProps {
  nickname: string;
  earnedCount: number;
  totalCount: number;
  /** 배지 조회 완료 여부. 조회 전에는 타이틀·개수가 0 기준이라 틀린 값이 된다 */
  statsReady: boolean;
  isMobile: boolean;
}

export function ProfileHeroCard({
  nickname,
  earnedCount,
  totalCount,
  statsReady,
  isMobile,
}: ProfileHeroCardProps) {
  const title = getTitle(earnedCount);
  // 조회 전에는 자리만 잡아둔다. 감추면 로드 시점에 레이아웃이 튄다
  const pending = statsReady ? '' : ' profile-hero--pending';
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
            <span className={`profile-hero__title${pending}`}>
              <TrophyIcon size={13} />
              <span className="sr-only">현재 타이틀 </span>
              {title}
            </span>
            <span className="profile-hero__name">{name}</span>
          </>
        ) : (
          <>
            <span className="profile-hero__label">현재 타이틀</span>
            <span className={`profile-hero__name${pending}`}>{title}</span>
          </>
        )}
      </div>
      <div className="profile-hero__badge-count">
        <span className="profile-hero__badge-label">획득 배지</span>
        <span className={`profile-hero__badge-value${pending}`}>
          {isMobile ? `${earnedCount}/${totalCount}` : `${earnedCount} / ${totalCount}`}
        </span>
      </div>
    </div>
  );
}
