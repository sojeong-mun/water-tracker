import 'package:flutter/material.dart';

import '../../../shared/format.dart';
import '../today_controller.dart';

/// 웹 GoalCompleteModal 문구.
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
}
