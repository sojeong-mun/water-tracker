import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../data/models/profile.dart';
import '../../../shared/titles.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../../auth/validators.dart';
import '../my_actions.dart';

class ProfileCard extends ConsumerWidget {
  const ProfileCard({super.key, required this.profile, required this.earnedBadges});

  final Profile profile;
  final int earnedBadges;

  Future<void> _editNickname(BuildContext context, WidgetRef ref) async {
    final value = await showTextInputDialog(
      context,
      title: '닉네임 수정',
      initial: profile.nickname,
      maxLength: maxNicknameLength,
      validator: nicknameError,
    );
    if (value != null && context.mounted) await saveProfile(context, ref, ProfileUpdate(nickname: value.trim()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            child: Text(profile.nickname.isEmpty ? '?' : profile.nickname.characters.first),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(profile.nickname, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Chip(
                avatar: const Icon(Icons.emoji_events_outlined, size: 16),
                label: Text(titleFor(earnedBadges)),
                visualDensity: VisualDensity.compact,
              ),
            ]),
          ),
          IconButton(
            key: const Key('edit-nickname'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: '닉네임 수정',
            onPressed: () => _editNickname(context, ref),
          ),
        ]),
      ),
    );
  }
}
