import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets('Google 로그인 성공 시 서버에 ID 토큰을 보내고 홈으로 간다', (tester) async {
    final backend = TestBackend();
    await pumpTestApp(tester, backend);

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(backend.auth.calls, ['google:google-id-token']);
    expect(backend.storage.tokens, isNotNull);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Kakao 로그인 성공', (tester) async {
    final backend = TestBackend();
    await pumpTestApp(tester, backend);

    await tester.tap(find.byKey(const Key('login-kakao')));
    await tester.pumpAndSettle();

    expect(backend.auth.calls, ['kakao:kakao-access-token']);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('사용자가 취소하면 서버를 부르지 않고 그대로 머문다', (tester) async {
    final backend = TestBackend()..social.googleToken = null;
    await pumpTestApp(tester, backend);

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(backend.auth.calls, isEmpty);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('서버가 소셜 토큰을 거절하면 문구로 알린다', (tester) async {
    final backend = TestBackend()
      ..auth.loginError = const ApiException(statusCode: 401, code: 'INVALID_SOCIAL_TOKEN', message: '');
    await pumpTestApp(tester, backend);

    await tester.tap(find.byKey(const Key('login-kakao')));
    await tester.pumpAndSettle();

    expect(find.text('소셜 로그인 정보를 확인할 수 없어요. 다시 시도해 주세요.'), findsOneWidget);
  });

  testWidgets('SDK 오류는 일반 실패 문구로 알린다', (tester) async {
    final backend = TestBackend()..social.error = PlatformException(code: 'ERROR');
    await pumpTestApp(tester, backend);

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(find.text('소셜 로그인에 실패했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
  });

  testWidgets('키가 없는 빌드에서는 소셜 로그인 영역을 숨긴다', (tester) async {
    final backend = TestBackend()..socialProviders = (google: false, kakao: false);
    await pumpTestApp(tester, backend);

    expect(find.byKey(const Key('login-google')), findsNothing);
    expect(find.byKey(const Key('login-kakao')), findsNothing);
    expect(find.text('또는'), findsNothing);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });

  testWidgets('키가 있는 제공자 버튼만 보인다', (tester) async {
    final backend = TestBackend()..socialProviders = (google: false, kakao: true);
    await pumpTestApp(tester, backend);

    expect(find.byKey(const Key('login-google')), findsNothing);
    expect(find.byKey(const Key('login-kakao')), findsOneWidget);
    expect(find.text('또는'), findsOneWidget);
  });
}
