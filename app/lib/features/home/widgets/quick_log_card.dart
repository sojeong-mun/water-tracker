import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../../../shared/subtypes.dart';
import '../../../shared/widgets/surface_card.dart';

typedef QuickLogSubmit = void Function(String categoryId, int amountMl);

const _minAmount = 50;
const _maxAmount = 1000;
const _step = 50;

const _waterPresets = [
  SizePreset('종이컵', 150),
  SizePreset('기본 머그', 250),
  SizePreset('톨 사이즈', 355),
  SizePreset('텀블러', 500),
];

List<SizePreset> _presetsOf(String categoryId) => sizePresets[categoryId] ?? _waterPresets;

/// 음료 종류·양을 고르고 한 번에 기록한다. 물이 아니면 세부 종류 선택 시트로 이어진다.
class QuickLogCard extends StatefulWidget {
  const QuickLogCard({super.key, required this.enabled, required this.onSubmit, required this.onDetail});

  final bool enabled;
  final QuickLogSubmit onSubmit;
  final VoidCallback onDetail;

  @override
  State<QuickLogCard> createState() => _QuickLogCardState();
}

class _QuickLogCardState extends State<QuickLogCard> {
  DrinkCategory _category = DrinkCategory.water;
  int _amount = 250;

  void _selectCategory(DrinkCategory category) => setState(() {
        _category = category;
        _amount = _presetsOf(category.id)[1].ml;
      });

  void _setAmount(int value) => setState(() => _amount = value.clamp(_minAmount, _maxAmount));

  @override
  Widget build(BuildContext context) {
    final isWater = _category == DrinkCategory.water;
    final effective = (_amount * _category.factor).round();
    final caffeine = calcCaffeineMg(null, _category.id, _amount);

    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                'QUICK LOG',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: 2),
              Text('지금 마신 음료 기록하기', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ),
          IconButton(
            key: const Key('home-add'),
            tooltip: '시간·종류 직접 입력',
            onPressed: widget.enabled ? widget.onDetail : null,
            icon: const Icon(Icons.edit_calendar_outlined, color: AppColors.primaryDeep),
          ),
        ]),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final category in DrinkCategory.all)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _CategoryPill(
                  key: Key('quick-cat-${category.id}'),
                  category: category,
                  selected: category == _category,
                  onTap: () => _selectCategory(category),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(22)),
          child: Column(children: [
            Row(children: [
              const Text('한 번에 마신 양', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              const Spacer(),
              Text(
                formatNumber(_amount),
                key: const Key('quick-amount'),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
              ),
              const SizedBox(width: 2),
              const Text('ml', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDeep)),
            ]),
            Row(children: [
              _RoundIconButton(
                key: const Key('quick-minus'),
                icon: Icons.remove,
                onTap: _amount > _minAmount ? () => _setAmount(_amount - _step) : null,
              ),
              Expanded(
                child: Slider(
                  value: _amount.toDouble(),
                  min: _minAmount.toDouble(),
                  max: _maxAmount.toDouble(),
                  divisions: (_maxAmount - _minAmount) ~/ 10,
                  onChanged: (v) => _setAmount(v.round()),
                ),
              ),
              _RoundIconButton(
                key: const Key('quick-plus'),
                icon: Icons.add,
                onTap: _amount < _maxAmount ? () => _setAmount(_amount + _step) : null,
              ),
            ]),
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
              for (final preset in _presetsOf(_category.id))
                _PresetChip(
                  key: Key('quick-amount-${preset.ml}'),
                  preset: preset,
                  selected: preset.ml == _amount,
                  onTap: () => _setAmount(preset.ml),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.science_outlined, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text('섭취 유효 수분 +${formatMl(effective)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryDeep)),
          const Spacer(),
          Text('예상 카페인 ${caffeine}mg', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: DecoratedBox(
            decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(999)), boxShadow: AppShadows.raised),
            child: FilledButton.icon(
              key: const Key('quick-submit'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: widget.enabled ? () => widget.onSubmit(_category.id, _amount) : null,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(isWater ? '+${formatMl(_amount)} 즉시 기록하기' : '+${formatMl(_amount)} 종류 골라 기록하기'),
            ),
          ),
        ),
      ]),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({super.key, required this.category, required this.selected, required this.onTap});

  final DrinkCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.primary : AppColors.surfaceLow,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(category.icon, size: 18, color: selected ? Colors.white : category.color),
              const SizedBox(width: 6),
              Text(
                category.label,
                style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : AppColors.text),
              ),
            ]),
          ),
        ),
      );
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({super.key, required this.preset, required this.selected, required this.onTap});

  final SizePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.primaryTint : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.primary : AppColors.secondary.withValues(alpha: 0.3)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(children: [
              Text('${preset.ml}ml', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              Text(preset.label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ]),
          ),
        ),
      );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 1,
        shadowColor: AppColors.primary.withValues(alpha: 0.3),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: onTap == null ? AppColors.outline : AppColors.text),
          ),
        ),
      );
}
