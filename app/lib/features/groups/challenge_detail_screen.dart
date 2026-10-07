import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'group_actions.dart';
import 'group_providers.dart';
import 'widgets/challenge_list_view.dart';
import 'widgets/ranking_view.dart';

class ChallengeDetailScreen extends ConsumerWidget {
  const ChallengeDetailScreen({super.key, required this.groupId, required this.challengeId});

  final String groupId;
  final String challengeId;

  String _resultLabel(ChallengeStatus status, bool success) {
    if (success) return '성공';
    return switch (status) {
      ChallengeStatus.ended => '실패',
      ChallengeStatus.active => '도전 중',
      ChallengeStatus.upcoming => '',
    };
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(context, title: '챌린지를 삭제할까요?', confirmLabel: '삭제');
    if (!ok) return;
    try {
      await ref.read(challengeRepositoryProvider).delete(challengeId);
      ref.invalidate(challengesProvider(groupId));
      if (context.mounted) context.go('/groups/$groupId');
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(challengeDetailProvider(challengeId));
    final c = detail.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('챌린지'),
        actions: [
          if (c != null && c.owner && c.status == ChallengeStatus.upcoming)
            IconButton(
              key: const Key('challenge-delete'),
              tooltip: '챌린지 삭제',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref),
            ),
        ],
      ),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (e, _) =>
            ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(challengeDetailProvider(challengeId))),
        data: (c) => RefreshIndicator(
          onRefresh: () => ref.refresh(challengeDetailProvider(challengeId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(c.title, style: Theme.of(context).textTheme.headlineSmall),
              if (c.betText.isNotEmpty) Text('내기: ${c.betText}'),
              Text('${rankingPeriodLabel(c.startDate, c.endDate)} · 목표 ${c.targetDays}일 · '
                  '${challengeStatusLabel(c.status)}'),
              if (c.status == ChallengeStatus.upcoming)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ChallengeJoinButton(groupId: groupId, challengeId: c.id, joined: c.joined),
                ),
              const SizedBox(height: 16),
              Text('참여자', style: Theme.of(context).textTheme.titleSmall),
              if (c.participants.isEmpty) const EmptyView(message: '아직 참여자가 없어요.'),
              for (final p in c.participants)
                ListTile(
                  key: Key('participant-${p.userId}'),
                  leading: Text('${p.rank}위'),
                  title: Text(p.me ? '${p.nickname} (나)' : p.nickname),
                  subtitle: Text('${p.achievedDays}/${c.targetDays}일 달성'),
                  trailing: Text(_resultLabel(c.status, p.success)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
