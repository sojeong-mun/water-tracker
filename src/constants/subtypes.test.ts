import { describe, it, expect } from 'vitest';
import {
  CAFFEINE_PER_100ML,
  CATEGORY_DEFAULT_CAFFEINE,
  DEFAULT_SUBTYPES,
  SIZE_PRESETS,
  calcCaffeineMg,
  calcExtraWaterMl,
} from './subtypes';

describe('calcCaffeineMg', () => {
  it('종류별 함유량으로 계산한다', () => {
    expect(calcCaffeineMg('americano', 'coffee', 355)).toBe(149); // 42/100 * 355
  });

  it('카페인 없는 종류는 0', () => {
    expect(calcCaffeineMg('smoothie', 'drink', 500)).toBe(0);
  });

  // 사용자가 종류를 직접 추가하면 CAFFEINE_PER_100ML에 없는 id가 들어온다.
  it('모르는 종류는 카테고리 기본값으로 떨어진다', () => {
    expect(calcCaffeineMg('내가만든커피', 'coffee', 100)).toBe(CATEGORY_DEFAULT_CAFFEINE.coffee);
    expect(calcCaffeineMg('내가만든차', 'tea', 100)).toBe(CATEGORY_DEFAULT_CAFFEINE.tea);
  });

  it('모르는 카테고리까지 오면 0', () => {
    expect(calcCaffeineMg('무엇', '없는카테고리', 500)).toBe(0);
  });

  it('빈 종류 id도 카테고리 기본값으로 떨어진다', () => {
    expect(calcCaffeineMg('', 'coffee', 100)).toBe(CATEGORY_DEFAULT_CAFFEINE.coffee);
  });

  it('양이 0이면 0', () => {
    expect(calcCaffeineMg('americano', 'coffee', 0)).toBe(0);
  });
});

describe('calcExtraWaterMl', () => {
  it('카페인 1mg당 1.2ml를 권장한다', () => {
    expect(calcExtraWaterMl(100)).toBe(120);
  });

  it('반올림한다', () => {
    expect(calcExtraWaterMl(149)).toBe(179); // 178.8 → 179
  });

  it('카페인이 없으면 0', () => {
    expect(calcExtraWaterMl(0)).toBe(0);
  });
});

describe('종류·사이즈 기본값', () => {
  it('세 카테고리 모두 기본 종류 3종을 가진다', () => {
    for (const id of ['coffee', 'tea', 'drink']) {
      expect(DEFAULT_SUBTYPES[id], id).toHaveLength(3);
    }
  });

  it('세 카테고리 모두 사이즈 프리셋 3종을 가진다', () => {
    for (const id of ['coffee', 'tea', 'drink']) {
      expect(SIZE_PRESETS[id], id).toHaveLength(3);
    }
  });

  // 상세 시트는 기본 선택으로 인덱스 1(Medium)을 쓴다. 프리셋이 줄면 화면이 깨진다.
  it('사이즈 프리셋은 오름차순이고 인덱스 1이 존재한다', () => {
    for (const id of ['coffee', 'tea', 'drink']) {
      const sizes = SIZE_PRESETS[id];
      expect(sizes[1], id).toBeDefined();
      for (let i = 1; i < sizes.length; i++) {
        expect(sizes[i].ml, `${id} ${i}`).toBeGreaterThan(sizes[i - 1].ml);
      }
    }
  });

  it('기본 종류는 모두 카페인 표에 등록되어 있다', () => {
    for (const items of Object.values(DEFAULT_SUBTYPES)) {
      for (const item of items) {
        expect(CAFFEINE_PER_100ML[item.id], item.id).toBeTypeOf('number');
      }
    }
  });
});
