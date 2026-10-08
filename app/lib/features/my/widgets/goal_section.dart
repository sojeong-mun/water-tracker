import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../data/models/profile.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../my_actions.dart';

class GoalSection extends ConsumerWidget {
  const GoalSection({super.key, required this.profile});

  final Profile profile;

  Future<void> _editGoal(BuildContext context, WidgetRef ref) async {
    final value = await showTextInputDialog(
      context,
      title: '하루 목표',
      initial: '${profile.dailyGoalMl}',
      suffix: 'ml',
      keyboardType: TextInputType.number,
      validator: (v) {
        final goal = int.tryParse(v.trim());
        return goal == null || goal < 100 || goal > 10000 ? '100~10000ml 사이로 입력해 주세요.' : null;
      },
    );
    if (value != null && context.mounted) {
      await saveProfile(context, ref, ProfileUpdate(dailyGoalMl: int.parse(value.trim())));
    }
  }

  Future<void> _editTime(BuildContext context, WidgetRef ref, String current, bool wake) async {
    final parts = current.split(':').map(int.parse).toList();
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: parts[0], minute: parts[1]));
    if (picked == null || !context.mounted) return;
    final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await saveProfile(context, ref, wake ? ProfileUpdate(wakeTime: value) : ProfileUpdate(sleepTime: value));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manual = profile.goalIsManual;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.flag, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('일일 권장 수분 목표', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(
                  formatMl(profile.dailyGoalMl),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                ),
              ]),
            ),
            FilledButton(
              key: const Key('edit-goal'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDeep,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: manual ? () => _editGoal(context, ref) : null,
              child: const Text('직접 변경'),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          key: const Key('goal-mode'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: const Text('자동 권장량 계산', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(manual ? '끄면 목표를 직접 입력해요' : '몸무게 × 33ml로 자동 계산해요'),
          value: !manual,
          onChanged: (auto) => saveProfile(context, ref, ProfileUpdate(goalIsManual: !auto)),
        ),
        const Divider(height: 16),
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
          child: Row(children: [
            Icon(Icons.schedule, size: 18, color: AppColors.primaryDeep),
            SizedBox(width: 6),
            Text('생활 패턴', style: TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        Row(children: [
          _TimePill(
            key: const Key('edit-wake'),
            label: '기상 시간',
            time: profile.wakeTime,
            icon: Icons.wb_sunny_outlined,
            onTap: () => _editTime(context, ref, profile.wakeTime, true),
          ),
          const SizedBox(width: 8),
          _TimePill(
            key: const Key('edit-sleep'),
            label: '취침 시간',
            time: profile.sleepTime,
            icon: Icons.bedtime_outlined,
            onTap: () => _editTime(context, ref, profile.sleepTime, false),
          ),
        ]),
      ]),
    );
  }
}

class _TimePill extends StatelessWidget {
  const _TimePill({super.key, required this.label, required this.time, required this.icon, required this.onTap});

  final String label;
  final String time;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Material(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text(time, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ]),
                ),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white,
                  child: Icon(icon, size: 18, color: AppColors.primaryDeep),
                ),
              ]),
            ),
          ),
        ),
      );
}
