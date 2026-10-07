import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/app.dart';
import 'package:water_tracker/core/api/api_providers.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import 'package:water_tracker/features/auth/auth_controller.dart';

import '../../support/test_app.dart';

ApiException _api(String code) => ApiException(statusCode: 400, code: code, message: '');

Future<void> _fillLogin(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('login-email')), email);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('토큰이 없으면 로그인 화면', (tester) async {
    await pumpTestApp(tester, TestBackend());

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('토큰이 있으면 탭 셸', (tester) async {
    await pumpTestApp(tester, TestBackend(loggedIn: true));

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('로그인 성공 시 토큰을 저장하고 홈으로 간다', (tester) async {
    final backend = TestBackend();
    await pumpTestApp(tester, backend);

    await _fillLogin(tester, ' A@Test.com ', 'password123');

    expect(backend.auth.calls, ['login:A@Test.com']);
    expect(backend.storage.tokens!.accessToken, 'access-1');
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('로그인 실패는 한국어 문구로 알린다', (tester) async {
    final backend = TestBackend()..auth.loginError = _api('INVALID_CREDENTIALS');
    await pumpTestApp(tester, backend);

    await _fillLogin(tester, 'a@test.com', 'wrong-password');

    expect(find.text('이메일 또는 비밀번호가 올바르지 않아요.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('미인증 계정은 인증 안내 화면으로 간다', (tester) async {
    final backend = TestBackend()..auth.loginError = _api('EMAIL_NOT_VERIFIED');
    await pumpTestApp(tester, backend);

    await _fillLogin(tester, 'a@test.com', 'password123');

    expect(find.text('a@test.com'), findsOneWidget);
    await tester.tap(find.byKey(const Key('verify-resend')));
    await tester.pumpAndSettle();
    expect(backend.auth.calls.last, 'resend:a@test.com');
    expect(find.text('인증 메일을 다시 보냈어요.'), findsOneWidget);
  });

  testWidgets('이메일 형식이 틀리면 요청하지 않는다', (tester) async {
    final backend = TestBackend();
    await pumpTestApp(tester, backend);

    await _fillLogin(tester, 'not-an-email', 'password123');

    expect(find.text('이메일 형식이 올바르지 않아요.'), findsOneWidget);
    expect(backend.auth.calls, isEmpty);
  });

  testWidgets('가입 폼 검증 후 가입하면 인증 안내로 간다', (tester) async {
    final backend = TestBackend();
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('아직 계정이 없어요? 회원가입'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('signup-email')), 'new@test.com');
    await tester.enterText(find.byKey(const Key('signup-password')), 'short');
    await tester.enterText(find.byKey(const Key('signup-password-confirm')), 'short');
    await tester.enterText(find.byKey(const Key('signup-nickname')), '  물요정  ');
    await tester.ensureVisible(find.byKey(const Key('signup-submit')));
    await tester.tap(find.byKey(const Key('signup-submit')));
    await tester.pumpAndSettle();

    expect(find.text('비밀번호는 8자 이상이어야 해요.'), findsOneWidget);
    expect(find.text('이용약관에 동의해 주세요.'), findsOneWidget);
    expect(backend.auth.calls, isEmpty);

    await tester.enterText(find.byKey(const Key('signup-password')), 'password123');
    await tester.enterText(find.byKey(const Key('signup-password-confirm')), 'password123');
    await tester.enterText(find.byKey(const Key('signup-weight')), '70.5');
    await tester.ensureVisible(find.byKey(const Key('signup-terms')));
    await tester.tap(find.byKey(const Key('signup-terms')));
    await tester.ensureVisible(find.byKey(const Key('signup-submit')));
    await tester.tap(find.byKey(const Key('signup-submit')));
    await tester.pumpAndSettle();

    final input = backend.auth.lastSignup!;
    expect(input.email, 'new@test.com');
    expect(input.nickname, '물요정');
    expect(input.weightKg, 70.5);
    expect(input.marketingConsent, isFalse);
    expect(find.text('new@test.com'), findsOneWidget);
    expect(find.byKey(const Key('verify-resend')), findsOneWidget);
  });

  testWidgets('세션이 만료되면 로그인 화면으로 가고 안내한다', (tester) async {
    await pumpTestApp(tester, TestBackend(loggedIn: true));
    final container = ProviderScope.containerOf(tester.element(find.byType(WaterTrackerApp)));

    container.read(sessionExpiredProvider.notifier).notify();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(find.text('다시 로그인해 주세요.'), findsOneWidget);
  });

  testWidgets('가입 서버 필드 오류는 필드를 고치면 한 번에 재제출된다', (tester) async {
    final backend = TestBackend()
      ..auth.signupError = const ApiException(
        statusCode: 400,
        code: 'VALIDATION_ERROR',
        message: '',
        fieldErrors: {'email': '이미 사용 중'},
      );
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('아직 계정이 없어요? 회원가입'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('signup-email')), 'dup@test.com');
    await tester.enterText(find.byKey(const Key('signup-password')), 'password123');
    await tester.enterText(find.byKey(const Key('signup-password-confirm')), 'password123');
    await tester.enterText(find.byKey(const Key('signup-nickname')), '물요정');
    await tester.ensureVisible(find.byKey(const Key('signup-terms')));
    await tester.tap(find.byKey(const Key('signup-terms')));
    await tester.ensureVisible(find.byKey(const Key('signup-submit')));
    await tester.tap(find.byKey(const Key('signup-submit')));
    await tester.pumpAndSettle();

    expect(find.text('이미 사용 중'), findsOneWidget);

    ScaffoldMessenger.of(tester.element(find.byKey(const Key('signup-submit')))).clearSnackBars();
    await tester.pumpAndSettle();
    backend.auth.signupError = null;
    await tester.enterText(find.byKey(const Key('signup-email')), 'new@test.com');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('signup-submit')));
    await tester.tap(find.byKey(const Key('signup-submit')));
    await tester.pumpAndSettle();

    expect(backend.auth.calls, ['signup:dup@test.com', 'signup:new@test.com']);
    expect(find.byKey(const Key('verify-resend')), findsOneWidget);
  });

  testWidgets('로그아웃하면 토큰을 지우고 로그인 화면으로 간다', (tester) async {
    final backend = TestBackend(loggedIn: true);
    await pumpTestApp(tester, backend);
    final container = ProviderScope.containerOf(tester.element(find.byType(WaterTrackerApp)));

    await container.read(authControllerProvider.notifier).logout();
    await tester.pumpAndSettle();

    expect(backend.storage.tokens, isNull);
    expect(backend.auth.calls, ['logout:refresh-0']);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });
}
