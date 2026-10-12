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

class ChallengeDetailScreen extends ConsumerStatefulWidget {
  const ChallengeDetailScreen({super.key, required this.groupId, required this.challengeId});

  final String groupId;
  final String challengeId;

  @override
  ConsumerState<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends ConsumerState<ChallengeDetailScreen> {
  String get groupId => widget.groupId;
  String get challengeId => widget.challengeId;
  bool _deleting = false;

  Widget _result(BuildContext context, ChallengeStatus status, bool success) {
    final scheme = Theme.of(context).colorScheme;
    if (success) return _badge('성공', Icons.check_circle, scheme.primary, bold: true);
    return switch (status) {
      ChallengeStatus.ended => _badge('실패', Icons.cancel, scheme.error),
      ChallengeStatus.active => const Text('도전 중'),
      ChallengeStatus.upcoming => const SizedBox.shrink(),
    };
  }

  Widget _badge(String label, IconData icon, Color color, {bool bold = false}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color, semanticLabel: label),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontWeight: bold ? FontWeight.bold : null)),
        ],
      );

  Future<void> _delete() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final ok = await showConfirmDialog(context, title: '챌린지를 삭제할까요?', confirmLabel: '삭제');
    if (!ok) return;
    setState(() => _deleting = true);
    try {
      await ref.read(challengeRepositoryProvider).delete(challengeId);
      container.invalidate(challengesProvider(groupId));
      if (mounted) context.go('/groups/$groupId');
    } catch (e) {
      if (mounted) handleGroupError(context, container, groupId, e);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  /// 챌린지가 삭제됐거나 그룹에서 나간 경우. 그룹까지 사라졌는지는 그룹 상세 화면이 판단한다.
  void _leaveIfGone(AsyncValue<ChallengeDetail> next) {
    if (next.isLoading || !next.hasError || !isNotFound(next.error!)) return;
    ref.invalidate(challengesProvider(groupId));
    ref.invalidate(groupDetailProvider(groupId));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('챌린지를 찾을 수 없어요.')));
    context.go('/groups/$groupId');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(challengeDetailProvider(challengeId), (_, next) => _leaveIfGone(next));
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
              onPressed: _deleting ? null : _delete,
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
                  trailing: _result(context, c.status, p.success),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
