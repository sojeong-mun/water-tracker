final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// 웹 SignupForm EMAIL_RE와 같은 규칙.
bool isValidEmail(String value) => _emailPattern.hasMatch(value.trim());

/// 서버 profiles.nickname 제약과 같다 (trim 후 1~12자).
const maxNicknameLength = 12;

String? nicknameError(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.length > maxNicknameLength) return '닉네임을 1~$maxNicknameLength자로 입력해 주세요.';
  return null;
}
