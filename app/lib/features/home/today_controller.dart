import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/drink_log.dart';
import '../../data/models/summary.dart';
import '../../data/repositories/drink_log_repository.dart';
import '../../data/repositories/summary_repository.dart';
import '../groups/group_providers.dart';
import '../report/report_controller.dart';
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
    ref.invalidate(reportProvider);
    ref.invalidate(groupsProvider);
    ref.invalidate(groupDetailProvider);
    ref.invalidate(rankingProvider);
    ref.invalidate(challengeDetailProvider);
  }
}
