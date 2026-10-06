import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/subtypes.dart';
import 'models/badge.dart';
import 'models/profile.dart';
import 'repositories/badge_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/sub_type_repository.dart';

final profileProvider = AsyncNotifierProvider.autoDispose<ProfileController, Profile>(ProfileController.new);

class ProfileController extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() => ref.watch(profileRepositoryProvider).fetch();

  Future<void> save(ProfileUpdate update) async {
    final saved = await ref.read(profileRepositoryProvider).update(update);
    state = AsyncData(saved);
  }
}

final badgesProvider =
    FutureProvider.autoDispose<List<UserBadge>>((ref) => ref.watch(badgeRepositoryProvider).fetch());

final subTypesProvider =
    AsyncNotifierProvider.autoDispose<SubTypesController, Map<String, List<SubTypeItem>>>(SubTypesController.new);

class SubTypesController extends AsyncNotifier<Map<String, List<SubTypeItem>>> {
  @override
  Future<Map<String, List<SubTypeItem>>> build() => ref.watch(subTypeRepositoryProvider).fetch();

  Future<void> replace(String categoryId, List<SubTypeItem> items) async {
    final saved = await ref.read(subTypeRepositoryProvider).replace(categoryId, items);
    state = AsyncData({...?state.value, categoryId: saved});
  }
}
