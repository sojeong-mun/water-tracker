import 'package:flutter/material.dart';

import '../../../shared/format.dart';
import '../today_controller.dart';

/// 웹 GoalCompleteModal·BadgeAchievedModal 문구. 목표 달성 → 배지 순서로 하나씩 띄운다.
Future<void> showCelebrations(BuildContext context, Celebration celebration) async {
  if (celebration.goalReached && context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.celebration, size: 40),
        title: Text('${formatMl(celebration.goalMl)} 다 채웠어요 🎉'),
        content: Text(
          celebration.streak > 1
              ? '연속 ${celebration.streak}일 달성이에요.\n내일도 이 페이스를 유지해볼까요?'
              : '오늘 목표를 달성했어요!\n내일도 도전해볼까요?',
          textAlign: TextAlign.center,
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('좋아요'))],
      ),
    );
  }
  for (final badge in celebration.badges) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.military_tech, size: 40),
        title: Column(children: [
          Text('신규 배지 획득!', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(badge.label),
        ]),
        content: Text(badge.message, textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('좋아요'))],
      ),
    );
  }
}
