import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../core/theme.dart';
import '../auth_controller.dart';

class VerifyPendingScreen extends ConsumerStatefulWidget {
  const VerifyPendingScreen({super.key, required this.email});

  final String? email;

  @override
  ConsumerState<VerifyPendingScreen> createState() => _VerifyPendingScreenState();
}

class _VerifyPendingScreenState extends ConsumerState<VerifyPendingScreen> {
  bool _sending = false;

  Future<void> _resend() async {
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authControllerProvider.notifier).resendVerification(widget.email!);
      messenger.showSnackBar(const SnackBar(content: Text('인증 메일을 다시 보냈어요.')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = widget.email;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 64, color: AppColors.accent),
                const SizedBox(height: 16),
                Text('메일함을 확인해 주세요', textAlign: TextAlign.center, style: textTheme.titleLarge),
                const SizedBox(height: 16),
                if (email != null) ...[
                  Text(email, textAlign: TextAlign.center, style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text('위 주소로 인증 링크를 보냈어요.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                ],
                const Text(
                  '메일함에서 링크를 누르면 가입이 완료됩니다. 메일이 보이지 않으면 스팸함도 확인해 주세요.\n'
                  '인증을 마친 뒤 앱으로 돌아와 로그인해 주세요.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  key: const Key('verify-resend'),
                  onPressed: email == null || _sending ? null : _resend,
                  child: const Text('인증 메일 다시 보내기'),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: () => context.go('/login'), child: const Text('로그인하러 가기')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
