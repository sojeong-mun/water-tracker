import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';

final accountRepositoryProvider =
    Provider<AccountRepository>((ref) => AccountRepository(ref.watch(apiClientProvider)));

class AccountRepository {
  AccountRepository(this._api);

  final ApiClient _api;

  /// 기록 전체 삭제 + 배지 미달성 초기화. 프로필·세부 종류는 유지된다.
  Future<void> resetData() async {
    await _api.post('/api/v1/me/reset-data');
  }
}
