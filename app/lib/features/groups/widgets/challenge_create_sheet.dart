import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/challenge.dart';
import '../../../data/repositories/challenge_repository.dart';
import '../../../shared/clock.dart';
import '../../../shared/dates.dart';
import '../group_providers.dart';

Future<void> showChallengeCreateSheet(BuildContext context, String groupId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ChallengeCreateSheet(groupId: groupId),
    );

class ChallengeCreateSheet extends ConsumerStatefulWidget {
  const ChallengeCreateSheet({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<ChallengeCreateSheet> createState() => _ChallengeCreateSheetState();
}

class _ChallengeCreateSheetState extends ConsumerState<ChallengeCreateSheet> {
  final _title = TextEditingController();
  final _bet = TextEditingController();
  final _days = TextEditingController(text: '7');
  final _target = TextEditingController(text: '5');

  // 서버는 KST 기준으로 "시작일 ≥ 내일"을 검사한다. 기기 시간대가 KST가 아니면 400이 날 수 있다.
  late DateTime _start = addDays(_today, 1);
  String? _error;
  bool _saving = false;

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  @override
  void dispose() {
    _title.dispose();
    _bet.dispose();
    _days.dispose();
    _target.dispose();
    super.dispose();
  }

  String? _validate() {
    final title = _title.text.trim();
    if (title.isEmpty || title.length > 20) return '제목은 1~20자로 입력해 주세요.';
    if (_bet.text.trim().length > 50) return '내기 문구는 50자 이내로 입력해 주세요.';
    final days = int.tryParse(_days.text.trim());
    if (days == null || days < 1 || days > 31) return '기간은 1~31일로 입력해 주세요.';
    final target = int.tryParse(_target.text.trim());
    if (target == null || target < 1 || target > days) return '목표 일수는 1일부터 기간 이내로 입력해 주세요.';
    return null;
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: addDays(_today, 1),
      lastDate: addDays(_today, 60),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _submit() async {
    final error = _validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final days = int.parse(_days.text.trim());
    setState(() {
      _saving = true;
      _error = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(challengeRepositoryProvider).create(
            widget.groupId,
            ChallengeInput(
              title: _title.text.trim(),
              betText: _bet.text.trim(),
              startDate: ymd(_start),
              endDate: ymd(addDays(_start, days - 1)),
              targetDays: int.parse(_target.text.trim()),
            ),
          );
      container.invalidate(challengesProvider(widget.groupId));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessageOf(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('챌린지 만들기', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              key: const Key('challenge-title'),
              controller: _title,
              maxLength: 20,
              decoration: const InputDecoration(labelText: '제목'),
            ),
            TextField(
              key: const Key('challenge-bet'),
              controller: _bet,
              maxLength: 50,
              decoration: const InputDecoration(labelText: '내기 (선택)', hintText: '예: 진 사람이 커피 사기'),
            ),
            ListTile(
              key: const Key('challenge-start'),
              contentPadding: EdgeInsets.zero,
              title: const Text('시작일'),
              trailing: Text('${_start.month}월 ${_start.day}일'),
              onTap: _pickStart,
            ),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('challenge-days'),
                  controller: _days,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '기간', suffixText: '일'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('challenge-target'),
                  controller: _target,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '목표 달성', suffixText: '일'),
                ),
              ),
            ]),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('challenge-submit'),
              onPressed: _saving ? null : _submit,
              child: const Text('만들기'),
            ),
          ],
        ),
      ),
    );
  }
}
