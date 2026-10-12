import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/features/report/report_aggregate.dart';

var _seq = 0;

/// loggedAt은 기기 로컬 시각 기준으로 만든다 (웹 aggregate.test.ts와 같은 방식).
DrinkLog log(String date, int hour, String categoryId, int amountMl, {int? effectiveMl, String? subTypeId, int minute = 0}) {
  final parts = date.split('-').map(int.parse).toList();
  return DrinkLog(
    id: 'log-${_seq++}',
    categoryId: categoryId,
    amountMl: amountMl,
    effectiveMl: effectiveMl ?? amountMl,
    loggedAt: DateTime(parts[0], parts[1], parts[2], hour, minute).toUtc(),
    logDate: date,
    subTypeId: subTypeId,
  );
}

void main() {
  test('날짜·기간 필터', () {
    final logs = [
      log('2026-08-30', 9, 'water', 100),
      log('2026-08-31', 9, 'water', 200),
      log('2026-09-06', 9, 'water', 300),
      log('2026-09-07', 9, 'water', 400),
    ];
    expect(logsOn(logs, '2026-08-31').map((l) => l.amountMl), [200]);
    expect(logsBetween(logs, '2026-08-31', '2026-09-06').map((l) => l.amountMl), [200, 300]);
    expect(logsOn(logs, '2026-01-01'), isEmpty);
  });

  test('합계는 effectiveMl 기준', () {
    expect(totalMl([log('2026-08-31', 9, 'coffee', 355, effectiveMl: 284), log('2026-08-31', 10, 'water', 200)]), 484);
  });

  test('시간대별로 합산하고 가장 많이 마신 카테고리 색을 쓴다', () {
    final bars = aggregateByHour([
      log('2026-08-31', 9, 'water', 200),
      log('2026-08-31', 9, 'coffee', 300),
      log('2026-08-31', 14, 'water', 500),
      log('2026-08-31', 7, 'tea', 100),
    ]);
    expect(bars.map((b) => b.hour), [7, 9, 14]);
    expect(bars[1].amountMl, 500);
    expect(bars[1].categoryId, 'coffee');
  });

  test('요일별 막대는 월~일 7개이고 오늘을 표시한다', () {
    final bars = aggregateByWeekday(
      [log('2026-08-31', 9, 'water', 200), log('2026-08-31', 12, 'water', 300), log('2026-09-02', 9, 'tea', 100)],
      DateTime(2026, 8, 31),
      DateTime(2026, 9, 2),
    );
    expect(bars.map((b) => b.label), ['월', '화', '수', '목', '금', '토', '일']);
    expect(bars.map((b) => b.amountMl), [500, 0, 100, 0, 0, 0, 0]);
    expect(bars.map((b) => b.isToday), [false, false, true, false, false, false, false]);
    expect(bars.first.date, '2026-08-31');
  });

  test('카테고리 비중은 정해진 순서로, 0은 제외', () {
    final slices = aggregateByCategory([
      log('2026-08-31', 9, 'tea', 100),
      log('2026-08-31', 9, 'water', 300),
      log('2026-08-31', 10, 'water', 300),
    ]);
    expect(slices.map((s) => s.categoryId), ['water', 'tea']);
    expect(slices.first.amountMl, 600);
    expect(waterPercent(slices), 86);
    expect(waterPercent(const []), 0);
  });

  test('카페인은 amountMl과 세부 종류로 계산한다', () {
    expect(
      caffeineMg([
        log('2026-08-31', 9, 'coffee', 355, effectiveMl: 284, subTypeId: 'latte'),
        log('2026-08-31', 10, 'water', 500),
      ]),
      75,
    );
  });

  test('평균 섭취 간격 (웹 calcAvgInterval)', () {
    expect(averageInterval([log('2026-08-31', 9, 'water', 100)]), '-');
    expect(averageInterval([log('2026-08-31', 9, 'water', 100), log('2026-08-31', 9, 'water', 100, minute: 40)]), '40분');
    expect(
      averageInterval([
        log('2026-08-31', 8, 'water', 100),
        log('2026-08-31', 10, 'water', 100, minute: 30),
        log('2026-08-31', 13, 'water', 100),
      ]),
      '2시간 30분',
    );
  });

  test('평균 간격은 분 단위로 먼저 반올림해 60분으로 표기하지 않는다', () {
    const min = 60000.0;
    expect(formatAverageInterval(59.5 * min), '1시간');
    expect(formatAverageInterval(59.4 * min), '59분');
    expect(formatAverageInterval(119.5 * min), '2시간');
    expect(formatAverageInterval(150 * min), '2시간 30분');
  });

  test('가장 많이 마신 시간', () {
    expect(peakHour(const []), isNull);
    expect(peakHour([log('2026-08-31', 9, 'water', 100), log('2026-08-31', 14, 'water', 500)]), 14);
  });

  test('주간 통계: 하루 평균은 7로 나눈다', () {
    final bars = aggregateByWeekday(
      [log('2026-08-31', 9, 'water', 2100), log('2026-09-01', 9, 'water', 700)],
      DateTime(2026, 8, 31),
      DateTime(2026, 9, 6),
    );
    final stats = weeklyStats(bars, 2000);
    expect(stats.dailyAverage, 400);
    expect(stats.goalDays, 1);
    expect(stats.maxAmount, 2100);
  });

  test('증감률은 이전 값이 있을 때만', () {
    expect(deltaPercent(1120, 1000), 12);
    expect(deltaPercent(880, 1000), 12);
    expect(deltaPercent(500, 0), isNull);
  });
}
