import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/notifications/reminder_times.dart';

void main() {
  test('시간대 안에서 간격마다 시각을 만든다', () {
    final minutes = reminderMinutes(start: '08:00', end: '22:00', intervalMin: 60);
    expect(minutes, hasLength(15));
    expect(minutes.first, 8 * 60);
    expect(minutes.last, 22 * 60);
  });

  test('종료가 시작보다 이르면 자정을 넘긴다 (웹 isWithinWindow)', () {
    expect(reminderMinutes(start: '23:00', end: '01:00', intervalMin: 60), [23 * 60, 0, 60]);
  });

  test('시작과 종료가 같으면 한 번', () {
    expect(reminderMinutes(start: '09:00', end: '09:00', intervalMin: 60), [9 * 60]);
  });

  test('하루 48개로 자른다', () {
    final minutes = reminderMinutes(start: '00:00', end: '23:59', intervalMin: 1);
    expect(minutes, hasLength(maxDailyReminders));
    expect(minutes.first, 0);
  });

  test('잘못된 시각이면 빈 목록', () {
    expect(reminderMinutes(start: 'x', end: '22:00', intervalMin: 60), isEmpty);
  });

  test('간격은 가장 가까운 선택지로 보정 (같으면 짧은 쪽)', () {
    expect(nearestInterval(1), 30);
    expect(nearestInterval(45), 30);
    expect(nearestInterval(100), 90);
    expect(nearestInterval(999), 180);
    expect(nearestInterval(60), 60);
  });
}
