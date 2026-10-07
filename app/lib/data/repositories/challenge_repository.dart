import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/challenge.dart';

final challengeRepositoryProvider =
    Provider<ChallengeRepository>((ref) => ChallengeRepository(ref.watch(apiClientProvider)));

class ChallengeRepository {
  ChallengeRepository(this._api);

  final ApiClient _api;

  Future<List<ChallengeSummary>> list(String groupId) async => [
        for (final c in await _api.get('/api/v1/groups/$groupId/challenges') as List)
          ChallengeSummary.fromJson(c as Map<String, dynamic>),
      ];

  Future<ChallengeSummary> create(String groupId, ChallengeInput input) async => ChallengeSummary.fromJson(
      await _api.post('/api/v1/groups/$groupId/challenges', body: input.toJson()) as Map<String, dynamic>);

  Future<ChallengeDetail> detail(String id) async =>
      ChallengeDetail.fromJson(await _api.get('/api/v1/challenges/$id') as Map<String, dynamic>);

  Future<void> delete(String id) async => _api.delete('/api/v1/challenges/$id');

  Future<void> join(String id) async => _api.post('/api/v1/challenges/$id/participants/me');

  Future<void> cancel(String id) async => _api.delete('/api/v1/challenges/$id/participants/me');
}
