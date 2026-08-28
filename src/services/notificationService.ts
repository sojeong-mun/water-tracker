let timerId: ReturnType<typeof setInterval> | null = null;

/** 브라우저가 알림을 지원하는지 */
export function isNotificationSupported(): boolean {
  return typeof window !== 'undefined' && 'Notification' in window;
}

/** 브라우저 알림 권한을 요청한다 */
export async function requestNotificationPermission(): Promise<boolean> {
  if (!isNotificationSupported()) return false;
  if (Notification.permission === 'granted') return true;
  if (Notification.permission === 'denied') return false;

  const result = await Notification.requestPermission();
  return result === 'granted';
}

/** 'HH:mm' → 자정부터의 분 */
function toMinutes(hhmm: string): number | null {
  const m = /^(\d{1,2}):(\d{2})/.exec(hhmm ?? '');
  if (!m) return null;
  return Number(m[1]) * 60 + Number(m[2]);
}

/** 현재 시각이 알림 허용 구간인지. 종료가 시작보다 이르면 자정을 넘긴 구간으로 본다 */
export function isWithinWindow(now: Date, startAt: string, endAt: string): boolean {
  const start = toMinutes(startAt);
  const end = toMinutes(endAt);
  if (start === null || end === null) return true;

  const current = now.getHours() * 60 + now.getMinutes();
  return start <= end ? current >= start && current <= end : current >= start || current <= end;
}

interface ScheduleOptions {
  title: string;
  body: string;
  intervalMin: number;
  startAt: string;
  endAt: string;
}

/** 설정한 간격마다, 허용 시간대 안에서만 알림을 띄운다 */
export function scheduleNotification({
  title,
  body,
  intervalMin,
  startAt,
  endAt,
}: ScheduleOptions): void {
  cancelNotifications();
  if (!isNotificationSupported()) return;

  const ms = Math.max(1, intervalMin) * 60 * 1000;
  timerId = setInterval(() => {
    if (Notification.permission !== 'granted') return;
    if (!isWithinWindow(new Date(), startAt, endAt)) return;
    new Notification(title, { body });
  }, ms);
}

/** 예약된 알림을 취소한다 */
export function cancelNotifications(): void {
  if (timerId !== null) {
    clearInterval(timerId);
    timerId = null;
  }
}
