import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../data/data_providers.dart';
import '../../../shared/categories.dart';
import '../../../shared/clock.dart';
import '../../../shared/subtypes.dart';

Future<void> showSubTypeEditSheet(BuildContext context, String categoryId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SubTypeEditSheet(categoryId: categoryId),
    );

class SubTypeEditSheet extends ConsumerStatefulWidget {
  const SubTypeEditSheet({super.key, required this.categoryId});

  final String categoryId;

  @override
  ConsumerState<SubTypeEditSheet> createState() => _SubTypeEditSheetState();
}

class _SubTypeEditSheetState extends ConsumerState<SubTypeEditSheet> {
  final _newLabel = TextEditingController();
  late List<SubTypeItem> _items;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(subTypesProvider).value?[widget.categoryId] ?? defaultSubTypes[widget.categoryId]!;
    _items = List.of(current);
  }

  @override
  void dispose() {
    _newLabel.dispose();
    super.dispose();
  }

  bool _isDuplicate(String label) => _items.any((i) => i.label == label);

  void _add() {
    final label = _newLabel.text.trim();
    if (label.isEmpty || _isDuplicate(label)) return;
    setState(() {
      _items.add(SubTypeItem(
        id: 'custom-${ref.read(clockProvider)().millisecondsSinceEpoch}',
        label: label,
        isDefault: false,
      ));
      _newLabel.clear();
    });
  }

  Future<void> _rename(int index) async {
    final controller = TextEditingController(text: _items[index].label);
    final label = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('이름 바꾸기'),
        content: TextField(controller: controller, maxLength: maxSubTypeLabel, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('확인')),
        ],
      ),
    );
    controller.dispose();
    if (label == null || label.isEmpty || !mounted) return;
    setState(() {
      final old = _items[index];
      _items[index] = SubTypeItem(id: old.id, label: label, isDefault: old.isDefault);
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(subTypesProvider.notifier).replace(widget.categoryId, _items);
      navigator.pop();
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = DrinkCategory.byId(widget.categoryId);
    final label = _newLabel.text.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${category.label} 종류 편집', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (var i = 0; i < _items.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_items[i].label),
                onTap: () => _rename(i),
                trailing: IconButton(
                  key: Key('subtype-remove-${_items[i].id}'),
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => setState(() => _items.removeAt(i)),
                ),
              ),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('subtype-new'),
                  controller: _newLabel,
                  maxLength: maxSubTypeLabel,
                  decoration: const InputDecoration(labelText: '새 종류'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              IconButton(
                key: const Key('subtype-add'),
                icon: const Icon(Icons.add_circle),
                onPressed: label.isEmpty || _isDuplicate(label) ? null : _add,
              ),
            ]),
            Row(children: [
              TextButton(
                key: const Key('subtype-reset'),
                onPressed: () => setState(() => _items = List.of(defaultSubTypes[widget.categoryId]!)),
                child: const Text('기본값으로 되돌리기'),
              ),
              const Spacer(),
              FilledButton(
                key: const Key('subtype-save'),
                onPressed: _saving ? null : _save,
                child: const Text('저장'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
