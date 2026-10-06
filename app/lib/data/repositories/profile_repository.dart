import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/profile.dart';

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(apiClientProvider)));

class ProfileRepository {
  ProfileRepository(this._api);

  final ApiClient _api;

  Future<Profile> fetch() async =>
      Profile.fromJson(await _api.get('/api/v1/me/profile') as Map<String, dynamic>);

  Future<Profile> update(ProfileUpdate update) async =>
      Profile.fromJson(await _api.patch('/api/v1/me/profile', body: update.toJson()) as Map<String, dynamic>);
}
