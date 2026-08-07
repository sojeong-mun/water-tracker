let timerId: ReturnType<typeof setInterval> | null = null;

/** 브라우저 알림 권한을 요청한다 */
export async function requestNotificationPermission(): Promise<boolean> {
  if (!('Notification' in window)) return false;
  if (Notification.permission === 'granted') return true;
  if (Notification.permission === 'denied') return false;

  const result = await Notification.requestPermission();
  return result === 'granted';
}

/** 알림을 예약한다 */
export function scheduleNotification(title: string, body: string, intervalMin: number): void {
  cancelNotifications();
  const ms = intervalMin * 60 * 1000;
  timerId = setInterval(() => {
    if (Notification.permission === 'granted') {
      new Notification(title, { body });
    }
  }, ms);
}

/** 예약된 알림을 취소한다 */
export function cancelNotifications(): void {
  if (timerId !== null) {
    clearInterval(timerId);
    timerId = null;
  }
}
