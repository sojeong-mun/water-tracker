import { Card } from '../../../../components/Card/Card';
import { SectionTitle } from '../../../../components/SectionTitle/SectionTitle';
import { Switch } from '../../../../components/Switch/Switch';
import { InfoBanner } from '../../../../components/InfoBanner/InfoBanner';
import { AlertCircleIcon } from '../../../../components/icons/AlertCircleIcon';
import './NotificationSettingsCard.css';

interface NotificationSettingsCardProps {
  enabled: boolean;
  startAt: string;
  endAt: string;
  intervalMin: number;
  onToggle: (enabled: boolean) => void;
  onStartClick: () => void;
  onEndClick: () => void;
  onIntervalClick: () => void;
}

export function NotificationSettingsCard({
  enabled,
  startAt,
  endAt,
  intervalMin,
  onToggle,
  onStartClick,
  onEndClick,
  onIntervalClick,
}: NotificationSettingsCardProps) {
  return (
    <Card>
      <SectionTitle
        trailing={<Switch checked={enabled} onChange={onToggle} ariaLabel="인앱 알림 사용" />}
      >
        인앱 알림
      </SectionTitle>

      <div className={`noti-card__boxes ${!enabled ? 'noti-card__boxes--disabled' : ''}`}>
        <button
          type="button"
          className="noti-card__box"
          disabled={!enabled}
          onClick={onStartClick}
        >
          <span className="noti-card__box-label">시작</span>
          <span className="noti-card__box-value">{startAt}</span>
        </button>
        <button
          type="button"
          className="noti-card__box"
          disabled={!enabled}
          onClick={onEndClick}
        >
          <span className="noti-card__box-label">종료</span>
          <span className="noti-card__box-value">{endAt}</span>
        </button>
        <button
          type="button"
          className="noti-card__box"
          disabled={!enabled}
          onClick={onIntervalClick}
        >
          <span className="noti-card__box-label">간격</span>
          <span className="noti-card__box-value">{intervalMin}분</span>
        </button>
      </div>

      <div className="noti-card__banner">
        <InfoBanner icon={<AlertCircleIcon size={16} />}>
          알림은 웹페이지가 켜져 있을 때만 표시됩니다.
        </InfoBanner>
      </div>
    </Card>
  );
}
