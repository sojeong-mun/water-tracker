import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_providers.dart';
import 'widgets/challenge_list_view.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(groupDetailProvider(groupId));
    final tabs = _tabs;
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(detail.value?.name ?? ''),
          bottom: TabBar(tabs: [for (final t in tabs) Tab(text: t.$1)]),
        ),
        body: TabBarView(children: [for (final t in tabs) t.$2]),
      ),
    );
  }
}
