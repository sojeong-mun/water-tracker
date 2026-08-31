/**
 * Date → 화면 표시용 'HH:mm' (로컬 시간 기준).
 *
 * toLocaleTimeString('ko-KR', { hour12: false })은 자정을 "24:05"로 반환해
 * 정렬·time 입력값을 모두 깨뜨리므로 직접 조립한다. 되돌리지 말 것.
 */
export function formatTime(date: Date): string {
  return `${String(date.getHours()).padStart(2, '0')}:${String(date.getMinutes()).padStart(2, '0')}`;
}

/** 'YYYY-MM-DD' + 'HH:mm' → ISO 문자열. 시간이 유효하지 않으면 null */
export function toIsoAt(dateStr: string, time: string): string | null {
  const d = new Date(`${dateStr}T${time}:00`);
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}
