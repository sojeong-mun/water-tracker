import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/profile.dart';
import '../../notifications/reminder_scheduler.dart';
import '../../notifications/reminder_times.dart';
import '../my_actions.dart';

String _hm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parse(String value) {
  final minutes = parseHm(value) ?? 0;
  return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

class NotificationSection extends ConsumerWidget {
  const NotificationSection({super.key, required this.profile});

  final Profile profile;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool enable) async {
    if (enable) {
      final messenger = ScaffoldMessenger.of(context);
      final granted = await ref.read(reminderSchedulerProvider).requestPermission();
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('알림 권한이 꺼져 있어요. 휴대폰 설정에서 알림을 허용해 주세요.')),
        );
        return;
      }
    }
    if (context.mounted) await saveProfile(context, ref, ProfileUpdate(notiEnabled: enable));
  }

  Future<void> _editWindow(BuildContext context, WidgetRef ref) async {
    final start = await showTimePicker(
      context: context,
      initialTime: _parse(profile.notiStart),
      helpText: '알림 시작 시각',
    );
    if (start == null || !context.mounted) return;
    final end = await showTimePicker(context: context, initialTime: _parse(profile.notiEnd), helpText: '알림 종료 시각');
    if (end == null || !context.mounted) return;
    await saveProfile(context, ref, ProfileUpdate(notiStart: _hm(start), notiEnd: _hm(end)));
  }

  Future<void> _editInterval(BuildContext context, WidgetRef ref) async {
    final current = nearestInterval(profile.notiIntervalMin);
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('알림 간격'),
        children: [
          for (final minutes in reminderIntervals)
            ListTile(
              key: Key('noti-interval-$minutes'),
              title: Text('$minutes분'),
              trailing: minutes == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, minutes),
            ),
        ],
      ),
    );
    if (picked != null && picked != profile.notiIntervalMin && context.mounted) {
      await saveProfile(context, ref, ProfileUpdate(notiIntervalMin: picked));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Column(children: [
        SwitchListTile(
          key: const Key('noti-toggle'),
          title: const Text('물 마시기 알림'),
          value: profile.notiEnabled,
          onChanged: (v) => _toggle(context, ref, v),
        ),
        ListTile(
          key: const Key('noti-window'),
          title: const Text('시간대'),
          trailing: Text('${profile.notiStart} – ${profile.notiEnd}'),
          onTap: () => _editWindow(context, ref),
        ),
        ListTile(
          key: const Key('noti-interval'),
          title: const Text('간격'),
          trailing: Text('${nearestInterval(profile.notiIntervalMin)}분'),
          onTap: () => _editInterval(context, ref),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            '휴대폰 절전 상태에 따라 알림이 몇 분 늦을 수 있어요.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ]),
    );
  }
}
