import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error_messages.dart';
import '../../shared/clock.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import '../../shared/widgets/async_states.dart';
import 'report_aggregate.dart';
import 'report_controller.dart';
import 'widgets/category_donut.dart';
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

  @override
  Widget build(BuildContext context) {
    final query = ReportQuery(_period, _anchor);
    final report = ref.watch(reportProvider(query));
    final label = _period == ReportPeriod.day ? _dayLabel(_anchor) : _weekLabel(mondayOf(_anchor));

    Widget content;
    if (report.hasValue) {
      final data = report.value!;
      content = data.current.isEmpty
          ? const EmptyView(message: '이 기간에는 기록이 없어요.')
          : _period == ReportPeriod.day
              ? _DailyView(data: data)
              : _WeeklyView(data: data, today: _today);
    } else if (report.hasError) {
      content = ErrorView(message: errorMessageOf(report.error!), onRetry: () => ref.invalidate(reportProvider(query)));
    } else {
      content = const Padding(padding: EdgeInsets.only(top: 48), child: LoadingView());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('리포트')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<ReportPeriod>(
            segments: const [
              ButtonSegment(value: ReportPeriod.day, label: Text('일간', key: Key('report-day'))),
              ButtonSegment(value: ReportPeriod.week, label: Text('주간', key: Key('report-week'))),
            ],
            selected: {_period},
            onSelectionChanged: (s) => setState(() => _period = s.first),
          ),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(key: const Key('report-prev'), icon: const Icon(Icons.chevron_left), onPressed: () => _move(-1)),
            Expanded(child: Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
            IconButton(
              key: const Key('report-next'),
              icon: const Icon(Icons.chevron_right),
              onPressed: _canGoNext ? () => _move(1) : null,
            ),
          ]),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }
}

class _DailyView extends StatelessWidget {
  const _DailyView({required this.data});

  final ReportData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final total = totalMl(data.current);
    final delta = total - totalMl(data.previous);
    final caffeine = caffeineMg(data.current);
    final caffeineDelta = caffeine - caffeineMg(data.previous);
    final slices = aggregateByCategory(data.current);
    final peak = peakHour(data.current);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('총 섭취량', style: textTheme.labelLarge),
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(formatMl(total), style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text('/ ${formatMl(data.goalMl)}', style: textTheme.bodyMedium),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: data.goalMl == 0 ? 0 : (total / data.goalMl).clamp(0.0, 1.0)),
          ]),
        ),
      ),
      Row(children: [
        Expanded(child: StatTile(label: '어제 대비', value: signedMl(delta, formatMl), delta: delta)),
        Expanded(
          child: StatTile(label: '카페인 섭취', value: '${caffeine}mg', delta: caffeineDelta, positiveIsGood: false),
        ),
      ]),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('시간대별 섭취', style: textTheme.titleSmall),
            const SizedBox(height: 12),
            HourlyChart(bars: aggregateByHour(data.current)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _MiniStat(label: '기록 횟수', value: '${data.current.length}회'),
              _MiniStat(label: '평균 간격', value: averageInterval(data.current)),
              _MiniStat(label: '가장 많이 마신 시간', value: peak == null ? '-' : '$peak시'),
            ]),
          ]),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('카테고리 비중', style: textTheme.titleSmall),
              const Spacer(),
              Text('물 ${waterPercent(slices)}%'),
            ]),
            const SizedBox(height: 12),
            CategoryDonut(slices: slices),
          ]),
        ),
      ),
    ]);
  }
}

class _WeeklyView extends StatelessWidget {
  const _WeeklyView({required this.data, required this.today});

  final ReportData data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bars = aggregateByWeekday(data.current, data.start, today);
    final stats = weeklyStats(bars, data.goalMl);
    final total = totalMl(data.current);
    final previousTotal = totalMl(data.previous);
    final delta = total - previousTotal;
    final percent = deltaPercent(total, previousTotal);
    final caffeine = caffeineMg(data.current);
    final slices = aggregateByCategory(data.current);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('요일별 섭취', style: textTheme.titleSmall),
            const SizedBox(height: 12),
            WeeklyChart(bars: bars, goalMl: data.goalMl),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _MiniStat(label: '하루 평균', value: formatMl(stats.dailyAverage)),
              _MiniStat(label: '목표 달성', value: '${stats.goalDays}/7일'),
              _MiniStat(label: '최대', value: formatMl(stats.maxAmount)),
            ]),
          ]),
        ),
      ),
      Row(children: [
        Expanded(
          child: StatTile(
            label: '전주 대비',
            value: percent == null ? signedMl(delta, formatMl) : '${signedMl(delta, formatMl)} ($percent%)',
            delta: delta,
          ),
        ),
        Expanded(
          child: StatTile(
            label: '카페인 섭취',
            value: '${caffeine}mg',
            delta: caffeine - caffeineMg(data.previous),
            positiveIsGood: false,
          ),
        ),
      ]),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('카테고리 비중', style: textTheme.titleSmall),
            const SizedBox(height: 12),
            CategoryDonut(slices: slices),
          ]),
        ),
      ),
    ]);
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ]);
}
