import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/shared/titles.dart';

void main() {
  test('배지 수 구간별 타이틀 (웹 titles.test.ts)', () {
    expect(titleFor(0), '물 새내기');
    expect(titleFor(1), '초보 마심이');
    expect(titleFor(2), '초보 마심이');
    expect(titleFor(3), '열심 마심이');
    expect(titleFor(4), '열심 마심이');
    expect(titleFor(5), '프로 마심이');
    expect(titleFor(6), '수분 마스터');
  });

  test('최고 구간을 넘어도 최고 타이틀, 음수는 시작 타이틀', () {
    expect(titleFor(99), '수분 마스터');
    expect(titleFor(-1), '물 새내기');
  });
}
