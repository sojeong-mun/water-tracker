import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/group.dart';
import '../../data/repositories/group_repository.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'group_actions.dart';
import 'group_providers.dart';

class GroupSettingsScreen extends ConsumerWidget {
  const GroupSettingsScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await action();
    } catch (e) {
      if (context.mounted) handleGroupError(context, container, groupId, e);
    }
  }

  void _refreshGroup(ProviderContainer container) {
    container.invalidate(groupDetailProvider(groupId));
    container.invalidate(groupsProvider);
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, GroupDetail group) async {
    final name = await showTextInputDialog(
      context,
      title: '그룹 이름 변경',
      initial: group.name,
      maxLength: 20,
      validator: validateGroupName,
    );
    if (name == null || !context.mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    await _run(context, () async {
      await ref.read(groupRepositoryProvider).rename(groupId, name.trim());
      _refreshGroup(container);
    });
  }

  Future<void> _regenerate(BuildContext context, WidgetRef ref) async {
    if (!await showConfirmDialog(context, title: '초대코드를 재발급할까요? 기존 코드는 바로 쓸 수 없게 돼요.', confirmLabel: '재발급')) {
      return;
    }
    if (!context.mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    await _run(context, () async {
      await ref.read(groupRepositoryProvider).regenerateCode(groupId);
      container.invalidate(groupDetailProvider(groupId));
    });
  }

  Future<void> _kick(BuildContext context, WidgetRef ref, MemberToday member) async {
    if (!await showConfirmDialog(context, title: '${member.nickname}님을 내보낼까요?', confirmLabel: '내보내기')) return;
    if (!context.mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    await _run(context, () async {
      await ref.read(groupRepositoryProvider).kick(groupId, member.userId);
      _refreshGroup(container);
      container.invalidate(rankingProvider);
      container.invalidate(challengesProvider(groupId));
    });
  }

  Future<void> _exit(BuildContext context, WidgetRef ref, {required bool delete}) async {
    final ok = await showConfirmDialog(
      context,
      title: delete ? '그룹을 삭제할까요? 모든 챌린지 기록도 함께 삭제돼요.' : '그룹에서 나갈까요?',
      confirmLabel: delete ? '삭제' : '나가기',
    );
    if (!ok || !context.mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    await _run(context, () async {
      final repo = ref.read(groupRepositoryProvider);
      delete ? await repo.delete(groupId) : await repo.leave(groupId);
      container.invalidate(groupsProvider);
      if (context.mounted) context.go('/groups');
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(groupDetailProvider(groupId));
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('그룹 설정')),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (e, _) =>
            ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(groupDetailProvider(groupId))),
        data: (group) => ListView(
          children: [
            if (group.owner) ...[
              ListTile(
                key: const Key('settings-rename'),
                leading: const Icon(Icons.edit_outlined),
                title: const Text('그룹 이름 변경'),
                subtitle: Text(group.name),
                onTap: () => _rename(context, ref, group),
              ),
              ListTile(
                key: const Key('settings-regenerate'),
                leading: const Icon(Icons.refresh),
                title: const Text('초대코드 재발급'),
                subtitle: const Text('기존 코드는 바로 쓸 수 없게 돼요.'),
                onTap: () => _regenerate(context, ref),
              ),
              const Divider(),
              const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text('멤버 관리')),
              for (final m in group.members.where((m) => !m.me))
                ListTile(
                  title: Text(m.nickname),
                  trailing: IconButton(
                    key: Key('kick-${m.userId}'),
                    tooltip: '내보내기',
                    icon: const Icon(Icons.person_remove_outlined),
                    onPressed: () => _kick(context, ref, m),
                  ),
                ),
              const Divider(),
            ],
            ListTile(
              key: const Key('settings-leave'),
              leading: const Icon(Icons.logout),
              title: const Text('그룹 나가기'),
              subtitle: group.owner && group.members.length > 1
                  ? const Text('방장은 가장 먼저 들어온 멤버에게 넘어가요.')
                  : null,
              onTap: () => _exit(context, ref, delete: false),
            ),
            if (group.owner)
              ListTile(
                key: const Key('settings-delete'),
                leading: Icon(Icons.delete_forever, color: error),
                title: Text('그룹 삭제', style: TextStyle(color: error)),
                onTap: () => _exit(context, ref, delete: true),
              ),
          ],
        ),
      ),
    );
  }
}
