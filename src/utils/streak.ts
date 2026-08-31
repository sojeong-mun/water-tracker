/**
 * 'YYYY-MM-DD' 문자열의 날짜 차이(일)를 반환한다.
 * 로컬 Date 생성자를 쓰므로 문자열 파싱(UTC 해석)에 따른 하루 밀림이 없다.
 */
export function diffDays(a: string, b: string): number {
  const [ay, am, ad] = a.split('-').map(Number);
  const [by, bm, bd] = b.split('-').map(Number);
  const da = new Date(ay, am - 1, ad);
  const db = new Date(by, bm - 1, bd);
  return Math.round((da.getTime() - db.getTime()) / (1000 * 60 * 60 * 24));
}

/**
 * 목표 달성일 목록에서 연속 달성일을 계산한다.
 *
 * @param achievedDates 오름차순 정렬된 'YYYY-MM-DD' 목록 (중복 없음)
 * @param today         오늘 날짜 'YYYY-MM-DD'
 *
 * 마지막 달성일이 오늘도 어제도 아니면 연속이 끊긴 것으로 본다. 어제까지 달성했고
 * 오늘 아직 목표에 도달하지 못한 상태를 0으로 떨어뜨리면, 하루 중에 연속일이
 * 사라졌다가 목표 달성 시 되살아나는 것처럼 보이기 때문이다.
 */
export function calcStreak(achievedDates: string[], today: string): number {
  if (achievedDates.length === 0) return 0;

  const lastAchieved = achievedDates[achievedDates.length - 1];
  if (diffDays(today, lastAchieved) > 1) return 0;

  let streak = 1;
  for (let i = achievedDates.length - 1; i > 0; i--) {
    if (diffDays(achievedDates[i], achievedDates[i - 1]) === 1) streak++;
    else break;
  }
  return streak;
}
