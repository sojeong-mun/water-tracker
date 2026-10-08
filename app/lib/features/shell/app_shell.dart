import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/data_providers.dart';
import '../../data/models/profile.dart';
import '../groups/group_providers.dart';
import '../notifications/reminder_scheduler.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _groupsBranchIndex = 2;

  /// indexedStack이라 그룹 화면이 살아 있어 autoDispose만으로는 탭 재진입 시 갱신되지 않는다.
  void _refreshGroups(WidgetRef ref) {
    ref
      ..invalidate(groupsProvider)
      ..invalidate(groupDetailProvider)
      ..invalidate(rankingProvider)
      ..invalidate(challengesProvider)
      ..invalidate(challengeDetailProvider);
  }

  /// 로그인 상태에서 프로필의 알림 설정이 바뀔 때마다 기기 예약을 맞춘다.
  void _syncReminders(WidgetRef ref, Profile? previous, Profile next) {
    final changed =
        previous == null ||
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
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(boxShadow: AppShadows.raised),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            if (index == _groupsBranchIndex) _refreshGroups(ref);
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.water_drop_outlined),
              selectedIcon: Icon(Icons.water_drop),
              label: '홈',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: '리포트',
            ),
            NavigationDestination(
              key: Key('nav-groups'),
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: '그룹',
            ),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: '내 정보'),
          ],
        ),
      ),
    );
  }
}
