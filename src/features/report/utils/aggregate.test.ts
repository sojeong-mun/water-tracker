import { describe, it, expect } from 'vitest';
import type { DrinkLog } from '../../../types';
import { CATEGORIES } from '../../../constants/categories';
import {
  aggregateByCategory,
  aggregateByHour,
  aggregateByWeekday,
  deltaFromPrev,
  filterByDate,
  filterByWeek,
  formatAvgInterval,
  getMonday,
  totalAmount,
} from './aggregate';

let seq = 0;

/** 테스트용 로그. loggedAt은 로컬 시각으로 만든다 */
function log(
  logDate: string,
  hour: number,
  categoryId: string,
  amountMl: number,
  effectiveMl = amountMl,
): DrinkLog {
  const [y, m, d] = logDate.split('-').map(Number);
  return {
    id: `log-${seq++}`,
    userId: 'u1',
    loggedAt: new Date(y, m - 1, d, hour, 0).toISOString(),
    categoryId,
    amountMl,
    effectiveMl,
    logDate,
    subType: null,
  };
}

describe('filterByDate', () => {
  it('해당 날짜만 남긴다', () => {
    const logs = [log('2026-08-30', 9, 'water', 200), log('2026-08-31', 9, 'water', 300)];
    expect(filterByDate(logs, '2026-08-31')).toHaveLength(1);
    expect(filterByDate(logs, '2026-08-31')[0].amountMl).toBe(300);
  });

  it('없는 날짜면 빈 배열', () => {
    expect(filterByDate([log('2026-08-31', 9, 'water', 200)], '2026-01-01')).toEqual([]);
  });
});

describe('filterByWeek', () => {
  // 2026-08-31은 월요일
  const monday = new Date(2026, 7, 31);

  it('월요일부터 일요일까지 7일을 포함한다', () => {
    const logs = [
      log('2026-08-30', 9, 'water', 100), // 전날 일요일
      log('2026-08-31', 9, 'water', 200), // 월
      log('2026-09-06', 9, 'water', 300), // 일
      log('2026-09-07', 9, 'water', 400), // 다음 월요일
    ];
    const result = filterByWeek(logs, monday);
    expect(result.map((l) => l.amountMl)).toEqual([200, 300]);
  });
});

describe('aggregateByHour', () => {
  it('같은 시간대의 양을 합산한다', () => {
    const logs = [
      log('2026-08-31', 9, 'water', 200),
      log('2026-08-31', 9, 'coffee', 100),
      log('2026-08-31', 14, 'water', 500),
    ];
    const result = aggregateByHour(logs);
    expect(result).toHaveLength(2);
    expect(result[0]).toMatchObject({ hour: 9, amount: 300 });
    expect(result[1]).toMatchObject({ hour: 14, amount: 500 });
  });

  it('시간 오름차순으로 정렬한다', () => {
    const logs = [
      log('2026-08-31', 22, 'water', 100),
      log('2026-08-31', 7, 'water', 100),
      log('2026-08-31', 15, 'water', 100),
    ];
    expect(aggregateByHour(logs).map((b) => b.hour)).toEqual([7, 15, 22]);
  });

  it('가장 많이 마신 카테고리 색을 쓴다', () => {
    const coffee = CATEGORIES.find((c) => c.id === 'coffee')!;
    const logs = [
      log('2026-08-31', 9, 'water', 100),
      log('2026-08-31', 9, 'coffee', 900),
    ];
    expect(aggregateByHour(logs)[0].color).toBe(`var(${coffee.barVar})`);
  });

  it('기록이 없으면 빈 배열', () => {
    expect(aggregateByHour([])).toEqual([]);
  });
});

describe('aggregateByWeekday', () => {
  const monday = new Date(2026, 7, 31);

  it('항상 월~일 7칸을 반환한다', () => {
    const result = aggregateByWeekday([], monday);
    expect(result).toHaveLength(7);
    expect(result.map((d) => d.label)).toEqual(['월', '화', '수', '목', '금', '토', '일']);
  });

  it('기록이 없는 요일은 0', () => {
    expect(aggregateByWeekday([], monday).every((d) => d.amount === 0)).toBe(true);
  });

  it('요일별로 합산한다', () => {
    const logs = [
      log('2026-08-31', 9, 'water', 200), // 월
      log('2026-08-31', 15, 'water', 300), // 월
      log('2026-09-02', 9, 'water', 500), // 수
    ];
    const result = aggregateByWeekday(logs, monday);
    expect(result[0].amount).toBe(500);
    expect(result[2].amount).toBe(500);
    expect(result[1].amount).toBe(0);
  });
});

describe('aggregateByCategory', () => {
  it('카테고리별로 합산한다', () => {
    const logs = [
      log('2026-08-31', 9, 'water', 200),
      log('2026-08-31', 10, 'water', 300),
      log('2026-08-31', 11, 'coffee', 355),
    ];
    const result = aggregateByCategory(logs);
    expect(result.find((c) => c.id === 'water')?.amount).toBe(500);
    expect(result.find((c) => c.id === 'coffee')?.amount).toBe(355);
  });

  it('카테고리 라벨을 붙인다', () => {
    const result = aggregateByCategory([log('2026-08-31', 9, 'coffee', 100)]);
    expect(result[0].label).toBe('커피');
  });

  it('없는 카테고리는 id를 라벨로 쓰고 기본 색을 준다', () => {
    const result = aggregateByCategory([log('2026-08-31', 9, 'unknown', 100)]);
    expect(result[0]).toMatchObject({ label: 'unknown', color: 'var(--segment-empty)' });
  });
});

describe('totalAmount', () => {
  it('전체를 합산한다', () => {
    const logs = [log('2026-08-31', 9, 'water', 200), log('2026-08-31', 10, 'coffee', 355)];
    expect(totalAmount(logs)).toBe(555);
  });

  it('빈 배열은 0', () => {
    expect(totalAmount([])).toBe(0);
  });
});

/**
 * deltaFromPrev는 'YYYY-MM-DD'를 로컬 자정으로 파싱해야 한다.
 * new Date('2026-08-31')은 UTC 자정으로 해석되므로, UTC보다 뒤진 지역에서는
 * 로컬 날짜가 이미 전날이 되어 "전일"이 이틀 전으로 밀린다.
 *
 * 아래 테스트는 KST에서는 양쪽 구현 모두 통과하므로, 회귀를 잡으려면
 * 음수 오프셋 시간대에서 한 번 돌려야 한다. PowerShell 기준:
 *
 *   $env:TZ = "America/New_York"; npx vitest run
 */
describe('deltaFromPrev', () => {
  it('전일 대비 증가분', () => {
    const logs = [log('2026-08-30', 9, 'water', 1000), log('2026-08-31', 9, 'water', 1500)];
    expect(deltaFromPrev(logs, '2026-08-31')).toBe(500);
  });

  it('전일 대비 감소분은 음수', () => {
    const logs = [log('2026-08-30', 9, 'water', 1500), log('2026-08-31', 9, 'water', 1000)];
    expect(deltaFromPrev(logs, '2026-08-31')).toBe(-500);
  });

  it('전일 기록이 없으면 오늘 총량 그대로', () => {
    expect(deltaFromPrev([log('2026-08-31', 9, 'water', 800)], '2026-08-31')).toBe(800);
  });

  it('월 경계를 넘어 전날을 찾는다', () => {
    const logs = [log('2026-08-31', 9, 'water', 1000), log('2026-09-01', 9, 'water', 1200)];
    expect(deltaFromPrev(logs, '2026-09-01')).toBe(200);
  });
});

describe('getMonday', () => {
  it('월요일은 그대로', () => {
    expect(getMonday(new Date(2026, 7, 31, 15, 30)).getDate()).toBe(31);
  });

  it('주중에서 그 주 월요일을 찾는다', () => {
    // 2026-09-02는 수요일
    const monday = getMonday(new Date(2026, 8, 2));
    expect(monday.getMonth()).toBe(7);
    expect(monday.getDate()).toBe(31);
  });

  // 일요일은 다음 주가 아니라 지나온 월요일로 가야 한다.
  it('일요일은 그 주의 월요일로 되돌아간다', () => {
    // 2026-09-06은 일요일
    const monday = getMonday(new Date(2026, 8, 6));
    expect(monday.getMonth()).toBe(7);
    expect(monday.getDate()).toBe(31);
  });

  it('시각을 자정으로 맞춘다', () => {
    const monday = getMonday(new Date(2026, 7, 31, 23, 59, 59));
    expect([monday.getHours(), monday.getMinutes(), monday.getSeconds()]).toEqual([0, 0, 0]);
  });
});

describe('formatAvgInterval', () => {
  const min = 60000;

  it('1시간 미만은 분으로 표기한다', () => {
    expect(formatAvgInterval(40 * min)).toBe('40분');
  });

  it('59분 30초 이상은 1시간으로 올린다', () => {
    expect(formatAvgInterval(59.5 * min)).toBe('1시간');
    expect(formatAvgInterval(59.4 * min)).toBe('59분');
  });

  it('시간 경계에서 60분으로 표기하지 않는다', () => {
    expect(formatAvgInterval(119.5 * min)).toBe('2시간');
    expect(formatAvgInterval(150 * min)).toBe('2시간 30분');
  });
});

describe('effective_ml 기준 집계', () => {
  it('총량·시간대·요일·카테고리 모두 수분 반영량으로 합산한다', () => {
    const logs = [log('2026-08-31', 9, 'water', 300), log('2026-08-31', 9, 'coffee', 200, 140)];

    expect(totalAmount(logs)).toBe(440);
    expect(aggregateByHour(logs)[0].amount).toBe(440);
    expect(aggregateByWeekday(logs, new Date(2026, 7, 31)).find((d) => d.label === '월')?.amount).toBe(440);
    expect(aggregateByCategory(logs).find((c) => c.id === 'coffee')?.amount).toBe(140);
  });
});
