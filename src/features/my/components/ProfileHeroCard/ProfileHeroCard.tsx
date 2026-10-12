import { DropletIcon } from '../../../../components/icons/DropletIcon';
import './ProfileHeroCard.css';

interface ProfileHeroCardProps {
  nickname: string;
}

// 소셜 로그인은 닉네임을 못 받아올 수 있다. 서버의 기본 닉네임과 맞춘다
const FALLBACK_NICKNAME = '사용자';

export function ProfileHeroCard({ nickname }: ProfileHeroCardProps) {
  const name = nickname.trim() || FALLBACK_NICKNAME;

  return (
    <div className="profile-hero">
      <div className="profile-hero__avatar">
        <DropletIcon size={30} />
      </div>
      <div className="profile-hero__info">
        <span className="profile-hero__name">{name}</span>
      </div>
    </div>
  );
}
