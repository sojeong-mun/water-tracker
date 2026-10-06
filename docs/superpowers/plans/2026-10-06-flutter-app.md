# water-tracker Flutter 앱 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 기존 웹 water-tracker 기능을 `server/` REST API를 쓰는 Flutter Android 앱(`app/`)으로 옮긴다.

**Architecture:** 화면(Widget) → Riverpod provider → Repository → ApiClient(dio + 토큰 갱신 인터셉터) → `server/`. 화면 이동은 go_router가 인증 상태로 redirect한다. 웹의 계산 로직(카페인·타이틀·리포트 집계·알림 시각)은 Dart 순수 함수로 옮겨 단위 테스트한다.

**Tech Stack:** Flutter 3.47.6 / Dart 3.13.5, flutter_riverpod 3.4.3, go_router 18.0.2, dio 5.11.1, flutter_secure_storage 11.2.0, fl_chart 1.2.0, flutter_local_notifications 22.3.1, timezone 0.11.1, flutter_timezone 5.1.1, google_sign_in 7.2.0, kakao_flutter_sdk_user 2.0.1, intl 0.20.3, flutter_localizations(sdk)

**Spec:** `docs/superpowers/specs/2026-10-06-flutter-app-design.md` (서버 API: `docs/superpowers/specs/2026-10-06-spring-server-design.md`, `server/README.md`)

## Global Constraints

- 앱 코드는 전부 `app/` 아래. 웹(`src/`)·서버(`server/`)는 수정하지 않는다
- Android applicationId `com.watertracker.app`, 앱 이름 `마셔야지`
- Material 3 (`useMaterial3: true`), 주 색 `#334EAC`, 카테고리 색은 웹 `src/styles/tokens.css` 값
- 온라인 전용. 로컬 DB·오프라인 대기열 없음
- 상태 관리는 Riverpod 수동 작성. `build_runner`·`freezed`·`json_serializable`·`riverpod_generator` 사용 금지
- 화면은 API를 직접 호출하지 않는다 (화면 → provider → Repository → ApiClient)
- 서버 주소 `--dart-define=API_BASE_URL` (기본 `http://10.0.2.2:8080`)
- 진행률·리포트 합계는 `effectiveMl` 기준, 카페인만 `amountMl` 기준
- 토큰·비밀번호·이메일을 로그(`print`, `debugPrint`, dio LogInterceptor 포함)에 남기지 않는다. LogInterceptor는 추가하지 않는다
- 코드 주석은 "코드만 봐서는 모를 이유"가 있을 때만, 한국어로
- `flutter analyze` 경고·정보 0건 유지 (deprecated API 사용 금지, 예: `Color.withOpacity` 대신 `withValues(alpha:)`)
- 모든 Flutter 명령은 `app/` 디렉터리에서 실행
- 커밋 메시지는 `feat(app):`, `test(app):`, `chore(app):`, `docs(app):` prefix. 메시지 끝에 정확히 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` 줄
- 작업 브랜치 `feat/app-flutter` (이미 생성됨)

## 스펙 대비 구현 세부 결정 (계획 단계에서 확정)

| 항목 | 결정 | 이유 |
|---|---|---|
| 폰트 | Noto Sans KR을 번들하지 않고 플랫폼 기본 한글 폰트 사용 | Android 기본 한글 폰트가 Noto Sans CJK KR이라 결과가 같음. 폰트 파일 다운로드·용량(수 MB) 절약 |
| 모델·Repository 위치 | `lib/data/models/`, `lib/data/repositories/`로 모음 (기능 폴더의 `data/` 대신) | 프로필·배지·세부 종류를 홈·내 정보가 함께 쓰므로 기능 폴더에 두면 기능 간 상호 import가 생김 |
| 카페인 계산 위치 | `shared/subtypes.dart`에 함께 둠 (`caffeine.dart` 별도 파일 없음) | 웹 `subtypes.ts`와 같은 구성. 카페인 표가 세부 종류 id에 묶여 있음 |
| 직접 입력·세부 선택·수정 시트 | 하나의 `DrinkEntrySheet`로 통합 | 웹 `ManualEntrySheet`·`DrinkDetailSheet`·`EditEntrySheet`가 같은 입력(카테고리·양·시각·세부 종류)을 다룸 |
| 빠른 기록 | 물은 바로 기록, 커피·차·음료는 세부 선택 시트를 연다 | 웹 `Home.tsx` `handleQuickAdd`와 같음 |
| 목표 달성 축하창 | 기록 전 합계 < 목표 ≤ 기록 후 합계이고, 앱 실행 중 그 날짜에 아직 띄우지 않았을 때 1회 | 웹은 화면 수명 동안 1회(`goalShownRef`). 스펙의 "다시 넘으면 또 띄움" 대신 웹과 맞춤 |
| 배지 축하 문구 | `first_log`: "처음으로 {카테고리}{을/를} 마셨습니다!", `streak` 5: "5일 연속 목표 달성에 성공하셨습니다!", 그 외 배지 description | 웹 `Home.tsx`와 같음. 첫 기록 카테고리는 방금 기록한 로그의 카테고리 |
| 리포트·축하 판정의 "오늘" | 홈은 서버 요약의 `date`(KST), 리포트 날짜 이동은 기기 날짜 | 홈은 서버 기준 날짜로 목록을 조회해야 KST 경계와 맞음. 리포트는 사용자가 보는 달력 기준 |
| 세션 만료 알림 | 인터셉터 → `sessionExpiredProvider` 카운터 → `AuthController`가 구독 | dio 생성(Task 3)이 인증 컨트롤러(Task 5)보다 먼저 만들어지므로 의존 방향을 끊음 |
| Kakao 앱 키 | Dart는 `--dart-define=KAKAO_NATIVE_APP_KEY`, Android 매니페스트는 `android/secrets.properties`(git 제외)의 같은 값 | 매니페스트 URL scheme에 키가 들어가야 하는데 Gradle은 dart-define을 읽지 못함 |

## File Structure

```
app/
├── pubspec.yaml, analysis_options.yaml, README.md
├── android/
│   ├── app/build.gradle.kts            # applicationId, 디슈가링, release 서명, Kakao placeholder
│   ├── app/src/main/AndroidManifest.xml # INTERNET·알림 권한, 앱 이름, Kakao 리다이렉트
│   ├── app/src/debug/AndroidManifest.xml # debug만 http 허용
│   ├── key.properties.example, secrets.properties.example
├── lib/
│   ├── main.dart                        # 초기화(Kakao·시간대) + ProviderScope(retry 끔)
│   ├── app.dart                         # MaterialApp.router, 한국어 로케일
│   ├── core/
│   │   ├── config.dart                  # dart-define 값
│   │   ├── theme.dart                   # AppColors, buildAppTheme()
│   │   ├── error_messages.dart          # 오류 → 한국어 문구
│   │   ├── router.dart                  # go_router + redirect
│   │   ├── api/app_exception.dart       # ApiException, NetworkException
│   │   ├── api/api_client.dart          # dio 래퍼 + 오류 변환
│   │   ├── api/auth_interceptor.dart    # Bearer 부착, 만료 시 refresh 1회
│   │   ├── api/api_dio.dart             # createApiDio()
│   │   ├── api/api_providers.dart       # tokenStorage·dio·apiClient·sessionExpired provider
│   │   └── auth/token_storage.dart      # TokenPair, TokenStorage, SecureTokenStorage
│   ├── shared/
│   │   ├── dates.dart                   # ymd, parseYmd, addDays, mondayOf
│   │   ├── categories.dart              # DrinkCategory 4종, quickAdds
│   │   ├── subtypes.dart                # 기본 세부 종류, 사이즈 프리셋, 카페인
│   │   ├── titles.dart                  # 배지 수 → 타이틀
│   │   └── widgets/async_states.dart    # LoadingView, ErrorView, EmptyView
│   ├── data/
│   │   ├── models/profile.dart, drink_log.dart, badge.dart, summary.dart
│   │   ├── repositories/auth_repository.dart, profile_repository.dart, summary_repository.dart,
│   │   │   drink_log_repository.dart, badge_repository.dart, sub_type_repository.dart, account_repository.dart
│   │   └── data_providers.dart          # profileProvider, badgesProvider, subTypesProvider
│   └── features/
│       ├── auth/auth_controller.dart, password_strength.dart, social_auth_client.dart
│       ├── auth/screens/splash_screen.dart, login_screen.dart, signup_screen.dart, verify_pending_screen.dart
│       ├── shell/app_shell.dart         # 하단 NavigationBar + 알림 동기화
│       ├── home/today_controller.dart, badge_messages.dart, home_screen.dart
│       ├── home/widgets/progress_card.dart, quick_add_chips.dart, entry_list.dart,
│       │   drink_entry_sheet.dart, sub_type_edit_sheet.dart, celebration_dialogs.dart
│       ├── report/report_aggregate.dart, report_controller.dart, report_screen.dart
│       ├── report/widgets/hourly_chart.dart, weekly_chart.dart, category_donut.dart, stat_tile.dart
│       ├── my/my_screen.dart, my/widgets/profile_card.dart, goal_section.dart, notification_section.dart, badge_grid.dart
│       └── notifications/reminder_times.dart, reminder_scheduler.dart
└── test/
    ├── support/fake_adapter.dart, memory_token_storage.dart, fakes.dart, test_app.dart
    ├── shared/…, core/…, data/…, features/…
```

## 명령 실행 규칙

- 모든 명령은 `app/`에서 실행. Git Bash: `flutter …` (PATH에 `C:\flutter\bin` 있음)
- 특정 테스트: `flutter test test/shared/subtypes_test.dart`
- 정적 분석: `flutter analyze` → `No issues found!`
- Android 빌드 확인: `flutter build apk --debug` (첫 실행은 Gradle 다운로드로 수 분 걸림)

---

### Task 1: 프로젝트 생성·테마·Android 기본 설정

**Files:**
- Create: `app/` (flutter create 생성물)
- Modify: `app/pubspec.yaml` (의존성)
- Create: `app/lib/core/config.dart`, `app/lib/core/theme.dart`
- Replace: `app/lib/main.dart`, Create: `app/lib/app.dart`
- Modify: `app/android/app/build.gradle.kts`, `app/android/app/src/main/AndroidManifest.xml`, `app/android/app/src/debug/AndroidManifest.xml`
- Replace: `app/test/widget_test.dart` → Delete, Create: `app/test/app_test.dart`

**Interfaces:**
- Produces: `AppConfig.apiBaseUrl`, `AppConfig.googleServerClientId`, `AppConfig.kakaoNativeAppKey` (String 상수), `AppColors.*` (Color 상수), `ThemeData buildAppTheme()`, `Duration? noRetry(int, Object)`, `WaterTrackerApp` 위젯

- [ ] **Step 1: 프로젝트 생성·의존성 추가** (저장소 루트에서)

```bash
flutter create --org com.watertracker --project-name water_tracker --platforms android,ios app
cd app
flutter pub add flutter_riverpod:^3.4.3 go_router:^18.0.2 dio:^5.11.1 flutter_secure_storage:^11.2.0 fl_chart:^1.2.0 flutter_local_notifications:^22.3.1 timezone:^0.11.1 flutter_timezone:^5.1.1 google_sign_in:^7.2.0 kakao_flutter_sdk_user:^2.0.1 intl:^0.20.3
flutter pub add flutter_localizations --sdk=flutter
rm test/widget_test.dart
```

- [ ] **Step 2: 실패하는 테스트 작성**

`app/test/app_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/app.dart';
import 'package:water_tracker/core/theme.dart';

void main() {
  testWidgets('앱이 웹 주 색 테마로 뜬다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: WaterTrackerApp()));

    expect(find.text('마셔야지'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.colorScheme.primary, AppColors.accent);
    expect(app.theme!.useMaterial3, isTrue);
  });
}
```

- [ ] **Step 3: 실패 확인**

Run: `flutter test test/app_test.dart`
Expected: FAIL — 컴파일 오류 (`Target of URI doesn't exist: 'package:water_tracker/app.dart'`)

- [ ] **Step 4: 구현**

`app/lib/core/config.dart`

```dart
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
  static const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  static const kakaoNativeAppKey = String.fromEnvironment('KAKAO_NATIVE_APP_KEY');
}
```

`app/lib/core/theme.dart`

```dart
import 'package:flutter/material.dart';

/// 웹 src/styles/tokens.css 값.
abstract final class AppColors {
  static const accent = Color(0xFF334EAC);
  static const accentTint = Color(0xFFE9F1FF);
  static const accentPale = Color(0xFFD0E3FF);
  static const text = Color(0xFF222830);
  static const textSecondary = Color(0xFF5A6472);
  static const textMuted = Color(0xFF6B7583);
  static const success = Color(0xFF3F7A63);
  static const successTint = Color(0xFFEDF7F1);
  static const danger = Color(0xFF9E5347);
  static const dangerTint = Color(0xFFFBF0EC);
  static const neutralTint = Color(0xFFF0F0EF);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    primary: AppColors.accent,
    error: AppColors.danger,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  );
}
```

`app/lib/app.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';

class WaterTrackerApp extends ConsumerWidget {
  const WaterTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: '마셔야지',
      theme: buildAppTheme(),
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Scaffold(body: Center(child: Text('마셔야지'))),
    );
  }
}
```

`app/lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(const ProviderScope(retry: noRetry, child: WaterTrackerApp()));
}

/// 실패 화면의 "다시 시도"로 사용자가 직접 재요청한다. Riverpod 3 기본 자동 재시도는 끈다.
Duration? noRetry(int retryCount, Object error) => null;
```

- [ ] **Step 5: 통과 확인**

Run: `flutter test test/app_test.dart`
Expected: PASS

- [ ] **Step 6: Android 기본 설정**

`app/android/app/build.gradle.kts`
- `defaultConfig`의 `applicationId`를 `"com.watertracker.app"`으로 바꾼다 (`namespace`는 생성값 유지).
- `compileOptions` 블록에 `isCoreLibraryDesugaringEnabled = true` 추가.
- 파일 끝에 추가:

```kotlin
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

`flutter_local_notifications` 22.3.1 README의 Android 설정 절(`desugar_jdk_libs` 버전, `compileSdk` 요구치)과 비교해 다르면 README 값을 따르고 보고서에 기록한다. README 위치: `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\flutter_local_notifications-22.3.1\README.md`.

`app/android/app/src/main/AndroidManifest.xml`
- `<manifest>` 바로 아래에 `<uses-permission android:name="android.permission.INTERNET"/>` 추가 (Flutter 템플릿은 debug에만 넣어 두므로 release에서 통신이 막힌다)
- `<application android:label="water_tracker"` → `android:label="마셔야지"`

`app/android/app/src/debug/AndroidManifest.xml` — 기존 `<uses-permission>` 아래에 추가 (debug 빌드에서만 로컬 서버 http 허용):

```xml
    <application android:usesCleartextTraffic="true" />
```

- [ ] **Step 7: 분석·빌드 확인**

Run: `flutter analyze` → Expected: `No issues found!`
Run: `flutter build apk --debug` → Expected: `✓ Built build\app\outputs\flutter-apk\app-debug.apk`

- [ ] **Step 8: 커밋** (저장소 루트에서)

```bash
git add app
git commit -m "chore(app): Flutter 프로젝트 생성과 테마·Android 기본 설정

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: 공용 규칙 (날짜·카테고리·세부 종류·카페인·타이틀·비밀번호 강도)

웹 `src/constants/categories.ts`, `subtypes.ts`, `titles.ts`, `SignupForm.tsx` 강도 계산을 옮긴다.

**Files:**
- Create: `app/lib/shared/dates.dart`, `categories.dart`, `subtypes.dart`, `titles.dart`
- Create: `app/lib/features/auth/password_strength.dart`
- Test: `app/test/shared/dates_test.dart`, `subtypes_test.dart`, `titles_test.dart`, `app/test/features/auth/password_strength_test.dart`

**Interfaces:**
- Produces:
  - `String ymd(DateTime)`, `DateTime parseYmd(String)`, `DateTime dateOnly(DateTime)`, `DateTime addDays(DateTime, int)`, `DateTime mondayOf(DateTime)`
  - `class DrinkCategory { String id, label; double factor; Color color, barColor, tint; IconData icon; static water/coffee/tea/drink; static List<DrinkCategory> all; static int maxAmountMl = 5000; static DrinkCategory byId(String) }`
  - `class QuickAdd { String categoryId; String label; int amountMl }`, `const List<QuickAdd> quickAdds`
  - `const int maxSubTypeLabel = 12`, `class SubTypeItem { String id, label; bool isDefault; fromJson; toJson }`, `class SizePreset { String label; int ml }`, `Map<String, List<SubTypeItem>> defaultSubTypes`, `Map<String, List<SizePreset>> sizePresets`, `int calcCaffeineMg(String? subTypeId, String categoryId, int amountMl)`, `int calcExtraWaterMl(int caffeineMg)`
  - `String titleFor(int earnedBadges)`
  - `int passwordStrength(String)` (0~3), `const Map<int, String> passwordStrengthLabels`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/shared/dates_test.dart`

```dart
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
```

`app/test/shared/subtypes_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/shared/categories.dart';
import 'package:water_tracker/shared/subtypes.dart';

void main() {
  test('기본 세부 종류는 웹과 같다', () {
    expect(defaultSubTypes['coffee']!.map((s) => s.id), ['americano', 'latte', 'coldbrew']);
    expect(defaultSubTypes['tea']!.map((s) => s.label), ['녹차', '홍차', '콤부차']);
    expect(defaultSubTypes['drink']!.map((s) => s.id), ['juice', 'ade', 'smoothie']);
    expect(defaultSubTypes.values.expand((l) => l).every((s) => s.isDefault), isTrue);
    expect(defaultSubTypes.containsKey('water'), isFalse);
  });

  test('사이즈 프리셋은 웹과 같다', () {
    expect(sizePresets['coffee']!.map((p) => p.ml), [240, 355, 473]);
    expect(sizePresets['tea']!.map((p) => p.ml), [200, 350, 500]);
    expect(sizePresets['drink']!.map((p) => p.ml), [250, 355, 500]);
  });

  test('카페인은 세부 종류 함량으로 계산하고 반올림한다', () {
    expect(calcCaffeineMg('americano', 'coffee', 355), 149);
    expect(calcCaffeineMg('latte', 'coffee', 355), 75);
  });

  test('모르는 세부 종류는 카테고리 기본 함량을 쓴다', () {
    expect(calcCaffeineMg('custom-1', 'coffee', 200), 70);
    expect(calcCaffeineMg(null, 'tea', 300), 30);
  });

  test('물은 카페인이 없다', () {
    expect(calcCaffeineMg(null, 'water', 500), 0);
  });

  test('카페인 1mg당 추가 수분 1.2ml', () {
    expect(calcExtraWaterMl(149), 179);
    expect(calcExtraWaterMl(0), 0);
  });

  test('SubTypeItem JSON 왕복', () {
    final item = SubTypeItem.fromJson({'id': 'decaf', 'label': '디카프', 'isDefault': false});
    expect(item, const SubTypeItem(id: 'decaf', label: '디카프', isDefault: false));
    expect(item.toJson(), {'id': 'decaf', 'label': '디카프'});
  });

  test('카테고리 4종과 계수는 서버 DrinkCategory와 같다', () {
    expect(DrinkCategory.all.map((c) => c.id), ['water', 'coffee', 'tea', 'drink']);
    expect(DrinkCategory.all.map((c) => c.factor), [1.0, 0.8, 0.9, 0.9]);
    expect(DrinkCategory.byId('tea'), DrinkCategory.tea);
    expect(DrinkCategory.byId('unknown'), DrinkCategory.water);
  });

  test('빠른 기록은 웹 QuickAddGrid와 같다', () {
    expect(quickAdds.map((q) => '${q.categoryId}:${q.amountMl}'),
        ['water:200', 'water:500', 'coffee:200', 'tea:200', 'drink:200']);
  });
}
```

`app/test/shared/titles_test.dart`

```dart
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
```

`app/test/features/auth/password_strength_test.dart`

```dart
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
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/shared test/features/auth/password_strength_test.dart`
Expected: FAIL — 컴파일 오류 (`Target of URI doesn't exist`)

- [ ] **Step 3: 구현**

`app/lib/shared/dates.dart`

```dart
String _two(int v) => v.toString().padLeft(2, '0');

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

DateTime parseYmd(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Duration 대신 일 단위 생성자를 써서 서머타임 지역에서도 날짜가 밀리지 않게 한다.
DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

DateTime mondayOf(DateTime d) => addDays(dateOnly(d), -(d.weekday - DateTime.monday));
```

`app/lib/shared/categories.dart`

```dart
import 'package:flutter/material.dart';

/// 웹 src/constants/categories.ts + tokens.css 카테고리 색.
class DrinkCategory {
  const DrinkCategory({
    required this.id,
    required this.label,
    required this.factor,
    required this.color,
    required this.barColor,
    required this.tint,
    required this.icon,
  });

  final String id;
  final String label;
  final double factor;
  final Color color;
  final Color barColor;
  final Color tint;
  final IconData icon;

  static const water = DrinkCategory(
    id: 'water', label: '물', factor: 1.0,
    color: Color(0xFF334EAC), barColor: Color(0xFF334EAC), tint: Color(0xFFE9F1FF),
    icon: Icons.water_drop,
  );
  static const coffee = DrinkCategory(
    id: 'coffee', label: '커피', factor: 0.8,
    color: Color(0xFF8A6F4E), barColor: Color(0xFFC4A484), tint: Color(0xFFFAF3EA),
    icon: Icons.coffee,
  );
  static const tea = DrinkCategory(
    id: 'tea', label: '차', factor: 0.9,
    color: Color(0xFF3F7A63), barColor: Color(0xFF7FBFA3), tint: Color(0xFFEDF7F1),
    icon: Icons.emoji_food_beverage,
  );
  static const drink = DrinkCategory(
    id: 'drink', label: '음료', factor: 0.9,
    color: Color(0xFFC99A10), barColor: Color(0xFFDFAD14), tint: Color(0xFFFFFAE5),
    icon: Icons.local_drink,
  );

  static const all = [water, coffee, tea, drink];
  static const maxAmountMl = 5000;

  static DrinkCategory byId(String id) => all.firstWhere((c) => c.id == id, orElse: () => water);
}

class QuickAdd {
  const QuickAdd(this.categoryId, this.label, this.amountMl);
  final String categoryId;
  final String label;
  final int amountMl;
}

/// 웹 QuickAddGrid와 같은 구성.
const quickAdds = [
  QuickAdd('water', '물 200', 200),
  QuickAdd('water', '물 500', 500),
  QuickAdd('coffee', '커피', 200),
  QuickAdd('tea', '차', 200),
  QuickAdd('drink', '음료', 200),
];
```

`app/lib/shared/subtypes.dart`

```dart
/// 웹 src/constants/subtypes.ts. 종류 이름 최대 길이는 서버 sub_types.label 제약과 같다.
const maxSubTypeLabel = 12;

class SubTypeItem {
  const SubTypeItem({required this.id, required this.label, required this.isDefault});

  factory SubTypeItem.fromJson(Map<String, dynamic> json) => SubTypeItem(
        id: json['id'] as String,
        label: json['label'] as String,
        isDefault: json['isDefault'] as bool? ?? false,
      );

  final String id;
  final String label;
  final bool isDefault;

  Map<String, dynamic> toJson() => {'id': id, 'label': label};

  @override
  bool operator ==(Object other) =>
      other is SubTypeItem && other.id == id && other.label == label && other.isDefault == isDefault;

  @override
  int get hashCode => Object.hash(id, label, isDefault);
}

class SizePreset {
  const SizePreset(this.label, this.ml);
  final String label;
  final int ml;
}

const defaultSubTypes = <String, List<SubTypeItem>>{
  'coffee': [
    SubTypeItem(id: 'americano', label: '아메리카노', isDefault: true),
    SubTypeItem(id: 'latte', label: '라떼', isDefault: true),
    SubTypeItem(id: 'coldbrew', label: '콜드브루', isDefault: true),
  ],
  'tea': [
    SubTypeItem(id: 'green', label: '녹차', isDefault: true),
    SubTypeItem(id: 'black', label: '홍차', isDefault: true),
    SubTypeItem(id: 'kombucha', label: '콤부차', isDefault: true),
  ],
  'drink': [
    SubTypeItem(id: 'juice', label: '주스', isDefault: true),
    SubTypeItem(id: 'ade', label: '에이드', isDefault: true),
    SubTypeItem(id: 'smoothie', label: '스무디', isDefault: true),
  ],
};

const sizePresets = <String, List<SizePreset>>{
  'coffee': [SizePreset('Small', 240), SizePreset('Medium', 355), SizePreset('Large', 473)],
  'tea': [SizePreset('Small', 200), SizePreset('Medium', 350), SizePreset('Large', 500)],
  'drink': [SizePreset('Small', 250), SizePreset('Medium', 355), SizePreset('Large', 500)],
};

/// 100ml당 카페인(mg). 출처는 웹 subtypes.ts 주석(USDA, 식약처 DB 보편 수치).
const _caffeinePer100ml = <String, int>{
  'americano': 42, 'latte': 21, 'coldbrew': 56,
  'green': 10, 'black': 16, 'kombucha': 4,
  'juice': 0, 'ade': 0, 'smoothie': 0,
};

const _categoryDefaultCaffeine = <String, int>{'coffee': 35, 'tea': 10, 'drink': 0};

int calcCaffeineMg(String? subTypeId, String categoryId, int amountMl) {
  final per100 = _caffeinePer100ml[subTypeId] ?? _categoryDefaultCaffeine[categoryId] ?? 0;
  return (per100 / 100 * amountMl).round();
}

/// 카페인 이뇨 작용 보충 권장량: 1mg당 약 1.2ml (웹 출처: European Journal of Clinical Nutrition, 2003).
int calcExtraWaterMl(int caffeineMg) => (caffeineMg * 1.2).round();
```

`app/lib/shared/titles.dart`

```dart
/// 웹 src/constants/titles.ts. 배지를 추가하면 구간도 함께 조정해야 한다.
const _titleTiers = <(int, String)>[
  (6, '수분 마스터'),
  (5, '프로 마심이'),
  (3, '열심 마심이'),
  (1, '초보 마심이'),
  (0, '물 새내기'),
];

String titleFor(int earnedBadges) {
  for (final (minBadges, label) in _titleTiers) {
    if (earnedBadges >= minBadges) return label;
  }
  return _titleTiers.last.$2;
}
```

`app/lib/features/auth/password_strength.dart`

```dart
final _upper = RegExp('[A-Z]');
final _lower = RegExp('[a-z]');
final _digitOrSpecial = RegExp(r'[0-9]|[^A-Za-z0-9]');

/// 웹 SignupForm.calcStrength와 같은 0~3점.
int passwordStrength(String password) {
  if (password.isEmpty) return 0;
  var score = 0;
  if (password.length >= 8) score++;
  if (_upper.hasMatch(password) && _lower.hasMatch(password)) score++;
  if (_digitOrSpecial.hasMatch(password)) score++;
  return score;
}

const passwordStrengthLabels = <int, String>{
  0: '',
  1: '약함 · 8자 이상 권장',
  2: '보통 · 8자 이상',
  3: '강함',
};
```

- [ ] **Step 4: 통과 확인**

Run: `flutter test test/shared test/features/auth/password_strength_test.dart`
Expected: PASS (전부)

Run: `flutter analyze` → `No issues found!`

- [ ] **Step 5: 커밋**

```bash
git add app
git commit -m "feat(app): 카테고리·세부 종류·카페인·타이틀·날짜 공용 규칙 이식

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: API 계층 (오류 변환·토큰 저장·토큰 갱신 인터셉터)

**Files:**
- Create: `app/lib/core/api/app_exception.dart`, `api_client.dart`, `auth_interceptor.dart`, `api_dio.dart`, `api_providers.dart`
- Create: `app/lib/core/auth/token_storage.dart`, `app/lib/core/error_messages.dart`
- Create: `app/test/support/fake_adapter.dart`, `app/test/support/memory_token_storage.dart`
- Test: `app/test/core/api_client_test.dart`, `auth_interceptor_test.dart`, `error_messages_test.dart`

**Interfaces:**
- Consumes: `AppConfig.apiBaseUrl` (Task 1)
- Produces:
  - `sealed class AppException`, `final class ApiException(statusCode, code, message, fieldErrors)`, `final class NetworkException`
  - `String errorMessageOf(Object error)`, `const networkErrorMessage`
  - `class ApiClient(Dio)`: `Future<dynamic> get(String path, {Map<String, dynamic>? query})`, `post(path, {Object? body})`, `patch`, `put`, `delete(path)` — 실패 시 `AppException` throw
  - `class TokenPair(accessToken, refreshToken)` + `TokenPair.fromJson`, `abstract interface class TokenStorage { read(); save(TokenPair); clear(); }`, `SecureTokenStorage`
  - `Dio createApiDio({required String baseUrl, required TokenStorage storage, required void Function() onSessionExpired, HttpClientAdapter? adapter})`
  - providers: `tokenStorageProvider`, `sessionExpiredProvider` (`Notifier<int>`, `notify()`), `dioProvider`, `apiClientProvider`
  - 테스트 지원: `FakeAdapter(FakeResponse Function(RequestOptions))` + `requests`, `FakeResponse(status, [body])` (status 0 = 연결 실패), `MemoryTokenStorage([TokenPair?])`

- [ ] **Step 1: 테스트 지원 코드 작성**

`app/test/support/fake_adapter.dart`

```dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class FakeResponse {
  const FakeResponse(this.status, [this.body]);

  /// 0이면 서버 응답 없이 연결 실패로 처리한다.
  final int status;
  final Object? body;
}

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  FakeResponse Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = handler(options);
    if (response.status == 0) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    if (response.body == null) {
      return ResponseBody.fromString('', response.status);
    }
    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
```

`app/test/support/memory_token_storage.dart`

```dart
import 'package:water_tracker/core/auth/token_storage.dart';

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.tokens]);

  TokenPair? tokens;

  @override
  Future<TokenPair?> read() async => tokens;

  @override
  Future<void> save(TokenPair tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}
```

- [ ] **Step 2: 실패하는 테스트 작성**

`app/test/core/api_client_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

void main() {
  late FakeAdapter adapter;
  late ApiClient client;

  setUp(() {
    adapter = FakeAdapter((_) => const FakeResponse(200, {'ok': true}));
    client = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: MemoryTokenStorage(),
      onSessionExpired: () {},
      adapter: adapter,
    ));
  });

  test('성공 응답 본문을 그대로 돌려준다', () async {
    expect(await client.get('/api/v1/me/profile'), {'ok': true});
  });

  test('서버 오류 본문을 ApiException으로 바꾼다', () async {
    adapter.handler = (_) => const FakeResponse(400, {
          'code': 'VALIDATION_ERROR',
          'message': '입력값을 확인해 주세요.',
          'fieldErrors': {'password': 'size must be between 8 and 72'},
        });

    await expectLater(
      client.post('/api/v1/auth/signup', body: {}),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'statusCode', 400)
          .having((e) => e.code, 'code', 'VALIDATION_ERROR')
          .having((e) => e.fieldErrors['password'], 'fieldErrors', isNotNull)),
    );
  });

  test('연결 실패는 NetworkException', () async {
    adapter.handler = (_) => const FakeResponse(0);
    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<NetworkException>()));
  });

  test('본문 없는 성공 응답은 null', () async {
    adapter.handler = (_) => const FakeResponse(204);
    expect(await client.post('/api/v1/me/reset-data'), isNull);
  });
}
```

`app/test/core/auth_interceptor_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/core/auth/token_storage.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

const _expired = FakeResponse(401, {'code': 'TOKEN_EXPIRED', 'message': '로그인이 만료되었습니다.'});

void main() {
  late FakeAdapter adapter;
  late MemoryTokenStorage storage;
  late ApiClient client;
  late int sessionExpiredCalls;
  late int refreshCalls;

  setUp(() {
    storage = MemoryTokenStorage(const TokenPair(accessToken: 'old-access', refreshToken: 'old-refresh'));
    sessionExpiredCalls = 0;
    refreshCalls = 0;
    adapter = FakeAdapter((o) {
      if (o.path == '/api/v1/auth/refresh') {
        refreshCalls++;
        return const FakeResponse(200, {'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      if (o.headers['Authorization'] == 'Bearer new-access') return const FakeResponse(200, {'ok': true});
      return _expired;
    });
    client = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: storage,
      onSessionExpired: () => sessionExpiredCalls++,
      adapter: adapter,
    ));
  });

  test('일반 API에는 Bearer를 붙이고 auth API에는 붙이지 않는다', () async {
    adapter.handler = (_) => const FakeResponse(200, {'ok': true});

    await client.get('/api/v1/me/profile');
    await client.post('/api/v1/auth/login', body: {});

    expect(adapter.requests[0].headers['Authorization'], 'Bearer old-access');
    expect(adapter.requests[1].headers.containsKey('Authorization'), isFalse);
  });

  test('access 만료 시 refresh 후 원래 요청을 다시 보낸다', () async {
    expect(await client.get('/api/v1/me/profile'), {'ok': true});

    expect(refreshCalls, 1);
    expect(adapter.requests.firstWhere((o) => o.path == '/api/v1/auth/refresh').data,
        {'refreshToken': 'old-refresh'});
    expect(storage.tokens!.accessToken, 'new-access');
    expect(storage.tokens!.refreshToken, 'new-refresh');
  });

  test('동시에 만료돼도 refresh는 한 번만 보낸다', () async {
    final results = await Future.wait([
      client.get('/api/v1/me/profile'),
      client.get('/api/v1/me/badges'),
      client.get('/api/v1/me/summary'),
    ]);

    expect(results, everyElement({'ok': true}));
    expect(refreshCalls, 1);
  });

  test('refresh가 거절되면 토큰을 지우고 세션 만료를 알린다', () async {
    adapter.handler = (o) => o.path == '/api/v1/auth/refresh'
        ? const FakeResponse(401, {'code': 'INVALID_REFRESH_TOKEN', 'message': '다시 로그인해 주세요.'})
        : _expired;

    await expectLater(
      client.get('/api/v1/me/profile'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'TOKEN_EXPIRED')),
    );
    expect(storage.tokens, isNull);
    expect(sessionExpiredCalls, 1);
  });

  test('refresh 중 네트워크 오류면 세션을 유지한다', () async {
    adapter.handler = (o) => o.path == '/api/v1/auth/refresh' ? const FakeResponse(0) : _expired;

    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<NetworkException>()));
    expect(storage.tokens, isNotNull);
    expect(sessionExpiredCalls, 0);
  });

  test('TOKEN_EXPIRED가 아닌 401은 refresh하지 않는다', () async {
    adapter.handler = (_) => const FakeResponse(401, {'code': 'UNAUTHORIZED', 'message': '로그인이 필요합니다.'});

    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<ApiException>()));
    expect(refreshCalls, 0);
  });
}
```

`app/test/core/error_messages_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/core/error_messages.dart';

void main() {
  ApiException api(String code, [String message = '']) =>
      ApiException(statusCode: 400, code: code, message: message);

  test('알려진 코드는 한국어 문구로 바꾼다', () {
    expect(errorMessageOf(api('INVALID_CREDENTIALS')), '이메일 또는 비밀번호가 올바르지 않아요.');
    expect(errorMessageOf(api('EMAIL_ALREADY_EXISTS')), '이미 가입된 이메일이에요. 로그인해 주세요.');
    expect(errorMessageOf(api('TOO_MANY_REQUESTS')), '요청이 너무 잦아요. 잠시 후 다시 시도해 주세요.');
  });

  test('모르는 코드는 서버 메시지를 쓴다', () {
    expect(errorMessageOf(api('SOMETHING_NEW', '서버 문구')), '서버 문구');
  });

  test('네트워크 오류 문구', () {
    expect(errorMessageOf(const NetworkException()), networkErrorMessage);
  });

  test('그 외 예외는 일반 문구', () {
    expect(errorMessageOf(StateError('x')), '알 수 없는 오류가 발생했어요.');
  });
}
```

- [ ] **Step 3: 실패 확인**

Run: `flutter test test/core`
Expected: FAIL — 컴파일 오류 (`Target of URI doesn't exist`)

- [ ] **Step 4: 구현**

`app/lib/core/api/app_exception.dart`

```dart
sealed class AppException implements Exception {
  const AppException();
}

final class ApiException extends AppException {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
  });

  final int statusCode;
  final String code;
  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'ApiException($statusCode, $code)';
}

final class NetworkException extends AppException {
  const NetworkException();

  @override
  String toString() => 'NetworkException';
}
```

`app/lib/core/error_messages.dart`

```dart
import 'api/app_exception.dart';

/// 서버 ErrorCode → 사용자 문구. 웹 src/utils/authErrorMessage.ts 문구를 옮겼다.
const _messages = <String, String>{
  'INVALID_CREDENTIALS': '이메일 또는 비밀번호가 올바르지 않아요.',
  'EMAIL_ALREADY_EXISTS': '이미 가입된 이메일이에요. 로그인해 주세요.',
  'EMAIL_NOT_VERIFIED': '이메일 인증이 아직 끝나지 않았어요. 메일함을 확인해 주세요.',
  'TOO_MANY_REQUESTS': '요청이 너무 잦아요. 잠시 후 다시 시도해 주세요.',
  'INVALID_REFRESH_TOKEN': '다시 로그인해 주세요.',
  'TOKEN_EXPIRED': '다시 로그인해 주세요.',
  'UNAUTHORIZED': '다시 로그인해 주세요.',
  'INVALID_SOCIAL_TOKEN': '소셜 로그인 정보를 확인할 수 없어요. 다시 시도해 주세요.',
  'NOT_FOUND': '대상을 찾을 수 없어요. 새로고침해 주세요.',
  'VALIDATION_ERROR': '입력값을 확인해 주세요.',
  'INTERNAL_ERROR': '일시적인 오류가 발생했어요. 잠시 후 다시 시도해 주세요.',
};

const networkErrorMessage = '서버에 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도해 주세요.';
const _unknownErrorMessage = '알 수 없는 오류가 발생했어요.';

String errorMessageOf(Object error) => switch (error) {
      ApiException(:final code, :final message) =>
        _messages[code] ?? (message.isNotEmpty ? message : _unknownErrorMessage),
      NetworkException() => networkErrorMessage,
      _ => _unknownErrorMessage,
    };
```

`app/lib/core/auth/token_storage.dart`

```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken});

  factory TokenPair.fromJson(Map<String, dynamic> json) => TokenPair(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
      );

  final String accessToken;
  final String refreshToken;
}

abstract interface class TokenStorage {
  Future<TokenPair?> read();
  Future<void> save(TokenPair tokens);
  Future<void> clear();
}

/// Android Keystore / iOS Keychain에 저장한다.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<TokenPair?> read() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return TokenPair(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> save(TokenPair tokens) async {
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _storage.write(key: _refreshKey, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
```

`app/lib/core/api/auth_interceptor.dart`

```dart
import 'package:dio/dio.dart';

import '../auth/token_storage.dart';

/// QueuedInterceptor라 onError가 하나씩 처리된다. 동시에 만료된 요청들이 refresh를 한 번만 보내게 하는 근거다.
/// 서버는 이미 폐기된 refresh가 다시 오면 사용자의 모든 세션을 폐기하므로 중복 refresh는 곧 강제 로그아웃이다.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required this.storage, required this.plainDio, required this.onSessionExpired});

  final TokenStorage storage;

  /// 인터셉터가 없는 dio. refresh 호출과 원래 요청 재전송에 쓴다.
  final Dio plainDio;
  final void Function() onSessionExpired;

  static const _authPathPrefix = '/api/v1/auth/';
  static const _retriedKey = 'authRetried';

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!options.path.startsWith(_authPathPrefix)) {
      final tokens = await storage.read();
      if (tokens != null) options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (!_isTokenExpired(err) || options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    final current = await storage.read();
    if (current == null) {
      handler.next(err);
      return;
    }

    var fresh = current;
    // 앞선 요청이 이미 갱신했다면 저장된 토큰이 보낸 토큰과 다르다. 그 토큰으로 바로 재시도한다.
    if (options.headers['Authorization'] == 'Bearer ${current.accessToken}') {
      try {
        final response = await plainDio.post<dynamic>(
          '/api/v1/auth/refresh',
          data: {'refreshToken': current.refreshToken},
        );
        fresh = TokenPair.fromJson(response.data as Map<String, dynamic>);
        await storage.save(fresh);
      } on DioException catch (e) {
        if (e.response == null) {
          // 네트워크 오류는 세션을 끊을 이유가 아니다
          handler.next(e);
          return;
        }
        await storage.clear();
        onSessionExpired();
        handler.next(err);
        return;
      }
    }

    options.headers['Authorization'] = 'Bearer ${fresh.accessToken}';
    options.extra[_retriedKey] = true;
    try {
      handler.resolve(await plainDio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _isTokenExpired(DioException err) {
    final data = err.response?.data;
    return err.response?.statusCode == 401 && data is Map && data['code'] == 'TOKEN_EXPIRED';
  }
}
```

`app/lib/core/api/api_dio.dart`

```dart
import 'package:dio/dio.dart';

import '../auth/token_storage.dart';
import 'auth_interceptor.dart';

Dio createApiDio({
  required String baseUrl,
  required TokenStorage storage,
  required void Function() onSessionExpired,
  HttpClientAdapter? adapter,
}) {
  final options = BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    contentType: Headers.jsonContentType,
  );
  final plain = Dio(options);
  final dio = Dio(options);
  if (adapter != null) {
    plain.httpClientAdapter = adapter;
    dio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(AuthInterceptor(storage: storage, plainDio: plain, onSessionExpired: onSessionExpired));
  return dio;
}
```

`app/lib/core/api/api_client.dart`

```dart
import 'package:dio/dio.dart';

import 'app_exception.dart';

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? body}) => _send(() => _dio.post<dynamic>(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) => _send(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> put(String path, {Object? body}) => _send(() => _dio.put<dynamic>(path, data: body));

  Future<dynamic> delete(String path) => _send(() => _dio.delete<dynamic>(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final data = response.data;
      return data is String && data.isEmpty ? null : data;
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  AppException _toAppException(DioException e) {
    final response = e.response;
    if (response == null) return const NetworkException();
    final data = response.data;
    final status = response.statusCode ?? 0;
    if (data is Map) {
      final fieldErrors = data['fieldErrors'];
      return ApiException(
        statusCode: status,
        code: data['code'] as String? ?? 'UNKNOWN',
        message: data['message'] as String? ?? '',
        fieldErrors: fieldErrors is Map
            ? fieldErrors.map((key, value) => MapEntry('$key', '$value'))
            : const {},
      );
    }
    return ApiException(statusCode: status, code: 'UNKNOWN', message: '');
  }
}
```

`app/lib/core/api/api_providers.dart`

```dart
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_storage.dart';
import '../config.dart';
import 'api_client.dart';
import 'api_dio.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

/// 인터셉터가 refresh 실패를 알릴 때마다 증가한다. AuthController가 구독해 로그아웃 상태로 바꾼다.
final sessionExpiredProvider = NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notify() => state++;
}

final dioProvider = Provider<Dio>((ref) => createApiDio(
      baseUrl: AppConfig.apiBaseUrl,
      storage: ref.watch(tokenStorageProvider),
      onSessionExpired: () => ref.read(sessionExpiredProvider.notifier).notify(),
    ));

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));
```

- [ ] **Step 5: 통과 확인**

Run: `flutter test test/core`
Expected: PASS (api_client 4, auth_interceptor 6, error_messages 4)

`본문 없는 성공 응답은 null`이 실패하면(dio가 빈 본문을 다른 값으로 줄 경우) 실제 값을 출력해 확인하고, `_send`의 빈 본문 판정을 그 값에 맞게 고친다.

Run: `flutter analyze` → `No issues found!`

- [ ] **Step 6: 커밋**

```bash
git add app
git commit -m "feat(app): API 클라이언트와 토큰 갱신 인터셉터 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: 모델·Repository·공용 데이터 provider

**Files:**
- Create: `app/lib/data/models/profile.dart`, `drink_log.dart`, `badge.dart`, `summary.dart`
- Create: `app/lib/data/repositories/auth_repository.dart`, `profile_repository.dart`, `summary_repository.dart`, `drink_log_repository.dart`, `badge_repository.dart`, `sub_type_repository.dart`, `account_repository.dart`
- Create: `app/lib/data/data_providers.dart`
- Create: `app/test/support/fakes.dart`
- Test: `app/test/data/repositories_test.dart`, `app/test/data/data_providers_test.dart`

**Interfaces:**
- Consumes: `ApiClient`, `apiClientProvider`, `TokenPair` (Task 3), `SubTypeItem`, `DrinkCategory` (Task 2)
- Produces:
  - `Profile` (nickname, weightKg: double, gender, wakeTime, sleepTime, dailyGoalMl, goalIsManual, notiEnabled, notiStart, notiEnd, notiIntervalMin) + `fromJson`, `copyWith`
  - `ProfileUpdate({nickname, weightKg, wakeTime, sleepTime, dailyGoalMl, goalIsManual, notiEnabled, notiStart, notiEnd, notiIntervalMin})` + `toJson()` (null 필드 제외)
  - `DrinkLog`(id, categoryId, amountMl, effectiveMl, loggedAt: DateTime(UTC), logDate: String, subTypeId?, subTypeLabel?) + `fromJson`
  - `DrinkLogInput`(categoryId, amountMl, loggedAt?, subTypeId?, subTypeLabel?) + `toJson()`
  - `DrinkLogChange`(log, streak, newBadges) + `fromJson`
  - `UserBadge`(id, label, description, conditionType, conditionValue, achieved, achievedAt?, sortOrder) + `fromJson` — Flutter `Badge` 위젯과 이름이 겹쳐 `UserBadge`로 한다
  - `Summary`(date, totalEffectiveMl, dailyGoalMl, streak) + `fromJson`, `double get progress`
  - `SignupInput`(email, password, nickname, weightKg?, marketingConsent) + `toJson()`
  - Repository와 provider: `authRepositoryProvider`/`AuthRepository` (`signup`, `login`, `loginWithGoogle`, `loginWithKakao`, `resendVerification`, `logout`), `profileRepositoryProvider` (`fetch`, `update`), `summaryRepositoryProvider` (`fetch({String? date})`), `drinkLogRepositoryProvider` (`byDate`, `byRange`, `create`, `update`, `delete` → `int` streak), `badgeRepositoryProvider` (`fetch`), `subTypeRepositoryProvider` (`fetch`, `replace`), `accountRepositoryProvider` (`resetData`)
  - `profileProvider` (`AsyncNotifierProvider.autoDispose<ProfileController, Profile>`, `save(ProfileUpdate)`), `badgesProvider` (`FutureProvider.autoDispose<List<UserBadge>>`), `subTypesProvider` (`AsyncNotifierProvider.autoDispose<SubTypesController, Map<String, List<SubTypeItem>>>`, `replace(String categoryId, List<SubTypeItem> items)`)
  - 데이터 provider는 모두 autoDispose다. 로그아웃으로 탭 화면이 사라지면 캐시가 버려져 다음 사용자에게 이전 데이터가 보이지 않는다.
  - 테스트 지원(`test/support/fakes.dart`): `sampleProfile()`, `sampleBadges()`, `FakeAuthRepository`, `FakeProfileRepository`, `FakeDrinkStore` + `FakeSummaryRepository`/`FakeDrinkLogRepository`, `FakeBadgeRepository`, `FakeSubTypeRepository`, `FakeAccountRepository`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/data/repositories_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/data/models/profile.dart';
import 'package:water_tracker/data/repositories/auth_repository.dart';
import 'package:water_tracker/data/repositories/badge_repository.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/shared/subtypes.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

const _logJson = {
  'id': 'log-1',
  'categoryId': 'coffee',
  'amountMl': 355,
  'effectiveMl': 284,
  'loggedAt': '2026-10-06T01:05:00Z',
  'logDate': '2026-10-06',
  'subTypeId': 'latte',
  'subTypeLabel': '라떼',
};

const _badgeJson = {
  'id': 'b-1',
  'label': '이제 마셔야지',
  'description': '처음으로 음료를 기록했을 때 획득',
  'conditionType': 'first_log',
  'conditionValue': 1,
  'achieved': true,
  'achievedAt': '2026-10-06T01:05:00Z',
  'sortOrder': 1,
};

void main() {
  late FakeAdapter adapter;
  late ApiClient api;

  setUp(() {
    adapter = FakeAdapter((_) => const FakeResponse(200));
    api = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: MemoryTokenStorage(),
      onSessionExpired: () {},
      adapter: adapter,
    ));
  });

  test('로그인은 토큰 쌍을 돌려준다', () async {
    adapter.handler = (_) => const FakeResponse(200, {'accessToken': 'a', 'refreshToken': 'r'});

    final tokens = await AuthRepository(api).login('a@test.com', 'password123');

    expect(tokens.accessToken, 'a');
    expect(adapter.requests.single.path, '/api/v1/auth/login');
    expect(adapter.requests.single.data, {'email': 'a@test.com', 'password': 'password123'});
  });

  test('가입 요청 본문에 체중이 없으면 weightKg를 보내지 않는다', () async {
    adapter.handler = (_) => const FakeResponse(201);

    await AuthRepository(api).signup(const SignupInput(
      email: 'a@test.com',
      password: 'password123',
      nickname: '물요정',
      marketingConsent: false,
    ));

    expect(adapter.requests.single.data, {
      'email': 'a@test.com',
      'password': 'password123',
      'nickname': '물요정',
      'marketingConsent': false,
    });
  });

  test('프로필을 읽고 바뀐 필드만 PATCH한다', () async {
    adapter.handler = (_) => const FakeResponse(200, {
          'nickname': '물요정',
          'weightKg': 60,
          'gender': 'male',
          'wakeTime': '07:00',
          'sleepTime': '23:00',
          'dailyGoalMl': 2000,
          'goalIsManual': false,
          'notiEnabled': false,
          'notiStart': '08:00',
          'notiEnd': '22:00',
          'notiIntervalMin': 60,
        });
    final repo = ProfileRepository(api);

    final profile = await repo.fetch();
    await repo.update(const ProfileUpdate(weightKg: 70.5));

    expect(profile.weightKg, 60.0);
    expect(profile.dailyGoalMl, 2000);
    expect(adapter.requests.last.method, 'PATCH');
    expect(adapter.requests.last.data, {'weightKg': 70.5});
  });

  test('요약은 date 파라미터를 넘긴다', () async {
    adapter.handler = (_) => const FakeResponse(200,
        {'date': '2026-10-05', 'totalEffectiveMl': 1240, 'dailyGoalMl': 2000, 'streak': 3});

    final summary = await SummaryRepository(api).fetch(date: '2026-10-05');

    expect(summary.totalEffectiveMl, 1240);
    expect(summary.progress, closeTo(0.62, 0.0001));
    expect(adapter.requests.single.queryParameters, {'date': '2026-10-05'});
  });

  test('기록 생성 응답을 log·streak·newBadges로 읽는다', () async {
    adapter.handler = (_) => const FakeResponse(201, {
          'log': _logJson,
          'streak': 1,
          'newBadges': [_badgeJson],
        });

    final change = await DrinkLogRepository(api).create(DrinkLogInput(
      categoryId: 'coffee',
      amountMl: 355,
      loggedAt: DateTime.utc(2026, 10, 6, 1, 5),
      subTypeId: 'latte',
      subTypeLabel: '라떼',
    ));

    expect(change.log.effectiveMl, 284);
    expect(change.log.loggedAt, DateTime.utc(2026, 10, 6, 1, 5));
    expect(change.streak, 1);
    expect(change.newBadges.single.conditionType, 'first_log');
    expect(adapter.requests.single.data, {
      'categoryId': 'coffee',
      'amountMl': 355,
      'loggedAt': '2026-10-06T01:05:00.000Z',
      'subTypeId': 'latte',
      'subTypeLabel': '라떼',
    });
  });

  test('기간 조회와 삭제', () async {
    adapter.handler = (o) => o.method == 'DELETE'
        ? const FakeResponse(200, {'streak': 0})
        : const FakeResponse(200, [_logJson]);
    final repo = DrinkLogRepository(api);

    final logs = await repo.byRange('2026-09-28', '2026-10-11');
    final streak = await repo.delete('log-1');

    expect(logs.single.subTypeLabel, '라떼');
    expect(adapter.requests.first.queryParameters, {'from': '2026-09-28', 'to': '2026-10-11'});
    expect(adapter.requests.last.path, '/api/v1/drink-logs/log-1');
    expect(streak, 0);
  });

  test('배지 목록을 읽는다', () async {
    adapter.handler = (_) => const FakeResponse(200, [_badgeJson]);

    final badges = await BadgeRepository(api).fetch();

    expect(badges.single.achieved, isTrue);
    expect(badges.single.achievedAt, DateTime.utc(2026, 10, 6, 1, 5));
  });

  test('세부 종류를 읽고 카테고리 목록을 교체한다', () async {
    adapter.handler = (o) => o.method == 'PUT'
        ? const FakeResponse(200, [
            {'id': 'decaf', 'label': '디카프', 'isDefault': false},
          ])
        : const FakeResponse(200, {
            'coffee': [
              {'id': 'americano', 'label': '아메리카노', 'isDefault': true},
            ],
            'tea': <Object>[],
            'drink': <Object>[],
          });
    final repo = SubTypeRepository(api);

    final all = await repo.fetch();
    final saved = await repo.replace('coffee', const [SubTypeItem(id: 'decaf', label: '디카프', isDefault: false)]);

    expect(all['coffee']!.single.label, '아메리카노');
    expect(all['tea'], isEmpty);
    expect(saved.single.id, 'decaf');
    expect(adapter.requests.last.path, '/api/v1/me/sub-types/coffee');
    expect(adapter.requests.last.data, {
      'items': [
        {'id': 'decaf', 'label': '디카프'},
      ],
    });
  });
}
```

`app/test/data/data_providers_test.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/data_providers.dart';
import 'package:water_tracker/data/models/profile.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/shared/subtypes.dart';

import '../support/fakes.dart';

void main() {
  test('프로필 저장은 서버 응답으로 상태를 바꾼다', () async {
    final repo = FakeProfileRepository();
    final container = ProviderContainer.test(overrides: [
      profileRepositoryProvider.overrideWithValue(repo),
    ]);
    final sub = container.listen(profileProvider, (_, __) {});

    await container.read(profileProvider.future);
    await container.read(profileProvider.notifier).save(const ProfileUpdate(nickname: '새닉'));

    expect(sub.read().value!.nickname, '새닉');
    expect(repo.updates.single.nickname, '새닉');
  });

  test('세부 종류 교체는 해당 카테고리만 바꾼다', () async {
    final repo = FakeSubTypeRepository();
    final container = ProviderContainer.test(overrides: [
      subTypeRepositoryProvider.overrideWithValue(repo),
    ]);
    final sub = container.listen(subTypesProvider, (_, __) {});

    await container.read(subTypesProvider.future);
    await container
        .read(subTypesProvider.notifier)
        .replace('coffee', const [SubTypeItem(id: 'decaf', label: '디카프', isDefault: false)]);

    final value = sub.read().value!;
    expect(value['coffee']!.single.id, 'decaf');
    expect(value['tea'], defaultSubTypes['tea']);
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/data`
Expected: FAIL — 컴파일 오류 (`Target of URI doesn't exist`)

- [ ] **Step 3: 모델 구현**

`app/lib/data/models/profile.dart`

```dart
class Profile {
  const Profile({
    required this.nickname,
    required this.weightKg,
    required this.gender,
    required this.wakeTime,
    required this.sleepTime,
    required this.dailyGoalMl,
    required this.goalIsManual,
    required this.notiEnabled,
    required this.notiStart,
    required this.notiEnd,
    required this.notiIntervalMin,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        nickname: json['nickname'] as String,
        weightKg: (json['weightKg'] as num).toDouble(),
        gender: json['gender'] as String,
        wakeTime: json['wakeTime'] as String,
        sleepTime: json['sleepTime'] as String,
        dailyGoalMl: json['dailyGoalMl'] as int,
        goalIsManual: json['goalIsManual'] as bool,
        notiEnabled: json['notiEnabled'] as bool,
        notiStart: json['notiStart'] as String,
        notiEnd: json['notiEnd'] as String,
        notiIntervalMin: json['notiIntervalMin'] as int,
      );

  final String nickname;
  final double weightKg;
  final String gender;
  final String wakeTime;
  final String sleepTime;
  final int dailyGoalMl;
  final bool goalIsManual;
  final bool notiEnabled;
  final String notiStart;
  final String notiEnd;
  final int notiIntervalMin;

  Profile copyWith({
    String? nickname,
    double? weightKg,
    String? wakeTime,
    String? sleepTime,
    int? dailyGoalMl,
    bool? goalIsManual,
    bool? notiEnabled,
    String? notiStart,
    String? notiEnd,
    int? notiIntervalMin,
  }) =>
      Profile(
        nickname: nickname ?? this.nickname,
        weightKg: weightKg ?? this.weightKg,
        gender: gender,
        wakeTime: wakeTime ?? this.wakeTime,
        sleepTime: sleepTime ?? this.sleepTime,
        dailyGoalMl: dailyGoalMl ?? this.dailyGoalMl,
        goalIsManual: goalIsManual ?? this.goalIsManual,
        notiEnabled: notiEnabled ?? this.notiEnabled,
        notiStart: notiStart ?? this.notiStart,
        notiEnd: notiEnd ?? this.notiEnd,
        notiIntervalMin: notiIntervalMin ?? this.notiIntervalMin,
      );
}

class ProfileUpdate {
  const ProfileUpdate({
    this.nickname,
    this.weightKg,
    this.wakeTime,
    this.sleepTime,
    this.dailyGoalMl,
    this.goalIsManual,
    this.notiEnabled,
    this.notiStart,
    this.notiEnd,
    this.notiIntervalMin,
  });

  final String? nickname;
  final double? weightKg;
  final String? wakeTime;
  final String? sleepTime;
  final int? dailyGoalMl;
  final bool? goalIsManual;
  final bool? notiEnabled;
  final String? notiStart;
  final String? notiEnd;
  final int? notiIntervalMin;

  Map<String, dynamic> toJson() => {
        if (nickname != null) 'nickname': nickname,
        if (weightKg != null) 'weightKg': weightKg,
        if (wakeTime != null) 'wakeTime': wakeTime,
        if (sleepTime != null) 'sleepTime': sleepTime,
        if (dailyGoalMl != null) 'dailyGoalMl': dailyGoalMl,
        if (goalIsManual != null) 'goalIsManual': goalIsManual,
        if (notiEnabled != null) 'notiEnabled': notiEnabled,
        if (notiStart != null) 'notiStart': notiStart,
        if (notiEnd != null) 'notiEnd': notiEnd,
        if (notiIntervalMin != null) 'notiIntervalMin': notiIntervalMin,
      };
}
```

`app/lib/data/models/badge.dart`

```dart
class UserBadge {
  const UserBadge({
    required this.id,
    required this.label,
    required this.description,
    required this.conditionType,
    required this.conditionValue,
    required this.achieved,
    required this.achievedAt,
    required this.sortOrder,
  });

  factory UserBadge.fromJson(Map<String, dynamic> json) => UserBadge(
        id: json['id'] as String,
        label: json['label'] as String,
        description: json['description'] as String,
        conditionType: json['conditionType'] as String,
        conditionValue: json['conditionValue'] as int,
        achieved: json['achieved'] as bool,
        achievedAt: json['achievedAt'] == null ? null : DateTime.parse(json['achievedAt'] as String),
        sortOrder: json['sortOrder'] as int,
      );

  final String id;
  final String label;
  final String description;
  final String conditionType;
  final int conditionValue;
  final bool achieved;
  final DateTime? achievedAt;
  final int sortOrder;
}
```

`app/lib/data/models/drink_log.dart`

```dart
import 'badge.dart';

class DrinkLog {
  const DrinkLog({
    required this.id,
    required this.categoryId,
    required this.amountMl,
    required this.effectiveMl,
    required this.loggedAt,
    required this.logDate,
    this.subTypeId,
    this.subTypeLabel,
  });

  factory DrinkLog.fromJson(Map<String, dynamic> json) => DrinkLog(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String,
        amountMl: json['amountMl'] as int,
        effectiveMl: json['effectiveMl'] as int,
        loggedAt: DateTime.parse(json['loggedAt'] as String),
        logDate: json['logDate'] as String,
        subTypeId: json['subTypeId'] as String?,
        subTypeLabel: json['subTypeLabel'] as String?,
      );

  final String id;
  final String categoryId;
  final int amountMl;
  final int effectiveMl;

  /// 서버가 보낸 UTC 시각. 화면에 쓸 때 toLocal()한다.
  final DateTime loggedAt;

  /// 서버가 KST로 계산한 'yyyy-MM-dd'.
  final String logDate;
  final String? subTypeId;
  final String? subTypeLabel;
}

/// 생성·수정 공용. 수정도 전체 필드를 보내며 loggedAt이 null이면 서버가 기존 시각을 유지한다.
class DrinkLogInput {
  const DrinkLogInput({
    required this.categoryId,
    required this.amountMl,
    this.loggedAt,
    this.subTypeId,
    this.subTypeLabel,
  });

  final String categoryId;
  final int amountMl;
  final DateTime? loggedAt;
  final String? subTypeId;
  final String? subTypeLabel;

  Map<String, dynamic> toJson() => {
        'categoryId': categoryId,
        'amountMl': amountMl,
        if (loggedAt != null) 'loggedAt': loggedAt!.toUtc().toIso8601String(),
        'subTypeId': subTypeId,
        'subTypeLabel': subTypeLabel,
      };
}

class DrinkLogChange {
  const DrinkLogChange({required this.log, required this.streak, required this.newBadges});

  factory DrinkLogChange.fromJson(Map<String, dynamic> json) => DrinkLogChange(
        log: DrinkLog.fromJson(json['log'] as Map<String, dynamic>),
        streak: json['streak'] as int,
        newBadges: (json['newBadges'] as List<dynamic>)
            .map((b) => UserBadge.fromJson(b as Map<String, dynamic>))
            .toList(),
      );

  final DrinkLog log;
  final int streak;
  final List<UserBadge> newBadges;
}
```

`app/lib/data/models/summary.dart`

```dart
class Summary {
  const Summary({
    required this.date,
    required this.totalEffectiveMl,
    required this.dailyGoalMl,
    required this.streak,
  });

  factory Summary.fromJson(Map<String, dynamic> json) => Summary(
        date: json['date'] as String,
        totalEffectiveMl: (json['totalEffectiveMl'] as num).toInt(),
        dailyGoalMl: json['dailyGoalMl'] as int,
        streak: json['streak'] as int,
      );

  /// 서버 기준(KST) 날짜 'yyyy-MM-dd'.
  final String date;
  final int totalEffectiveMl;
  final int dailyGoalMl;
  final int streak;

  double get progress => dailyGoalMl <= 0 ? 0 : totalEffectiveMl / dailyGoalMl;
}
```

- [ ] **Step 4: Repository 구현**

`app/lib/data/repositories/auth_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../../core/auth/token_storage.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));

class SignupInput {
  const SignupInput({
    required this.email,
    required this.password,
    required this.nickname,
    required this.marketingConsent,
    this.weightKg,
  });

  final String email;
  final String password;
  final String nickname;
  final double? weightKg;
  final bool marketingConsent;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'nickname': nickname,
        if (weightKg != null) 'weightKg': weightKg,
        'marketingConsent': marketingConsent,
      };
}

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<void> signup(SignupInput input) async {
    await _api.post('/api/v1/auth/signup', body: input.toJson());
  }

  Future<TokenPair> login(String email, String password) async => TokenPair.fromJson(
        await _api.post('/api/v1/auth/login', body: {'email': email, 'password': password})
            as Map<String, dynamic>,
      );

  Future<TokenPair> loginWithGoogle(String idToken) async => TokenPair.fromJson(
        await _api.post('/api/v1/auth/social/google', body: {'idToken': idToken}) as Map<String, dynamic>,
      );

  Future<TokenPair> loginWithKakao(String accessToken) async => TokenPair.fromJson(
        await _api.post('/api/v1/auth/social/kakao', body: {'accessToken': accessToken})
            as Map<String, dynamic>,
      );

  Future<void> resendVerification(String email) async {
    await _api.post('/api/v1/auth/resend-verification', body: {'email': email});
  }

  Future<void> logout(String refreshToken) async {
    await _api.post('/api/v1/auth/logout', body: {'refreshToken': refreshToken});
  }
}
```

`app/lib/data/repositories/profile_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/profile.dart';

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(apiClientProvider)));

class ProfileRepository {
  ProfileRepository(this._api);

  final ApiClient _api;

  Future<Profile> fetch() async =>
      Profile.fromJson(await _api.get('/api/v1/me/profile') as Map<String, dynamic>);

  Future<Profile> update(ProfileUpdate update) async =>
      Profile.fromJson(await _api.patch('/api/v1/me/profile', body: update.toJson()) as Map<String, dynamic>);
}
```

`app/lib/data/repositories/summary_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/summary.dart';

final summaryRepositoryProvider =
    Provider<SummaryRepository>((ref) => SummaryRepository(ref.watch(apiClientProvider)));

class SummaryRepository {
  SummaryRepository(this._api);

  final ApiClient _api;

  /// date를 생략하면 서버가 KST 오늘로 계산한다.
  Future<Summary> fetch({String? date}) async => Summary.fromJson(
        await _api.get('/api/v1/me/summary', query: {if (date != null) 'date': date}) as Map<String, dynamic>,
      );
}
```

`app/lib/data/repositories/drink_log_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/drink_log.dart';

final drinkLogRepositoryProvider =
    Provider<DrinkLogRepository>((ref) => DrinkLogRepository(ref.watch(apiClientProvider)));

class DrinkLogRepository {
  DrinkLogRepository(this._api);

  final ApiClient _api;

  Future<List<DrinkLog>> byDate(String date) async =>
      _logs(await _api.get('/api/v1/drink-logs', query: {'date': date}));

  /// 서버 제한: from~to 최대 62일.
  Future<List<DrinkLog>> byRange(String from, String to) async =>
      _logs(await _api.get('/api/v1/drink-logs', query: {'from': from, 'to': to}));

  Future<DrinkLogChange> create(DrinkLogInput input) async =>
      DrinkLogChange.fromJson(await _api.post('/api/v1/drink-logs', body: input.toJson()) as Map<String, dynamic>);

  Future<DrinkLogChange> update(String id, DrinkLogInput input) async => DrinkLogChange.fromJson(
        await _api.patch('/api/v1/drink-logs/$id', body: input.toJson()) as Map<String, dynamic>,
      );

  Future<int> delete(String id) async =>
      (await _api.delete('/api/v1/drink-logs/$id') as Map<String, dynamic>)['streak'] as int;

  List<DrinkLog> _logs(dynamic data) =>
      (data as List<dynamic>).map((e) => DrinkLog.fromJson(e as Map<String, dynamic>)).toList();
}
```

`app/lib/data/repositories/badge_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/badge.dart';

final badgeRepositoryProvider = Provider<BadgeRepository>((ref) => BadgeRepository(ref.watch(apiClientProvider)));

class BadgeRepository {
  BadgeRepository(this._api);

  final ApiClient _api;

  Future<List<UserBadge>> fetch() async => (await _api.get('/api/v1/me/badges') as List<dynamic>)
      .map((e) => UserBadge.fromJson(e as Map<String, dynamic>))
      .toList();
}
```

`app/lib/data/repositories/sub_type_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../../shared/subtypes.dart';

final subTypeRepositoryProvider =
    Provider<SubTypeRepository>((ref) => SubTypeRepository(ref.watch(apiClientProvider)));

class SubTypeRepository {
  SubTypeRepository(this._api);

  final ApiClient _api;

  /// 키는 coffee·tea·drink. 사용자가 비운 카테고리는 빈 목록으로 온다.
  Future<Map<String, List<SubTypeItem>>> fetch() async {
    final data = await _api.get('/api/v1/me/sub-types') as Map<String, dynamic>;
    return data.map((key, value) => MapEntry(key, _items(value)));
  }

  Future<List<SubTypeItem>> replace(String categoryId, List<SubTypeItem> items) async => _items(
        await _api.put('/api/v1/me/sub-types/$categoryId', body: {
          'items': items.map((i) => i.toJson()).toList(),
        }),
      );

  List<SubTypeItem> _items(dynamic data) =>
      (data as List<dynamic>).map((e) => SubTypeItem.fromJson(e as Map<String, dynamic>)).toList();
}
```

`app/lib/data/repositories/account_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';

final accountRepositoryProvider =
    Provider<AccountRepository>((ref) => AccountRepository(ref.watch(apiClientProvider)));

class AccountRepository {
  AccountRepository(this._api);

  final ApiClient _api;

  /// 기록 전체 삭제 + 배지 미달성 초기화. 프로필·세부 종류는 유지된다.
  Future<void> resetData() async {
    await _api.post('/api/v1/me/reset-data');
  }
}
```

`app/lib/data/data_providers.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/subtypes.dart';
import 'models/badge.dart';
import 'models/profile.dart';
import 'repositories/badge_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/sub_type_repository.dart';

final profileProvider = AsyncNotifierProvider.autoDispose<ProfileController, Profile>(ProfileController.new);

class ProfileController extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() => ref.watch(profileRepositoryProvider).fetch();

  Future<void> save(ProfileUpdate update) async {
    final saved = await ref.read(profileRepositoryProvider).update(update);
    state = AsyncData(saved);
  }
}

final badgesProvider =
    FutureProvider.autoDispose<List<UserBadge>>((ref) => ref.watch(badgeRepositoryProvider).fetch());

final subTypesProvider =
    AsyncNotifierProvider.autoDispose<SubTypesController, Map<String, List<SubTypeItem>>>(SubTypesController.new);

class SubTypesController extends AsyncNotifier<Map<String, List<SubTypeItem>>> {
  @override
  Future<Map<String, List<SubTypeItem>>> build() => ref.watch(subTypeRepositoryProvider).fetch();

  Future<void> replace(String categoryId, List<SubTypeItem> items) async {
    final saved = await ref.read(subTypeRepositoryProvider).replace(categoryId, items);
    state = AsyncData({...?state.value, categoryId: saved});
  }
}
```

`AsyncNotifierProvider.autoDispose`에 Notifier 클래스 기반 선언이 컴파일되지 않으면(Riverpod 3.4 시그니처 차이) `AsyncNotifierProvider.autoDispose<ProfileController, Profile>(ProfileController.new)` 형태를 Riverpod 3.4 문서(`riverpod-3.4.3/lib/src/providers/async_notifier/orphan.dart`)의 autoDispose 선언법에 맞게 고치고 보고서에 기록한다.

- [ ] **Step 5: 테스트 지원 fake 작성**

`app/test/support/fakes.dart`

```dart
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/core/auth/token_storage.dart';
import 'package:water_tracker/data/models/badge.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/data/models/profile.dart';
import 'package:water_tracker/data/models/summary.dart';
import 'package:water_tracker/data/repositories/account_repository.dart';
import 'package:water_tracker/data/repositories/auth_repository.dart';
import 'package:water_tracker/data/repositories/badge_repository.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/shared/categories.dart';
import 'package:water_tracker/shared/subtypes.dart';

Profile sampleProfile() => const Profile(
      nickname: '물요정',
      weightKg: 60,
      gender: 'male',
      wakeTime: '07:00',
      sleepTime: '23:00',
      dailyGoalMl: 2000,
      goalIsManual: false,
      notiEnabled: false,
      notiStart: '08:00',
      notiEnd: '22:00',
      notiIntervalMin: 60,
    );

UserBadge sampleBadge(String conditionType, int value, String label, {bool achieved = false, int order = 1}) =>
    UserBadge(
      id: 'badge-$conditionType-$value',
      label: label,
      description: '$label 설명',
      conditionType: conditionType,
      conditionValue: value,
      achieved: achieved,
      achievedAt: achieved ? DateTime.utc(2026, 10, 6) : null,
      sortOrder: order,
    );

List<UserBadge> sampleBadges({int achievedCount = 0}) {
  final specs = [
    ('first_log', 1, '이제 마셔야지'),
    ('daily_goal', 1, '오늘도 마셔야지'),
    ('streak', 5, '계속 마셔야지'),
    ('total_days', 10, '자주 마셔야지'),
    ('streak', 30, '꾸준히 마셔야지'),
    ('total_days', 30, '늘 마셔야지'),
  ];
  return [
    for (var i = 0; i < specs.length; i++)
      sampleBadge(specs[i].$1, specs[i].$2, specs[i].$3, achieved: i < achievedCount, order: i + 1),
  ];
}

class FakeAuthRepository implements AuthRepository {
  final calls = <String>[];
  Object? loginError;
  Object? signupError;
  SignupInput? lastSignup;
  TokenPair result = const TokenPair(accessToken: 'access-1', refreshToken: 'refresh-1');

  @override
  Future<void> signup(SignupInput input) async {
    calls.add('signup:${input.email}');
    lastSignup = input;
    if (signupError != null) throw signupError!;
  }

  @override
  Future<TokenPair> login(String email, String password) async {
    calls.add('login:$email');
    if (loginError != null) throw loginError!;
    return result;
  }

  @override
  Future<TokenPair> loginWithGoogle(String idToken) async {
    calls.add('google:$idToken');
    if (loginError != null) throw loginError!;
    return result;
  }

  @override
  Future<TokenPair> loginWithKakao(String accessToken) async {
    calls.add('kakao:$accessToken');
    if (loginError != null) throw loginError!;
    return result;
  }

  @override
  Future<void> resendVerification(String email) async => calls.add('resend:$email');

  @override
  Future<void> logout(String refreshToken) async => calls.add('logout:$refreshToken');
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([Profile? profile]) : profile = profile ?? sampleProfile();

  Profile profile;
  final updates = <ProfileUpdate>[];
  Object? error;

  @override
  Future<Profile> fetch() async {
    if (error != null) throw error!;
    return profile;
  }

  @override
  Future<Profile> update(ProfileUpdate update) async {
    updates.add(update);
    profile = profile.copyWith(
      nickname: update.nickname,
      weightKg: update.weightKg,
      wakeTime: update.wakeTime,
      sleepTime: update.sleepTime,
      dailyGoalMl: update.dailyGoalMl ??
          (update.weightKg != null && !(update.goalIsManual ?? profile.goalIsManual)
              ? (update.weightKg! * 33).round()
              : null),
      goalIsManual: update.goalIsManual,
      notiEnabled: update.notiEnabled,
      notiStart: update.notiStart,
      notiEnd: update.notiEnd,
      notiIntervalMin: update.notiIntervalMin,
    );
    return profile;
  }
}

/// 요약·기록 fake가 함께 쓰는 서버 상태. today는 서버 기준(KST) 날짜다.
class FakeDrinkStore {
  String today = '2026-10-06';
  int goal = 2000;
  int streak = 0;
  final logs = <DrinkLog>[];
  List<UserBadge> nextNewBadges = const [];
  Object? error;
  var _seq = 0;

  int totalOn(String date) =>
      logs.where((l) => l.logDate == date).fold(0, (sum, l) => sum + l.effectiveMl);

  DrinkLog addLog({
    required String categoryId,
    required int amountMl,
    String? logDate,
    DateTime? loggedAt,
    String? subTypeId,
    String? subTypeLabel,
  }) {
    final log = DrinkLog(
      id: 'log-${_seq++}',
      categoryId: categoryId,
      amountMl: amountMl,
      effectiveMl: (amountMl * DrinkCategory.byId(categoryId).factor).round(),
      loggedAt: (loggedAt ?? DateTime.utc(2026, 10, 6, 3)).toUtc(),
      logDate: logDate ?? today,
      subTypeId: subTypeId,
      subTypeLabel: subTypeLabel,
    );
    logs.add(log);
    return log;
  }
}

class FakeSummaryRepository implements SummaryRepository {
  FakeSummaryRepository(this.store);

  final FakeDrinkStore store;

  @override
  Future<Summary> fetch({String? date}) async {
    if (store.error != null) throw store.error!;
    final target = date ?? store.today;
    return Summary(
      date: target,
      totalEffectiveMl: store.totalOn(target),
      dailyGoalMl: store.goal,
      streak: store.streak,
    );
  }
}

class FakeDrinkLogRepository implements DrinkLogRepository {
  FakeDrinkLogRepository(this.store);

  final FakeDrinkStore store;
  final inputs = <DrinkLogInput>[];

  @override
  Future<List<DrinkLog>> byDate(String date) async =>
      store.logs.where((l) => l.logDate == date).toList()..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));

  @override
  Future<List<DrinkLog>> byRange(String from, String to) async {
    if (store.error != null) throw store.error!;
    return store.logs
        .where((l) => l.logDate.compareTo(from) >= 0 && l.logDate.compareTo(to) <= 0)
        .toList()
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
  }

  @override
  Future<DrinkLogChange> create(DrinkLogInput input) async {
    if (store.error != null) throw store.error!;
    inputs.add(input);
    final log = store.addLog(
      categoryId: input.categoryId,
      amountMl: input.amountMl,
      loggedAt: input.loggedAt,
      subTypeId: input.subTypeId,
      subTypeLabel: input.subTypeLabel,
    );
    return _change(log);
  }

  @override
  Future<DrinkLogChange> update(String id, DrinkLogInput input) async {
    inputs.add(input);
    final index = store.logs.indexWhere((l) => l.id == id);
    if (index < 0) throw const ApiException(statusCode: 404, code: 'NOT_FOUND', message: '');
    final old = store.logs.removeAt(index);
    final log = store.addLog(
      categoryId: input.categoryId,
      amountMl: input.amountMl,
      logDate: old.logDate,
      loggedAt: input.loggedAt ?? old.loggedAt,
      subTypeId: input.subTypeId,
      subTypeLabel: input.subTypeLabel,
    );
    return _change(log);
  }

  @override
  Future<int> delete(String id) async {
    store.logs.removeWhere((l) => l.id == id);
    return store.streak;
  }

  DrinkLogChange _change(DrinkLog log) {
    final badges = store.nextNewBadges;
    store.nextNewBadges = const [];
    return DrinkLogChange(log: log, streak: store.streak, newBadges: badges);
  }
}

class FakeBadgeRepository implements BadgeRepository {
  FakeBadgeRepository([List<UserBadge>? badges]) : badges = badges ?? sampleBadges();

  List<UserBadge> badges;

  @override
  Future<List<UserBadge>> fetch() async => badges;
}

class FakeSubTypeRepository implements SubTypeRepository {
  final data = <String, List<SubTypeItem>>{
    for (final entry in defaultSubTypes.entries) entry.key: List.of(entry.value),
  };

  @override
  Future<Map<String, List<SubTypeItem>>> fetch() async => {
        for (final entry in data.entries) entry.key: List.of(entry.value),
      };

  @override
  Future<List<SubTypeItem>> replace(String categoryId, List<SubTypeItem> items) async {
    data[categoryId] = [
      for (final item in items)
        SubTypeItem(
          id: item.id,
          label: item.label,
          isDefault: defaultSubTypes[categoryId]!.any((d) => d.id == item.id),
        ),
    ];
    return List.of(data[categoryId]!);
  }
}

class FakeAccountRepository implements AccountRepository {
  int resetCalls = 0;

  @override
  Future<void> resetData() async => resetCalls++;
}
```

- [ ] **Step 6: 통과 확인**

Run: `flutter test test/data`
Expected: PASS (repositories 8, data_providers 2)

Run: `flutter analyze` → `No issues found!`

- [ ] **Step 7: 커밋**

```bash
git add app
git commit -m "feat(app): API 모델·Repository·공용 데이터 provider 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: 인증 상태·라우터·이메일 로그인/가입 화면·탭 셸

**Files:**
- Create: `app/lib/features/auth/auth_controller.dart`, `app/lib/features/auth/validators.dart`
- Create: `app/lib/features/auth/screens/splash_screen.dart`, `login_screen.dart`, `signup_screen.dart`, `verify_pending_screen.dart`
- Create: `app/lib/core/router.dart`, `app/lib/features/shell/app_shell.dart`
- Create (임시 화면, Task 9·11·12에서 교체): `app/lib/features/home/home_screen.dart`, `app/lib/features/report/report_screen.dart`, `app/lib/features/my/my_screen.dart`
- Modify: `app/lib/app.dart` (MaterialApp.router)
- Create: `app/test/support/test_app.dart`
- Modify: `app/test/app_test.dart`
- Test: `app/test/core/router_test.dart`, `app/test/features/auth/auth_flow_test.dart`

**Interfaces:**
- Consumes: `tokenStorageProvider`, `sessionExpiredProvider` (Task 3), `authRepositoryProvider`, `SignupInput` (Task 4), `errorMessageOf`, `ApiException`, `AppException` (Task 3), `passwordStrength`, `passwordStrengthLabels` (Task 2)
- Produces:
  - `enum AuthStatus { unknown, authenticated, unauthenticated }`
  - `authControllerProvider` (`NotifierProvider<AuthController, AuthStatus>`): `login(String email, String password)`, `signup(SignupInput)`, `resendVerification(String email)`, `logout()`
  - `sessionNoticeProvider` (`NotifierProvider<SessionNotice, bool>`): `show()`, `consume()`
  - `bool isValidEmail(String)`, `String? nicknameError(String)`, `const maxNicknameLength = 12`
  - `String? redirectFor(AuthStatus status, String location)`, `routerProvider` (`Provider<GoRouter>`)
  - 라우트: `/splash`, `/login`, `/signup`, `/verify-pending`(extra: 이메일 String), 탭 `/`, `/report`, `/my`
  - `AppShell(navigationShell)`
  - 위젯 Key: `login-email`, `login-password`, `login-submit`, `signup-email`, `signup-password`, `signup-password-confirm`, `signup-nickname`, `signup-weight`, `signup-terms`, `signup-marketing`, `signup-submit`, `verify-resend`
  - 테스트 지원: `TestBackend`(storage, auth, profile, drinks(FakeDrinkStore), summary, drinkLogs, badges, subTypes, account + `overrides`), `Future<void> pumpTestApp(WidgetTester, TestBackend)`

- [ ] **Step 1: 테스트 지원 작성**

`app/test/support/test_app.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/app.dart';
import 'package:water_tracker/core/api/api_providers.dart';
import 'package:water_tracker/core/auth/token_storage.dart';
import 'package:water_tracker/data/repositories/account_repository.dart';
import 'package:water_tracker/data/repositories/auth_repository.dart';
import 'package:water_tracker/data/repositories/badge_repository.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/main.dart' show noRetry;

import 'fakes.dart';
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
  final badges = FakeBadgeRepository();
  final subTypes = FakeSubTypeRepository();
  final account = FakeAccountRepository();

  List<Override> get overrides => [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profile),
        summaryRepositoryProvider.overrideWithValue(summary),
        drinkLogRepositoryProvider.overrideWithValue(drinkLogs),
        badgeRepositoryProvider.overrideWithValue(badges),
        subTypeRepositoryProvider.overrideWithValue(subTypes),
        accountRepositoryProvider.overrideWithValue(account),
      ];
}

Future<void> pumpTestApp(WidgetTester tester, TestBackend backend) async {
  await tester.pumpWidget(ProviderScope(
    retry: noRetry,
    overrides: backend.overrides,
    child: const WaterTrackerApp(),
  ));
  await tester.pumpAndSettle();
}
```

- [ ] **Step 2: 실패하는 테스트 작성**

`app/test/core/router_test.dart`

```dart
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
}
```

`app/test/features/auth/auth_flow_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/app.dart';
import 'package:water_tracker/core/api/api_providers.dart';
import 'package:water_tracker/core/api/app_exception.dart';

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
}
```

`app/test/app_test.dart` (전체 교체)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/theme.dart';

import 'support/test_app.dart';

void main() {
  testWidgets('앱이 웹 주 색 테마로 뜬다', (tester) async {
    await pumpTestApp(tester, TestBackend());

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.colorScheme.primary, AppColors.accent);
    expect(app.theme!.useMaterial3, isTrue);
    expect(app.title, '마셔야지');
  });
}
```

- [ ] **Step 3: 실패 확인**

Run: `flutter test test/core/router_test.dart test/features/auth/auth_flow_test.dart test/app_test.dart`
Expected: FAIL — 컴파일 오류 (`Target of URI doesn't exist: 'package:water_tracker/core/router.dart'`)

- [ ] **Step 4: 인증 컨트롤러·검증 구현**

`app/lib/features/auth/validators.dart`

```dart
final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// 웹 SignupForm EMAIL_RE와 같은 규칙.
bool isValidEmail(String value) => _emailPattern.hasMatch(value.trim());

/// 서버 profiles.nickname 제약과 같다 (trim 후 1~12자).
const maxNicknameLength = 12;

String? nicknameError(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.length > maxNicknameLength) return '닉네임을 1~$maxNicknameLength자로 입력해 주세요.';
  return null;
}
```

`app/lib/features/auth/auth_controller.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_providers.dart';
import '../../core/api/app_exception.dart';
import '../../core/auth/token_storage.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

final authControllerProvider = NotifierProvider<AuthController, AuthStatus>(AuthController.new);

/// 세션 만료로 로그인 화면에 왔을 때 한 번 안내하기 위한 표시.
final sessionNoticeProvider = NotifierProvider<SessionNotice, bool>(SessionNotice.new);

class SessionNotice extends Notifier<bool> {
  @override
  bool build() => false;

  void show() => state = true;

  void consume() => state = false;
}

class AuthController extends Notifier<AuthStatus> {
  @override
  AuthStatus build() {
    ref.listen(sessionExpiredProvider, (_, __) {
      ref.read(sessionNoticeProvider.notifier).show();
      state = AuthStatus.unauthenticated;
    });
    _restore();
    return AuthStatus.unknown;
  }

  TokenStorage get _storage => ref.read(tokenStorageProvider);
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _restore() async {
    final tokens = await _storage.read();
    state = tokens == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
  }

  Future<void> login(String email, String password) async {
    await signedIn(await _repo.login(email, password));
  }

  Future<void> signup(SignupInput input) => _repo.signup(input);

  Future<void> resendVerification(String email) => _repo.resendVerification(email);

  Future<void> signedIn(TokenPair tokens) async {
    await _storage.save(tokens);
    state = AuthStatus.authenticated;
  }

  /// 서버 로그아웃이 실패해도(네트워크 등) 기기에서는 로그아웃한다.
  Future<void> logout() async {
    final tokens = await _storage.read();
    if (tokens != null) {
      try {
        await _repo.logout(tokens.refreshToken);
      } on AppException {
        // 서버 refresh 토큰은 14일 뒤 만료되므로 무시한다
      }
    }
    await _storage.clear();
    state = AuthStatus.unauthenticated;
  }
}
```

- [ ] **Step 5: 라우터·셸·임시 탭 화면 구현**

`app/lib/core/router.dart`

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_controller.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/signup_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/verify_pending_screen.dart';
import '../features/home/home_screen.dart';
import '../features/my/my_screen.dart';
import '../features/report/report_screen.dart';
import '../features/shell/app_shell.dart';

const _publicPaths = {'/login', '/signup', '/verify-pending'};

String? redirectFor(AuthStatus status, String location) {
  switch (status) {
    case AuthStatus.unknown:
      return location == '/splash' ? null : '/splash';
    case AuthStatus.unauthenticated:
      return _publicPaths.contains(location) ? null : '/login';
    case AuthStatus.authenticated:
      return location == '/splash' || _publicPaths.contains(location) ? '/' : null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final status = ValueNotifier<AuthStatus>(ref.read(authControllerProvider));
  ref.listen(authControllerProvider, (_, next) => status.value = next);
  ref.onDispose(status.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: status,
    redirect: (context, state) => redirectFor(status.value, state.matchedLocation),
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(
        path: '/verify-pending',
        builder: (_, state) => VerifyPendingScreen(email: state.extra as String?),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/report', builder: (_, __) => const ReportScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/my', builder: (_, __) => const MyScreen())]),
        ],
      ),
    ],
  );
});
```

`app/lib/features/shell/app_shell.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) =>
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '홈'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: '리포트'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: '내 정보'),
        ],
      ),
    );
  }
}
```

`app/lib/features/home/home_screen.dart` (Task 9에서 교체)

```dart
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('홈')));
}
```

`app/lib/features/report/report_screen.dart` (Task 11에서 교체)

```dart
import 'package:flutter/material.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('리포트')));
}
```

`app/lib/features/my/my_screen.dart` (Task 12에서 교체)

```dart
import 'package:flutter/material.dart';

class MyScreen extends StatelessWidget {
  const MyScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('내 정보')));
}
```

`app/lib/app.dart` (전체 교체)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';

class WaterTrackerApp extends ConsumerWidget {
  const WaterTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: '마셔야지',
      theme: buildAppTheme(),
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
```

- [ ] **Step 6: 인증 화면 구현**

`app/lib/features/auth/screens/splash_screen.dart`

```dart
import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
```

`app/lib/features/auth/screens/login_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../core/theme.dart';
import '../auth_controller.dart';
import '../validators.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSessionNotice());
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showSessionNotice() {
    if (!mounted || !ref.read(sessionNoticeProvider)) return;
    ref.read(sessionNoticeProvider.notifier).consume();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('다시 로그인해 주세요.')));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() => _submitting = true);
    try {
      await ref.read(authControllerProvider.notifier).login(email, _password.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'EMAIL_NOT_VERIFIED') {
        context.go('/verify-pending', extra: email);
        return;
      }
      _showError(e);
    } on AppException catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(Object error) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(error))));

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('마셔야지',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium?.copyWith(color: AppColors.accent, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('오늘도 물 한 잔 기록해요', textAlign: TextAlign.center, style: textTheme.bodyMedium),
                  const SizedBox(height: 32),
                  TextFormField(
                    key: const Key('login-email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: '이메일'),
                    validator: (v) => isValidEmail(v ?? '') ? null : '이메일 형식이 올바르지 않아요.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('login-password'),
                    controller: _password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(labelText: '비밀번호'),
                    validator: (v) => (v == null || v.isEmpty) ? '비밀번호를 입력해 주세요.' : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('login-submit'),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('로그인'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go('/signup'),
                    child: const Text('아직 계정이 없어요? 회원가입'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

`app/lib/features/auth/screens/signup_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../data/repositories/auth_repository.dart';
import '../auth_controller.dart';
import '../password_strength.dart';
import '../validators.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _nickname = TextEditingController();
  final _weight = TextEditingController();
  bool _terms = false;
  bool _marketing = false;
  bool _termsError = false;
  bool _submitting = false;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    for (final c in [_email, _password, _confirm, _nickname, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _weightError(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final weight = double.tryParse(text);
    if (weight == null || weight <= 0 || weight > 500) return '몸무게는 0보다 크고 500 이하로 입력해 주세요.';
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = const {};
      _termsError = !_terms;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || !_terms) return;

    final email = _email.text.trim();
    final weightText = _weight.text.trim();
    setState(() => _submitting = true);
    try {
      await ref.read(authControllerProvider.notifier).signup(SignupInput(
            email: email,
            password: _password.text,
            nickname: _nickname.text.trim(),
            weightKg: weightText.isEmpty ? null : double.parse(weightText),
            marketingConsent: _marketing,
          ));
      if (mounted) context.go('/verify-pending', extra: email);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverErrors = e.fieldErrors);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = passwordStrength(_password.text);
    return Scaffold(
      appBar: AppBar(
        title: const Text('회원가입'),
        leading: BackButton(onPressed: () => context.go('/login')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('signup-email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: '이메일'),
                  forceErrorText: _serverErrors['email'],
                  validator: (v) => isValidEmail(v ?? '') ? null : '이메일 형식이 올바르지 않아요.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-password'),
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '비밀번호'),
                  forceErrorText: _serverErrors['password'],
                  onChanged: (_) => setState(() {}),
                  validator: (v) => (v ?? '').length >= 8 ? null : '비밀번호는 8자 이상이어야 해요.',
                ),
                if (strength > 0) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: strength / 3),
                  const SizedBox(height: 4),
                  Text(passwordStrengthLabels[strength]!, style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-password-confirm'),
                  controller: _confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '비밀번호 확인'),
                  validator: (v) => v == _password.text ? null : '비밀번호가 일치하지 않아요.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-nickname'),
                  controller: _nickname,
                  decoration: const InputDecoration(labelText: '닉네임'),
                  forceErrorText: _serverErrors['nickname'],
                  validator: (v) => nicknameError(v ?? ''),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-weight'),
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '몸무게 (선택)',
                    suffixText: 'kg',
                    helperText: '입력하면 하루 목표를 체중 × 33ml로 계산해요',
                  ),
                  forceErrorText: _serverErrors['weightKg'],
                  validator: _weightError,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  key: const Key('signup-terms'),
                  value: _terms,
                  onChanged: (v) => setState(() {
                    _terms = v ?? false;
                    if (_terms) _termsError = false;
                  }),
                  title: const Text('[필수] 이용약관 및 개인정보 처리방침 동의'),
                  subtitle: _termsError
                      ? Text('이용약관에 동의해 주세요.',
                          style: TextStyle(color: Theme.of(context).colorScheme.error))
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  key: const Key('signup-marketing'),
                  value: _marketing,
                  onChanged: (v) => setState(() => _marketing = v ?? false),
                  title: const Text('[선택] 마케팅 정보 수신 동의'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('signup-submit'),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('가입하기'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

`app/lib/features/auth/screens/verify_pending_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../core/theme.dart';
import '../auth_controller.dart';

class VerifyPendingScreen extends ConsumerStatefulWidget {
  const VerifyPendingScreen({super.key, required this.email});

  final String? email;

  @override
  ConsumerState<VerifyPendingScreen> createState() => _VerifyPendingScreenState();
}

class _VerifyPendingScreenState extends ConsumerState<VerifyPendingScreen> {
  bool _sending = false;

  Future<void> _resend() async {
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authControllerProvider.notifier).resendVerification(widget.email!);
      messenger.showSnackBar(const SnackBar(content: Text('인증 메일을 다시 보냈어요.')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = widget.email;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 64, color: AppColors.accent),
                const SizedBox(height: 16),
                Text('메일함을 확인해 주세요', textAlign: TextAlign.center, style: textTheme.titleLarge),
                const SizedBox(height: 16),
                if (email != null) ...[
                  Text(email, textAlign: TextAlign.center, style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text('위 주소로 인증 링크를 보냈어요.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                ],
                const Text(
                  '메일함에서 링크를 누르면 가입이 완료됩니다. 메일이 보이지 않으면 스팸함도 확인해 주세요.\n'
                  '인증을 마친 뒤 앱으로 돌아와 로그인해 주세요.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  key: const Key('verify-resend'),
                  onPressed: email == null || _sending ? null : _resend,
                  child: const Text('인증 메일 다시 보내기'),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: () => context.go('/login'), child: const Text('로그인하러 가기')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: 통과 확인**

Run: `flutter test test/core/router_test.dart test/features/auth/auth_flow_test.dart test/app_test.dart`
Expected: PASS

Run: `flutter test` (전체) → PASS, `flutter analyze` → `No issues found!`

`TextFormField.forceErrorText`가 없다는 컴파일 오류가 나면(Flutter 버전 차이) `InputDecoration(errorText: _serverErrors['email'])`로 바꾸고 보고서에 기록한다.

- [ ] **Step 8: 커밋**

```bash
git add app
git commit -m "feat(app): 인증 상태·라우터·이메일 로그인과 가입 화면 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Google·Kakao 소셜 로그인

플랫폼 SDK 호출은 `SocialAuthClient` 뒤에 두고 위젯 테스트는 가짜 구현으로 돌린다. 실제 로그인은 Task 14 README 체크리스트로 수동 확인한다.

**Files:**
- Create: `app/lib/features/auth/social_auth_client.dart`, `app/lib/features/auth/widgets/social_login_buttons.dart`
- Modify: `app/lib/features/auth/auth_controller.dart`, `login_screen.dart`, `signup_screen.dart`, `app/lib/main.dart`
- Modify: `app/android/app/build.gradle.kts`, `app/android/app/src/main/AndroidManifest.xml`, `app/.gitignore`
- Create: `app/android/secrets.properties.example`
- Modify: `app/test/support/test_app.dart`
- Test: `app/test/features/auth/social_login_test.dart`

**Interfaces:**
- Consumes: `AppConfig.googleServerClientId`, `AppConfig.kakaoNativeAppKey` (Task 1), `AuthController.signedIn(TokenPair)`, `authRepositoryProvider` (Task 4·5)
- Produces:
  - `abstract interface class SocialAuthClient { Future<String?> googleIdToken(); Future<String?> kakaoAccessToken(); }` — 사용자가 취소하면 null
  - `socialAuthClientProvider`, `PlatformSocialAuthClient`
  - `AuthController.loginWithGoogle(): Future<bool>`, `loginWithKakao(): Future<bool>` — 취소 시 false
  - `SocialLoginButtons` 위젯 (Key: `login-google`, `login-kakao`)
  - 테스트: `FakeSocialAuthClient`(googleToken, kakaoToken, error), `TestBackend.social`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/support/test_app.dart` 수정 — import 추가, `TestBackend`에 필드와 override 추가, 파일 끝에 fake 추가:

```dart
import 'package:water_tracker/features/auth/social_auth_client.dart';
```

```dart
  final social = FakeSocialAuthClient();
```

`overrides` 목록 끝에:

```dart
        socialAuthClientProvider.overrideWithValue(social),
```

파일 끝:

```dart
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
```

`app/test/features/auth/social_login_test.dart`

```dart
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
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/auth/social_login_test.dart`
Expected: FAIL — 컴파일 오류 (`Target of URI doesn't exist: 'package:water_tracker/features/auth/social_auth_client.dart'`)

- [ ] **Step 3: 구현**

`app/lib/features/auth/social_auth_client.dart`

```dart
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import '../../core/config.dart';

abstract interface class SocialAuthClient {
  /// 서버 검증용 Google ID 토큰. 사용자가 취소하면 null.
  Future<String?> googleIdToken();

  /// 서버 검증용 Kakao 액세스 토큰. 사용자가 취소하면 null.
  Future<String?> kakaoAccessToken();
}

final socialAuthClientProvider = Provider<SocialAuthClient>((ref) => PlatformSocialAuthClient());

class PlatformSocialAuthClient implements SocialAuthClient {
  bool _googleInitialized = false;

  @override
  Future<String?> googleIdToken() async {
    final signIn = GoogleSignIn.instance;
    if (!_googleInitialized) {
      // ID 토큰의 aud가 웹 클라이언트 ID가 되어야 서버 GOOGLE_CLIENT_IDS 검증을 통과한다
      await signIn.initialize(
        serverClientId: AppConfig.googleServerClientId.isEmpty ? null : AppConfig.googleServerClientId,
      );
      _googleInitialized = true;
    }
    try {
      final account = await signIn.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<String?> kakaoAccessToken() async {
    try {
      if (await isKakaoTalkInstalled()) {
        try {
          return (await UserApi.instance.loginWithKakaoTalk()).accessToken;
        } on PlatformException catch (e) {
          if (_isCanceled(e)) return null;
          // 카카오톡이 설치돼 있어도 로그인돼 있지 않으면 실패한다. 카카오 계정 로그인으로 넘어간다.
        }
      }
      return (await UserApi.instance.loginWithKakaoAccount()).accessToken;
    } on PlatformException catch (e) {
      if (_isCanceled(e)) return null;
      rethrow;
    }
  }

  bool _isCanceled(PlatformException e) => e.code.toUpperCase().contains('CANCEL');
}
```

`app/lib/features/auth/auth_controller.dart` — import 추가 후 클래스에 메서드 추가:

```dart
import 'social_auth_client.dart';
```

```dart
  /// 사용자가 취소하면 false.
  Future<bool> loginWithGoogle() async {
    final idToken = await ref.read(socialAuthClientProvider).googleIdToken();
    if (idToken == null) return false;
    await signedIn(await _repo.loginWithGoogle(idToken));
    return true;
  }

  Future<bool> loginWithKakao() async {
    final accessToken = await ref.read(socialAuthClientProvider).kakaoAccessToken();
    if (accessToken == null) return false;
    await signedIn(await _repo.loginWithKakao(accessToken));
    return true;
  }
```

`app/lib/features/auth/widgets/social_login_buttons.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../auth_controller.dart';

class SocialLoginButtons extends ConsumerStatefulWidget {
  const SocialLoginButtons({super.key});

  @override
  ConsumerState<SocialLoginButtons> createState() => _SocialLoginButtonsState();
}

class _SocialLoginButtonsState extends ConsumerState<SocialLoginButtons> {
  bool _busy = false;

  Future<void> _run(Future<bool> Function(AuthController controller) login) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await login(ref.read(authControllerProvider.notifier));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } catch (_) {
      // SDK 내부 오류는 원인을 사용자에게 보여줄 수 없어 일반 문구로 알린다
      messenger.showSnackBar(const SnackBar(content: Text('소셜 로그인에 실패했어요. 잠시 후 다시 시도해 주세요.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(children: [
          Expanded(child: Divider()),
          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('또는')),
          Expanded(child: Divider()),
        ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('login-google'),
          onPressed: _busy ? null : () => _run((c) => c.loginWithGoogle()),
          icon: const Icon(Icons.g_mobiledata, size: 28),
          label: const Text('Google로 계속하기'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('login-kakao'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFFEE500),
            foregroundColor: const Color(0xFF191919),
          ),
          onPressed: _busy ? null : () => _run((c) => c.loginWithKakao()),
          icon: const Icon(Icons.chat_bubble),
          label: const Text('카카오로 계속하기'),
        ),
      ],
    );
  }
}
```

`login_screen.dart` — import `../widgets/social_login_buttons.dart` 추가, 회원가입 `TextButton` 바로 앞에 삽입:

```dart
                  const SizedBox(height: 20),
                  const SocialLoginButtons(),
                  const SizedBox(height: 8),
```

`signup_screen.dart` — import `../widgets/social_login_buttons.dart` 추가, `가입하기` 버튼 다음(Column children 끝)에 추가:

```dart
                const SizedBox(height: 20),
                const SocialLoginButtons(),
```

`app/lib/main.dart` (전체 교체)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import 'app.dart';
import 'core/config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.kakaoNativeAppKey.isNotEmpty) {
    await KakaoSdk.init(nativeAppKey: AppConfig.kakaoNativeAppKey);
  }
  runApp(const ProviderScope(retry: noRetry, child: WaterTrackerApp()));
}

/// 실패 화면의 "다시 시도"로 사용자가 직접 재요청한다. Riverpod 3 기본 자동 재시도는 끈다.
Duration? noRetry(int retryCount, Object error) => null;
```

`KakaoSdk`·`isKakaoTalkInstalled`가 `kakao_flutter_sdk_user.dart`에서 export되지 않아 컴파일 오류가 나면 `package:kakao_flutter_sdk_common/kakao_flutter_sdk_common.dart`를 import하고 `flutter pub add kakao_flutter_sdk_common:^2.0.1`로 직접 의존성을 추가한다.

- [ ] **Step 4: Android Kakao 설정**

`app/android/app/build.gradle.kts` — 파일 상단(plugins 블록 아래)에:

```kotlin
import java.util.Properties

val secrets = Properties().apply {
    val file = rootProject.file("secrets.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
```

`defaultConfig` 블록 안에:

```kotlin
        manifestPlaceholders["kakaoNativeAppKey"] = secrets.getProperty("kakaoNativeAppKey", "")
```

`app/android/app/src/main/AndroidManifest.xml` — `<application>` 안(MainActivity 다음)에:

```xml
        <activity
            android:name="com.kakao.sdk.flutter.auth.AuthCodeHandlerActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="kakao${kakaoNativeAppKey}" android:host="oauth" />
            </intent-filter>
        </activity>
```

`<manifest>` 바로 아래(기존 `<queries>`가 있으면 그 안에 package만 추가):

```xml
    <queries>
        <package android:name="com.kakao.talk" />
    </queries>
```

이 activity 이름·intent-filter는 Kakao Flutter SDK 2.x 공식 문서의 "Android 리다이렉트 URI 설정"과 비교해 다르면 공식 문서를 따르고 보고서에 기록한다. SDK 매니페스트(`kakao_flutter_sdk_auth-2.0.1/android/src/main/AndroidManifest.xml`)에는 `AuthCodeHandlerActivity`가 exported로 선언돼 있다.

`app/android/secrets.properties.example`

```properties
# 복사해서 android/secrets.properties로 저장한다 (git 제외). 값은 Kakao Developers > 앱 키 > 네이티브 앱 키.
kakaoNativeAppKey=
```

`app/.gitignore` 끝에 추가:

```
/android/secrets.properties
/android/key.properties
```

- [ ] **Step 5: 통과 확인**

Run: `flutter test` → PASS (전체)
Run: `flutter analyze` → `No issues found!`
Run: `flutter build apk --debug` → 성공 (secrets.properties가 없어도 빈 placeholder로 빌드돼야 한다)

- [ ] **Step 6: 커밋**

```bash
git add app
git commit -m "feat(app): Google·Kakao 소셜 로그인 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: 오늘 상태 컨트롤러·축하 판정·배지 문구

**Files:**
- Create: `app/lib/features/home/today_controller.dart`, `app/lib/features/home/badge_messages.dart`
- Test: `app/test/features/home/today_controller_test.dart`, `app/test/features/home/badge_messages_test.dart`

**Interfaces:**
- Consumes: `summaryRepositoryProvider`, `drinkLogRepositoryProvider`, `badgesProvider`, `Summary`, `DrinkLog`, `DrinkLogInput`, `DrinkLogChange`, `UserBadge` (Task 4), `DrinkCategory` (Task 2)
- Produces:
  - `class TodayData { Summary summary; List<DrinkLog> logs; }`
  - `class BadgeCelebration { String label; String message; }`
  - `class Celebration { bool goalReached; int goalMl; int streak; List<BadgeCelebration> badges; bool get isEmpty; }`
  - `todayProvider` (`AsyncNotifierProvider.autoDispose<TodayController, TodayData>`): `Future<Celebration> add(DrinkLogInput)`, `Future<Celebration> edit(String id, DrinkLogInput)`, `Future<void> remove(String id)`
  - `bool goalJustReached(int before, int after, int goal)`, `String badgeMessage(UserBadge badge, String firstCategoryId)`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/features/home/badge_messages_test.dart`

```dart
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
```

`app/test/features/home/today_controller_test.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/features/home/today_controller.dart';

import '../../support/fakes.dart';

void main() {
  late FakeDrinkStore store;
  late ProviderContainer container;

  setUp(() {
    store = FakeDrinkStore();
    container = ProviderContainer.test(overrides: [
      summaryRepositoryProvider.overrideWithValue(FakeSummaryRepository(store)),
      drinkLogRepositoryProvider.overrideWithValue(FakeDrinkLogRepository(store)),
    ]);
    container.listen(todayProvider, (_, __) {});
  });

  Future<TodayController> ready() async {
    await container.read(todayProvider.future);
    return container.read(todayProvider.notifier);
  }

  test('서버 요약 날짜의 기록만 불러온다', () async {
    store.addLog(categoryId: 'water', amountMl: 300);
    store.addLog(categoryId: 'water', amountMl: 900, logDate: '2026-10-05');

    final data = await container.read(todayProvider.future);

    expect(data.summary.date, '2026-10-06');
    expect(data.summary.totalEffectiveMl, 300);
    expect(data.logs, hasLength(1));
  });

  test('기록을 추가하면 요약과 목록을 다시 불러온다', () async {
    final controller = await ready();

    await controller.add(const DrinkLogInput(categoryId: 'coffee', amountMl: 355));

    final data = container.read(todayProvider).value!;
    expect(data.summary.totalEffectiveMl, 284);
    expect(data.logs.single.categoryId, 'coffee');
  });

  test('목표를 처음 넘기면 축하하고 같은 날 다시는 하지 않는다', () async {
    store.addLog(categoryId: 'water', amountMl: 1800);
    store.streak = 3;
    final controller = await ready();

    final first = await controller.add(const DrinkLogInput(categoryId: 'water', amountMl: 300));
    expect(first.goalReached, isTrue);
    expect(first.goalMl, 2000);
    expect(first.streak, 3);

    final logs = container.read(todayProvider).value!.logs;
    await controller.remove(logs.last.id);
    final second = await controller.add(const DrinkLogInput(categoryId: 'water', amountMl: 300));
    expect(second.goalReached, isFalse);
  });

  test('이미 목표 이상이면 축하하지 않는다', () async {
    store.addLog(categoryId: 'water', amountMl: 2500);
    final controller = await ready();

    final result = await controller.add(const DrinkLogInput(categoryId: 'water', amountMl: 200));

    expect(result.goalReached, isFalse);
    expect(result.isEmpty, isTrue);
  });

  test('새 배지는 축하 문구와 함께 돌려준다', () async {
    store.nextNewBadges = [sampleBadge('first_log', 1, '이제 마셔야지', achieved: true)];
    final controller = await ready();

    final result = await controller.add(const DrinkLogInput(categoryId: 'water', amountMl: 200));

    expect(result.badges.single.label, '이제 마셔야지');
    expect(result.badges.single.message, '처음으로 물을 마셨습니다!');
  });

  test('수정과 삭제', () async {
    final log = store.addLog(categoryId: 'water', amountMl: 500);
    final controller = await ready();

    await controller.edit(log.id, const DrinkLogInput(categoryId: 'tea', amountMl: 355));
    expect(container.read(todayProvider).value!.logs.single.effectiveMl, 320);

    await controller.remove(container.read(todayProvider).value!.logs.single.id);
    expect(container.read(todayProvider).value!.logs, isEmpty);
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/home`
Expected: FAIL — 컴파일 오류

- [ ] **Step 3: 구현**

`app/lib/features/home/badge_messages.dart`

```dart
import '../../data/models/badge.dart';
import '../../shared/categories.dart';

bool goalJustReached(int before, int after, int goal) => before < goal && after >= goal;

/// 웹 Home.tsx 배지 팝업 문구. 첫 기록 배지는 방금 기록한 카테고리로 문구를 만든다.
String badgeMessage(UserBadge badge, String firstCategoryId) {
  if (badge.conditionType == 'first_log') {
    final label = DrinkCategory.byId(firstCategoryId).label;
    return '처음으로 $label${_objectParticle(label)} 마셨습니다!';
  }
  if (badge.conditionType == 'streak' && badge.conditionValue == 5) {
    return '5일 연속 목표 달성에 성공하셨습니다!';
  }
  return badge.description;
}

/// 마지막 글자에 받침이 있으면 '을', 없으면 '를'.
String _objectParticle(String word) {
  final last = word.runes.last;
  const hangulStart = 0xAC00;
  const hangulEnd = 0xD7A3;
  if (last < hangulStart || last > hangulEnd) return '를';
  return (last - hangulStart) % 28 == 0 ? '를' : '을';
}
```

`app/lib/features/home/today_controller.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/drink_log.dart';
import '../../data/models/summary.dart';
import '../../data/repositories/drink_log_repository.dart';
import '../../data/repositories/summary_repository.dart';
import 'badge_messages.dart';

class TodayData {
  const TodayData({required this.summary, required this.logs});

  final Summary summary;
  final List<DrinkLog> logs;
}

class BadgeCelebration {
  const BadgeCelebration(this.label, this.message);

  final String label;
  final String message;
}

class Celebration {
  const Celebration({
    required this.goalReached,
    required this.goalMl,
    required this.streak,
    required this.badges,
  });

  final bool goalReached;
  final int goalMl;
  final int streak;
  final List<BadgeCelebration> badges;

  bool get isEmpty => !goalReached && badges.isEmpty;
}

final todayProvider = AsyncNotifierProvider.autoDispose<TodayController, TodayData>(TodayController.new);

class TodayController extends AsyncNotifier<TodayData> {
  /// 웹은 화면 수명 동안 목표 달성 모달을 한 번만 띄운다(goalShownRef). 같은 날 반복 축하를 막는다.
  String? _goalCelebratedOn;

  @override
  Future<TodayData> build() => _load();

  Future<TodayData> _load() async {
    final summary = await ref.read(summaryRepositoryProvider).fetch();
    // 기기 시간대가 KST가 아니어도 서버 기준 날짜로 조회해야 목록과 합계가 맞는다
    final logs = await ref.read(drinkLogRepositoryProvider).byDate(summary.date);
    return TodayData(summary: summary, logs: logs);
  }

  Future<Celebration> add(DrinkLogInput input) =>
      _mutate(() => ref.read(drinkLogRepositoryProvider).create(input));

  Future<Celebration> edit(String id, DrinkLogInput input) =>
      _mutate(() => ref.read(drinkLogRepositoryProvider).update(id, input));

  Future<void> remove(String id) async {
    await ref.read(drinkLogRepositoryProvider).delete(id);
    await _reload();
    _invalidateDependents();
  }

  Future<Celebration> _mutate(Future<DrinkLogChange> Function() call) async {
    final before = state.value?.summary.totalEffectiveMl;
    final change = await call();
    final summary = (await _reload()).summary;
    _invalidateDependents();

    final goalReached = before != null &&
        change.log.logDate == summary.date &&
        _goalCelebratedOn != summary.date &&
        goalJustReached(before, summary.totalEffectiveMl, summary.dailyGoalMl);
    if (goalReached) _goalCelebratedOn = summary.date;

    return Celebration(
      goalReached: goalReached,
      goalMl: summary.dailyGoalMl,
      streak: change.streak,
      badges: [
        for (final badge in change.newBadges) BadgeCelebration(badge.label, badgeMessage(badge, change.log.categoryId)),
      ],
    );
  }

  Future<TodayData> _reload() async {
    final data = await _load();
    state = AsyncData(data);
    return data;
  }

  void _invalidateDependents() {
    ref.invalidate(badgesProvider);
  }
}
```

- [ ] **Step 4: 통과 확인**

Run: `flutter test test/features/home` → PASS
Run: `flutter analyze` → `No issues found!`

- [ ] **Step 5: 커밋**

```bash
git add app
git commit -m "feat(app): 오늘 기록 상태와 목표·배지 축하 판정 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: 기록 입력 시트·세부 종류 편집 시트

웹 `ManualEntrySheet`·`DrinkDetailSheet`·`EditEntrySheet`·`SubTypeEditModal`을 `DrinkEntrySheet`와 `SubTypeEditSheet` 두 개로 옮긴다.

**Files:**
- Create: `app/lib/shared/clock.dart`, `app/lib/shared/format.dart`
- Create: `app/lib/features/home/widgets/drink_entry_sheet.dart`, `app/lib/features/home/widgets/sub_type_edit_sheet.dart`
- Modify: `app/test/support/test_app.dart` (clock override, `pumpHost`)
- Test: `app/test/shared/format_test.dart`, `app/test/features/home/drink_entry_sheet_test.dart`

**Interfaces:**
- Consumes: `subTypesProvider` (Task 4), `DrinkCategory`, `sizePresets`, `SubTypeItem`, `maxSubTypeLabel`, `calcCaffeineMg`, `calcExtraWaterMl`, `defaultSubTypes` (Task 2), `DrinkLogInput` (Task 4), `errorMessageOf` (Task 3)
- Produces:
  - `clockProvider` (`Provider<DateTime Function()>`, 기본 `DateTime.now`)
  - `String formatMl(int ml)` (예: `1,240ml`), `String formatTime(DateTime local)` (`HH:mm`)
  - `class DrinkEntryResult { DrinkLogInput? input; bool delete; }` + `DrinkEntryResult.save(input)`, `DrinkEntryResult.delete()`
  - `Future<DrinkEntryResult?> showDrinkEntrySheet(BuildContext, {required String categoryId, int? amountMl, DateTime? loggedAt, String? subTypeId, String? subTypeLabel, bool editing = false})`
  - `Future<void> showSubTypeEditSheet(BuildContext, String categoryId)`
  - Key: `entry-category-<id>`, `entry-amount`, `entry-preset-<ml>`, `entry-subtype-<id>`, `entry-subtype-edit`, `entry-save`, `entry-delete`, `entry-delete-confirm`, `entry-caffeine`, `subtype-new`, `subtype-add`, `subtype-remove-<id>`, `subtype-reset`, `subtype-save`
  - 테스트: `TestBackend.now`(기본 2026-10-06 12:00), `pumpHost(WidgetTester, TestBackend, Future<void> Function(BuildContext) onOpen)`

- [ ] **Step 1: 테스트 지원 수정**

`app/test/support/test_app.dart` — import 추가:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:water_tracker/core/theme.dart';
import 'package:water_tracker/shared/clock.dart';
```

`TestBackend`에 필드 추가:

```dart
  DateTime now = DateTime(2026, 10, 6, 12);
```

`overrides` 목록 끝에:

```dart
        clockProvider.overrideWithValue(() => now),
```

파일 끝에:

```dart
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
```

- [ ] **Step 2: 실패하는 테스트 작성**

`app/test/shared/format_test.dart`

```dart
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
```

`app/test/features/home/drink_entry_sheet_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/home/widgets/drink_entry_sheet.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;
  DrinkEntryResult? result;
  var closed = false;

  setUp(() {
    backend = TestBackend(loggedIn: true);
    result = null;
    closed = false;
  });

  Future<void> open(
    WidgetTester tester, {
    String categoryId = 'water',
    int? amountMl,
    bool editing = false,
    DateTime? loggedAt,
  }) =>
      pumpHost(tester, backend, (context) async {
        result = await showDrinkEntrySheet(
          context,
          categoryId: categoryId,
          amountMl: amountMl,
          editing: editing,
          loggedAt: loggedAt,
        );
        closed = true;
      });

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('물 기록: 양과 현재 시각으로 저장한다', (tester) async {
    await open(tester);

    expect(find.byKey(const Key('entry-subtype-edit')), findsNothing);
    await tester.enterText(find.byKey(const Key('entry-amount')), '300');
    await tapKey(tester, 'entry-save');

    expect(closed, isTrue);
    expect(result!.delete, isFalse);
    expect(result!.input!.categoryId, 'water');
    expect(result!.input!.amountMl, 300);
    expect(result!.input!.loggedAt, DateTime(2026, 10, 6, 12));
    expect(result!.input!.subTypeId, isNull);
  });

  testWidgets('커피: 세부 종류·사이즈 프리셋·카페인 표시', (tester) async {
    await open(tester, categoryId: 'coffee', amountMl: 200);

    await tapKey(tester, 'entry-subtype-latte');
    await tapKey(tester, 'entry-preset-355');

    expect(find.textContaining('카페인 약 75mg'), findsOneWidget);
    await tapKey(tester, 'entry-save');

    expect(result!.input!.amountMl, 355);
    expect(result!.input!.subTypeId, 'latte');
    expect(result!.input!.subTypeLabel, '라떼');
  });

  testWidgets('카테고리를 바꾸면 세부 종류 선택을 지운다', (tester) async {
    await open(tester, categoryId: 'coffee', amountMl: 200);

    await tapKey(tester, 'entry-subtype-latte');
    await tapKey(tester, 'entry-category-tea');
    await tapKey(tester, 'entry-save');

    expect(result!.input!.categoryId, 'tea');
    expect(result!.input!.subTypeId, isNull);
  });

  testWidgets('양이 범위를 벗어나면 저장하지 않는다', (tester) async {
    await open(tester);

    await tester.enterText(find.byKey(const Key('entry-amount')), '0');
    await tapKey(tester, 'entry-save');
    expect(find.text('1~5000ml 사이로 입력해 주세요.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('entry-amount')), '5001');
    await tapKey(tester, 'entry-save');
    expect(find.text('1~5000ml 사이로 입력해 주세요.'), findsOneWidget);
    expect(closed, isFalse);
  });

  testWidgets('수정 모드는 원래 날짜를 유지하고 삭제를 확인한다', (tester) async {
    await open(tester, amountMl: 500, editing: true, loggedAt: DateTime(2026, 10, 6, 9, 30).toUtc());

    expect(find.text('09:30'), findsOneWidget);
    await tapKey(tester, 'entry-delete');
    expect(find.text('이 기록을 삭제할까요?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('entry-delete-confirm')));
    await tester.pumpAndSettle();

    expect(result!.delete, isTrue);
  });

  testWidgets('세부 종류를 추가하면 서버에 저장하고 선택지에 보인다', (tester) async {
    await open(tester, categoryId: 'coffee', amountMl: 200);

    await tapKey(tester, 'entry-subtype-edit');
    await tester.enterText(find.byKey(const Key('subtype-new')), '디카프');
    await tapKey(tester, 'subtype-add');
    await tapKey(tester, 'subtype-remove-coldbrew');
    await tapKey(tester, 'subtype-save');

    final saved = backend.subTypes.data['coffee']!;
    expect(saved.map((s) => s.label), ['아메리카노', '라떼', '디카프']);
    expect(saved.last.isDefault, isFalse);
    expect(find.text('디카프'), findsOneWidget);
    expect(find.text('콜드브루'), findsNothing);
  });
}
```

- [ ] **Step 3: 실패 확인**

Run: `flutter test test/shared/format_test.dart test/features/home/drink_entry_sheet_test.dart`
Expected: FAIL — 컴파일 오류

- [ ] **Step 4: 공용 유틸 구현**

`app/lib/shared/clock.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "지금"을 테스트에서 고정하기 위한 provider.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
```

`app/lib/shared/format.dart`

```dart
String formatMl(int ml) {
  final digits = ml.abs().toString();
  final buffer = StringBuffer(ml < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${buffer}ml';
}

String formatTime(DateTime local) =>
    '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
```

- [ ] **Step 5: 시트 구현**

`app/lib/features/home/widgets/drink_entry_sheet.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/data_providers.dart';
import '../../../data/models/drink_log.dart';
import '../../../shared/categories.dart';
import '../../../shared/clock.dart';
import '../../../shared/format.dart';
import '../../../shared/subtypes.dart';
import 'sub_type_edit_sheet.dart';

class DrinkEntryResult {
  const DrinkEntryResult.save(DrinkLogInput this.input) : delete = false;
  const DrinkEntryResult.delete()
      : input = null,
        delete = true;

  final DrinkLogInput? input;
  final bool delete;
}

Future<DrinkEntryResult?> showDrinkEntrySheet(
  BuildContext context, {
  required String categoryId,
  int? amountMl,
  DateTime? loggedAt,
  String? subTypeId,
  String? subTypeLabel,
  bool editing = false,
}) =>
    showModalBottomSheet<DrinkEntryResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DrinkEntrySheet(
        categoryId: categoryId,
        amountMl: amountMl,
        loggedAt: loggedAt,
        subTypeId: subTypeId,
        subTypeLabel: subTypeLabel,
        editing: editing,
      ),
    );

class DrinkEntrySheet extends ConsumerStatefulWidget {
  const DrinkEntrySheet({
    super.key,
    required this.categoryId,
    required this.editing,
    this.amountMl,
    this.loggedAt,
    this.subTypeId,
    this.subTypeLabel,
  });

  final String categoryId;
  final int? amountMl;

  /// 수정 시 원래 기록 시각(UTC). 새 기록이면 null.
  final DateTime? loggedAt;
  final String? subTypeId;
  final String? subTypeLabel;
  final bool editing;

  @override
  ConsumerState<DrinkEntrySheet> createState() => _DrinkEntrySheetState();
}

class _DrinkEntrySheetState extends ConsumerState<DrinkEntrySheet> {
  late String _categoryId = widget.categoryId;
  late final _amount = TextEditingController(text: widget.amountMl?.toString() ?? '');
  late DateTime _date;
  late TimeOfDay _time;
  String? _subTypeId;
  String? _subTypeLabel;
  String? _error;

  @override
  void initState() {
    super.initState();
    final base = widget.loggedAt?.toLocal() ?? ref.read(clockProvider)();
    _date = DateTime(base.year, base.month, base.day);
    _time = TimeOfDay(hour: base.hour, minute: base.minute);
    _subTypeId = widget.subTypeId;
    _subTypeLabel = widget.subTypeLabel;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int? get _amountValue => int.tryParse(_amount.text.trim());

  void _selectCategory(String id) => setState(() {
        _categoryId = id;
        _subTypeId = null;
        _subTypeLabel = null;
      });

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    final amount = _amountValue;
    if (amount == null || amount < 1 || amount > DrinkCategory.maxAmountMl) {
      setState(() => _error = '1~5000ml 사이로 입력해 주세요.');
      return;
    }
    final loggedAt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    // 서버는 현재+5분 이후 시각을 거절한다. 그 전에 사용자에게 알린다.
    if (loggedAt.isAfter(ref.read(clockProvider)().add(const Duration(minutes: 5)))) {
      setState(() => _error = '아직 오지 않은 시각은 기록할 수 없어요.');
      return;
    }
    Navigator.of(context).pop(DrinkEntryResult.save(DrinkLogInput(
      categoryId: _categoryId,
      amountMl: amount,
      loggedAt: loggedAt,
      subTypeId: _subTypeId,
      subTypeLabel: _subTypeLabel,
    )));
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('이 기록을 삭제할까요?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(
            key: const Key('entry-delete-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) Navigator.of(context).pop(const DrinkEntryResult.delete());
  }

  @override
  Widget build(BuildContext context) {
    final category = DrinkCategory.byId(_categoryId);
    final isWater = category == DrinkCategory.water;
    final amount = _amountValue;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.editing ? '기록 수정' : '음료 기록', style: textTheme.titleLarge),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final c in DrinkCategory.all)
                  ChoiceChip(
                    key: Key('entry-category-${c.id}'),
                    avatar: Icon(c.icon, size: 18, color: c.color),
                    label: Text(c.label),
                    selected: c.id == _categoryId,
                    onSelected: (_) => _selectCategory(c.id),
                  ),
              ],
            ),
            if (!isWater) ...[
              const SizedBox(height: 16),
              Text('종류', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              _SubTypeChoices(
                categoryId: _categoryId,
                selectedId: _subTypeId,
                onSelected: (item) => setState(() {
                  final deselect = item.id == _subTypeId;
                  _subTypeId = deselect ? null : item.id;
                  _subTypeLabel = deselect ? null : item.label;
                }),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final preset in sizePresets[_categoryId]!)
                    ChoiceChip(
                      key: Key('entry-preset-${preset.ml}'),
                      label: Text('${preset.label} ${preset.ml}ml'),
                      selected: amount == preset.ml,
                      onSelected: (_) => setState(() {
                        _amount.text = '${preset.ml}';
                        _error = null;
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              key: const Key('entry-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '마신 양', suffixText: 'ml', errorText: _error),
              onChanged: (_) => setState(() => _error = null),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: const Text('마신 시각'),
              trailing: Text(formatTime(DateTime(0, 1, 1, _time.hour, _time.minute)), style: textTheme.titleMedium),
              onTap: _pickTime,
            ),
            if (!isWater && amount != null && amount > 0)
              _CaffeineInfo(
                key: const Key('entry-caffeine'),
                caffeineMg: calcCaffeineMg(_subTypeId, _categoryId, amount),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.editing)
                  TextButton(
                    key: const Key('entry-delete'),
                    onPressed: _confirmDelete,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    child: const Text('삭제'),
                  ),
                const Spacer(),
                FilledButton(key: const Key('entry-save'), onPressed: _save, child: const Text('저장')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTypeChoices extends ConsumerWidget {
  const _SubTypeChoices({required this.categoryId, required this.selectedId, required this.onSelected});

  final String categoryId;
  final String? selectedId;
  final ValueChanged<SubTypeItem> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subTypes = ref.watch(subTypesProvider);
    final items = subTypes.value?[categoryId] ?? defaultSubTypes[categoryId] ?? const <SubTypeItem>[];
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final item in items)
          ChoiceChip(
            key: Key('entry-subtype-${item.id}'),
            label: Text(item.label),
            selected: item.id == selectedId,
            onSelected: (_) => onSelected(item),
          ),
        ActionChip(
          key: const Key('entry-subtype-edit'),
          avatar: const Icon(Icons.edit, size: 16),
          label: const Text('종류 편집'),
          onPressed: () => showSubTypeEditSheet(context, categoryId),
        ),
      ],
    );
  }
}

class _CaffeineInfo extends StatelessWidget {
  const _CaffeineInfo({super.key, required this.caffeineMg});

  final int caffeineMg;

  @override
  Widget build(BuildContext context) {
    final text = caffeineMg == 0
        ? '카페인이 없는 음료예요.'
        : '카페인 약 ${caffeineMg}mg · 물 ${formatMl(calcExtraWaterMl(caffeineMg))}를 더 마시면 좋아요.';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          const Icon(Icons.info_outline, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ]),
      ),
    );
  }
}
```

`app/lib/features/home/widgets/sub_type_edit_sheet.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../data/data_providers.dart';
import '../../../shared/categories.dart';
import '../../../shared/clock.dart';
import '../../../shared/subtypes.dart';

Future<void> showSubTypeEditSheet(BuildContext context, String categoryId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SubTypeEditSheet(categoryId: categoryId),
    );

class SubTypeEditSheet extends ConsumerStatefulWidget {
  const SubTypeEditSheet({super.key, required this.categoryId});

  final String categoryId;

  @override
  ConsumerState<SubTypeEditSheet> createState() => _SubTypeEditSheetState();
}

class _SubTypeEditSheetState extends ConsumerState<SubTypeEditSheet> {
  final _newLabel = TextEditingController();
  late List<SubTypeItem> _items;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(subTypesProvider).value?[widget.categoryId] ?? defaultSubTypes[widget.categoryId]!;
    _items = List.of(current);
  }

  @override
  void dispose() {
    _newLabel.dispose();
    super.dispose();
  }

  bool _isDuplicate(String label) => _items.any((i) => i.label == label);

  void _add() {
    final label = _newLabel.text.trim();
    if (label.isEmpty || _isDuplicate(label)) return;
    setState(() {
      _items.add(SubTypeItem(
        id: 'custom-${ref.read(clockProvider)().millisecondsSinceEpoch}',
        label: label,
        isDefault: false,
      ));
      _newLabel.clear();
    });
  }

  Future<void> _rename(int index) async {
    final controller = TextEditingController(text: _items[index].label);
    final label = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('이름 바꾸기'),
        content: TextField(controller: controller, maxLength: maxSubTypeLabel, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('확인')),
        ],
      ),
    );
    controller.dispose();
    if (label == null || label.isEmpty || !mounted) return;
    setState(() {
      final old = _items[index];
      _items[index] = SubTypeItem(id: old.id, label: label, isDefault: old.isDefault);
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(subTypesProvider.notifier).replace(widget.categoryId, _items);
      navigator.pop();
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = DrinkCategory.byId(widget.categoryId);
    final label = _newLabel.text.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${category.label} 종류 편집', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (var i = 0; i < _items.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_items[i].label),
                onTap: () => _rename(i),
                trailing: IconButton(
                  key: Key('subtype-remove-${_items[i].id}'),
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => setState(() => _items.removeAt(i)),
                ),
              ),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('subtype-new'),
                  controller: _newLabel,
                  maxLength: maxSubTypeLabel,
                  decoration: const InputDecoration(labelText: '새 종류'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              IconButton(
                key: const Key('subtype-add'),
                icon: const Icon(Icons.add_circle),
                onPressed: label.isEmpty || _isDuplicate(label) ? null : _add,
              ),
            ]),
            Row(children: [
              TextButton(
                key: const Key('subtype-reset'),
                onPressed: () => setState(() => _items = List.of(defaultSubTypes[widget.categoryId]!)),
                child: const Text('기본값으로 되돌리기'),
              ),
              const Spacer(),
              FilledButton(
                key: const Key('subtype-save'),
                onPressed: _saving ? null : _save,
                child: const Text('저장'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: 통과 확인**

Run: `flutter test test/shared/format_test.dart test/features/home/drink_entry_sheet_test.dart` → PASS
Run: `flutter test` → PASS, `flutter analyze` → `No issues found!`

테스트 화면(800×600)에서 시트 버튼이 가려져 tap이 실패하면 테스트의 `ensureVisible`이 스크롤하는지 확인하고, 시트 본문이 `SingleChildScrollView` 안에 있는지 확인한다.

- [ ] **Step 7: 커밋**

```bash
git add app
git commit -m "feat(app): 음료 기록 입력 시트와 세부 종류 편집 시트 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: 홈 화면

**Files:**
- Create: `app/lib/shared/widgets/async_states.dart`
- Create: `app/lib/features/home/widgets/progress_card.dart`, `quick_add_chips.dart`, `entry_list.dart`, `celebration_dialogs.dart`
- Replace: `app/lib/features/home/home_screen.dart`
- Test: `app/test/features/home/home_screen_test.dart`

**Interfaces:**
- Consumes: `todayProvider`, `TodayData`, `Celebration` (Task 7), `showDrinkEntrySheet`, `DrinkEntryResult`, `formatMl`, `formatTime` (Task 8), `quickAdds`, `DrinkCategory` (Task 2), `errorMessageOf` (Task 3)
- Produces:
  - `LoadingView()`, `ErrorView({required String message, required VoidCallback onRetry})` (재시도 Key `error-retry`), `EmptyView({required String message})`
  - `Future<void> showCelebrations(BuildContext, Celebration)`
  - `HomeScreen`, Key: `home-add`(FAB), `quick-<index>`, `entry-<logId>`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/features/home/home_screen_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('오늘 달성률·연속일·기록 목록을 보여준다', (tester) async {
    backend.drinks
      ..streak = 3
      ..addLog(categoryId: 'water', amountMl: 1240);
    await pumpTestApp(tester, backend);

    expect(find.text('62%'), findsOneWidget);
    expect(find.text('1,240ml / 2,000ml'), findsOneWidget);
    expect(find.text('연속 3일'), findsOneWidget);
    expect(find.text('물 1,240ml'), findsOneWidget);
  });

  testWidgets('기록이 없으면 빈 상태 안내', (tester) async {
    await pumpTestApp(tester, backend);

    expect(find.text('아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.'), findsOneWidget);
  });

  testWidgets('물 빠른 기록은 바로 저장한다', (tester) async {
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-0');

    expect(backend.drinkLogs.inputs.single.amountMl, 200);
    expect(backend.drinkLogs.inputs.single.loggedAt, isNull);
    expect(find.text('물 200ml'), findsOneWidget);
  });

  testWidgets('커피 빠른 기록은 세부 선택 시트를 연다', (tester) async {
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-2');
    await tapKey(tester, 'entry-subtype-americano');
    await tapKey(tester, 'entry-save');

    final input = backend.drinkLogs.inputs.single;
    expect(input.categoryId, 'coffee');
    expect(input.amountMl, 200);
    expect(input.subTypeLabel, '아메리카노');
    expect(find.text('아메리카노 200ml'), findsOneWidget);
  });

  testWidgets('목표를 넘기면 축하 다이얼로그', (tester) async {
    backend.drinks.addLog(categoryId: 'water', amountMl: 1900);
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-0');

    expect(find.text('2,000ml 다 채웠어요 🎉'), findsOneWidget);
    await tester.tap(find.text('좋아요'));
    await tester.pumpAndSettle();
    expect(find.text('2,000ml 다 채웠어요 🎉'), findsNothing);
  });

  testWidgets('새 배지를 얻으면 배지 다이얼로그', (tester) async {
    backend.drinks.nextNewBadges = [sampleBadge('first_log', 1, '이제 마셔야지', achieved: true)];
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-0');

    expect(find.text('신규 배지 획득!'), findsOneWidget);
    expect(find.text('처음으로 물을 마셨습니다!'), findsOneWidget);
  });

  testWidgets('기록을 눌러 삭제', (tester) async {
    final log = backend.drinks.addLog(categoryId: 'water', amountMl: 500);
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'entry-${log.id}');
    await tapKey(tester, 'entry-delete');
    await tester.tap(find.byKey(const Key('entry-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('물 500ml'), findsNothing);
  });

  testWidgets('첫 로딩 실패 시 다시 시도', (tester) async {
    backend.drinks.error = const NetworkException();
    await pumpTestApp(tester, backend);

    expect(find.text('서버에 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도해 주세요.'), findsOneWidget);
    backend.drinks.error = null;
    await tapKey(tester, 'error-retry');
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('저장 실패는 SnackBar로 알리고 화면을 유지한다', (tester) async {
    await pumpTestApp(tester, backend);
    backend.drinks.error = const ApiException(statusCode: 500, code: 'INTERNAL_ERROR', message: '');

    await tapKey(tester, 'quick-0');

    expect(find.text('일시적인 오류가 발생했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/home/home_screen_test.dart`
Expected: FAIL — `find.text('62%')` 등 미발견 (임시 홈 화면)

- [ ] **Step 3: 구현**

`app/lib/shared/widgets/async_states.dart`

```dart
import 'package:flutter/material.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(key: const Key('error-retry'), onPressed: onRetry, child: const Text('다시 시도')),
          ]),
        ),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.outline),
        ),
      );
}
```

`app/lib/features/home/widgets/progress_card.dart`

```dart
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/summary.dart';
import '../../../shared/format.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key, required this.summary});

  final Summary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (summary.progress * 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          SizedBox(
            width: 160,
            height: 160,
            child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(
                value: summary.progress.clamp(0.0, 1.0),
                strokeWidth: 14,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.accentPale,
              ),
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$percent%',
                      style: textTheme.headlineMedium?.copyWith(color: AppColors.accent, fontWeight: FontWeight.w700)),
                  Text('${formatMl(summary.totalEffectiveMl)} / ${formatMl(summary.dailyGoalMl)}',
                      style: textTheme.bodySmall),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: [
            Chip(
              avatar: const Icon(Icons.local_fire_department, size: 18),
              label: Text('연속 ${summary.streak}일'),
            ),
            Chip(
              avatar: const Icon(Icons.flag_outlined, size: 18),
              label: Text('목표 ${formatMl(summary.dailyGoalMl)}'),
            ),
          ]),
        ]),
      ),
    );
  }
}
```

`app/lib/features/home/widgets/quick_add_chips.dart`

```dart
import 'package:flutter/material.dart';

import '../../../shared/categories.dart';

class QuickAddChips extends StatelessWidget {
  const QuickAddChips({super.key, required this.enabled, required this.onTap});

  final bool enabled;
  final ValueChanged<QuickAdd> onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < quickAdds.length; i++)
          Builder(builder: (context) {
            final quick = quickAdds[i];
            final category = DrinkCategory.byId(quick.categoryId);
            return ActionChip(
              key: Key('quick-$i'),
              avatar: Icon(category.icon, size: 18, color: category.color),
              label: Text(quick.label),
              backgroundColor: category.tint,
              onPressed: enabled ? () => onTap(quick) : null,
            );
          }),
      ],
    );
  }
}
```

`app/lib/features/home/widgets/entry_list.dart`

```dart
import 'package:flutter/material.dart';

import '../../../data/models/drink_log.dart';
import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/async_states.dart';

class EntryList extends StatelessWidget {
  const EntryList({super.key, required this.logs, required this.onTap});

  final List<DrinkLog> logs;
  final ValueChanged<DrinkLog> onTap;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const EmptyView(message: '아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.');
    final sorted = [...logs]..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return Card(
      child: Column(children: [
        for (final log in sorted)
          Builder(builder: (context) {
            final category = DrinkCategory.byId(log.categoryId);
            return ListTile(
              key: Key('entry-${log.id}'),
              leading: CircleAvatar(
                backgroundColor: category.tint,
                child: Icon(category.icon, color: category.color, size: 20),
              ),
              title: Text('${log.subTypeLabel ?? category.label} ${formatMl(log.amountMl)}'),
              subtitle: category == DrinkCategory.water ? null : Text('수분 ${formatMl(log.effectiveMl)}'),
              trailing: Text(formatTime(log.loggedAt.toLocal())),
              onTap: () => onTap(log),
            );
          }),
      ]),
    );
  }
}
```

`app/lib/features/home/widgets/celebration_dialogs.dart`

```dart
import 'package:flutter/material.dart';

import '../../../shared/format.dart';
import '../today_controller.dart';

/// 웹 GoalCompleteModal·BadgeAchievedModal 문구. 목표 달성 → 배지 순서로 하나씩 띄운다.
Future<void> showCelebrations(BuildContext context, Celebration celebration) async {
  if (celebration.goalReached && context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.celebration, size: 40),
        title: Text('${formatMl(celebration.goalMl)} 다 채웠어요 🎉'),
        content: Text(
          celebration.streak > 1
              ? '연속 ${celebration.streak}일 달성이에요.\n내일도 이 페이스를 유지해볼까요?'
              : '오늘 목표를 달성했어요!\n내일도 도전해볼까요?',
          textAlign: TextAlign.center,
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('좋아요'))],
      ),
    );
  }
  for (final badge in celebration.badges) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.military_tech, size: 40),
        title: Column(children: [
          Text('신규 배지 획득!', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(badge.label),
        ]),
        content: Text(badge.message, textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('좋아요'))],
      ),
    );
  }
}
```

`app/lib/features/home/home_screen.dart` (전체 교체)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/models/drink_log.dart';
import '../../shared/categories.dart';
import '../../shared/widgets/async_states.dart';
import 'today_controller.dart';
import 'widgets/celebration_dialogs.dart';
import 'widgets/drink_entry_sheet.dart';
import 'widgets/entry_list.dart';
import 'widgets/progress_card.dart';
import 'widgets/quick_add_chips.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _busy = false;

  TodayController get _controller => ref.read(todayProvider.notifier);

  /// 저장 중에는 버튼을 막아 같은 기록이 두 번 들어가지 않게 한다.
  Future<void> _run(Future<Celebration?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final celebration = await action();
      if (celebration != null && !celebration.isEmpty && mounted) {
        await showCelebrations(context, celebration);
      }
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickAdd(QuickAdd quick) async {
    if (quick.categoryId == DrinkCategory.water.id) {
      await _run(() => _controller.add(DrinkLogInput(categoryId: quick.categoryId, amountMl: quick.amountMl)));
      return;
    }
    final result = await showDrinkEntrySheet(context, categoryId: quick.categoryId, amountMl: quick.amountMl);
    if (result?.input != null) await _run(() => _controller.add(result!.input!));
  }

  Future<void> _manualAdd() async {
    final result = await showDrinkEntrySheet(context, categoryId: DrinkCategory.water.id);
    if (result?.input != null) await _run(() => _controller.add(result!.input!));
  }

  Future<void> _edit(DrinkLog log) async {
    final result = await showDrinkEntrySheet(
      context,
      categoryId: log.categoryId,
      amountMl: log.amountMl,
      loggedAt: log.loggedAt,
      subTypeId: log.subTypeId,
      subTypeLabel: log.subTypeLabel,
      editing: true,
    );
    if (result == null) return;
    if (result.delete) {
      await _run(() async {
        await _controller.remove(log.id);
        return null;
      });
    } else {
      await _run(() => _controller.edit(log.id, result.input!));
    }
  }

  Future<void> _refresh() async {
    try {
      await ref.refresh(todayProvider.future);
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final textTheme = Theme.of(context).textTheme;

    Widget body;
    if (today.hasValue) {
      final data = today.value!;
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            ProgressCard(summary: data.summary),
            const SizedBox(height: 20),
            Text('빠른 기록', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            QuickAddChips(enabled: !_busy, onTap: _quickAdd),
            const SizedBox(height: 20),
            Text('오늘 기록', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            EntryList(logs: data.logs, onTap: _edit),
          ],
        ),
      );
    } else if (today.hasError) {
      body = ErrorView(message: errorMessageOf(today.error!), onRetry: () => ref.invalidate(todayProvider));
    } else {
      body = const LoadingView();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('오늘')),
      floatingActionButton: FloatingActionButton(
        key: const Key('home-add'),
        onPressed: _busy || !today.hasValue ? null : _manualAdd,
        child: const Icon(Icons.add),
      ),
      body: body,
    );
  }
}
```

- [ ] **Step 4: 통과 확인**

Run: `flutter test test/features/home/home_screen_test.dart` → PASS
Run: `flutter test` → PASS, `flutter analyze` → `No issues found!`

`첫 로딩 실패 시 다시 시도`가 실패하면 `ref.invalidate(todayProvider)` 뒤 로딩 상태가 오류를 유지하는지 확인한다(Riverpod 3는 새로 로딩 중일 때도 이전 error를 들고 있을 수 있음). 그 경우 분기 순서를 `today.isLoading && !today.hasValue → LoadingView`가 오류보다 먼저 오도록 바꾼다.

- [ ] **Step 5: 커밋**

```bash
git add app
git commit -m "feat(app): 홈 화면(진행 링·빠른 기록·기록 목록·축하) 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 10: 리포트 집계 (순수 함수)

웹 `src/features/report/utils/aggregate.ts`와 `src/pages/Report.tsx`의 계산(평균 간격·최다 시간·주간 통계·증감)을 옮긴다. 합계는 `effectiveMl` 기준, 카페인만 `amountMl` 기준이다.

**Files:**
- Create: `app/lib/features/report/report_aggregate.dart`
- Test: `app/test/features/report/report_aggregate_test.dart`

**Interfaces:**
- Consumes: `DrinkLog` (Task 4), `DrinkCategory`, `calcCaffeineMg`, `ymd`, `addDays` (Task 2)
- Produces:
  - `class HourBar { int hour; int amountMl; String categoryId; }`
  - `class WeekdayBar { String label; String date; int amountMl; bool isToday; }`
  - `class CategorySlice { String categoryId; int amountMl; }`
  - `class WeeklyStats { int dailyAverage; int goalDays; int maxAmount; }`
  - `List<DrinkLog> logsOn(List<DrinkLog>, String date)`, `List<DrinkLog> logsBetween(List<DrinkLog>, String from, String to)`
  - `int totalMl(List<DrinkLog>)`, `List<HourBar> aggregateByHour(List<DrinkLog>)`, `List<WeekdayBar> aggregateByWeekday(List<DrinkLog>, DateTime monday, DateTime today)`, `List<CategorySlice> aggregateByCategory(List<DrinkLog>)`, `int waterPercent(List<CategorySlice>)`, `int caffeineMg(List<DrinkLog>)`, `String averageInterval(List<DrinkLog>)`, `int? peakHour(List<DrinkLog>)`, `WeeklyStats weeklyStats(List<WeekdayBar>, int goalMl)`, `int? deltaPercent(int current, int previous)`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/features/report/report_aggregate_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/features/report/report_aggregate.dart';

var _seq = 0;

/// loggedAt은 기기 로컬 시각 기준으로 만든다 (웹 aggregate.test.ts와 같은 방식).
DrinkLog log(String date, int hour, String categoryId, int amountMl, {int? effectiveMl, String? subTypeId, int minute = 0}) {
  final parts = date.split('-').map(int.parse).toList();
  return DrinkLog(
    id: 'log-${_seq++}',
    categoryId: categoryId,
    amountMl: amountMl,
    effectiveMl: effectiveMl ?? amountMl,
    loggedAt: DateTime(parts[0], parts[1], parts[2], hour, minute).toUtc(),
    logDate: date,
    subTypeId: subTypeId,
  );
}

void main() {
  test('날짜·기간 필터', () {
    final logs = [
      log('2026-08-30', 9, 'water', 100),
      log('2026-08-31', 9, 'water', 200),
      log('2026-09-06', 9, 'water', 300),
      log('2026-09-07', 9, 'water', 400),
    ];
    expect(logsOn(logs, '2026-08-31').map((l) => l.amountMl), [200]);
    expect(logsBetween(logs, '2026-08-31', '2026-09-06').map((l) => l.amountMl), [200, 300]);
    expect(logsOn(logs, '2026-01-01'), isEmpty);
  });

  test('합계는 effectiveMl 기준', () {
    expect(totalMl([log('2026-08-31', 9, 'coffee', 355, effectiveMl: 284), log('2026-08-31', 10, 'water', 200)]), 484);
  });

  test('시간대별로 합산하고 가장 많이 마신 카테고리 색을 쓴다', () {
    final bars = aggregateByHour([
      log('2026-08-31', 9, 'water', 200),
      log('2026-08-31', 9, 'coffee', 300),
      log('2026-08-31', 14, 'water', 500),
      log('2026-08-31', 7, 'tea', 100),
    ]);
    expect(bars.map((b) => b.hour), [7, 9, 14]);
    expect(bars[1].amountMl, 500);
    expect(bars[1].categoryId, 'coffee');
  });

  test('요일별 막대는 월~일 7개이고 오늘을 표시한다', () {
    final bars = aggregateByWeekday(
      [log('2026-08-31', 9, 'water', 200), log('2026-08-31', 12, 'water', 300), log('2026-09-02', 9, 'tea', 100)],
      DateTime(2026, 8, 31),
      DateTime(2026, 9, 2),
    );
    expect(bars.map((b) => b.label), ['월', '화', '수', '목', '금', '토', '일']);
    expect(bars.map((b) => b.amountMl), [500, 0, 100, 0, 0, 0, 0]);
    expect(bars.map((b) => b.isToday), [false, false, true, false, false, false, false]);
    expect(bars.first.date, '2026-08-31');
  });

  test('카테고리 비중은 정해진 순서로, 0은 제외', () {
    final slices = aggregateByCategory([
      log('2026-08-31', 9, 'tea', 100),
      log('2026-08-31', 9, 'water', 300),
      log('2026-08-31', 10, 'water', 300),
    ]);
    expect(slices.map((s) => s.categoryId), ['water', 'tea']);
    expect(slices.first.amountMl, 600);
    expect(waterPercent(slices), 86);
    expect(waterPercent(const []), 0);
  });

  test('카페인은 amountMl과 세부 종류로 계산한다', () {
    expect(
      caffeineMg([
        log('2026-08-31', 9, 'coffee', 355, effectiveMl: 284, subTypeId: 'latte'),
        log('2026-08-31', 10, 'water', 500),
      ]),
      75,
    );
  });

  test('평균 섭취 간격 (웹 calcAvgInterval)', () {
    expect(averageInterval([log('2026-08-31', 9, 'water', 100)]), '-');
    expect(averageInterval([log('2026-08-31', 9, 'water', 100), log('2026-08-31', 9, 'water', 100, minute: 40)]), '40분');
    expect(
      averageInterval([
        log('2026-08-31', 8, 'water', 100),
        log('2026-08-31', 10, 'water', 100, minute: 30),
        log('2026-08-31', 13, 'water', 100),
      ]),
      '2시간 30분',
    );
  });

  test('가장 많이 마신 시간', () {
    expect(peakHour(const []), isNull);
    expect(peakHour([log('2026-08-31', 9, 'water', 100), log('2026-08-31', 14, 'water', 500)]), 14);
  });

  test('주간 통계: 하루 평균은 7로 나눈다', () {
    final bars = aggregateByWeekday(
      [log('2026-08-31', 9, 'water', 2100), log('2026-09-01', 9, 'water', 700)],
      DateTime(2026, 8, 31),
      DateTime(2026, 9, 6),
    );
    final stats = weeklyStats(bars, 2000);
    expect(stats.dailyAverage, 400);
    expect(stats.goalDays, 1);
    expect(stats.maxAmount, 2100);
  });

  test('증감률은 이전 값이 있을 때만', () {
    expect(deltaPercent(1120, 1000), 12);
    expect(deltaPercent(880, 1000), 12);
    expect(deltaPercent(500, 0), isNull);
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/report/report_aggregate_test.dart`
Expected: FAIL — 컴파일 오류

- [ ] **Step 3: 구현**

`app/lib/features/report/report_aggregate.dart`

```dart
import '../../data/models/drink_log.dart';
import '../../shared/categories.dart';
import '../../shared/dates.dart';
import '../../shared/subtypes.dart';

class HourBar {
  const HourBar(this.hour, this.amountMl, this.categoryId);

  final int hour;
  final int amountMl;

  /// 그 시간대에 가장 많이 마신 카테고리. 막대 색에 쓴다.
  final String categoryId;
}

class WeekdayBar {
  const WeekdayBar(this.label, this.date, this.amountMl, this.isToday);

  final String label;
  final String date;
  final int amountMl;
  final bool isToday;
}

class CategorySlice {
  const CategorySlice(this.categoryId, this.amountMl);

  final String categoryId;
  final int amountMl;
}

class WeeklyStats {
  const WeeklyStats({required this.dailyAverage, required this.goalDays, required this.maxAmount});

  final int dailyAverage;
  final int goalDays;
  final int maxAmount;
}

const _weekdayLabels = ['월', '화', '수', '목', '금', '토', '일'];

List<DrinkLog> logsOn(List<DrinkLog> logs, String date) => logs.where((l) => l.logDate == date).toList();

List<DrinkLog> logsBetween(List<DrinkLog> logs, String from, String to) =>
    logs.where((l) => l.logDate.compareTo(from) >= 0 && l.logDate.compareTo(to) <= 0).toList();

int totalMl(List<DrinkLog> logs) => logs.fold(0, (sum, l) => sum + l.effectiveMl);

List<HourBar> aggregateByHour(List<DrinkLog> logs) {
  final byHour = <int, Map<String, int>>{};
  for (final log in logs) {
    final categories = byHour.putIfAbsent(log.loggedAt.toLocal().hour, () => {});
    categories[log.categoryId] = (categories[log.categoryId] ?? 0) + log.effectiveMl;
  }
  final hours = byHour.keys.toList()..sort();
  return [
    for (final hour in hours)
      () {
        final categories = byHour[hour]!;
        final top = categories.entries.reduce((a, b) => b.value > a.value ? b : a);
        return HourBar(hour, categories.values.fold(0, (s, v) => s + v), top.key);
      }(),
  ];
}

List<WeekdayBar> aggregateByWeekday(List<DrinkLog> logs, DateTime monday, DateTime today) {
  final todayStr = ymd(today);
  return [
    for (var i = 0; i < 7; i++)
      () {
        final date = ymd(addDays(monday, i));
        return WeekdayBar(_weekdayLabels[i], date, totalMl(logsOn(logs, date)), date == todayStr);
      }(),
  ];
}

List<CategorySlice> aggregateByCategory(List<DrinkLog> logs) => [
      for (final category in DrinkCategory.all)
        CategorySlice(category.id, totalMl(logs.where((l) => l.categoryId == category.id).toList())),
    ].where((s) => s.amountMl > 0).toList();

int waterPercent(List<CategorySlice> slices) {
  final total = slices.fold(0, (sum, s) => sum + s.amountMl);
  if (total == 0) return 0;
  final water = slices.where((s) => s.categoryId == DrinkCategory.water.id).fold(0, (sum, s) => sum + s.amountMl);
  return (water / total * 100).round();
}

int caffeineMg(List<DrinkLog> logs) =>
    logs.fold(0, (sum, l) => sum + calcCaffeineMg(l.subTypeId, l.categoryId, l.amountMl));

/// 웹 Report.tsx calcAvgInterval: 기록 사이 평균 간격. 2건 미만이면 '-'.
String averageInterval(List<DrinkLog> logs) {
  if (logs.length < 2) return '-';
  final times = logs.map((l) => l.loggedAt.millisecondsSinceEpoch).toList()..sort();
  var gap = 0;
  for (var i = 1; i < times.length; i++) {
    gap += times[i] - times[i - 1];
  }
  final averageMs = gap / (times.length - 1);
  final hours = averageMs ~/ 3600000;
  final minutes = ((averageMs % 3600000) / 60000).round();
  return hours == 0 ? '$minutes분' : '$hours시간 $minutes분';
}

int? peakHour(List<DrinkLog> logs) {
  final bars = aggregateByHour(logs);
  if (bars.isEmpty) return null;
  return bars.reduce((a, b) => b.amountMl > a.amountMl ? b : a).hour;
}

WeeklyStats weeklyStats(List<WeekdayBar> bars, int goalMl) {
  final amounts = bars.map((b) => b.amountMl).toList();
  return WeeklyStats(
    dailyAverage: (amounts.fold(0, (s, v) => s + v) / 7).round(),
    goalDays: amounts.where((a) => a >= goalMl).length,
    maxAmount: amounts.fold(0, (m, v) => v > m ? v : m),
  );
}

int? deltaPercent(int current, int previous) =>
    previous > 0 ? ((current - previous).abs() / previous * 100).round() : null;
```

- [ ] **Step 4: 통과 확인**

Run: `flutter test test/features/report/report_aggregate_test.dart` → PASS
Run: `flutter analyze` → `No issues found!`

- [ ] **Step 5: 커밋**

```bash
git add app
git commit -m "feat(app): 리포트 집계 순수 함수 이식

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 11: 리포트 화면·차트

**Files:**
- Create: `app/lib/features/report/report_controller.dart`
- Create: `app/lib/features/report/widgets/stat_tile.dart`, `hourly_chart.dart`, `weekly_chart.dart`, `category_donut.dart`
- Replace: `app/lib/features/report/report_screen.dart`
- Modify: `app/lib/features/home/today_controller.dart` (`_invalidateDependents`에 리포트 추가)
- Test: `app/test/features/report/report_screen_test.dart`

**Interfaces:**
- Consumes: `drinkLogRepositoryProvider`, `profileProvider` (Task 4), `clockProvider`, `formatMl` (Task 8), `report_aggregate.dart` (Task 10), `ymd`, `addDays`, `mondayOf`, `dateOnly` (Task 2), `LoadingView`, `ErrorView`, `EmptyView` (Task 9)
- Produces:
  - `enum ReportPeriod { day, week }`, `class ReportQuery(ReportPeriod period, DateTime anchor)` (값 동등성)
  - `class ReportData { List<DrinkLog> current; List<DrinkLog> previous; int goalMl; DateTime start; }` (`start`: 일간이면 그날, 주간이면 월요일)
  - `reportProvider` (`FutureProvider.autoDispose.family<ReportData, ReportQuery>`)
  - Key: `report-day`, `report-week`, `report-prev`, `report-next`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/features/report/report_screen_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openReport(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('리포트'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('기록이 없으면 빈 상태', (tester) async {
    await openReport(tester);

    expect(find.text('10월 6일 (화)'), findsOneWidget);
    expect(find.text('이 기간에는 기록이 없어요.'), findsOneWidget);
  });

  testWidgets('일간: 총량·어제 대비·카페인·물 비율', (tester) async {
    backend.drinks
      ..addLog(categoryId: 'water', amountMl: 1000, loggedAt: DateTime(2026, 10, 6, 9))
      ..addLog(categoryId: 'coffee', amountMl: 300, loggedAt: DateTime(2026, 10, 6, 13), subTypeId: 'americano')
      ..addLog(categoryId: 'water', amountMl: 1000, logDate: '2026-10-05', loggedAt: DateTime(2026, 10, 5, 9));
    await openReport(tester);

    expect(find.text('1,240ml'), findsOneWidget);
    expect(find.text('+240ml'), findsOneWidget);
    expect(find.text('126mg'), findsOneWidget);
    expect(find.text('물 81%'), findsOneWidget);
    expect(find.text('2회'), findsOneWidget);
  });

  testWidgets('주간: 하루 평균·목표 달성일·전주 대비', (tester) async {
    backend.drinks
      ..addLog(categoryId: 'water', amountMl: 2100, logDate: '2026-10-05', loggedAt: DateTime(2026, 10, 5, 9))
      ..addLog(categoryId: 'water', amountMl: 700, logDate: '2026-10-06', loggedAt: DateTime(2026, 10, 6, 9))
      ..addLog(categoryId: 'water', amountMl: 2500, logDate: '2026-09-30', loggedAt: DateTime(2026, 9, 30, 9));
    await openReport(tester);

    await tapKey(tester, 'report-week');

    expect(find.text('10월 5일 – 10월 11일'), findsOneWidget);
    expect(find.text('400ml'), findsOneWidget);
    expect(find.text('1/7일'), findsOneWidget);
    expect(find.text('+300ml (12%)'), findsOneWidget);
  });

  testWidgets('날짜 이동: 오늘은 다음으로 못 가고 이전으로 간다', (tester) async {
    await openReport(tester);

    final next = tester.widget<IconButton>(find.byKey(const Key('report-next')));
    expect(next.onPressed, isNull);

    await tapKey(tester, 'report-prev');
    expect(find.text('10월 5일 (월)'), findsOneWidget);
  });
}
```

(테스트 기준일 `TestBackend.now` = 2026-10-06 화요일. 커피 300ml 아메리카노 → 카페인 126mg, effective 240ml. 일간 합계 1000 + 240 = 1,240ml, 어제 1000 → +240ml, 물 비율 1000/1240 = 81%. 주간 이번 주 2800 → 하루 평균 400ml, 전주 2500 → +300ml (12%))

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/report/report_screen_test.dart`
Expected: FAIL — `find.text('10월 6일 (화)')` 미발견 (임시 화면)

- [ ] **Step 3: provider 구현**

`app/lib/features/report/report_controller.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/drink_log.dart';
import '../../data/repositories/drink_log_repository.dart';
import '../../shared/dates.dart';
import 'report_aggregate.dart';

enum ReportPeriod { day, week }

class ReportQuery {
  ReportQuery(this.period, DateTime anchor) : anchor = dateOnly(anchor);

  final ReportPeriod period;
  final DateTime anchor;

  @override
  bool operator ==(Object other) => other is ReportQuery && other.period == period && other.anchor == anchor;

  @override
  int get hashCode => Object.hash(period, anchor);
}

class ReportData {
  const ReportData({required this.current, required this.previous, required this.goalMl, required this.start});

  final List<DrinkLog> current;
  final List<DrinkLog> previous;
  final int goalMl;

  /// 일간이면 그날, 주간이면 그 주 월요일.
  final DateTime start;
}

/// 비교 기간까지 한 번에 받는다 (일간 2일, 주간 14일 — 서버 범위 제한 62일 이내).
final reportProvider = FutureProvider.autoDispose.family<ReportData, ReportQuery>((ref, query) async {
  final repo = ref.watch(drinkLogRepositoryProvider);
  final goalMl = (await ref.watch(profileProvider.future)).dailyGoalMl;

  if (query.period == ReportPeriod.day) {
    final day = query.anchor;
    final previousDay = addDays(day, -1);
    final logs = await repo.byRange(ymd(previousDay), ymd(day));
    return ReportData(
      current: logsOn(logs, ymd(day)),
      previous: logsOn(logs, ymd(previousDay)),
      goalMl: goalMl,
      start: day,
    );
  }

  final monday = mondayOf(query.anchor);
  final previousMonday = addDays(monday, -7);
  final logs = await repo.byRange(ymd(previousMonday), ymd(addDays(monday, 6)));
  return ReportData(
    current: logsBetween(logs, ymd(monday), ymd(addDays(monday, 6))),
    previous: logsBetween(logs, ymd(previousMonday), ymd(addDays(monday, -1))),
    goalMl: goalMl,
    start: monday,
  );
});
```

`app/lib/features/home/today_controller.dart` — import `../report/report_controller.dart` 추가 후 `_invalidateDependents`를 다음으로 교체:

```dart
  void _invalidateDependents() {
    ref.invalidate(badgesProvider);
    ref.invalidate(reportProvider);
  }
```

- [ ] **Step 4: 위젯·차트 구현**

`app/lib/features/report/widgets/stat_tile.dart`

```dart
import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// value 앞 부호로 색을 정한다. positiveIsGood=false면(예: 카페인) 증가를 빨간색으로 보인다.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.delta, this.positiveIsGood = true});

  final String label;
  final String value;
  final int? delta;
  final bool positiveIsGood;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Color? color;
    if (delta != null && delta != 0) {
      final good = (delta! > 0) == positiveIsGood;
      color = good ? AppColors.success : AppColors.danger;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(value, style: textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

String signedMl(int value, String Function(int) format) => value > 0 ? '+${format(value)}' : format(value);
```

`app/lib/features/report/widgets/hourly_chart.dart`

```dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../shared/categories.dart';
import '../report_aggregate.dart';

class HourlyChart extends StatelessWidget {
  const HourlyChart({super.key, required this.bars});

  final List<HourBar> bars;

  @override
  Widget build(BuildContext context) {
    final byHour = {for (final bar in bars) bar.hour: bar};
    final maxAmount = bars.fold(0, (m, b) => b.amountMl > m ? b.amountMl : m);
    return SizedBox(
      height: 160,
      child: BarChart(BarChartData(
        maxY: maxAmount == 0 ? 100 : maxAmount * 1.2,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) => value % 6 == 0
                  ? Text('${value.toInt()}시', style: const TextStyle(fontSize: 10))
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        barGroups: [
          for (var hour = 0; hour < 24; hour++)
            BarChartGroupData(x: hour, barRods: [
              BarChartRodData(
                toY: (byHour[hour]?.amountMl ?? 0).toDouble(),
                width: 8,
                color: DrinkCategory.byId(byHour[hour]?.categoryId ?? 'water').barColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
              ),
            ]),
        ],
      )),
    );
  }
}
```

`app/lib/features/report/widgets/weekly_chart.dart`

```dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../report_aggregate.dart';

class WeeklyChart extends StatelessWidget {
  const WeeklyChart({super.key, required this.bars, required this.goalMl});

  final List<WeekdayBar> bars;
  final int goalMl;

  @override
  Widget build(BuildContext context) {
    final maxAmount = bars.fold(goalMl, (m, b) => b.amountMl > m ? b.amountMl : m);
    return SizedBox(
      height: 180,
      child: BarChart(BarChartData(
        maxY: maxAmount * 1.15,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(y: goalMl.toDouble(), color: AppColors.danger, strokeWidth: 1.5, dashArray: const [4, 4]),
        ]),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) => Text(bars[value.toInt()].label, style: const TextStyle(fontSize: 11)),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < bars.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: bars[i].amountMl.toDouble(),
                width: 18,
                color: bars[i].isToday ? AppColors.accent : AppColors.accent.withValues(alpha: 0.55),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ]),
        ],
      )),
    );
  }
}
```

`app/lib/features/report/widgets/category_donut.dart`

```dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../report_aggregate.dart';

class CategoryDonut extends StatelessWidget {
  const CategoryDonut({super.key, required this.slices});

  final List<CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold(0, (s, e) => s + e.amountMl);
    return Row(children: [
      SizedBox(
        width: 110,
        height: 110,
        child: PieChart(PieChartData(
          centerSpaceRadius: 32,
          sectionsSpace: 2,
          sections: [
            for (final slice in slices)
              PieChartSectionData(
                value: slice.amountMl.toDouble(),
                color: DrinkCategory.byId(slice.categoryId).barColor,
                radius: 18,
                showTitle: false,
              ),
          ],
        )),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final slice in slices)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: DrinkCategory.byId(slice.categoryId).barColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(DrinkCategory.byId(slice.categoryId).label)),
                Text('${formatMl(slice.amountMl)} · ${(slice.amountMl / total * 100).round()}%'),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
```

- [ ] **Step 5: 화면 구현**

`app/lib/features/report/report_screen.dart` (전체 교체)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error_messages.dart';
import '../../shared/clock.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import '../../shared/widgets/async_states.dart';
import 'report_aggregate.dart';
import 'report_controller.dart';
import 'widgets/category_donut.dart';
import 'widgets/hourly_chart.dart';
import 'widgets/stat_tile.dart';
import 'widgets/weekly_chart.dart';

const _weekdayNames = ['월', '화', '수', '목', '금', '토', '일'];

String _dayLabel(DateTime d) => '${d.month}월 ${d.day}일 (${_weekdayNames[d.weekday - 1]})';

String _weekLabel(DateTime monday) {
  final sunday = addDays(monday, 6);
  return '${monday.month}월 ${monday.day}일 – ${sunday.month}월 ${sunday.day}일';
}

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  ReportPeriod _period = ReportPeriod.day;
  late DateTime _anchor = dateOnly(ref.read(clockProvider)());

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  bool get _canGoNext => _period == ReportPeriod.day
      ? _anchor.isBefore(_today)
      : mondayOf(_anchor).isBefore(mondayOf(_today));

  void _move(int direction) =>
      setState(() => _anchor = addDays(_anchor, direction * (_period == ReportPeriod.day ? 1 : 7)));

  @override
  Widget build(BuildContext context) {
    final query = ReportQuery(_period, _anchor);
    final report = ref.watch(reportProvider(query));
    final label = _period == ReportPeriod.day ? _dayLabel(_anchor) : _weekLabel(mondayOf(_anchor));

    Widget content;
    if (report.hasValue) {
      final data = report.value!;
      content = data.current.isEmpty
          ? const EmptyView(message: '이 기간에는 기록이 없어요.')
          : _period == ReportPeriod.day
              ? _DailyView(data: data)
              : _WeeklyView(data: data, today: _today);
    } else if (report.hasError) {
      content = ErrorView(message: errorMessageOf(report.error!), onRetry: () => ref.invalidate(reportProvider(query)));
    } else {
      content = const Padding(padding: EdgeInsets.only(top: 48), child: LoadingView());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('리포트')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<ReportPeriod>(
            segments: const [
              ButtonSegment(value: ReportPeriod.day, label: Text('일간', key: Key('report-day'))),
              ButtonSegment(value: ReportPeriod.week, label: Text('주간', key: Key('report-week'))),
            ],
            selected: {_period},
            onSelectionChanged: (s) => setState(() => _period = s.first),
          ),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(key: const Key('report-prev'), icon: const Icon(Icons.chevron_left), onPressed: () => _move(-1)),
            Expanded(child: Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
            IconButton(
              key: const Key('report-next'),
              icon: const Icon(Icons.chevron_right),
              onPressed: _canGoNext ? () => _move(1) : null,
            ),
          ]),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }
}

class _DailyView extends StatelessWidget {
  const _DailyView({required this.data});

  final ReportData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final total = totalMl(data.current);
    final delta = total - totalMl(data.previous);
    final caffeine = caffeineMg(data.current);
    final caffeineDelta = caffeine - caffeineMg(data.previous);
    final slices = aggregateByCategory(data.current);
    final peak = peakHour(data.current);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('총 섭취량', style: textTheme.labelLarge),
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(formatMl(total), style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text('/ ${formatMl(data.goalMl)}', style: textTheme.bodyMedium),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: data.goalMl == 0 ? 0 : (total / data.goalMl).clamp(0.0, 1.0)),
          ]),
        ),
      ),
      Row(children: [
        Expanded(child: StatTile(label: '어제 대비', value: signedMl(delta, formatMl), delta: delta)),
        Expanded(
          child: StatTile(label: '카페인 섭취', value: '${caffeine}mg', delta: caffeineDelta, positiveIsGood: false),
        ),
      ]),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('시간대별 섭취', style: textTheme.titleSmall),
            const SizedBox(height: 12),
            HourlyChart(bars: aggregateByHour(data.current)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _MiniStat(label: '기록 횟수', value: '${data.current.length}회'),
              _MiniStat(label: '평균 간격', value: averageInterval(data.current)),
              _MiniStat(label: '가장 많이 마신 시간', value: peak == null ? '-' : '$peak시'),
            ]),
          ]),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('카테고리 비중', style: textTheme.titleSmall),
              const Spacer(),
              Text('물 ${waterPercent(slices)}%'),
            ]),
            const SizedBox(height: 12),
            CategoryDonut(slices: slices),
          ]),
        ),
      ),
    ]);
  }
}

class _WeeklyView extends StatelessWidget {
  const _WeeklyView({required this.data, required this.today});

  final ReportData data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bars = aggregateByWeekday(data.current, data.start, today);
    final stats = weeklyStats(bars, data.goalMl);
    final total = totalMl(data.current);
    final previousTotal = totalMl(data.previous);
    final delta = total - previousTotal;
    final percent = deltaPercent(total, previousTotal);
    final caffeine = caffeineMg(data.current);
    final slices = aggregateByCategory(data.current);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('요일별 섭취', style: textTheme.titleSmall),
            const SizedBox(height: 12),
            WeeklyChart(bars: bars, goalMl: data.goalMl),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _MiniStat(label: '하루 평균', value: formatMl(stats.dailyAverage)),
              _MiniStat(label: '목표 달성', value: '${stats.goalDays}/7일'),
              _MiniStat(label: '최대', value: formatMl(stats.maxAmount)),
            ]),
          ]),
        ),
      ),
      Row(children: [
        Expanded(
          child: StatTile(
            label: '전주 대비',
            value: percent == null ? signedMl(delta, formatMl) : '${signedMl(delta, formatMl)} ($percent%)',
            delta: delta,
          ),
        ),
        Expanded(
          child: StatTile(
            label: '카페인 섭취',
            value: '${caffeine}mg',
            delta: caffeine - caffeineMg(data.previous),
            positiveIsGood: false,
          ),
        ),
      ]),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('카테고리 비중', style: textTheme.titleSmall),
            const SizedBox(height: 12),
            CategoryDonut(slices: slices),
          ]),
        ),
      ),
    ]);
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ]);
}
```

- [ ] **Step 6: 통과 확인**

Run: `flutter test test/features/report` → PASS
Run: `flutter test` → PASS, `flutter analyze` → `No issues found!`

`find.text('400ml')`처럼 같은 문자열이 화면에 두 번 나와 실패하면(예: 하루 평균과 다른 값이 우연히 같음) 테스트 데이터가 아니라 위젯 트리를 확인해 실제 중복 원인을 보고서에 적고, 해당 단언만 `find.descendant`로 범위를 좁힌다. fl_chart 1.2.0에서 `HorizontalLine`·`SideTitles` 시그니처가 달라 컴파일되지 않으면 패키지 example(`fl_chart-1.2.0/example`)의 같은 차트 사용법에 맞추고 보고서에 기록한다.

- [ ] **Step 7: 커밋**

```bash
git add app
git commit -m "feat(app): 리포트 화면(일간·주간 차트와 지표) 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 12: 내 정보 화면 (프로필·목표·생활 패턴·배지·계정)

**Files:**
- Create: `app/lib/shared/widgets/text_input_dialog.dart`
- Create: `app/lib/features/my/my_actions.dart`
- Create: `app/lib/features/my/widgets/profile_card.dart`, `goal_section.dart`, `badge_grid.dart`
- Replace: `app/lib/features/my/my_screen.dart`
- Test: `app/test/features/my/my_screen_test.dart`

**Interfaces:**
- Consumes: `profileProvider`, `ProfileUpdate`, `badgesProvider`, `accountRepositoryProvider` (Task 4), `authControllerProvider` (Task 5), `todayProvider` (Task 7), `reportProvider` (Task 11), `titleFor` (Task 2), `formatMl` (Task 8), `nicknameError`, `maxNicknameLength` (Task 5), `LoadingView`, `ErrorView` (Task 9), `errorMessageOf` (Task 3)
- Produces:
  - `Future<String?> showTextInputDialog(BuildContext, {required String title, required String initial, String? suffix, TextInputType keyboardType, int? maxLength, String? Function(String) validator})`
  - `Future<void> resetAllData(WidgetRef ref)`, `Future<void> saveProfile(BuildContext, WidgetRef, ProfileUpdate)` (실패 시 SnackBar)
  - `MyScreen`, `ProfileCard`, `GoalSection`, `BadgeGrid`
  - Key: `edit-nickname`, `edit-weight`, `goal-mode`, `edit-goal`, `edit-wake`, `edit-sleep`, `logout`, `reset-data`, `dialog-input`, `dialog-ok`, `confirm-ok`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/features/my/my_screen_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openMy(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('내 정보'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> inputDialog(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('dialog-input')), text);
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
  }

  testWidgets('닉네임·타이틀·배지 수를 보여준다', (tester) async {
    backend.badges.badges = sampleBadges(achievedCount: 3);
    await openMy(tester);

    expect(find.text('물요정'), findsOneWidget);
    expect(find.text('열심 마심이'), findsOneWidget);
    expect(find.text('배지 3/6'), findsOneWidget);
  });

  testWidgets('닉네임 수정은 trim해서 저장하고 빈 값은 막는다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'edit-nickname');
    await tester.enterText(find.byKey(const Key('dialog-input')), '   ');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('닉네임을 1~12자로 입력해 주세요.'), findsOneWidget);

    await inputDialog(tester, '  새닉  ');
    expect(backend.profile.updates.single.nickname, '새닉');
    expect(find.text('새닉'), findsOneWidget);
  });

  testWidgets('자동 목표에서 몸무게를 바꾸면 목표가 다시 계산된다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'edit-weight');
    await inputDialog(tester, '70');

    expect(backend.profile.updates.single.weightKg, 70);
    expect(find.text('2,310ml'), findsOneWidget);
  });

  testWidgets('수동 목표로 바꾸고 직접 입력한다', (tester) async {
    await openMy(tester);

    await tester.ensureVisible(find.text('수동'));
    await tester.tap(find.text('수동'));
    await tester.pumpAndSettle();
    expect(backend.profile.updates.last.goalIsManual, isTrue);

    await tapKey(tester, 'edit-goal');
    await inputDialog(tester, '50');
    expect(find.text('100~10000ml 사이로 입력해 주세요.'), findsOneWidget);
    await inputDialog(tester, '2500');

    expect(backend.profile.updates.last.dailyGoalMl, 2500);
    expect(find.text('2,500ml'), findsOneWidget);
  });

  testWidgets('로그아웃하면 로그인 화면', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'logout');
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.auth.calls, ['logout:refresh-0']);
    expect(backend.storage.tokens, isNull);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });

  testWidgets('데이터 초기화는 확인 후 실행한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'reset-data');
    expect(find.text('모든 기록을 지우고 배지를 초기화할까요? 되돌릴 수 없어요.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.account.resetCalls, 1);
    expect(find.text('기록을 초기화했어요.'), findsOneWidget);
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/my/my_screen_test.dart`
Expected: FAIL — `find.text('물요정')` 미발견 (임시 화면)

- [ ] **Step 3: 공용 다이얼로그·동작 구현**

`app/lib/shared/widgets/text_input_dialog.dart`

```dart
import 'package:flutter/material.dart';

/// 확인을 누르면 trim하지 않은 원문을 돌려준다. validator가 문구를 돌려주면 닫지 않는다.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String initial,
  String? suffix,
  TextInputType keyboardType = TextInputType.text,
  int? maxLength,
  required String? Function(String value) validator,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _TextInputDialog(
        title: title,
        initial: initial,
        suffix: suffix,
        keyboardType: keyboardType,
        maxLength: maxLength,
        validator: validator,
      ),
    );

Future<bool> showConfirmDialog(BuildContext context, {required String title, required String confirmLabel}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(
            key: const Key('confirm-ok'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.initial,
    required this.suffix,
    required this.keyboardType,
    required this.maxLength,
    required this.validator,
  });

  final String title;
  final String initial;
  final String? suffix;
  final TextInputType keyboardType;
  final int? maxLength;
  final String? Function(String value) validator;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.validator(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          key: const Key('dialog-input'),
          controller: _controller,
          autofocus: true,
          keyboardType: widget.keyboardType,
          maxLength: widget.maxLength,
          decoration: InputDecoration(suffixText: widget.suffix, errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          TextButton(key: const Key('dialog-ok'), onPressed: _submit, child: const Text('확인')),
        ],
      );
}
```

`app/lib/features/my/my_actions.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/data_providers.dart';
import '../../data/models/profile.dart';
import '../../data/repositories/account_repository.dart';
import '../home/today_controller.dart';
import '../report/report_controller.dart';

/// 프로필 변경은 오늘 목표·리포트 목표선에도 영향을 주므로 함께 무효화한다.
Future<void> saveProfile(BuildContext context, WidgetRef ref, ProfileUpdate update) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(profileProvider.notifier).save(update);
    ref.invalidate(todayProvider);
    ref.invalidate(reportProvider);
  } on AppException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
  }
}

Future<void> resetAllData(WidgetRef ref) async {
  await ref.read(accountRepositoryProvider).resetData();
  ref.invalidate(todayProvider);
  ref.invalidate(reportProvider);
  ref.invalidate(badgesProvider);
}
```

- [ ] **Step 4: 위젯·화면 구현**

`app/lib/features/my/widgets/profile_card.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../data/models/profile.dart';
import '../../../shared/titles.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../../auth/validators.dart';
import '../my_actions.dart';

class ProfileCard extends ConsumerWidget {
  const ProfileCard({super.key, required this.profile, required this.earnedBadges});

  final Profile profile;
  final int earnedBadges;

  Future<void> _editNickname(BuildContext context, WidgetRef ref) async {
    final value = await showTextInputDialog(
      context,
      title: '닉네임 수정',
      initial: profile.nickname,
      maxLength: maxNicknameLength,
      validator: nicknameError,
    );
    if (value != null && context.mounted) await saveProfile(context, ref, ProfileUpdate(nickname: value.trim()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            child: Text(profile.nickname.isEmpty ? '?' : profile.nickname.characters.first),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(profile.nickname, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Chip(
                avatar: const Icon(Icons.emoji_events_outlined, size: 16),
                label: Text(titleFor(earnedBadges)),
                visualDensity: VisualDensity.compact,
              ),
            ]),
          ),
          IconButton(
            key: const Key('edit-nickname'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: '닉네임 수정',
            onPressed: () => _editNickname(context, ref),
          ),
        ]),
      ),
    );
  }
}
```

`app/lib/features/my/widgets/goal_section.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/profile.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../my_actions.dart';

String _weightText(double weight) => weight == weight.roundToDouble() ? '${weight.round()}' : '$weight';

class GoalSection extends ConsumerWidget {
  const GoalSection({super.key, required this.profile});

  final Profile profile;

  Future<void> _editWeight(BuildContext context, WidgetRef ref) async {
    final value = await showTextInputDialog(
      context,
      title: '몸무게 수정',
      initial: _weightText(profile.weightKg),
      suffix: 'kg',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) {
        final weight = double.tryParse(v.trim());
        return weight == null || weight <= 0 || weight > 500 ? '몸무게는 0보다 크고 500 이하로 입력해 주세요.' : null;
      },
    );
    if (value != null && context.mounted) {
      await saveProfile(context, ref, ProfileUpdate(weightKg: double.parse(value.trim())));
    }
  }

  Future<void> _editGoal(BuildContext context, WidgetRef ref) async {
    final value = await showTextInputDialog(
      context,
      title: '하루 목표',
      initial: '${profile.dailyGoalMl}',
      suffix: 'ml',
      keyboardType: TextInputType.number,
      validator: (v) {
        final goal = int.tryParse(v.trim());
        return goal == null || goal < 100 || goal > 10000 ? '100~10000ml 사이로 입력해 주세요.' : null;
      },
    );
    if (value != null && context.mounted) {
      await saveProfile(context, ref, ProfileUpdate(dailyGoalMl: int.parse(value.trim())));
    }
  }

  Future<void> _editTime(BuildContext context, WidgetRef ref, String current, bool wake) async {
    final parts = current.split(':').map(int.parse).toList();
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: parts[0], minute: parts[1]));
    if (picked == null || !context.mounted) return;
    final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await saveProfile(context, ref, wake ? ProfileUpdate(wakeTime: value) : ProfileUpdate(sleepTime: value));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Column(children: [
        ListTile(
          key: const Key('edit-weight'),
          title: const Text('몸무게'),
          trailing: Text('${_weightText(profile.weightKg)}kg'),
          onTap: () => _editWeight(context, ref),
        ),
        ListTile(
          title: const Text('목표 방식'),
          trailing: SegmentedButton<bool>(
            key: const Key('goal-mode'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('자동')),
              ButtonSegment(value: true, label: Text('수동')),
            ],
            selected: {profile.goalIsManual},
            onSelectionChanged: (s) => saveProfile(context, ref, ProfileUpdate(goalIsManual: s.first)),
          ),
        ),
        ListTile(
          key: const Key('edit-goal'),
          title: const Text('하루 목표'),
          subtitle: profile.goalIsManual ? null : const Text('몸무게 × 33ml로 자동 계산해요'),
          trailing: Text(formatMl(profile.dailyGoalMl)),
          onTap: profile.goalIsManual ? () => _editGoal(context, ref) : null,
        ),
        const Divider(height: 1),
        ListTile(
          key: const Key('edit-wake'),
          title: const Text('기상 시각'),
          trailing: Text(profile.wakeTime),
          onTap: () => _editTime(context, ref, profile.wakeTime, true),
        ),
        ListTile(
          key: const Key('edit-sleep'),
          title: const Text('취침 시각'),
          trailing: Text(profile.sleepTime),
          onTap: () => _editTime(context, ref, profile.sleepTime, false),
        ),
      ]),
    );
  }
}
```

`app/lib/features/my/widgets/badge_grid.dart`

```dart
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/badge.dart';

class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.badges});

  final List<UserBadge> badges;

  @override
  Widget build(BuildContext context) {
    final sorted = [...badges]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final badge in sorted)
              Tooltip(
                message: badge.description,
                child: SizedBox(
                  width: 88,
                  child: Opacity(
                    opacity: badge.achieved ? 1 : 0.45,
                    child: Column(children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: badge.achieved ? AppColors.accentPale : AppColors.neutralTint,
                        child: Icon(Icons.military_tech, color: badge.achieved ? AppColors.accent : Colors.grey),
                      ),
                      const SizedBox(height: 6),
                      Text(badge.label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
```

`app/lib/features/my/my_screen.dart` (전체 교체)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/data_providers.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/text_input_dialog.dart';
import '../auth/auth_controller.dart';
import 'my_actions.dart';
import 'widgets/badge_grid.dart';
import 'widgets/goal_section.dart';
import 'widgets/profile_card.dart';

class MyScreen extends ConsumerWidget {
  const MyScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    if (!await showConfirmDialog(context, title: '로그아웃할까요?', confirmLabel: '로그아웃')) return;
    await ref.read(authControllerProvider.notifier).logout();
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '모든 기록을 지우고 배지를 초기화할까요? 되돌릴 수 없어요.',
      confirmLabel: '초기화',
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await resetAllData(ref);
      messenger.showSnackBar(const SnackBar(content: Text('기록을 초기화했어요.')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final badges = ref.watch(badgesProvider).value ?? const [];
    final earned = badges.where((b) => b.achieved).length;
    final textTheme = Theme.of(context).textTheme;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(title, style: textTheme.titleSmall),
        );

    Widget body;
    if (profile.hasValue) {
      final p = profile.value!;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ProfileCard(profile: p, earnedBadges: earned),
          section('목표·생활 패턴'),
          GoalSection(profile: p),
          section('배지 $earned/${badges.length}'),
          BadgeGrid(badges: badges),
          section('계정'),
          Card(
            child: Column(children: [
              ListTile(
                key: const Key('logout'),
                leading: const Icon(Icons.logout),
                title: const Text('로그아웃'),
                onTap: () => _logout(context, ref),
              ),
              ListTile(
                key: const Key('reset-data'),
                leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                title: Text('데이터 초기화', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () => _reset(context, ref),
              ),
            ]),
          ),
        ],
      );
    } else if (profile.hasError) {
      body = ErrorView(message: errorMessageOf(profile.error!), onRetry: () => ref.invalidate(profileProvider));
    } else {
      body = const LoadingView();
    }

    return Scaffold(appBar: AppBar(title: const Text('내 정보')), body: body);
  }
}
```

- [ ] **Step 5: 통과 확인**

Run: `flutter test test/features/my/my_screen_test.dart` → PASS
Run: `flutter test` → PASS, `flutter analyze` → `No issues found!`

- [ ] **Step 6: 커밋**

```bash
git add app
git commit -m "feat(app): 내 정보 화면(프로필·목표·배지·계정) 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 13: 로컬 예약 알림

**Files:**
- Create: `app/lib/features/notifications/reminder_times.dart`, `reminder_scheduler.dart`
- Create: `app/lib/features/my/widgets/notification_section.dart`
- Modify: `app/lib/features/my/my_screen.dart` (알림 섹션 추가), `app/lib/features/shell/app_shell.dart` (프로필 → 예약 동기화), `app/lib/features/auth/auth_controller.dart` (로그아웃 시 취소)
- Modify: `app/android/app/src/main/AndroidManifest.xml`
- Modify: `app/test/support/test_app.dart`
- Test: `app/test/features/notifications/reminder_times_test.dart`, `app/test/features/notifications/reminder_sync_test.dart`

**Interfaces:**
- Consumes: `profileProvider`, `Profile`, `ProfileUpdate` (Task 4), `saveProfile` (Task 12), `authControllerProvider` (Task 5)
- Produces:
  - `const reminderIntervals = [30, 60, 90, 120, 180]`, `const maxDailyReminders = 48`
  - `int? parseHm(String)`, `int nearestInterval(int minutes)`, `List<int> reminderMinutes({required String start, required String end, required int intervalMin})` (자정부터의 분, 시작 시각부터 순서대로)
  - `abstract interface class ReminderScheduler { Future<bool> requestPermission(); Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin}); Future<void> cancelAll(); }`
  - `reminderSchedulerProvider`, `LocalReminderScheduler`
  - `NotificationSection(profile)`, Key: `noti-toggle`, `noti-window`, `noti-interval`, `noti-interval-<분>`
  - 테스트: `FakeReminderScheduler`(granted, applied 목록, cancelCalls), `TestBackend.reminders`

- [ ] **Step 1: 테스트 지원 수정**

`app/test/support/test_app.dart` — import 추가:

```dart
import 'package:water_tracker/features/notifications/reminder_scheduler.dart';
```

`TestBackend`에 필드 추가:

```dart
  final reminders = FakeReminderScheduler();
```

`overrides` 끝에:

```dart
        reminderSchedulerProvider.overrideWithValue(reminders),
```

파일 끝:

```dart
class FakeReminderScheduler implements ReminderScheduler {
  bool granted = true;
  final applied = <({bool enabled, String start, String end, int intervalMin})>[];
  int cancelCalls = 0;

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin}) async =>
      applied.add((enabled: enabled, start: start, end: end, intervalMin: intervalMin));

  @override
  Future<void> cancelAll() async => cancelCalls++;
}
```

- [ ] **Step 2: 실패하는 테스트 작성**

`app/test/features/notifications/reminder_times_test.dart`

```dart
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
```

`app/test/features/notifications/reminder_sync_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openMy(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('내 정보'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('로그인 후 프로필 알림 설정으로 예약을 맞춘다', (tester) async {
    await pumpTestApp(tester, backend);

    expect(backend.reminders.applied.single, (enabled: false, start: '08:00', end: '22:00', intervalMin: 60));
  });

  testWidgets('알림을 켜면 권한을 받고 저장·예약한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'noti-toggle');

    expect(backend.profile.updates.single.notiEnabled, isTrue);
    expect(backend.reminders.applied.last.enabled, isTrue);
  });

  testWidgets('권한을 거부하면 켜지 않고 안내한다', (tester) async {
    backend.reminders.granted = false;
    await openMy(tester);

    await tapKey(tester, 'noti-toggle');

    expect(backend.profile.updates, isEmpty);
    expect(find.text('알림 권한이 꺼져 있어요. 휴대폰 설정에서 알림을 허용해 주세요.'), findsOneWidget);
  });

  testWidgets('간격을 바꾸면 저장한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'noti-interval');
    await tapKey(tester, 'noti-interval-90');

    expect(backend.profile.updates.single.notiIntervalMin, 90);
    expect(backend.reminders.applied.last.intervalMin, 90);
  });

  testWidgets('로그아웃하면 예약을 모두 취소한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'logout');
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.reminders.cancelCalls, 1);
  });
}
```

- [ ] **Step 3: 실패 확인**

Run: `flutter test test/features/notifications`
Expected: FAIL — 컴파일 오류

- [ ] **Step 4: 시각 계산·스케줄러 구현**

`app/lib/features/notifications/reminder_times.dart`

```dart
/// iOS는 예약 알림을 64개까지만 유지한다. 여유를 두고 하루 48개로 제한한다.
const maxDailyReminders = 48;

/// 시간대 전체를 예약 알림으로 등록하므로 간격을 선택지로 제한한다 (서버는 1~1440분 허용).
const reminderIntervals = [30, 60, 90, 120, 180];

const _minutesPerDay = 24 * 60;

int? parseHm(String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value);
  if (match == null) return null;
  return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
}

int nearestInterval(int minutes) =>
    reminderIntervals.reduce((a, b) => (b - minutes).abs() < (a - minutes).abs() ? b : a);

/// 웹 notificationService 규칙: 시작~종료 안에서만, 종료가 시작보다 이르면 자정을 넘는 구간.
List<int> reminderMinutes({required String start, required String end, required int intervalMin}) {
  final startMinute = parseHm(start);
  final endMinute = parseHm(end);
  if (startMinute == null || endMinute == null) return const [];
  final interval = intervalMin < 1 ? 1 : intervalMin;
  final span = startMinute <= endMinute ? endMinute - startMinute : _minutesPerDay - startMinute + endMinute;
  return [
    for (var offset = 0; offset <= span; offset += interval) (startMinute + offset) % _minutesPerDay,
  ].take(maxDailyReminders).toList();
}
```

`app/lib/features/notifications/reminder_scheduler.dart`

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_times.dart';

abstract interface class ReminderScheduler {
  Future<bool> requestPermission();

  /// 기존 예약을 모두 지우고 설정대로 다시 등록한다.
  Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin});

  Future<void> cancelAll();
}

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalReminderScheduler());

class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'water_reminder',
      '물 마시기 알림',
      channelDescription: '설정한 간격마다 물 마실 시간을 알려줘요',
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    final local = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(local.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  @override
  Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin}) async {
    await _init();
    await _plugin.cancelAll();
    if (!enabled) return;
    final now = tz.TZDateTime.now(tz.local);
    final minutes = reminderMinutes(start: start, end: end, intervalMin: intervalMin);
    for (var i = 0; i < minutes.length; i++) {
      var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, minutes[i] ~/ 60, minutes[i] % 60);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: i,
        scheduledDate: at,
        notificationDetails: _details,
        // 정확한 알람은 별도 권한이 필요해 쓰지 않는다. 절전 상태에서 몇 분 늦을 수 있다.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: '마셔야지',
        body: '물 마실 시간이에요!',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }
}
```

- [ ] **Step 5: 화면·동기화 구현**

`app/lib/features/my/widgets/notification_section.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/profile.dart';
import '../../notifications/reminder_scheduler.dart';
import '../../notifications/reminder_times.dart';
import '../my_actions.dart';

String _hm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parse(String value) {
  final minutes = parseHm(value) ?? 0;
  return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

class NotificationSection extends ConsumerWidget {
  const NotificationSection({super.key, required this.profile});

  final Profile profile;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool enable) async {
    if (enable) {
      final messenger = ScaffoldMessenger.of(context);
      final granted = await ref.read(reminderSchedulerProvider).requestPermission();
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('알림 권한이 꺼져 있어요. 휴대폰 설정에서 알림을 허용해 주세요.')),
        );
        return;
      }
    }
    if (context.mounted) await saveProfile(context, ref, ProfileUpdate(notiEnabled: enable));
  }

  Future<void> _editWindow(BuildContext context, WidgetRef ref) async {
    final start = await showTimePicker(
      context: context,
      initialTime: _parse(profile.notiStart),
      helpText: '알림 시작 시각',
    );
    if (start == null || !context.mounted) return;
    final end = await showTimePicker(context: context, initialTime: _parse(profile.notiEnd), helpText: '알림 종료 시각');
    if (end == null || !context.mounted) return;
    await saveProfile(context, ref, ProfileUpdate(notiStart: _hm(start), notiEnd: _hm(end)));
  }

  Future<void> _editInterval(BuildContext context, WidgetRef ref) async {
    final current = nearestInterval(profile.notiIntervalMin);
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('알림 간격'),
        children: [
          for (final minutes in reminderIntervals)
            ListTile(
              key: Key('noti-interval-$minutes'),
              title: Text('$minutes분'),
              trailing: minutes == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, minutes),
            ),
        ],
      ),
    );
    if (picked != null && picked != profile.notiIntervalMin && context.mounted) {
      await saveProfile(context, ref, ProfileUpdate(notiIntervalMin: picked));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Column(children: [
        SwitchListTile(
          key: const Key('noti-toggle'),
          title: const Text('물 마시기 알림'),
          value: profile.notiEnabled,
          onChanged: (v) => _toggle(context, ref, v),
        ),
        ListTile(
          key: const Key('noti-window'),
          title: const Text('시간대'),
          trailing: Text('${profile.notiStart} – ${profile.notiEnd}'),
          onTap: () => _editWindow(context, ref),
        ),
        ListTile(
          key: const Key('noti-interval'),
          title: const Text('간격'),
          trailing: Text('${nearestInterval(profile.notiIntervalMin)}분'),
          onTap: () => _editInterval(context, ref),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            '휴대폰 절전 상태에 따라 알림이 몇 분 늦을 수 있어요.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ]),
    );
  }
}
```

`app/lib/features/my/my_screen.dart` — import `widgets/notification_section.dart` 추가, `GoalSection(profile: p),` 다음 줄에 삽입:

```dart
          section('알림'),
          NotificationSection(profile: p),
```

`app/lib/features/shell/app_shell.dart` (전체 교체)

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/data_providers.dart';
import '../../data/models/profile.dart';
import '../notifications/reminder_scheduler.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// 로그인 상태에서 프로필의 알림 설정이 바뀔 때마다 기기 예약을 맞춘다.
  void _syncReminders(WidgetRef ref, Profile? previous, Profile next) {
    final changed = previous == null ||
        previous.notiEnabled != next.notiEnabled ||
        previous.notiStart != next.notiStart ||
        previous.notiEnd != next.notiEnd ||
        previous.notiIntervalMin != next.notiIntervalMin;
    if (!changed) return;
    ref
        .read(reminderSchedulerProvider)
        .apply(enabled: next.notiEnabled, start: next.notiStart, end: next.notiEnd, intervalMin: next.notiIntervalMin)
        .catchError((Object e) => debugPrint('알림 예약 실패: ${e.runtimeType}'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(profileProvider, (previous, next) {
      final profile = next.value;
      if (profile != null) _syncReminders(ref, previous?.value, profile);
    });

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) =>
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '홈'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: '리포트'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: '내 정보'),
        ],
      ),
    );
  }
}
```

`app/lib/features/auth/auth_controller.dart` — import `../notifications/reminder_scheduler.dart` 추가, `logout()`의 `await _storage.clear();` 바로 앞에 삽입:

```dart
    try {
      await ref.read(reminderSchedulerProvider).cancelAll();
    } catch (e) {
      // 알림 취소 실패가 로그아웃을 막으면 안 된다
      debugPrint('알림 취소 실패: ${e.runtimeType}');
    }
```

(`debugPrint`용 `import 'package:flutter/foundation.dart';` 추가)

- [ ] **Step 6: Android 매니페스트**

`app/android/app/src/main/AndroidManifest.xml` — `<manifest>` 바로 아래 권한 추가:

```xml
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

`<application>` 안에 추가:

```xml
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
```

`flutter_local_notifications-22.3.1/README.md`의 "Scheduled Android notifications" 설정과 비교해 receiver 이름·action이 다르면 README를 따르고 보고서에 기록한다.

- [ ] **Step 7: 통과 확인**

Run: `flutter test test/features/notifications` → PASS
Run: `flutter test` → PASS (다른 위젯 테스트도 FakeReminderScheduler로 통과해야 한다), `flutter analyze` → `No issues found!`
Run: `flutter build apk --debug` → 성공

`initialize(settings: ...)`·`zonedSchedule(...)`·`AndroidScheduleMode.inexactAllowWhileIdle` 시그니처가 22.3.1과 다르면 `flutter_local_notifications-22.3.1/lib/src/flutter_local_notifications_plugin.dart` 선언에 맞추고 보고서에 기록한다.

- [ ] **Step 8: 커밋**

```bash
git add app
git commit -m "feat(app): 물 마시기 로컬 예약 알림 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 14: release 서명·README·최종 검증

**Files:**
- Modify: `app/android/app/build.gradle.kts` (release 서명)
- Create: `app/android/key.properties.example`
- Replace: `app/README.md`

**Interfaces:**
- Produces: `flutter build apk --release` 절차, Google·Kakao 콘솔 설정 절차, 수동 확인 체크리스트

- [ ] **Step 1: release 서명 설정**

`app/android/app/build.gradle.kts` — 기존 `secrets` 선언 아래에:

```kotlin
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
```

`android { ... }` 안, `buildTypes` 블록 앞에:

```kotlin
    signingConfigs {
        create("release") {
            if (!keystoreProperties.isEmpty) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }
```

`buildTypes { release { ... } }`의 `signingConfig = signingConfigs.getByName("debug")`를 다음으로 교체:

```kotlin
            // key.properties가 없으면(개발 PC 외) debug 키로 서명한다. 지인 배포본은 반드시 release 키로 만든다.
            signingConfig = if (keystoreProperties.isEmpty) signingConfigs.getByName("debug") else signingConfigs.getByName("release")
```

`app/android/key.properties.example`

```properties
# 복사해서 android/key.properties로 저장한다 (git 제외). keystore 파일은 저장소 밖에 두고 백업한다.
storeFile=C:/Users/<사용자>/keys/water-tracker-release.jks
storePassword=
keyAlias=water-tracker
keyPassword=
```

- [ ] **Step 2: README 작성**

`app/README.md` (전체 교체)

````markdown
# 마셔야지 (water-tracker Flutter 앱)

`server/` REST API를 쓰는 Android 앱. 설계: `docs/superpowers/specs/2026-10-06-flutter-app-design.md`

## 필요 도구

- Flutter 3.47 stable, Android Studio(Android SDK·에뮬레이터)
- 로컬 서버 실행 시 `server/README.md`의 준비물 (JDK 21, Docker)

## 실행

```bash
cd app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

| 상황 | API_BASE_URL |
|---|---|
| 에뮬레이터 + 로컬 서버 | `http://10.0.2.2:8080` (기본값) |
| 실기기 + 로컬 서버 | `http://<PC 내부망 IP>:8080` (같은 Wi-Fi, debug 빌드만 http 허용) |
| 운영 | 배포된 HTTPS 주소 |

소셜 로그인까지 쓰려면 추가로 넘긴다.

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=GOOGLE_SERVER_CLIENT_ID=<웹 클라이언트 ID> --dart-define=KAKAO_NATIVE_APP_KEY=<네이티브 앱 키>
```

## 테스트

```bash
flutter test
flutter analyze
```

## 비밀값 파일 (git 제외)

| 파일 | 내용 | 예시 |
|---|---|---|
| `android/secrets.properties` | `kakaoNativeAppKey` (매니페스트 Kakao 리다이렉트 scheme) | `android/secrets.properties.example` |
| `android/key.properties` | release keystore 경로·비밀번호 | `android/key.properties.example` |

## 외부 콘솔 설정

### Google

1. Google Cloud Console → 사용자 인증 정보 → OAuth 클라이언트 ID
2. Android 클라이언트: 패키지 `com.watertracker.app` + SHA-1 (debug·release 각각 등록). SHA-1 확인: `cd android && ./gradlew signingReport`
3. 웹 애플리케이션 클라이언트: 이 ID를 앱 `GOOGLE_SERVER_CLIENT_ID`와 서버 `GOOGLE_CLIENT_IDS`에 넣는다 (ID 토큰의 aud가 이 값)

### Kakao

1. Kakao Developers → 앱 → 플랫폼 → Android: 패키지 `com.watertracker.app`, 키 해시 등록
2. 키 해시 확인: `keytool -exportcert -alias androiddebugkey -keystore %USERPROFILE%\.android\debug.keystore | openssl sha1 -binary | openssl base64` (debug 비밀번호 `android`), release 키도 같은 방식
3. 네이티브 앱 키 → `android/secrets.properties`의 `kakaoNativeAppKey`, 실행 시 `KAKAO_NATIVE_APP_KEY`
4. 앱 ID(숫자) → 서버 `KAKAO_APP_ID`

## release 빌드 (지인 배포)

1. keystore 생성 (한 번, 저장소 밖에 보관·백업):
   `keytool -genkey -v -keystore C:/Users/<사용자>/keys/water-tracker-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias water-tracker`
2. `android/key.properties` 작성
3. 빌드: `flutter build apk --release --dart-define=API_BASE_URL=https://<운영 주소> --dart-define=GOOGLE_SERVER_CLIENT_ID=... --dart-define=KAKAO_NATIVE_APP_KEY=...`
4. `build/app/outputs/flutter-apk/app-release.apk`를 전달. 받는 쪽은 "출처를 알 수 없는 앱 설치"를 허용해야 한다
5. 이후 업데이트는 같은 keystore로 서명해야 덮어쓰기 설치된다

## 수동 확인 체크리스트

- [ ] 이메일 가입 → 인증 메일 링크 → 앱으로 돌아와 로그인
- [ ] 미인증 계정 로그인 → 인증 안내 화면, 재발송 메일 수신
- [ ] Google 로그인 (실기기), 취소 시 그대로 로그인 화면
- [ ] Kakao 로그인 (카카오톡 설치·미설치 각각), 취소 시 그대로 로그인 화면
- [ ] 홈: 물 빠른 기록, 커피 세부 선택·카페인 표시, 직접 입력, 수정·삭제
- [ ] 목표 달성 축하·배지 획득 다이얼로그
- [ ] 리포트: 일간·주간 전환, 날짜 이동, 빈 날짜
- [ ] 내 정보: 닉네임·몸무게·목표 방식·수동 목표·기상/취침 시각 저장
- [ ] 알림 켜기 → Android 13+ 권한 요청 → 설정 시각에 "마셔야지" 알림 수신 (몇 분 지연 허용)
- [ ] 기기 재부팅 후에도 알림 수신
- [ ] 로그아웃 → 알림 중단, 다른 계정 로그인 시 이전 데이터가 보이지 않음
- [ ] 서버 중지 상태에서 앱 실행 → 오류 안내와 "다시 시도"
- [ ] access 토큰 만료(30분) 후 조작 → 자동 갱신되어 계속 사용
````

- [ ] **Step 3: 최종 검증**

Run: `flutter test` → 전부 PASS (실패 0)
Run: `flutter analyze` → `No issues found!`
Run: `flutter build apk --release` → `✓ Built build\app\outputs\flutter-apk\app-release.apk` (key.properties가 없으면 debug 키로 서명됨)

- [ ] **Step 4: 커밋**

```bash
git add app
git commit -m "docs(app): release 서명 설정과 앱 README 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## 스펙 대비 확인 (self-review 결과)

| 스펙 항목 | Task |
|---|---|
| 1장 결정 사항 (앱 ID·이름·M3·온라인 전용·수동 Riverpod·로컬 알림·effective 기준) | 1, 3, 4, 10, 13 |
| 2장 기술 스택 | 1 (버전 고정) |
| 3장 폴더 구조 | 전체 (모델·Repository는 `lib/data/`로 모음 — 세부 결정 표) |
| 4장 라우트·인증 화면 | 5, 6 |
| 4장 홈 (진행 링·빠른 기록·직접 입력·수정·세부 종류·카페인·축하) | 7, 8, 9 |
| 4장 리포트 (일간·주간 지표, 월~일, 빈 상태) | 10, 11 |
| 4장 내 정보 (프로필·타이틀·목표·알림·배지·로그아웃·초기화) | 12, 13 (생활 패턴 기상·취침 편집 추가 — 웹 MyPage에 있음) |
| 5장 데이터 흐름·토큰 갱신·provider 무효화 | 3, 4, 7, 11, 12 |
| 6장 오류 처리 표 | 3, 5, 9, 11, 12 |
| 7장 로컬 예약 알림 (48개·간격 선택지·비정확 알람·권한·재부팅·로그아웃 취소) | 13 |
| 8장 테스트 | 각 Task + 14 체크리스트 |
| 9장 빌드·서명 (debug만 http, release 서명, Google·Kakao 설정) | 1, 6, 14 |

## 확인 필요 (불확실)

- Kakao Flutter SDK 2.x의 Android 리다이렉트 activity 선언·취소 예외 코드 — Task 6 Step 3·4에 대조 방법 기재, 실기기 수동 확인
- `flutter_local_notifications` 22.3.1의 Android 설정(디슈가링 버전·receiver) — Task 1·13에 README 대조 지시
- Riverpod 3.4 `AsyncNotifierProvider.autoDispose` 선언 형태, fl_chart 1.2.0 차트 API 세부 — 해당 Task에 대응 방법 기재
- Google Sign-In 7.x는 Credential Manager 기반이라 에뮬레이터에 Google 계정이 있어야 동작한다 (불확실, 수동 확인)
