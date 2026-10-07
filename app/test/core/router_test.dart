import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/router.dart';
import 'package:water_tracker/features/auth/auth_controller.dart';

void main() {
  test('확인 중이면 스플래시로 보낸다', () {
    expect(redirectFor(AuthStatus.unknown, '/'), '/splash');
    expect(redirectFor(AuthStatus.unknown, '/splash'), isNull);
  });

  test('로그아웃 상태는 공개 화면만 허용한다', () {
    expect(redirectFor(AuthStatus.unauthenticated, '/'), '/login');
    expect(redirectFor(AuthStatus.unauthenticated, '/my'), '/login');
    expect(redirectFor(AuthStatus.unauthenticated, '/splash'), '/login');
    expect(redirectFor(AuthStatus.unauthenticated, '/signup'), isNull);
    expect(redirectFor(AuthStatus.unauthenticated, '/verify-pending'), isNull);
  });

  test('로그인 상태에서 공개 화면·스플래시는 홈으로 보낸다', () {
    expect(redirectFor(AuthStatus.authenticated, '/login'), '/');
    expect(redirectFor(AuthStatus.authenticated, '/splash'), '/');
    expect(redirectFor(AuthStatus.authenticated, '/report'), isNull);
  });

  test('로그인 상태에서 그룹 경로는 그대로 둔다', () {
    expect(redirectFor(AuthStatus.authenticated, '/groups'), isNull);
    expect(redirectFor(AuthStatus.authenticated, '/groups/g-1'), isNull);
    expect(redirectFor(AuthStatus.unauthenticated, '/groups'), '/login');
  });
}
