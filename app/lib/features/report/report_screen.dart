import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error_messages.dart';
import '../../core/theme.dart';
import '../../shared/clock.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/brand_header.dart';
import '../../shared/widgets/surface_card.dart';
import 'report_aggregate.dart';
import 'report_controller.dart';
import 'widgets/category_breakdown.dart';
import 'widgets/hero_amount_card.dart';
import 'widgets/hourly_chart.dart';
import 'widgets/stat_tile.dart';
import 'widgets/weekly_chart.dart';

const _weekdayNames = ['월', '화', '수', '목', '금', '토', '일'];

String _dayLabel(DateTime d) => '${d.month}월 ${d.day}일 (${_weekdayNames[d.weekday - 1]})';

String _weekLabel(DateTime monday) {
  final sunday = addDays(monday, 6);
  return '${monday.month}월 ${monday.day}일 – ${sunday.month}월 ${sunday.day}일';
}

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  ReportPeriod _period = ReportPeriod.day;
  late DateTime _anchor = dateOnly(ref.read(clockProvider)());

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  bool get _canGoNext => _period == ReportPeriod.day
      ? _anchor.isBefore(_today)
      : mondayOf(_anchor).isBefore(mondayOf(_today));

  void _move(int direction) =>
      setState(() => _anchor = addDays(_anchor, direction * (_period == ReportPeriod.day ? 1 : 7)));

  String get _title {
    final current = _period == ReportPeriod.day ? _anchor == _today : mondayOf(_anchor) == mondayOf(_today);
    return switch (_period) {
      ReportPeriod.day => current ? '오늘 리포트' : '일간 리포트',
      ReportPeriod.week => current ? '이번 주 리포트' : '주간 리포트',
    };
  }

  @override
  Widget build(BuildContext context) {
    final query = ReportQuery(_period, _anchor);
    final report = ref.watch(reportProvider(query));
    final label = _period == ReportPeriod.day ? _dayLabel(_anchor) : _weekLabel(mondayOf(_anchor));

    Widget content;
    if (report.hasValue) {
      final data = report.value!;
      content = data.current.isEmpty
          ? const SurfaceCard(child: EmptyView(message: '이 기간에는 기록이 없어요.'))
          : _period == ReportPeriod.day
              ? _DailyView(data: data)
              : _WeeklyView(data: data, today: _today);
    } else if (report.hasError) {
      content = ErrorView(message: errorMessageOf(report.error!), onRetry: () => ref.invalidate(reportProvider(query)));
    } else {
      content = const Padding(padding: EdgeInsets.only(top: 48), child: LoadingView());
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            const BrandHeader(tag: '분석', subtitle: '스마트 수분 습관'),
            SegmentedButton<ReportPeriod>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ReportPeriod.day, label: Text('일간', key: Key('report-day'))),
                ButtonSegment(value: ReportPeriod.week, label: Text('주간', key: Key('report-week'))),
              ],
              selected: {_period},
              onSelectionChanged: (s) => setState(() => _period = s.first),
            ),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(children: [
                _navButton(const Key('report-prev'), Icons.chevron_left, () => _move(-1)),
                Expanded(
                  child: Column(children: [
                    Text(_title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ]),
                ),
                _navButton(const Key('report-next'), Icons.chevron_right, _canGoNext ? () => _move(1) : null),
              ]),
            ),
            content,
          ],
        ),
      ),
    );
  }
}

Widget _navButton(Key key, IconData icon, VoidCallback? onPressed) => IconButton(
      key: key,
      icon: Icon(icon),
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primaryTint,
        foregroundColor: AppColors.primaryDeep,
        disabledBackgroundColor: AppColors.surfaceLow,
      ),
    );

class _DailyView extends StatelessWidget {
  const _DailyView({required this.data});

  final ReportData data;

  @override
  Widget build(BuildContext context) {
    final total = totalMl(data.current);
    final delta = total - totalMl(data.previous);
    final caffeine = caffeineMg(data.current);
    final caffeineDelta = caffeine - caffeineMg(data.previous);
    final peak = peakHour(data.current);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HeroAmountCard(label: '총 섭취량', amountMl: total, goalMl: data.goalMl),
      Row(children: [
        Expanded(
          child: StatTile(icon: Icons.trending_up, label: '어제 대비', value: signedMl(delta, formatMl), delta: delta),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            icon: Icons.local_cafe_outlined,
            label: '카페인 섭취',
            value: '${caffeine}mg',
            delta: caffeineDelta,
            positiveIsGood: false,
          ),
        ),
      ]),
      SurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle('시간대별 섭취', icon: Icons.bar_chart),
          const SizedBox(height: 16),
          HourlyChart(bars: aggregateByHour(data.current)),
          const SizedBox(height: 14),
          Row(children: [
            _MiniStat(label: '기록 횟수', value: '${data.current.length}회'),
            const SizedBox(width: 8),
            _MiniStat(label: '평균 간격', value: averageInterval(data.current)),
            const SizedBox(width: 8),
            _MiniStat(label: '최다 섭취 시간', value: peak == null ? '-' : '$peak시'),
          ]),
        ]),
      ),
      CategoryBreakdown(slices: aggregateByCategory(data.current)),
    ]);
  }
}

class _WeeklyView extends StatelessWidget {
  const _WeeklyView({required this.data, required this.today});

  final ReportData data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final bars = aggregateByWeekday(data.current, data.start, today);
    final stats = weeklyStats(bars, data.goalMl);
    final total = totalMl(data.current);
    final previousTotal = totalMl(data.previous);
    final delta = total - previousTotal;
    final percent = deltaPercent(total, previousTotal);
    final deltaColor = delta < 0 ? AppColors.grapefruit : AppColors.primaryDeep;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HeroAmountCard(label: '일평균 수분 섭취량', amountMl: stats.dailyAverage, goalMl: data.goalMl, unitSuffix: '/ 일'),
      Row(children: [
        Expanded(
          child: StatTile(
            icon: Icons.local_drink_outlined,
            label: '주간 총 섭취량',
            value: formatMl(total),
            caption: Row(children: [
              Icon(delta < 0 ? Icons.trending_down : Icons.trending_up, size: 16, color: deltaColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  percent == null ? signedMl(delta, formatMl) : '${signedMl(delta, formatMl)} ($percent%)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: deltaColor),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            icon: Icons.emoji_events_outlined,
            label: '목표 달성 빈도',
            value: '${stats.goalDays}/7일',
            caption: Text(
              '최대 ${formatMl(stats.maxAmount)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
        ),
      ]),
      SurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle('요일별 음수 현황', icon: Icons.calendar_view_week),
          const SizedBox(height: 4),
          Row(children: [
            Container(width: 18, height: 2, color: AppColors.secondary),
            const SizedBox(width: 6),
            Text('일일 목표 ${formatMl(data.goalMl)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 16),
          WeeklyChart(bars: bars, goalMl: data.goalMl),
        ]),
      ),
      CategoryBreakdown(slices: aggregateByCategory(data.current), caffeineMg: caffeineMg(data.current)),
    ]);
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            FittedBox(child: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
          ]),
        ),
      );
}
