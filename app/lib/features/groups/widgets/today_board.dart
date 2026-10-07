import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/group.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/async_states.dart';
import '../group_providers.dart';

const groupGoalNote = '그룹에서는 하루 목표를 최소 1,000ml로 보고, 지난 날은 그날의 목표로 판정해요.';

class TodayBoard extends ConsumerWidget {
  const TodayBoard({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(groupDetailProvider(groupId));
    return detail.when(
      loading: () => const LoadingView(),
      error: (e, _) =>
          ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(groupDetailProvider(groupId))),
      data: (d) {
        final members = [...d.members.where((m) => m.me), ...d.members.where((m) => !m.me)];
        return RefreshIndicator(
          onRefresh: () => ref.refresh(groupDetailProvider(groupId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            key: const Key('today-board'),
            padding: const EdgeInsets.all(16),
            children: [
              for (final m in members) _MemberTile(member: m),
              const SizedBox(height: 8),
              Text(groupGoalNote, style: TextStyle(color: Theme.of(context).colorScheme.outline)),
            ],
          ),
        );
      },
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});

  final MemberToday member;

  @override
  Widget build(BuildContext context) {
    final m = member;
    return Card(
      key: Key('member-${m.userId}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(m.me ? '${m.nickname} (나)' : m.nickname,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              if (m.owner) const Icon(Icons.star, size: 18, semanticLabel: '방장'),
              if (m.streak > 0) ...[const SizedBox(width: 8), Text('연속 ${m.streak}일')],
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: m.ratePercent / 100, semanticsLabel: '${m.nickname} 달성률'),
            const SizedBox(height: 4),
            Text('${formatMl(m.totalMl)} / ${formatMl(m.goalMl)} · ${m.ratePercent}%'),
          ],
        ),
      ),
    );
  }
}
