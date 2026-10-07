import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/error_messages.dart';
import '../../../data/repositories/auth_repository.dart';
import '../auth_controller.dart';
import '../password_strength.dart';
import '../validators.dart';
import '../widgets/social_login_buttons.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _nickname = TextEditingController();
  final _weight = TextEditingController();
  bool _terms = false;
  bool _marketing = false;
  bool _termsError = false;
  bool _submitting = false;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    for (final c in [_email, _password, _confirm, _nickname, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  void _clearServerError(String field) {
    if (!_serverErrors.containsKey(field)) return;
    setState(() => _serverErrors = {..._serverErrors}..remove(field));
  }

  String? _weightError(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final weight = double.tryParse(text);
    if (weight == null || weight <= 0 || weight > 500) return '몸무게는 0보다 크고 500 이하로 입력해 주세요.';
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _termsError = !_terms);
    final valid = _formKey.currentState!.validate();
    if (!valid || !_terms) return;

    final email = _email.text.trim();
    final weightText = _weight.text.trim();
    setState(() {
      _submitting = true;
      _serverErrors = const {};
    });
    try {
      await ref.read(authControllerProvider.notifier).signup(SignupInput(
            email: email,
            password: _password.text,
            nickname: _nickname.text.trim(),
            weightKg: weightText.isEmpty ? null : double.parse(weightText),
            marketingConsent: _marketing,
          ));
      if (mounted) context.go('/verify-pending', extra: email);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverErrors = e.fieldErrors);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = passwordStrength(_password.text);
    return Scaffold(
      appBar: AppBar(
        title: const Text('회원가입'),
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/login')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('signup-email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: '이메일'),
                  forceErrorText: _serverErrors['email'],
                  onChanged: (_) => _clearServerError('email'),
                  validator: (v) => isValidEmail(v ?? '') ? null : '이메일 형식이 올바르지 않아요.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-password'),
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '비밀번호'),
                  forceErrorText: _serverErrors['password'],
                  onChanged: (_) {
                    _clearServerError('password');
                    setState(() {});
                  },
                  validator: (v) => (v ?? '').length >= 8 ? null : '비밀번호는 8자 이상이어야 해요.',
                ),
                if (strength > 0) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: strength / 3),
                  const SizedBox(height: 4),
                  Text(passwordStrengthLabels[strength]!, style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-password-confirm'),
                  controller: _confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '비밀번호 확인'),
                  validator: (v) => v == _password.text ? null : '비밀번호가 일치하지 않아요.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-nickname'),
                  controller: _nickname,
                  decoration: const InputDecoration(labelText: '닉네임'),
                  forceErrorText: _serverErrors['nickname'],
                  onChanged: (_) => _clearServerError('nickname'),
                  validator: (v) => nicknameError(v ?? ''),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signup-weight'),
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '몸무게 (선택)',
                    suffixText: 'kg',
                    helperText: '입력하면 하루 목표를 체중 × 33ml로 계산해요',
                  ),
                  forceErrorText: _serverErrors['weightKg'],
                  onChanged: (_) => _clearServerError('weightKg'),
                  validator: _weightError,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  key: const Key('signup-terms'),
                  value: _terms,
                  onChanged: (v) => setState(() {
                    _terms = v ?? false;
                    if (_terms) _termsError = false;
                  }),
                  title: const Text('[필수] 이용약관 및 개인정보 처리방침 동의'),
                  subtitle: _termsError
                      ? Text('이용약관에 동의해 주세요.',
                          style: TextStyle(color: Theme.of(context).colorScheme.error))
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  key: const Key('signup-marketing'),
                  value: _marketing,
                  onChanged: (v) => setState(() => _marketing = v ?? false),
                  title: const Text('[선택] 마케팅 정보 수신 동의'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('signup-submit'),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('가입하기'),
                ),
                const SizedBox(height: 20),
                const SocialLoginButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
