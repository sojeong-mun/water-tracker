import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import '../../core/config.dart';

abstract interface class SocialAuthClient {
  /// 서버 검증용 Google ID 토큰. 사용자가 취소하면 null.
  Future<String?> googleIdToken();

  /// 서버 검증용 Kakao 액세스 토큰. 사용자가 취소하면 null.
  Future<String?> kakaoAccessToken();
}

final socialAuthClientProvider = Provider<SocialAuthClient>((ref) => PlatformSocialAuthClient());

class PlatformSocialAuthClient implements SocialAuthClient {
  bool _googleInitialized = false;

  @override
  Future<String?> googleIdToken() async {
    final signIn = GoogleSignIn.instance;
    if (!_googleInitialized) {
      // ID 토큰의 aud가 웹 클라이언트 ID가 되어야 서버 GOOGLE_CLIENT_IDS 검증을 통과한다
      await signIn.initialize(
        serverClientId: AppConfig.googleServerClientId.isEmpty ? null : AppConfig.googleServerClientId,
      );
      _googleInitialized = true;
    }
    try {
      final account = await signIn.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<String?> kakaoAccessToken() async {
    try {
      if (await isKakaoTalkInstalled()) {
        try {
          return (await UserApi.instance.loginWithKakaoTalk()).accessToken;
        } on PlatformException catch (e) {
          if (_isCanceled(e)) return null;
          // 카카오톡이 설치돼 있어도 로그인돼 있지 않으면 실패한다. 카카오 계정 로그인으로 넘어간다.
        }
      }
      return (await UserApi.instance.loginWithKakaoAccount()).accessToken;
    } on PlatformException catch (e) {
      if (_isCanceled(e)) return null;
      rethrow;
    }
  }

  bool _isCanceled(PlatformException e) => e.code.toUpperCase().contains('CANCEL');
}
