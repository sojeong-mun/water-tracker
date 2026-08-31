/** Date → 화면 표시용 'HH:mm' (로컬 시간 기준) */
export function formatTime(date: Date): string {
  return `${String(date.getHours()).padStart(2, '0')}:${String(date.getMinutes()).padStart(2, '0')}`;
}

/** 'YYYY-MM-DD' + 'HH:mm' → ISO 문자열. 시간이 유효하지 않으면 null */
export function toIsoAt(dateStr: string, time: string): string | null {
  const d = new Date(`${dateStr}T${time}:00`);
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}
