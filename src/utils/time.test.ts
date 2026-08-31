import { describe, it, expect } from 'vitest';
import { formatTime, toIsoAt } from './time';

describe('formatTime', () => {
  it('시·분을 두 자리로 채운다', () => {
    expect(formatTime(new Date(2026, 7, 31, 9, 5))).toBe('09:05');
  });

  it('자정은 24:00이 아니라 00:00', () => {
    expect(formatTime(new Date(2026, 7, 31, 0, 0))).toBe('00:00');
  });

  it('정오는 12:00', () => {
    expect(formatTime(new Date(2026, 7, 31, 12, 0))).toBe('12:00');
  });

  it('하루의 마지막 분', () => {
    expect(formatTime(new Date(2026, 7, 31, 23, 59))).toBe('23:59');
  });
});

describe('toIsoAt', () => {
  // 출력이 UTC 문자열이라 실행 환경 TZ에 따라 값이 달라진다.
  // 파싱해서 로컬 시각으로 되돌려 확인한다.
  function localPartsOf(iso: string | null) {
    expect(iso).not.toBeNull();
    const d = new Date(iso!);
    return {
      year: d.getFullYear(),
      month: d.getMonth() + 1,
      day: d.getDate(),
      hours: d.getHours(),
      minutes: d.getMinutes(),
    };
  }

  it('날짜와 시각을 로컬 기준으로 결합한다', () => {
    expect(localPartsOf(toIsoAt('2026-08-31', '14:30'))).toEqual({
      year: 2026, month: 8, day: 31, hours: 14, minutes: 30,
    });
  });

  it('자정을 그날 00:00으로 해석한다 (전날로 밀리지 않는다)', () => {
    expect(localPartsOf(toIsoAt('2026-08-31', '00:00'))).toEqual({
      year: 2026, month: 8, day: 31, hours: 0, minutes: 0,
    });
  });

  it('오전 이른 시각도 같은 날로 유지한다', () => {
    expect(localPartsOf(toIsoAt('2026-08-31', '08:00'))).toEqual({
      year: 2026, month: 8, day: 31, hours: 8, minutes: 0,
    });
  });

  it('ISO 문자열을 반환한다', () => {
    expect(toIsoAt('2026-08-31', '14:30')).toMatch(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$/);
  });

  it('시각이 비어 있으면 null', () => {
    expect(toIsoAt('2026-08-31', '')).toBeNull();
  });

  it('시각 형식이 깨졌으면 null', () => {
    expect(toIsoAt('2026-08-31', 'abc')).toBeNull();
    expect(toIsoAt('2026-08-31', '99:99')).toBeNull();
  });

  it('날짜가 깨졌으면 null', () => {
    expect(toIsoAt('', '14:30')).toBeNull();
    expect(toIsoAt('2026-13-45', '14:30')).toBeNull();
  });
});
