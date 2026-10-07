import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../../shared/subtypes.dart';

final subTypeRepositoryProvider =
    Provider<SubTypeRepository>((ref) => SubTypeRepository(ref.watch(apiClientProvider)));

class SubTypeRepository {
  SubTypeRepository(this._api);

  final ApiClient _api;

  /// 키는 coffee·tea·drink. 사용자가 비운 카테고리는 빈 목록으로 온다.
  Future<Map<String, List<SubTypeItem>>> fetch() async {
    final data = await _api.get('/api/v1/me/sub-types') as Map<String, dynamic>;
    return data.map((key, value) => MapEntry(key, _items(value)));
  }

  Future<List<SubTypeItem>> replace(String categoryId, List<SubTypeItem> items) async => _items(
        await _api.put('/api/v1/me/sub-types/$categoryId', body: {
          'items': items.map((i) => i.toJson()).toList(),
        }),
      );

  List<SubTypeItem> _items(dynamic data) =>
      (data as List<dynamic>).map((e) => SubTypeItem.fromJson(e as Map<String, dynamic>)).toList();
}
