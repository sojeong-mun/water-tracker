import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/group.dart';
import '../../../shared/dates.dart';
import '../../../shared/widgets/async_states.dart';
import '../group_providers.dart';

String rankingPeriodLabel(String start, String end) {
  final s = parseYmd(start);
  final e = parseYmd(end);
  return '${s.month}월 ${s.day}일 – ${e.month}월 ${e.day}일';
}

class RankingView extends ConsumerStatefulWidget {
  const RankingView({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<RankingView> createState() => _RankingViewState();
}

class _RankingViewState extends ConsumerState<RankingView> {
  RankingWeek _week = RankingWeek.thisWeek;

  @override
  Widget build(BuildContext context) {
    final key = (widget.groupId, _week);
    final ranking = ref.watch(rankingProvider(key));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(rankingProvider(key).future),
      child: ListView(
        // 항목이 적어도 당겨서 새로고침이 동작하도록 항상 스크롤 허용
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<RankingWeek>(
            segments: const [
              ButtonSegment(value: RankingWeek.thisWeek, label: Text('이번 주', key: Key('ranking-this'))),
              ButtonSegment(value: RankingWeek.lastWeek, label: Text('지난 주', key: Key('ranking-last'))),
            ],
            selected: {_week},
            onSelectionChanged: (s) => setState(() => _week = s.first),
          ),
          const SizedBox(height: 12),
          ranking.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(rankingProvider(key))),
            data: (r) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(rankingPeriodLabel(r.weekStart, r.weekEnd), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                if (r.entries.isEmpty) const EmptyView(message: '아직 랭킹이 없어요.'),
                for (final e in r.entries) _RankingTile(entry: e),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RankingTile extends StatelessWidget {
  const _RankingTile({required this.entry});

  final RankingEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final top = entry.rank <= 3;
    return Card(
      color: entry.me ? colors.primaryContainer : null,
      child: ListTile(
        leading: Text(
          '${entry.rank}위',
          style: TextStyle(fontWeight: top ? FontWeight.bold : FontWeight.normal, color: top ? colors.primary : null),
        ),
        title: Text(entry.me ? '${entry.nickname} (나)' : entry.nickname),
        subtitle: Text('${entry.achievedDays}일 달성 · 평균 ${entry.avgRatePercent}%'),
      ),
    );
  }
}
