import { Card } from '../../../../components/Card/Card';
import { SectionTitle } from '../../../../components/SectionTitle/SectionTitle';
import { SettingRow } from '../../../../components/SettingRow/SettingRow';
import './ProfileEditCard.css';

interface ProfileEditCardProps {
  nickname: string;
  weightKg: number;
  wakeTime: string;
  sleepTime: string;
  onNicknameClick: () => void;
  onWeightClick: () => void;
  onWakeClick: () => void;
  onSleepClick: () => void;
}

export function ProfileEditCard({
  nickname,
  weightKg,
  wakeTime,
  sleepTime,
  onNicknameClick,
  onWeightClick,
  onWakeClick,
  onSleepClick,
}: ProfileEditCardProps) {
  return (
    <Card>
      <SectionTitle>프로필 편집</SectionTitle>
      <div className="profile-edit__rows">
        <SettingRow
          label="닉네임"
          value={nickname || '설정 안 함'}
          onClick={onNicknameClick}
        />
        <SettingRow label="몸무게" value={`${weightKg} kg`} onClick={onWeightClick} />
        <SettingRow label="기상 시간" value={wakeTime} onClick={onWakeClick} />
        <SettingRow label="취침 시간" value={sleepTime} onClick={onSleepClick} last />
      </div>
    </Card>
  );
}
