import { describe, it, expect } from 'vitest';
import { isWithinWindow } from './notificationService';

/** 그날 HH:mm의 Date (로컬) */
function at(hours: number, minutes = 0): Date {
  return new Date(2026, 7, 31, hours, minutes);
}

describe('isWithinWindow', () => {
  describe('같은 날 안에서 끝나는 구간 (08:00~22:00)', () => {
    it('구간 한가운데는 허용', () => {
      expect(isWithinWindow(at(14), '08:00', '22:00')).toBe(true);
    });

    it('시작·종료 시각을 포함한다', () => {
      expect(isWithinWindow(at(8, 0), '08:00', '22:00')).toBe(true);
      expect(isWithinWindow(at(22, 0), '08:00', '22:00')).toBe(true);
    });

    it('구간 밖은 차단', () => {
      expect(isWithinWindow(at(7, 59), '08:00', '22:00')).toBe(false);
      expect(isWithinWindow(at(22, 1), '08:00', '22:00')).toBe(false);
      expect(isWithinWindow(at(3), '08:00', '22:00')).toBe(false);
    });
  });

  // 종료가 시작보다 이르면 자정을 넘긴 구간으로 본다. 야간 근무자 설정.
  describe('자정을 넘기는 구간 (22:00~06:00)', () => {
    it('자정 이전 구간을 허용', () => {
      expect(isWithinWindow(at(23), '22:00', '06:00')).toBe(true);
    });

    it('자정 이후 구간을 허용', () => {
      expect(isWithinWindow(at(2), '22:00', '06:00')).toBe(true);
    });

    it('자정 정각을 허용', () => {
      expect(isWithinWindow(at(0, 0), '22:00', '06:00')).toBe(true);
    });

    it('구간 밖 낮 시간은 차단', () => {
      expect(isWithinWindow(at(12), '22:00', '06:00')).toBe(false);
      expect(isWithinWindow(at(6, 1), '22:00', '06:00')).toBe(false);
      expect(isWithinWindow(at(21, 59), '22:00', '06:00')).toBe(false);
    });
  });

  describe('시작과 종료가 같을 때', () => {
    it('그 시각만 허용한다', () => {
      expect(isWithinWindow(at(9, 0), '09:00', '09:00')).toBe(true);
      expect(isWithinWindow(at(9, 1), '09:00', '09:00')).toBe(false);
    });
  });

  // 프로필 값이 비어 있거나 깨진 경우. 알림을 조용히 막아버리는 것보다
  // 열어두는 편이 낫다고 보고 true를 반환한다.
  describe('값이 깨졌을 때는 허용한다', () => {
    it('빈 문자열', () => {
      expect(isWithinWindow(at(3), '', '')).toBe(true);
    });

    it('형식이 아닌 문자열', () => {
      expect(isWithinWindow(at(3), 'abc', '22:00')).toBe(true);
      expect(isWithinWindow(at(3), '08:00', 'abc')).toBe(true);
    });
  });
});
