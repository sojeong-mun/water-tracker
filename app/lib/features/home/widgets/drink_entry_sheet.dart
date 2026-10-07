import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/data_providers.dart';
import '../../../data/models/drink_log.dart';
import '../../../shared/categories.dart';
import '../../../shared/clock.dart';
import '../../../shared/format.dart';
import '../../../shared/subtypes.dart';
import 'sub_type_edit_sheet.dart';

class DrinkEntryResult {
  const DrinkEntryResult.save(DrinkLogInput this.input) : delete = false;
  const DrinkEntryResult.delete()
      : input = null,
        delete = true;

  final DrinkLogInput? input;
  final bool delete;
}

Future<DrinkEntryResult?> showDrinkEntrySheet(
  BuildContext context, {
  required String categoryId,
  int? amountMl,
  DateTime? loggedAt,
  String? subTypeId,
  String? subTypeLabel,
  bool editing = false,
}) =>
    showModalBottomSheet<DrinkEntryResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DrinkEntrySheet(
        categoryId: categoryId,
        amountMl: amountMl,
        loggedAt: loggedAt,
        subTypeId: subTypeId,
        subTypeLabel: subTypeLabel,
        editing: editing,
      ),
    );

class DrinkEntrySheet extends ConsumerStatefulWidget {
  const DrinkEntrySheet({
    super.key,
    required this.categoryId,
    required this.editing,
    this.amountMl,
    this.loggedAt,
    this.subTypeId,
    this.subTypeLabel,
  });

  final String categoryId;
  final int? amountMl;

  /// 수정 시 원래 기록 시각(UTC). 새 기록이면 null.
  final DateTime? loggedAt;
  final String? subTypeId;
  final String? subTypeLabel;
  final bool editing;

  @override
  ConsumerState<DrinkEntrySheet> createState() => _DrinkEntrySheetState();
}

class _DrinkEntrySheetState extends ConsumerState<DrinkEntrySheet> {
  late String _categoryId = widget.categoryId;
  late final _amount = TextEditingController(text: widget.amountMl?.toString() ?? '');
  late DateTime _date;
  late TimeOfDay _time;
  String? _subTypeId;
  String? _subTypeLabel;
  String? _error;

  @override
  void initState() {
    super.initState();
    final base = widget.loggedAt?.toLocal() ?? ref.read(clockProvider)();
    _date = DateTime(base.year, base.month, base.day);
    _time = TimeOfDay(hour: base.hour, minute: base.minute);
    _subTypeId = widget.subTypeId;
    _subTypeLabel = widget.subTypeLabel;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int? get _amountValue => int.tryParse(_amount.text.trim());

  void _selectCategory(String id) => setState(() {
        _categoryId = id;
        _subTypeId = null;
        _subTypeLabel = null;
      });

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    final amount = _amountValue;
    if (amount == null || amount < 1 || amount > DrinkCategory.maxAmountMl) {
      setState(() => _error = '1~5000ml 사이로 입력해 주세요.');
      return;
    }
    final loggedAt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    // 서버는 현재+5분 이후 시각을 거절한다. 그 전에 사용자에게 알린다.
    if (loggedAt.isAfter(ref.read(clockProvider)().add(const Duration(minutes: 5)))) {
      setState(() => _error = '아직 오지 않은 시각은 기록할 수 없어요.');
      return;
    }
    Navigator.of(context).pop(DrinkEntryResult.save(DrinkLogInput(
      categoryId: _categoryId,
      amountMl: amount,
      loggedAt: loggedAt,
      subTypeId: _subTypeId,
      subTypeLabel: _subTypeLabel,
    )));
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('이 기록을 삭제할까요?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(
            key: const Key('entry-delete-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) Navigator.of(context).pop(const DrinkEntryResult.delete());
  }

  @override
  Widget build(BuildContext context) {
    final category = DrinkCategory.byId(_categoryId);
    final isWater = category == DrinkCategory.water;
    final amount = _amountValue;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.editing ? '기록 수정' : '음료 기록', style: textTheme.titleLarge),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final c in DrinkCategory.all)
                  ChoiceChip(
                    key: Key('entry-category-${c.id}'),
                    avatar: Icon(c.icon, size: 18, color: c.color),
                    label: Text(c.label),
                    selected: c.id == _categoryId,
                    onSelected: (_) => _selectCategory(c.id),
                  ),
              ],
            ),
            if (!isWater) ...[
              const SizedBox(height: 16),
              Text('종류', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              _SubTypeChoices(
                categoryId: _categoryId,
                selectedId: _subTypeId,
                onSelected: (item) => setState(() {
                  final deselect = item.id == _subTypeId;
                  _subTypeId = deselect ? null : item.id;
                  _subTypeLabel = deselect ? null : item.label;
                }),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final preset in sizePresets[_categoryId]!)
                    ChoiceChip(
                      key: Key('entry-preset-${preset.ml}'),
                      label: Text('${preset.label} ${preset.ml}ml'),
                      selected: amount == preset.ml,
                      onSelected: (_) => setState(() {
                        _amount.text = '${preset.ml}';
                        _error = null;
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              key: const Key('entry-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '마신 양', suffixText: 'ml', errorText: _error),
              onChanged: (_) => setState(() => _error = null),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: const Text('마신 시각'),
              trailing: Text(formatTime(DateTime(0, 1, 1, _time.hour, _time.minute)), style: textTheme.titleMedium),
              onTap: _pickTime,
            ),
            if (!isWater && amount != null && amount > 0)
              _CaffeineInfo(
                key: const Key('entry-caffeine'),
                caffeineMg: calcCaffeineMg(_subTypeId, _categoryId, amount),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.editing)
                  TextButton(
                    key: const Key('entry-delete'),
                    onPressed: _confirmDelete,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    child: const Text('삭제'),
                  ),
                const Spacer(),
                FilledButton(key: const Key('entry-save'), onPressed: _save, child: const Text('저장')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTypeChoices extends ConsumerWidget {
  const _SubTypeChoices({required this.categoryId, required this.selectedId, required this.onSelected});

  final String categoryId;
  final String? selectedId;
  final ValueChanged<SubTypeItem> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subTypes = ref.watch(subTypesProvider);
    final items = subTypes.value?[categoryId] ?? defaultSubTypes[categoryId] ?? const <SubTypeItem>[];
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final item in items)
          ChoiceChip(
            key: Key('entry-subtype-${item.id}'),
            label: Text(item.label),
            selected: item.id == selectedId,
            onSelected: (_) => onSelected(item),
          ),
        ActionChip(
          key: const Key('entry-subtype-edit'),
          avatar: const Icon(Icons.edit, size: 16),
          label: const Text('종류 편집'),
          onPressed: () => showSubTypeEditSheet(context, categoryId),
        ),
      ],
    );
  }
}

class _CaffeineInfo extends StatelessWidget {
  const _CaffeineInfo({super.key, required this.caffeineMg});

  final int caffeineMg;

  @override
  Widget build(BuildContext context) {
    final text = caffeineMg == 0
        ? '카페인이 없는 음료예요.'
        : '카페인 약 ${caffeineMg}mg · 물 ${formatMl(calcExtraWaterMl(caffeineMg))}를 더 마시면 좋아요.';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          const Icon(Icons.info_outline, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ]),
      ),
    );
  }
}
