import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/group.dart';
import '../../shared/widgets/async_states.dart';
import 'group_actions.dart';
import 'group_providers.dart';

class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(groupsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('그룹')),
      body: groups.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(groupsProvider)),
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(groupsProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (list.isEmpty)
                const EmptyView(message: '아직 참여한 그룹이 없어요.\n친구와 그룹을 만들어 서로의 기록을 응원해 보세요.'),
              for (final group in list) _GroupCard(group: group),
              const SizedBox(height: 16),
              _Actions(full: list.length >= maxGroupsPerUser),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final GroupSummary group;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(group.name),
          subtitle: Text('${group.memberCount}명 · 오늘 달성 ${group.achievedTodayCount}/${group.memberCount}'),
          trailing: group.owner
              ? const Icon(Icons.star, semanticLabel: '방장')
              : const Icon(Icons.chevron_right),
          onTap: () => context.go('/groups/${group.id}'),
        ),
      );
}

class _Actions extends ConsumerStatefulWidget {
  const _Actions({required this.full});

  final bool full;

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  bool _busy = false;

  /// 입력 창이 열린 동안과 요청 중에는 두 버튼을 모두 막아 중복 생성·참여를 방지한다.
  Future<void> _run(Future<void> Function(BuildContext, WidgetRef) flow) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await flow(context, ref);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _disabled => widget.full || _busy;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            key: const Key('group-create'),
            onPressed: _disabled ? null : () => _run(createGroupFlow),
            child: const Text('그룹 만들기'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('group-join'),
            onPressed: _disabled ? null : () => _run(joinGroupFlow),
            child: const Text('코드로 참여'),
          ),
          if (widget.full)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '그룹은 최대 3개까지 참여할 수 있어요.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            ),
        ],
      );
}
