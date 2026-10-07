import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../auth_controller.dart';
import '../social_auth_client.dart';

class SocialLoginButtons extends ConsumerStatefulWidget {
  const SocialLoginButtons({super.key});

  @override
  ConsumerState<SocialLoginButtons> createState() => _SocialLoginButtonsState();
}

class _SocialLoginButtonsState extends ConsumerState<SocialLoginButtons> {
  bool _busy = false;

  Future<void> _run(Future<bool> Function(AuthController controller) login) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await login(ref.read(authControllerProvider.notifier));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } catch (_) {
      // SDK 내부 오류는 원인을 사용자에게 보여줄 수 없어 일반 문구로 알린다
      messenger.showSnackBar(const SnackBar(content: Text('소셜 로그인에 실패했어요. 잠시 후 다시 시도해 주세요.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(socialProvidersProvider);
    if (!providers.google && !providers.kakao) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(children: [
          Expanded(child: Divider()),
          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('또는')),
          Expanded(child: Divider()),
        ]),
        const SizedBox(height: 12),
        if (providers.google)
          OutlinedButton.icon(
            key: const Key('login-google'),
            onPressed: _busy ? null : () => _run((c) => c.loginWithGoogle()),
            icon: const Icon(Icons.g_mobiledata, size: 28),
            label: const Text('Google로 계속하기'),
          ),
        if (providers.google && providers.kakao) const SizedBox(height: 8),
        if (providers.kakao)
          FilledButton.icon(
            key: const Key('login-kakao'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFEE500),
              foregroundColor: const Color(0xFF191919),
            ),
            onPressed: _busy ? null : () => _run((c) => c.loginWithKakao()),
            icon: const Icon(Icons.chat_bubble),
            label: const Text('카카오로 계속하기'),
          ),
      ],
    );
  }
}
