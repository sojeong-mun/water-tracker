import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/summary.dart';

final summaryRepositoryProvider =
    Provider<SummaryRepository>((ref) => SummaryRepository(ref.watch(apiClientProvider)));

class SummaryRepository {
  SummaryRepository(this._api);

  final ApiClient _api;

  /// date를 생략하면 서버가 KST 오늘로 계산한다.
  Future<Summary> fetch({String? date}) async => Summary.fromJson(
        await _api.get('/api/v1/me/summary', query: {'date': ?date}) as Map<String, dynamic>,
      );
}
