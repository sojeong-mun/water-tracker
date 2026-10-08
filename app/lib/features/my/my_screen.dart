import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../core/theme.dart';
import '../../data/data_providers.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/brand_header.dart';
import '../../shared/widgets/surface_card.dart';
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
    Widget section(String title, IconData icon) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: SectionTitle(title, icon: icon),
        );

    Widget body;
    if (profile.hasValue) {
      final p = profile.value!;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const BrandHeader(tag: '설정'),
          ProfileCard(profile: p, earnedBadges: earned),
          section('맞춤 수분 목표', Icons.tune),
          GoalSection(profile: p),
          section('알림', Icons.notifications_none),
          NotificationSection(profile: p),
          section('배지 $earned/${badges.length}', Icons.military_tech_outlined),
          BadgeGrid(badges: badges),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(
              key: const Key('reset-data'),
              style: TextButton.styleFrom(foregroundColor: AppColors.grapefruit),
              onPressed: () => _reset(context, ref),
              child: const Text('데이터 초기화'),
            ),
            const Text('·', style: TextStyle(color: AppColors.textMuted)),
            TextButton(
              key: const Key('logout'),
              style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
              onPressed: () => _logout(context, ref),
              child: const Text('로그아웃'),
            ),
          ]),
        ],
      );
    } else if (profile.hasError) {
      body = ErrorView(message: errorMessageOf(profile.error!), onRetry: () => ref.invalidate(profileProvider));
    } else {
      body = const LoadingView();
    }

    return Scaffold(body: SafeArea(bottom: false, child: body));
  }
}
