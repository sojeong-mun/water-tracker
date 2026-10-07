final _upper = RegExp('[A-Z]');
final _lower = RegExp('[a-z]');
final _digitOrSpecial = RegExp(r'[0-9]|[^A-Za-z0-9]');

/// 웹 SignupForm.calcStrength와 같은 0~3점.
int passwordStrength(String password) {
  if (password.isEmpty) return 0;
  var score = 0;
  if (password.length >= 8) score++;
  if (_upper.hasMatch(password) && _lower.hasMatch(password)) score++;
  if (_digitOrSpecial.hasMatch(password)) score++;
  return score;
}

const passwordStrengthLabels = <int, String>{
  0: '',
  1: '약함 · 8자 이상 권장',
  2: '보통 · 8자 이상',
  3: '강함',
};
