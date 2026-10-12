import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/app.dart';
import 'package:water_tracker/core/api/api_providers.dart';
import 'package:water_tracker/core/auth/token_storage.dart';
import 'package:water_tracker/core/theme.dart';
import 'package:water_tracker/features/auth/social_auth_client.dart';
import 'package:water_tracker/features/notifications/reminder_scheduler.dart';
import 'package:water_tracker/data/repositories/account_repository.dart';
import 'package:water_tracker/data/repositories/auth_repository.dart';
import 'package:water_tracker/data/repositories/challenge_repository.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';
import 'package:water_tracker/features/groups/invite_sharer.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/main.dart' show noRetry;
import 'package:water_tracker/shared/clock.dart';

import 'fakes.dart';
import 'group_fakes.dart';
import 'memory_token_storage.dart';

/// 위젯 테스트용 가짜 서버 묶음. loggedIn이면 토큰이 저장된 상태로 시작한다.
class TestBackend {
  TestBackend({bool loggedIn = false})
      : storage = MemoryTokenStorage(
          loggedIn ? const TokenPair(accessToken: 'access-0', refreshToken: 'refresh-0') : null,
        );

  final MemoryTokenStorage storage;
  final auth = FakeAuthRepository();
  final profile = FakeProfileRepository();
  final drinks = FakeDrinkStore();
  late final summary = FakeSummaryRepository(drinks);
  late final drinkLogs = FakeDrinkLogRepository(drinks);
  final subTypes = FakeSubTypeRepository();
  final account = FakeAccountRepository();
  final social = FakeSocialAuthClient();
  SocialProviders socialProviders = (google: true, kakao: true);
  final reminders = FakeReminderScheduler();
  final groups = FakeGroupRepository();
  final challenges = FakeChallengeRepository();
  final sharer = FakeInviteSharer();
  DateTime now = DateTime(2026, 10, 6, 12);

  List<Override> get overrides => [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profile),
        summaryRepositoryProvider.overrideWithValue(summary),
        drinkLogRepositoryProvider.overrideWithValue(drinkLogs),
        subTypeRepositoryProvider.overrideWithValue(subTypes),
        accountRepositoryProvider.overrideWithValue(account),
        socialAuthClientProvider.overrideWithValue(social),
        socialProvidersProvider.overrideWithValue(socialProviders),
        clockProvider.overrideWithValue(() => now),
        reminderSchedulerProvider.overrideWithValue(reminders),
        groupRepositoryProvider.overrideWithValue(groups),
        challengeRepositoryProvider.overrideWithValue(challenges),
        inviteSharerProvider.overrideWithValue(sharer),
      ];
}

Future<void> pumpTestApp(WidgetTester tester, TestBackend backend) async {
  // 홈 물방울 기포가 무한 반복이라 pumpAndSettle이 끝나지 않으므로 동작 줄이기 상태로 띄운다
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(ProviderScope(
    retry: noRetry,
    overrides: backend.overrides,
    child: const WaterTrackerApp(),
  ));
  await tester.pumpAndSettle();
}

class FakeSocialAuthClient implements SocialAuthClient {
  String? googleToken = 'google-id-token';
  String? kakaoToken = 'kakao-access-token';
  Object? error;

  @override
  Future<String?> googleIdToken() async {
    if (error != null) throw error!;
    return googleToken;
  }

  @override
  Future<String?> kakaoAccessToken() async {
    if (error != null) throw error!;
    return kakaoToken;
  }
}

/// 시트·다이얼로그 단독 테스트용 호스트. "open"을 누르면 onOpen을 실행한다.
Future<void> pumpHost(
  WidgetTester tester,
  TestBackend backend,
  Future<void> Function(BuildContext context) onOpen,
) async {
  await tester.pumpWidget(ProviderScope(
    retry: noRetry,
    overrides: backend.overrides,
    child: MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(child: TextButton(onPressed: () => onOpen(context), child: const Text('open'))),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

class FakeReminderScheduler implements ReminderScheduler {
  bool granted = true;
  final applied = <({bool enabled, String start, String end, int intervalMin})>[];
  int cancelCalls = 0;

  /// 휴대폰 설정의 알림 허용 상태.
  bool enabledInSettings = true;

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<bool> isPermissionGranted() async => enabledInSettings;

  @override
  Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin}) async =>
      applied.add((enabled: enabled, start: start, end: end, intervalMin: intervalMin));

  @override
  Future<void> cancelAll() async => cancelCalls++;
}
