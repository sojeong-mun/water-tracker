import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_times.dart';

abstract interface class ReminderScheduler {
  Future<bool> requestPermission();

  /// 휴대폰 설정에서 앱 알림이 허용돼 있는지. 확인할 수 없으면 허용으로 본다.
  Future<bool> isPermissionGranted();

  /// 기존 예약을 모두 지우고 설정대로 다시 등록한다.
  Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin});

  Future<void> cancelAll();
}

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalReminderScheduler());

final notificationPermissionProvider =
    FutureProvider.autoDispose<bool>((ref) => ref.watch(reminderSchedulerProvider).isPermissionGranted());

class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'water_reminder',
      '물 마시기 알림',
      channelDescription: '설정한 간격마다 물 마실 시간을 알려줘요',
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    final local = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(local.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  @override
  Future<bool> isPermissionGranted() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.areNotificationsEnabled() ??
          true;
    }
    final options =
        await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.checkPermissions();
    return options?.isEnabled ?? true;
  }

  @override
  Future<void> apply({required bool enabled, required String start, required String end, required int intervalMin}) async {
    await _init();
    await _plugin.cancelAll();
    if (!enabled) return;
    final now = tz.TZDateTime.now(tz.local);
    final minutes = reminderMinutes(start: start, end: end, intervalMin: intervalMin);
    for (var i = 0; i < minutes.length; i++) {
      var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, minutes[i] ~/ 60, minutes[i] % 60);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: i,
        scheduledDate: at,
        notificationDetails: _details,
        // 정확한 알람은 별도 권한이 필요해 쓰지 않는다. 절전 상태에서 몇 분 늦을 수 있다.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: '마셔야지',
        body: '물 마실 시간이에요!',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }
}
