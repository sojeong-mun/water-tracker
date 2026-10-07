import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/home/badge_messages.dart';

import '../../support/fakes.dart';

void main() {
  test('첫 기록 배지는 카테고리와 조사를 붙인다 (웹 Home.tsx)', () {
    final badge = sampleBadge('first_log', 1, '이제 마셔야지');
    expect(badgeMessage(badge, 'water'), '처음으로 물을 마셨습니다!');
    expect(badgeMessage(badge, 'coffee'), '처음으로 커피를 마셨습니다!');
    expect(badgeMessage(badge, 'tea'), '처음으로 차를 마셨습니다!');
  });

  test('5일 연속 배지는 전용 문구', () {
    expect(badgeMessage(sampleBadge('streak', 5, '계속 마셔야지'), 'water'), '5일 연속 목표 달성에 성공하셨습니다!');
  });

  test('그 외는 배지 설명', () {
    expect(badgeMessage(sampleBadge('total_days', 10, '자주 마셔야지'), 'water'), '자주 마셔야지 설명');
  });

  test('목표를 이번에 처음 넘겼을 때만 true', () {
    expect(goalJustReached(1900, 2100, 2000), isTrue);
    expect(goalJustReached(1900, 2000, 2000), isTrue);
    expect(goalJustReached(2000, 2200, 2000), isFalse);
    expect(goalJustReached(1000, 1500, 2000), isFalse);
  });
}
