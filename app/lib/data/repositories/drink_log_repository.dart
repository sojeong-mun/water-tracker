import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/drink_log.dart';

final drinkLogRepositoryProvider =
    Provider<DrinkLogRepository>((ref) => DrinkLogRepository(ref.watch(apiClientProvider)));

class DrinkLogRepository {
  DrinkLogRepository(this._api);

  final ApiClient _api;

  Future<List<DrinkLog>> byDate(String date) async =>
      _logs(await _api.get('/api/v1/drink-logs', query: {'date': date}));

  /// 서버 제한: from~to 최대 62일.
  Future<List<DrinkLog>> byRange(String from, String to) async =>
      _logs(await _api.get('/api/v1/drink-logs', query: {'from': from, 'to': to}));

  Future<DrinkLogChange> create(DrinkLogInput input) async =>
      DrinkLogChange.fromJson(await _api.post('/api/v1/drink-logs', body: input.toJson()) as Map<String, dynamic>);

  Future<DrinkLogChange> update(String id, DrinkLogInput input) async => DrinkLogChange.fromJson(
        await _api.patch('/api/v1/drink-logs/$id', body: input.toJson()) as Map<String, dynamic>,
      );

  Future<int> delete(String id) async =>
      (await _api.delete('/api/v1/drink-logs/$id') as Map<String, dynamic>)['streak'] as int;

  List<DrinkLog> _logs(dynamic data) =>
      (data as List<dynamic>).map((e) => DrinkLog.fromJson(e as Map<String, dynamic>)).toList();
}
