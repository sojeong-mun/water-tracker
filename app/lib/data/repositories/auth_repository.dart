import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../../core/auth/token_storage.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));

class SignupInput {
  const SignupInput({
    required this.email,
    required this.password,
    required this.nickname,
    required this.marketingConsent,
    this.weightKg,
  });

  final String email;
  final String password;
  final String nickname;
  final double? weightKg;
  final bool marketingConsent;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'nickname': nickname,
        if (weightKg != null) 'weightKg': weightKg,
        'marketingConsent': marketingConsent,
      };
}

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<void> signup(SignupInput input) async {
    await _api.post('/api/v1/auth/signup', body: input.toJson());
  }

  Future<TokenPair> login(String email, String password) async => TokenPair.fromJson(
        await _api.post('/api/v1/auth/login', body: {'email': email, 'password': password})
            as Map<String, dynamic>,
      );

  Future<TokenPair> loginWithGoogle(String idToken) async => TokenPair.fromJson(
        await _api.post('/api/v1/auth/social/google', body: {'idToken': idToken}) as Map<String, dynamic>,
      );

  Future<TokenPair> loginWithKakao(String accessToken) async => TokenPair.fromJson(
        await _api.post('/api/v1/auth/social/kakao', body: {'accessToken': accessToken})
            as Map<String, dynamic>,
      );

  Future<void> resendVerification(String email) async {
    await _api.post('/api/v1/auth/resend-verification', body: {'email': email});
  }

  Future<void> logout(String refreshToken) async {
    await _api.post('/api/v1/auth/logout', body: {'refreshToken': refreshToken});
  }
}
