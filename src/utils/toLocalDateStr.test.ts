import { describe, it, expect } from 'vitest';
import { toLocalDateStr } from './toLocalDateStr';

describe('toLocalDateStr', () => {
  it('YYYY-MM-DD로 0을 채워 반환한다', () => {
    expect(toLocalDateStr(new Date(2026, 0, 5))).toBe('2026-01-05');
  });

  it('두 자리 월·일을 그대로 쓴다', () => {
    expect(toLocalDateStr(new Date(2026, 11, 25))).toBe('2026-12-25');
  });

  // 이게 이 함수의 존재 이유다. toISOString()을 쓰면 KST 00:00~08:59가 전날로 밀린다.
  it('로컬 자정 직후를 그날로 유지한다', () => {
    expect(toLocalDateStr(new Date(2026, 7, 31, 0, 0, 0))).toBe('2026-08-31');
  });

  it('로컬 오전 8시대를 그날로 유지한다', () => {
    expect(toLocalDateStr(new Date(2026, 7, 31, 8, 59, 0))).toBe('2026-08-31');
  });

  it('로컬 자정 직전을 그날로 유지한다', () => {
    expect(toLocalDateStr(new Date(2026, 7, 31, 23, 59, 59))).toBe('2026-08-31');
  });

  it('윤년 2월 29일', () => {
    expect(toLocalDateStr(new Date(2028, 1, 29))).toBe('2028-02-29');
  });

  it('인자를 생략하면 오늘 날짜를 반환한다', () => {
    expect(toLocalDateStr()).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  });
});
