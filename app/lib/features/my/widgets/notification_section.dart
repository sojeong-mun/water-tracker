import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../data/models/profile.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../notifications/reminder_scheduler.dart';
import '../../notifications/reminder_times.dart';
import '../my_actions.dart';

String _hm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parse(String value) {
  final minutes = parseHm(value) ?? 0;
  return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

String _intervalLabel(int minutes) => switch (minutes) {
      60 => '1시간',
      90 => '1시간 30분',
      120 => '2시간',
      180 => '3시간',
      _ => '$minutes분',
    };

class NotificationSection extends ConsumerWidget {
  const NotificationSection({super.key, required this.profile});

  final Profile profile;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool enable) async {
    if (enable) {
      final messenger = ScaffoldMessenger.of(context);
      final granted = await ref.read(reminderSchedulerProvider).requestPermission();
      ref.invalidate(notificationPermissionProvider);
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = nearestInterval(profile.notiIntervalMin);
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.notifications_active_outlined, color: AppColors.primaryDeep),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('물 마시기 리마인더', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text('설정한 간격마다 물 마실 시간을 알려 줘요',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ),
          Switch(
            key: const Key('noti-toggle'),
            value: profile.notiEnabled,
            onChanged: (v) => _toggle(context, ref, v),
          ),
        ]),
        if (profile.notiEnabled) const _PermissionWarning(),
        const SizedBox(height: 16),
        const Text('알림 주기', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(999)),
          child: Row(children: [
            for (final minutes in reminderIntervals)
              Expanded(
                child: _IntervalOption(
                  key: Key('noti-interval-$minutes'),
                  label: _intervalLabel(minutes),
                  selected: minutes == current,
                  onTap: minutes == profile.notiIntervalMin
                      ? null
                      : () => saveProfile(context, ref, ProfileUpdate(notiIntervalMin: minutes)),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Material(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: const Key('noti-window'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => _editWindow(context, ref),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const Icon(Icons.nights_stay_outlined, color: AppColors.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('알림 시간대', style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('${profile.notiStart} – ${profile.notiEnd}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ]),
                ),
                const PillLabel('수정'),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '휴대폰 절전 상태에 따라 알림이 몇 분 늦을 수 있어요.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ]),
    );
  }
}

/// 알림을 켠 뒤 휴대폰 설정에서 권한을 끈 경우. 저장된 설정은 그대로 두고 안내만 한다
/// (권한을 다시 허용하면 별도 조작 없이 예약대로 알림이 온다).
class _PermissionWarning extends ConsumerStatefulWidget {
  const _PermissionWarning();

  @override
  ConsumerState<_PermissionWarning> createState() => _PermissionWarningState();
}

class _PermissionWarningState extends ConsumerState<_PermissionWarning> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(notificationPermissionProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(notificationPermissionProvider).value != false) return const SizedBox.shrink();
    return Container(
      key: const Key('noti-permission-warning'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(14)),
      child: const Row(children: [
        Icon(Icons.notifications_off_outlined, color: AppColors.textSecondary),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            '휴대폰 설정에서 알림이 꺼져 있어 리마인더가 오지 않아요. 설정 > 앱 > 마셔야지 > 알림에서 허용해 주세요.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
      ]),
    );
  }
}

class _IntervalOption extends StatelessWidget {
  const _IntervalOption({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? Colors.white : Colors.transparent,
        shape: const StadiumBorder(),
        elevation: selected ? 1 : 0,
        shadowColor: AppColors.primary.withValues(alpha: 0.3),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: FittedBox(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.primaryDeep : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
