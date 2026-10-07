import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/profile.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../my_actions.dart';

String _weightText(double weight) => weight == weight.roundToDouble() ? '${weight.round()}' : '$weight';

class GoalSection extends ConsumerWidget {
  const GoalSection({super.key, required this.profile});

  final Profile profile;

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
    return Card(
      child: Column(children: [
        ListTile(
          key: const Key('edit-weight'),
          title: const Text('몸무게'),
          trailing: Text('${_weightText(profile.weightKg)}kg'),
          onTap: () => _editWeight(context, ref),
        ),
        ListTile(
          title: const Text('목표 방식'),
          trailing: SegmentedButton<bool>(
            key: const Key('goal-mode'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('자동')),
              ButtonSegment(value: true, label: Text('수동')),
            ],
            selected: {profile.goalIsManual},
            onSelectionChanged: (s) => saveProfile(context, ref, ProfileUpdate(goalIsManual: s.first)),
          ),
        ),
        ListTile(
          key: const Key('edit-goal'),
          title: const Text('하루 목표'),
          subtitle: profile.goalIsManual ? null : const Text('몸무게 × 33ml로 자동 계산해요'),
          trailing: Text(formatMl(profile.dailyGoalMl)),
          onTap: profile.goalIsManual ? () => _editGoal(context, ref) : null,
        ),
        const Divider(height: 1),
        ListTile(
          key: const Key('edit-wake'),
          title: const Text('기상 시각'),
          trailing: Text(profile.wakeTime),
          onTap: () => _editTime(context, ref, profile.wakeTime, true),
        ),
        ListTile(
          key: const Key('edit-sleep'),
          title: const Text('취침 시각'),
          trailing: Text(profile.sleepTime),
          onTap: () => _editTime(context, ref, profile.sleepTime, false),
        ),
      ]),
    );
  }
}
