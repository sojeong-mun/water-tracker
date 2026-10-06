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
