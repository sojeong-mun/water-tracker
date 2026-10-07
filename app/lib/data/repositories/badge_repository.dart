import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/badge.dart';

final badgeRepositoryProvider = Provider<BadgeRepository>((ref) => BadgeRepository(ref.watch(apiClientProvider)));

class BadgeRepository {
  BadgeRepository(this._api);

  final ApiClient _api;

  Future<List<UserBadge>> fetch() async => (await _api.get('/api/v1/me/badges') as List<dynamic>)
      .map((e) => UserBadge.fromJson(e as Map<String, dynamic>))
      .toList();
}
