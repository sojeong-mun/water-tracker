import { describe, it, expect } from 'vitest';
import { calcEffectiveMl } from './calcEffectiveMl';
import { CATEGORIES, MAX_AMOUNT_ML } from '../constants/categories';

describe('calcEffectiveMl', () => {
  it('계수 1.0이면 그대로', () => {
    expect(calcEffectiveMl(500, 1.0)).toBe(500);
  });

  it('커피 계수 0.8을 적용한다', () => {
    expect(calcEffectiveMl(355, 0.8)).toBe(284);
  });

  it('소수점은 반올림한다', () => {
    expect(calcEffectiveMl(355, 0.9)).toBe(320); // 319.5 → 320
  });

  it('0은 0', () => {
    expect(calcEffectiveMl(0, 0.8)).toBe(0);
  });

  // DB 제약 drink_logs_effective_check가 effective_ml <= amount_ml을 요구한다.
  // 계수가 1.0을 넘지 않는 한 반올림해도 이 관계가 깨지지 않아야 한다.
  it('모든 카테고리 계수에서 effective <= amount를 만족한다', () => {
    for (const cat of CATEGORIES) {
      for (const amount of [1, 10, 199, 200, 355, 473, 999, MAX_AMOUNT_ML]) {
        const effective = calcEffectiveMl(amount, cat.factor);
        expect(effective, `${cat.id} ${amount}ml`).toBeLessThanOrEqual(amount);
        expect(effective, `${cat.id} ${amount}ml`).toBeGreaterThanOrEqual(0);
      }
    }
  });
});

describe('카테고리 상수', () => {
  // DB 제약 drink_logs_category_check가 이 네 값을 하드코딩하고 있다.
  it('카테고리 id는 DB CHECK 제약과 동일한 4종이다', () => {
    expect(CATEGORIES.map((c) => c.id).sort()).toEqual(['coffee', 'drink', 'tea', 'water']);
  });

  it('수분 환산 계수는 0보다 크고 1.0 이하다', () => {
    for (const cat of CATEGORIES) {
      expect(cat.factor, cat.id).toBeGreaterThan(0);
      expect(cat.factor, cat.id).toBeLessThanOrEqual(1.0);
    }
  });
});
