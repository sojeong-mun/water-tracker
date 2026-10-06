import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/auth/password_strength.dart';

void main() {
  test('빈 문자열은 0', () => expect(passwordStrength(''), 0));
  test('8자 이상만 만족하면 1', () => expect(passwordStrength('abcdefgh'), 1));
  test('대소문자 혼용 추가 시 2', () => expect(passwordStrength('abcdEFGH'), 2));
  test('숫자 또는 특수문자까지 3', () {
    expect(passwordStrength('abcdEFG1'), 3);
    expect(passwordStrength('abcdEFG!'), 3);
  });
  test('짧아도 다른 조건 점수는 받는다', () => expect(passwordStrength('aB1'), 2));
  test('라벨은 웹과 같다', () {
    expect(passwordStrengthLabels[1], '약함 · 8자 이상 권장');
    expect(passwordStrengthLabels[2], '보통 · 8자 이상');
    expect(passwordStrengthLabels[3], '강함');
  });
}
