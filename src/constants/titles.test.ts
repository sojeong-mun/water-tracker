import { describe, it, expect } from 'vitest';
import { TITLE_TIERS, getTitle } from './titles';

describe('getTitle', () => {
  it('배지 0개는 시작 타이틀', () => {
    expect(getTitle(0)).toBe('물 새내기');
  });

  it('1~2개 구간', () => {
    expect(getTitle(1)).toBe('초보 마심이');
    expect(getTitle(2)).toBe('초보 마심이');
  });

  it('3~4개 구간', () => {
    expect(getTitle(3)).toBe('열심 마심이');
    expect(getTitle(4)).toBe('열심 마심이');
  });

  it('5개 구간', () => {
    expect(getTitle(5)).toBe('프로 마심이');
  });

  it('6개는 최고 타이틀', () => {
    expect(getTitle(6)).toBe('수분 마스터');
  });

  // 배지를 추가하면 최고 구간을 넘는 값이 들어온다. 그래도 최고 타이틀을 유지해야 한다
  it('최고 구간을 넘어도 최고 타이틀을 유지한다', () => {
    expect(getTitle(7)).toBe('수분 마스터');
    expect(getTitle(99)).toBe('수분 마스터');
  });

  it('음수가 들어와도 깨지지 않는다', () => {
    expect(getTitle(-1)).toBe('물 새내기');
  });
});

describe('TITLE_TIERS', () => {
  // find()가 첫 일치를 반환하므로 내림차순이 아니면 낮은 타이틀이 먼저 잡힌다
  it('minBadges 내림차순으로 정렬되어 있다', () => {
    for (let i = 1; i < TITLE_TIERS.length; i++) {
      expect(TITLE_TIERS[i].minBadges).toBeLessThan(TITLE_TIERS[i - 1].minBadges);
    }
  });

  it('배지 0개를 받아주는 구간이 있다', () => {
    expect(TITLE_TIERS[TITLE_TIERS.length - 1].minBadges).toBe(0);
  });

  it('라벨이 비어 있지 않고 중복되지 않는다', () => {
    const labels = TITLE_TIERS.map((t) => t.label);
    expect(labels.every((l) => l.trim().length > 0)).toBe(true);
    expect(new Set(labels).size).toBe(labels.length);
  });
});
