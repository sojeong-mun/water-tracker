import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/data_providers.dart';
import '../../data/models/profile.dart';
import '../../data/repositories/account_repository.dart';
import '../groups/group_providers.dart';
import '../home/today_controller.dart';
import '../report/report_controller.dart';

/// 프로필 변경은 오늘 목표·리포트 목표선·그룹 달성 판정에도 영향을 주므로 함께 무효화한다.
void _invalidateGoalDependents(WidgetRef ref) {
  ref
    ..invalidate(todayProvider)
    ..invalidate(reportProvider)
    ..invalidate(groupsProvider)
    ..invalidate(groupDetailProvider)
    ..invalidate(rankingProvider)
    ..invalidate(challengesProvider)
    ..invalidate(challengeDetailProvider);
}

Future<void> saveProfile(BuildContext context, WidgetRef ref, ProfileUpdate update) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(profileProvider.notifier).save(update);
    _invalidateGoalDependents(ref);
  } on AppException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
  }
}

Future<void> resetAllData(WidgetRef ref) async {
  await ref.read(accountRepositoryProvider).resetData();
  _invalidateGoalDependents(ref);
}
