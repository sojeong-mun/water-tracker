import { useEffect } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import {
  cancelNotifications,
  isNotificationSupported,
  scheduleNotification,
} from '../../services/notificationService';

/**
 * 프로필의 알림 설정을 실제 인앱 알림에 연결한다.
 * 권한 요청은 사용자의 클릭이 필요해 내정보 화면의 토글에서 처리하고,
 * 여기서는 이미 허용된 경우에만 타이머를 건다.
 */
export function WaterReminder() {
  const { user } = useAuth();
  const enabled = user?.notiEnabled ?? false;
  const intervalMin = user?.notiIntervalMin ?? 60;
  const startAt = user?.notiStart ?? '';
  const endAt = user?.notiEnd ?? '';

  useEffect(() => {
    if (!enabled || !isNotificationSupported() || Notification.permission !== 'granted') {
      cancelNotifications();
      return;
    }

    scheduleNotification({
      title: '마셔야지',
      body: '물 마실 시간이에요!',
      intervalMin,
      startAt,
      endAt,
    });

    return () => cancelNotifications();
  }, [enabled, intervalMin, startAt, endAt]);

  return null;
}
