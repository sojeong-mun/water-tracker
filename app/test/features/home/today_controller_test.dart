import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/features/groups/group_providers.dart';
import 'package:water_tracker/features/home/today_controller.dart';

import '../../support/fakes.dart';
import '../../support/group_fakes.dart';

void main() {
  late FakeDrinkStore store;
  late ProviderContainer container;

  setUp(() {
    store = FakeDrinkStore();
    container = ProviderContainer.test(overrides: [
      summaryRepositoryProvider.overrideWithValue(FakeSummaryRepository(store)),
      drinkLogRepositoryProvider.overrideWithValue(FakeDrinkLogRepository(store)),
    ]);
  });

  // listen 시점에 provider가 빌드되므로 store 준비를 마친 뒤 호출해야 한다
  Future<TodayData> load() {
    container.listen(todayProvider, (_, _) {});
    return container.read(todayProvider.future);
  }

  Future<TodayController> ready() async {
    await load();
    return container.read(todayProvider.notifier);
  }

  test('서버 요약 날짜의 기록만 불러온다', () async {
    store.addLog(categoryId: 'water', amountMl: 300);
    store.addLog(categoryId: 'water', amountMl: 900, logDate: '2026-10-05');

    final data = await load();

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

  test('기록을 바꾸면 그룹 현황을 다시 불러온다', () async {
    final groups = FakeGroupRepository()..put(sampleGroupDetail());
    container = ProviderContainer.test(overrides: [
      summaryRepositoryProvider.overrideWithValue(FakeSummaryRepository(store)),
      drinkLogRepositoryProvider.overrideWithValue(FakeDrinkLogRepository(store)),
      groupRepositoryProvider.overrideWithValue(groups),
    ]);
    container.listen(groupDetailProvider('g-1'), (_, _) {});
    await container.read(groupDetailProvider('g-1').future);
    final controller = await ready();

    await controller.add(const DrinkLogInput(categoryId: 'water', amountMl: 300));
    await container.read(groupDetailProvider('g-1').future);

    expect(groups.detailCalls, 2);
  });
}
