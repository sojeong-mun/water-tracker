import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/shared/format.dart';

void main() {
  test('천 단위 쉼표와 ml', () {
    expect(formatMl(0), '0ml');
    expect(formatMl(980), '980ml');
    expect(formatMl(1240), '1,240ml');
    expect(formatMl(12345), '12,345ml');
    expect(formatMl(-240), '-240ml');
  });

  test('HH:mm', () {
    expect(formatTime(DateTime(2026, 10, 6, 8, 5)), '08:05');
    expect(formatTime(DateTime(2026, 10, 6, 23, 59)), '23:59');
  });
}
