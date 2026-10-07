import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/group.dart';
import '../group_actions.dart';
import '../invite_sharer.dart';

String inviteMessage(GroupDetail group) =>
    '물 마시기 그룹 "${group.name}"에 초대해요!\n초대코드: ${group.inviteCode}\n앱 > 그룹 > 코드로 참여에서 입력해 주세요.';

Future<void> showInviteDialog(BuildContext context, WidgetRef ref, GroupDetail group) => showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('친구 초대'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('친구가 앱의 그룹 탭에서 이 코드를 입력하면 참여해요.'),
            const SizedBox(height: 16),
            SelectableText(
              group.inviteCode,
              key: const Key('invite-code'),
              style: Theme.of(dialogContext).textTheme.headlineMedium?.copyWith(letterSpacing: 4),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('invite-copy'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: group.inviteCode));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('초대코드를 복사했어요.')));
              }
            },
            child: const Text('복사'),
          ),
          FilledButton(
            key: const Key('invite-share'),
            onPressed: () async {
              try {
                await ref.read(inviteSharerProvider).share(inviteMessage(group));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                if (context.mounted) showErrorSnack(context, e);
              }
            },
            child: const Text('공유'),
          ),
        ],
      ),
    );
