import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'group_actions.dart';
import 'group_providers.dart';
import 'widgets/challenge_list_view.dart';
import 'widgets/invite_dialog.dart';
import 'widgets/ranking_view.dart';
import 'widgets/today_board.dart';

class GroupDetailScreen extends ConsumerWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  List<(String, Widget)> get _tabs => [
        ('오늘', TodayBoard(groupId: groupId)),
        ('랭킹', RankingView(groupId: groupId)),
        ('챌린지', ChallengeListView(groupId: groupId)),
      ];

  /// 설정·챌린지 화면은 이 화면 위에 쌓이므로 여기 한 곳에서 처리한다.
  void _leaveIfGone(BuildContext context, WidgetRef ref, AsyncValue<Object?> next) {
    if (next.isLoading || !next.hasError || !isNotFound(next.error!)) return;
    ref.invalidate(groupsProvider);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(groupGoneMessage)));
    context.go('/groups');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(groupDetailProvider(groupId), (_, next) => _leaveIfGone(context, ref, next));
    final detail = ref.watch(groupDetailProvider(groupId));
    final tabs = _tabs;
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(detail.value?.name ?? ''),
          actions: [
            if (detail.value != null)
              IconButton(
                key: const Key('group-invite'),
                tooltip: '친구 초대',
                icon: const Icon(Icons.person_add_alt),
                onPressed: () => showInviteDialog(context, ref, detail.value!),
              ),
            IconButton(
              key: const Key('group-settings'),
              tooltip: '그룹 설정',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.go('/groups/$groupId/settings'),
            ),
          ],
          bottom: TabBar(tabs: [for (final t in tabs) Tab(text: t.$1)]),
        ),
        body: TabBarView(children: [for (final t in tabs) t.$2]),
      ),
    );
  }
}
