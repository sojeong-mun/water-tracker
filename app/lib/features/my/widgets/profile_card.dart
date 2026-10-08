import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../data/models/profile.dart';
import '../../../shared/titles.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../../auth/validators.dart';
import '../my_actions.dart';

String _weightText(double weight) => weight == weight.roundToDouble() ? '${weight.round()}' : '$weight';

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

  Future<void> _editWeight(BuildContext context, WidgetRef ref) async {
    final value = await showTextInputDialog(
      context,
      title: '몸무게 수정',
      initial: _weightText(profile.weightKg),
      suffix: 'kg',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) {
        final weight = double.tryParse(v.trim());
        return weight == null || weight <= 0 || weight > 500 ? '몸무게는 0보다 크고 500 이하로 입력해 주세요.' : null;
      },
    );
    if (value != null && context.mounted) {
      await saveProfile(context, ref, ProfileUpdate(weightKg: double.parse(value.trim())));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SurfaceCard(
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [AppColors.primaryLight, AppColors.primary]),
          ),
          child: CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white,
            child: Text(
              profile.nickname.isEmpty ? '?' : profile.nickname.characters.first,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const SizedBox(width: 40),
          Flexible(
            child: Text(
              profile.nickname,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4),
            ),
          ),
          IconButton(
            key: const Key('edit-nickname'),
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: '닉네임 수정',
            onPressed: () => _editNickname(context, ref),
          ),
        ]),
        PillLabel(titleFor(earnedBadges), icon: Icons.emoji_events_outlined),
        const SizedBox(height: 16),
        Row(children: [
          _InfoPill(
            key: const Key('edit-weight'),
            label: '체중',
            value: _weightText(profile.weightKg),
            unit: 'kg',
            onTap: () => _editWeight(context, ref),
          ),
          const SizedBox(width: 8),
          _InfoPill(label: '획득 배지', value: '$earnedBadges', unit: '개'),
          const SizedBox(width: 8),
          _InfoPill(label: '목표 방식', value: profile.goalIsManual ? '직접' : '자동'),
        ]),
      ]),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({super.key, required this.label, required this.value, this.unit, this.onTap});

  final String label;
  final String value;
  final String? unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Material(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text.rich(TextSpan(children: [
                  TextSpan(text: value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  if (unit != null)
                    TextSpan(
                      text: unit,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                ])),
              ]),
            ),
          ),
        ),
      );
}
