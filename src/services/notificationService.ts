/** 브라우저 알림 권한을 요청한다 */
export async function requestNotificationPermission(): Promise<boolean> {
  // TODO: Notification API permission request
  return false;
}

/** 알림을 예약한다 */
export function scheduleNotification(
  _title: string,
  _body: string,
  _intervalMin: number,
): void {
  // TODO: setInterval 기반 알림 스케줄링
}

/** 예약된 알림을 취소한다 */
export function cancelNotifications(): void {
  // TODO: clearInterval
}
