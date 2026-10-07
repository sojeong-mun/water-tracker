import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_storage.dart';
import '../config.dart';
import 'api_client.dart';
import 'api_dio.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

/// 인터셉터가 refresh 실패를 알릴 때마다 증가한다. AuthController가 구독해 로그아웃 상태로 바꾼다.
final sessionExpiredProvider = NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notify() => state++;
}

final dioProvider = Provider<Dio>((ref) => createApiDio(
      baseUrl: AppConfig.apiBaseUrl,
      storage: ref.watch(tokenStorageProvider),
      onSessionExpired: () => ref.read(sessionExpiredProvider.notifier).notify(),
    ));

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));
