import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/challenge.dart';
import '../../data/models/group.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../data/repositories/group_repository.dart';

final groupsProvider =
    FutureProvider.autoDispose<List<GroupSummary>>((ref) => ref.watch(groupRepositoryProvider).list());

final groupDetailProvider = FutureProvider.autoDispose
    .family<GroupDetail, String>((ref, groupId) => ref.watch(groupRepositoryProvider).detail(groupId));

final rankingProvider = FutureProvider.autoDispose.family<Ranking, (String, RankingWeek)>(
    (ref, key) => ref.watch(groupRepositoryProvider).ranking(key.$1, key.$2));

final challengesProvider = FutureProvider.autoDispose
    .family<List<ChallengeSummary>, String>((ref, groupId) => ref.watch(challengeRepositoryProvider).list(groupId));

final challengeDetailProvider = FutureProvider.autoDispose
    .family<ChallengeDetail, String>((ref, challengeId) => ref.watch(challengeRepositoryProvider).detail(challengeId));
