import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/challenge.dart';
import '../../../data/repositories/challenge_repository.dart';
import '../../../shared/widgets/async_states.dart';
import '../group_actions.dart';
import '../group_providers.dart';
import 'challenge_create_sheet.dart';
import 'ranking_view.dart';

String challengeStatusLabel(ChallengeStatus status) => switch (status) {
      ChallengeStatus.upcoming => '예정',
      ChallengeStatus.active => '진행 중',
      ChallengeStatus.ended => '종료',
    };

class ChallengeListView extends ConsumerWidget {
  const ChallengeListView({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenges = ref.watch(challengesProvider(groupId));
    final owner = ref.watch(groupDetailProvider(groupId)).value?.owner ?? false;
    return challenges.when(
      loading: () => const LoadingView(),
      error: (e, _) =>
          ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(challengesProvider(groupId))),
      data: (list) {
        final current = list.where((c) => c.status != ChallengeStatus.ended).toList();
        final ended = list.where((c) => c.status == ChallengeStatus.ended).toList();
        return RefreshIndicator(
          onRefresh: () => ref.refresh(challengesProvider(groupId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (current.isEmpty) ...[
                const EmptyView(message: '진행 중인 챌린지가 없어요.'),
                if (owner)
                  FilledButton.icon(
                    key: const Key('challenge-create'),
                    onPressed: () => showChallengeCreateSheet(context, groupId),
                    icon: const Icon(Icons.add),
                    label: const Text('챌린지 만들기'),
                  ),
              ],
              for (final c in current) _ChallengeCard(groupId: groupId, challenge: c),
              if (ended.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Text('지난 챌린지', style: Theme.of(context).textTheme.titleSmall),
                ),
                for (final c in ended) _ChallengeCard(groupId: groupId, challenge: c),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.groupId, required this.challenge});

  final String groupId;
  final ChallengeSummary challenge;

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    return Card(
      child: InkWell(
        onTap: () => context.go('/groups/$groupId/challenges/${c.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(c.title, style: Theme.of(context).textTheme.titleMedium)),
                Text(challengeStatusLabel(c.status)),
              ]),
              if (c.betText.isNotEmpty) Text('내기: ${c.betText}'),
              Text('${rankingPeriodLabel(c.startDate, c.endDate)} · 목표 ${c.targetDays}일 · 참여 ${c.participantCount}명'),
              if (c.myAchievedDays case final days?) _MyProgress(achievedDays: days, targetDays: c.targetDays),
              if (c.status == ChallengeStatus.upcoming)
                Align(
                  alignment: Alignment.centerRight,
                  child: ChallengeJoinButton(groupId: groupId, challengeId: c.id, joined: c.joined),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyProgress extends StatelessWidget {
  const _MyProgress({required this.achievedDays, required this.targetDays});

  final int achievedDays;
  final int targetDays;

  @override
  Widget build(BuildContext context) {
    final label = '내 진행 $achievedDays/$targetDays일';
    return Padding(
      key: const Key('challenge-my-progress'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: (achievedDays / targetDays).clamp(0, 1).toDouble(), semanticsLabel: '내 진행'),
          const SizedBox(height: 4),
          Text(achievedDays >= targetDays ? '$label · 목표 달성' : label),
        ],
      ),
    );
  }
}

class ChallengeJoinButton extends ConsumerStatefulWidget {
  const ChallengeJoinButton({super.key, required this.groupId, required this.challengeId, required this.joined});

  final String groupId;
  final String challengeId;
  final bool joined;

  @override
  ConsumerState<ChallengeJoinButton> createState() => _ChallengeJoinButtonState();
}

class _ChallengeJoinButtonState extends ConsumerState<ChallengeJoinButton> {
  bool _busy = false;

  Future<void> _toggle() async {
    setState(() => _busy = true);
    final repo = ref.read(challengeRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      widget.joined ? await repo.cancel(widget.challengeId) : await repo.join(widget.challengeId);
      container.invalidate(challengesProvider(widget.groupId));
      container.invalidate(challengeDetailProvider(widget.challengeId));
    } catch (e) {
      if (mounted) handleGroupError(context, container, widget.groupId, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy ? null : _toggle;
    return widget.joined
        ? OutlinedButton(key: const Key('challenge-cancel'), onPressed: onPressed, child: const Text('참여 취소'))
        : FilledButton(key: const Key('challenge-join'), onPressed: onPressed, child: const Text('참여하기'));
  }
}
