import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_exception.dart';
import '../../core/error_messages.dart';
import '../../data/models/drink_log.dart';
import '../../shared/categories.dart';
import '../../shared/widgets/async_states.dart';
import 'today_controller.dart';
import 'widgets/celebration_dialogs.dart';
import 'widgets/drink_entry_sheet.dart';
import 'widgets/entry_list.dart';
import 'widgets/progress_card.dart';
import 'widgets/quick_add_chips.dart';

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

  Future<void> _quickAdd(QuickAdd quick) async {
    if (quick.categoryId == DrinkCategory.water.id) {
      await _run(() => _controller.add(DrinkLogInput(categoryId: quick.categoryId, amountMl: quick.amountMl)));
      return;
    }
    final result = await showDrinkEntrySheet(context, categoryId: quick.categoryId, amountMl: quick.amountMl);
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
    final textTheme = Theme.of(context).textTheme;

    Widget body;
    if (today.hasValue) {
      final data = today.value!;
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            ProgressCard(summary: data.summary),
            const SizedBox(height: 20),
            Text('빠른 기록', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            QuickAddChips(enabled: !_busy, onTap: _quickAdd),
            const SizedBox(height: 20),
            Text('오늘 기록', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            EntryList(logs: data.logs, onTap: _edit),
          ],
        ),
      );
    } else if (today.hasError) {
      body = ErrorView(message: errorMessageOf(today.error!), onRetry: () => ref.invalidate(todayProvider));
    } else {
      body = const LoadingView();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('오늘')),
      floatingActionButton: FloatingActionButton(
        key: const Key('home-add'),
        onPressed: _busy || !today.hasValue ? null : _manualAdd,
        child: const Icon(Icons.add),
      ),
      body: body,
    );
  }
}
