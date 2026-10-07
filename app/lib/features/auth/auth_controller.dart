import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_providers.dart';
import '../../core/api/app_exception.dart';
import '../../core/auth/token_storage.dart';
import '../../data/repositories/auth_repository.dart';
import '../notifications/reminder_scheduler.dart';
import 'social_auth_client.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

final authControllerProvider = NotifierProvider<AuthController, AuthStatus>(AuthController.new);

/// 세션 만료로 로그인 화면에 왔을 때 한 번 안내하기 위한 표시.
final sessionNoticeProvider = NotifierProvider<SessionNotice, bool>(SessionNotice.new);

class SessionNotice extends Notifier<bool> {
  @override
  bool build() => false;

  void show() => state = true;

  void consume() => state = false;
}

class AuthController extends Notifier<AuthStatus> {
  @override
  AuthStatus build() {
    ref.listen(sessionExpiredProvider, (_, _) {
      ref.read(sessionNoticeProvider.notifier).show();
      state = AuthStatus.unauthenticated;
    });
    _restore();
    return AuthStatus.unknown;
  }

  TokenStorage get _storage => ref.read(tokenStorageProvider);
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _restore() async {
    try {
      final tokens = await _storage.read();
      state = tokens == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    } catch (_) {
      state = AuthStatus.unauthenticated;
    }
  }

  Future<void> login(String email, String password) async {
    await signedIn(await _repo.login(email, password));
  }

  /// 사용자가 취소하면 false.
  Future<bool> loginWithGoogle() async {
    final idToken = await ref.read(socialAuthClientProvider).googleIdToken();
    if (idToken == null) return false;
    await signedIn(await _repo.loginWithGoogle(idToken));
    return true;
  }

  Future<bool> loginWithKakao() async {
    final accessToken = await ref.read(socialAuthClientProvider).kakaoAccessToken();
    if (accessToken == null) return false;
    await signedIn(await _repo.loginWithKakao(accessToken));
    return true;
  }

  Future<void> signup(SignupInput input) => _repo.signup(input);

  Future<void> resendVerification(String email) => _repo.resendVerification(email);

  Future<void> signedIn(TokenPair tokens) async {
    await _storage.save(tokens);
    state = AuthStatus.authenticated;
  }

  /// 서버 로그아웃이 실패해도(네트워크 등) 기기에서는 항상 로그아웃한다.
  Future<void> logout() async {
    try {
      final tokens = await _storage.read();
      if (tokens != null) await _repo.logout(tokens.refreshToken);
    } on AppException {
      // 서버 refresh 토큰은 14일 뒤 만료되므로 무시한다
    } finally {
      try {
        await ref.read(reminderSchedulerProvider).cancelAll();
      } catch (e) {
        // 알림 취소 실패가 로그아웃을 막으면 안 된다
        debugPrint('알림 취소 실패: ${e.runtimeType}');
      }
      await _storage.clear();
      state = AuthStatus.unauthenticated;
    }
  }
}
