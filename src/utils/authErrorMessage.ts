const MESSAGES: Record<string, string> = {
  'Invalid login credentials': '이메일 또는 비밀번호가 올바르지 않아요.',
  'User already registered': '이미 가입된 이메일이에요. 로그인해 주세요.',
  'Email not confirmed': '이메일 인증이 아직 끝나지 않았어요. 메일함을 확인해 주세요.',
  'Error sending confirmation email': '인증 메일을 보내지 못했어요. 잠시 후 다시 시도해 주세요.',
  'Signup requires a valid password': '비밀번호를 입력해 주세요.',
  'Password should be at least 6 characters': '비밀번호는 6자 이상이어야 해요.',
  'Unable to validate email address: invalid format': '이메일 형식이 올바르지 않아요.',
  'A user with this email address has already been registered':
    '이미 가입된 이메일이에요. 로그인해 주세요.',
};

/** Supabase가 돌려주는 영문 인증 에러를 사용자용 한국어 문구로 바꾼다 */
export function toAuthErrorMessage(err: unknown, fallback: string): string {
  if (!(err instanceof Error)) return fallback;

  const matched = MESSAGES[err.message];
  if (matched) return matched;

  // 요청 빈도 제한 메시지는 대기 시간이 본문에 섞여 들어와 완전일치가 되지 않는다
  if (/rate limit|too many requests|after \d+ seconds/i.test(err.message)) {
    return '요청이 너무 잦아요. 잠시 후 다시 시도해 주세요.';
  }

  return fallback;
}
