import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/models/drink_log.dart';
import '../../core/theme.dart';
import '../../shared/categories.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/brand_header.dart';
import '../../shared/widgets/surface_card.dart';
import 'caffeine_balance.dart';
import 'today_controller.dart';
import 'widgets/caffeine_alert_card.dart';
import 'widgets/celebration_dialogs.dart';
import 'widgets/drink_entry_sheet.dart';
import 'widgets/entry_list.dart';
import 'widgets/progress_card.dart';
import 'widgets/quick_log_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _busy = false;

  TodayController get _controller => ref.read(todayProvider.notifier);

  /// 저장 중에는 버튼을 막아 같은 기록이 두 번 들어가지 않게 한다.
  Future<void> _run(Future<Celebration?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final celebration = await action();
      if (celebration != null && !celebration.isEmpty && mounted) {
        await showCelebrations(context, celebration);
      }
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickAdd(String categoryId, int amountMl) async {
    if (categoryId == DrinkCategory.water.id) {
      await _run(() => _controller.add(DrinkLogInput(categoryId: categoryId, amountMl: amountMl)));
      return;
    }
    final result = await showDrinkEntrySheet(context, categoryId: categoryId, amountMl: amountMl);
    if (result?.input != null) await _run(() => _controller.add(result!.input!));
  }

  Future<void> _manualAdd() async {
    final result = await showDrinkEntrySheet(context, categoryId: DrinkCategory.water.id);
    if (result?.input != null) await _run(() => _controller.add(result!.input!));
  }

  Future<void> _edit(DrinkLog log) async {
    final result = await showDrinkEntrySheet(
      context,
      categoryId: log.categoryId,
      amountMl: log.amountMl,
      loggedAt: log.loggedAt,
      subTypeId: log.subTypeId,
      subTypeLabel: log.subTypeLabel,
      editing: true,
    );
    if (result == null) return;
    if (result.delete) {
      await _run(() async {
        await _controller.remove(log.id);
        return null;
      });
    } else {
      await _run(() => _controller.edit(log.id, result.input!));
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(todayProvider);
      await ref.read(todayProvider.future);
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);

    Widget body;
    if (today.hasValue) {
      final data = today.value!;
      final caffeine = caffeineBalanceOf(data.logs);
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            BrandHeader(tag: '오늘', trailing: StreakChip(streak: data.summary.streak)),
            ProgressCard(summary: data.summary, logs: data.logs),
            if (caffeine.needsRefill)
              CaffeineAlertCard(
                balance: caffeine,
                enabled: !_busy,
                onRefill: () => _quickAdd(DrinkCategory.water.id, caffeine.remainingMl),
              ),
            QuickLogCard(enabled: !_busy, onSubmit: _quickAdd, onDetail: _manualAdd),
            const SizedBox(height: 16),
            SectionTitle(
              '오늘의 음수 타임라인',
              icon: Icons.history,
              trailing: Text(
                '총 ${data.logs.length}회 기록',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDeep),
              ),
            ),
            const SizedBox(height: 6),
            EntryList(logs: data.logs, onTap: _edit),
          ],
        ),
      );
    } else if (today.hasError) {
      body = ErrorView(message: errorMessageOf(today.error!), onRetry: () => ref.invalidate(todayProvider));
    } else {
      body = const LoadingView();
    }

    return Scaffold(body: SafeArea(bottom: false, child: body));
  }
}
