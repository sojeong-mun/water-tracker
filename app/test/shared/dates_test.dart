import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/shared/dates.dart';

void main() {
  test('ymd는 0을 채운다', () {
    expect(ymd(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });

  test('parseYmd는 로컬 자정 날짜를 만든다', () {
    expect(parseYmd('2028-02-29'), DateTime(2028, 2, 29));
  });

  test('addDays는 월·연도를 넘긴다', () {
    expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    expect(addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
  });

  test('mondayOf는 그 주 월요일을 돌려준다', () {
    expect(mondayOf(DateTime(2026, 10, 6, 15)), DateTime(2026, 10, 5));
    expect(mondayOf(DateTime(2026, 10, 11)), DateTime(2026, 10, 5));
    expect(mondayOf(DateTime(2026, 10, 5)), DateTime(2026, 10, 5));
  });
}
