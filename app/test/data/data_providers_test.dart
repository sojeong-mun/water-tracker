import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/data_providers.dart';
import 'package:water_tracker/data/models/profile.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/shared/subtypes.dart';

import '../support/fakes.dart';

void main() {
  test('프로필 저장은 서버 응답으로 상태를 바꾼다', () async {
    final repo = FakeProfileRepository();
    final container = ProviderContainer.test(overrides: [
      profileRepositoryProvider.overrideWithValue(repo),
    ]);
    final sub = container.listen(profileProvider, (_, _) {});

    await container.read(profileProvider.future);
    await container.read(profileProvider.notifier).save(const ProfileUpdate(nickname: '새닉'));

    expect(sub.read().value!.nickname, '새닉');
    expect(repo.updates.single.nickname, '새닉');
  });

  test('세부 종류 교체는 해당 카테고리만 바꾼다', () async {
    final repo = FakeSubTypeRepository();
    final container = ProviderContainer.test(overrides: [
      subTypeRepositoryProvider.overrideWithValue(repo),
    ]);
    final sub = container.listen(subTypesProvider, (_, _) {});

    await container.read(subTypesProvider.future);
    await container
        .read(subTypesProvider.notifier)
        .replace('coffee', const [SubTypeItem(id: 'decaf', label: '디카프', isDefault: false)]);

    final value = sub.read().value!;
    expect(value['coffee']!.single.id, 'decaf');
    expect(value['tea'], defaultSubTypes['tea']);
  });
}
