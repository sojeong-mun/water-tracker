import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/data_providers.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/text_input_dialog.dart';
import '../auth/auth_controller.dart';
import 'my_actions.dart';
import 'widgets/badge_grid.dart';
import 'widgets/goal_section.dart';
import 'widgets/notification_section.dart';
import 'widgets/profile_card.dart';

class MyScreen extends ConsumerWidget {
  const MyScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    if (!await showConfirmDialog(context, title: '로그아웃할까요?', confirmLabel: '로그아웃')) return;
    await ref.read(authControllerProvider.notifier).logout();
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '모든 기록을 지우고 배지를 초기화할까요? 되돌릴 수 없어요.',
      confirmLabel: '초기화',
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await resetAllData(ref);
      messenger.showSnackBar(const SnackBar(content: Text('기록을 초기화했어요.')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final badges = ref.watch(badgesProvider).value ?? const [];
    final earned = badges.where((b) => b.achieved).length;
    final textTheme = Theme.of(context).textTheme;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(title, style: textTheme.titleSmall),
        );

    Widget body;
    if (profile.hasValue) {
      final p = profile.value!;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ProfileCard(profile: p, earnedBadges: earned),
          section('목표·생활 패턴'),
          GoalSection(profile: p),
          section('알림'),
          NotificationSection(profile: p),
          section('배지 $earned/${badges.length}'),
          BadgeGrid(badges: badges),
          section('계정'),
          Card(
            child: Column(children: [
              ListTile(
                key: const Key('logout'),
                leading: const Icon(Icons.logout),
                title: const Text('로그아웃'),
                onTap: () => _logout(context, ref),
              ),
              ListTile(
                key: const Key('reset-data'),
                leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                title: Text('데이터 초기화', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () => _reset(context, ref),
              ),
            ]),
          ),
        ],
      );
    } else if (profile.hasError) {
      body = ErrorView(message: errorMessageOf(profile.error!), onRetry: () => ref.invalidate(profileProvider));
    } else {
      body = const LoadingView();
    }

    return Scaffold(appBar: AppBar(title: const Text('내 정보')), body: body);
  }
}
