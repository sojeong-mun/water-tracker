import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/group.dart';
import '../../data/repositories/group_repository.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'group_providers.dart';

const maxGroupsPerUser = 3;

String? validateGroupName(String value) {
  final name = value.trim();
  return name.isEmpty || name.length > 20 ? '이름은 1~20자로 입력해 주세요.' : null;
}

void showErrorSnack(BuildContext context, Object error) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(error))));
}

Future<void> createGroupFlow(BuildContext context, WidgetRef ref) async {
  final name = await showTextInputDialog(
    context,
    title: '그룹 만들기',
    initial: '',
    maxLength: 20,
    validator: validateGroupName,
  );
  if (name == null || !context.mounted) return;
  await _enter(context, ref, () => ref.read(groupRepositoryProvider).create(name.trim()));
}

Future<void> joinGroupFlow(BuildContext context, WidgetRef ref) async {
  final code = await showTextInputDialog(
    context,
    title: '초대코드 입력',
    initial: '',
    maxLength: 8,
    validator: (v) => v.trim().length == 8 ? null : '8자리 코드를 입력해 주세요.',
  );
  if (code == null || !context.mounted) return;
  await _enter(context, ref, () => ref.read(groupRepositoryProvider).join(code.trim().toUpperCase()));
}

Future<void> _enter(BuildContext context, WidgetRef ref, Future<GroupDetail> Function() call) async {
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    final detail = await call();
    container.invalidate(groupsProvider);
    if (context.mounted) context.go('/groups/${detail.id}');
  } catch (e) {
    if (context.mounted) showErrorSnack(context, e);
  }
}
