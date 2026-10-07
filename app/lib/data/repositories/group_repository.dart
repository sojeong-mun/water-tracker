import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/group.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) => GroupRepository(ref.watch(apiClientProvider)));

class GroupRepository {
  GroupRepository(this._api);

  final ApiClient _api;

  Future<List<GroupSummary>> list() async => [
        for (final g in await _api.get('/api/v1/groups') as List) GroupSummary.fromJson(g as Map<String, dynamic>),
      ];

  Future<GroupDetail> create(String name) async =>
      GroupDetail.fromJson(await _api.post('/api/v1/groups', body: {'name': name}) as Map<String, dynamic>);

  Future<GroupDetail> join(String inviteCode) async => GroupDetail.fromJson(
      await _api.post('/api/v1/groups/join', body: {'inviteCode': inviteCode}) as Map<String, dynamic>);

  Future<GroupDetail> detail(String id) async =>
      GroupDetail.fromJson(await _api.get('/api/v1/groups/$id') as Map<String, dynamic>);

  Future<GroupDetail> rename(String id, String name) async =>
      GroupDetail.fromJson(await _api.patch('/api/v1/groups/$id', body: {'name': name}) as Map<String, dynamic>);

  Future<void> delete(String id) async => _api.delete('/api/v1/groups/$id');

  Future<String> regenerateCode(String id) async =>
      (await _api.post('/api/v1/groups/$id/invite-code') as Map<String, dynamic>)['inviteCode'] as String;

  Future<void> leave(String id) async => _api.delete('/api/v1/groups/$id/members/me');

  Future<void> kick(String id, String userId) async => _api.delete('/api/v1/groups/$id/members/$userId');

  Future<Ranking> ranking(String id, RankingWeek week) async => Ranking.fromJson(
      await _api.get('/api/v1/groups/$id/ranking', query: {'week': week.query}) as Map<String, dynamic>);
}
