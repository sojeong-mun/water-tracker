import { useState, useMemo, type FormEvent } from 'react';
import { TextField } from '../TextField/TextField';
import { Button } from '../Button/Button';
import { SocialButton } from '../SocialButton/SocialButton';
import { Divider } from '../Divider/Divider';
import { PasswordStrengthMeter } from '../PasswordStrengthMeter/PasswordStrengthMeter';
import { FieldRow } from '../FieldRow/FieldRow';
import { InfoBanner } from '../InfoBanner/InfoBanner';
import { ConsentGroup, allRequiredConsented, type ConsentItem } from '../ConsentGroup/ConsentGroup';
import { MAX_NICKNAME_LENGTH } from '../../constants/profile';
import { MailIcon } from '../icons/MailIcon';
import { LockIcon } from '../icons/LockIcon';
import { EyeIcon } from '../icons/EyeIcon';
import { EyeOffIcon } from '../icons/EyeOffIcon';
import { DropletIcon } from '../icons/DropletIcon';
import { CheckSmallIcon } from '../icons/CheckSmallIcon';
import './SignupForm.css';

export interface SignupPayload {
  email: string;
  password: string;
  nickname: string;
  weightKg: number | null;
  marketingConsent: boolean;
}

interface SignupFormProps {
  onSubmit: (payload: SignupPayload) => void | Promise<void>;
  onSocialLogin?: (provider: 'google' | 'kakao') => void | Promise<void>;
  onNavigateLogin?: () => void;
  error?: string;
}

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const consentItems: ConsentItem[] = [
  { id: 'terms', required: true, label: '이용약관 및 개인정보 처리방침 동의', viewUrl: '#' },
  { id: 'marketing', required: false, label: '마케팅 정보 수신 동의' },
];

function calcStrength(pw: string): 0 | 1 | 2 | 3 {
  if (pw.length === 0) return 0;
  let score = 0;
  if (pw.length >= 8) score++;
  if (/[A-Z]/.test(pw) && /[a-z]/.test(pw)) score++;
  if (/\d/.test(pw) || /[^A-Za-z0-9]/.test(pw)) score++;
  return score as 0 | 1 | 2 | 3;
}

const strengthLabels: Record<number, string> = {
  0: '',
  1: '약함 · 8자 이상 권장',
  2: '보통 · 8자 이상',
  3: '강함',
};

export function SignupForm({
  onSubmit,
  onSocialLogin,
  onNavigateLogin,
  error,
}: SignupFormProps) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [passwordConfirm, setPasswordConfirm] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [nickname, setNickname] = useState('');
  const [weightStr, setWeightStr] = useState('');
  const [consents, setConsents] = useState<Record<string, boolean>>({});
  const [submitting, setSubmitting] = useState(false);

  const emailValid = EMAIL_RE.test(email);
  const strength = useMemo(() => calcStrength(password), [password]);
  const passwordMismatch = passwordConfirm.length > 0 && password !== passwordConfirm;

  const weightKg = weightStr ? Number(weightStr) : null;
  const dailyGoal = weightKg && weightKg > 0 ? Math.round(weightKg * 33) : 2000;

  const fieldsValid =
    emailValid &&
    password.length >= 8 &&
    password === passwordConfirm &&
    nickname.trim().length > 0;

  const canSubmit = fieldsValid && allRequiredConsented(consentItems, consents);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (!canSubmit || submitting) return;
    setSubmitting(true);
    try {
      await onSubmit({
        email,
        password,
        nickname: nickname.trim(),
        weightKg,
        marketingConsent: consents['marketing'] ?? false,
      });
    } finally {
      setSubmitting(false);
    }
  };

  const handleSocial = async (provider: 'google' | 'kakao') => {
    if (submitting) return;
    setSubmitting(true);
    try {
      await onSocialLogin?.(provider);
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <form className="signup-form" onSubmit={handleSubmit} noValidate>
      <div className="signup-form__header">
        <h2 className="signup-form__title">회원가입</h2>
        <p className="signup-form__desc">이메일로 계정을 만들어요</p>
      </div>

      {/* 이메일 */}
      <TextField
        label="이메일"
        type="email"
        placeholder="you@example.com"
        value={email}
        onChange={(e) => setEmail(e.currentTarget.value)}
        leadingIcon={<MailIcon />}
        state={email.length === 0 ? 'default' : emailValid ? 'valid' : 'default'}
        trailingSlot={
          emailValid ? (
            <span className="signup-form__valid-icon">
              <CheckSmallIcon />
            </span>
          ) : undefined
        }
        autoComplete="email"
      />

      {/* 비밀번호 2열 */}
      <FieldRow columns={['1fr', '1fr']}>
        <TextField
          label="비밀번호"
          type={showPassword ? 'text' : 'password'}
          placeholder="8자 이상"
          value={password}
          onChange={(e) => setPassword(e.currentTarget.value)}
          leadingIcon={<LockIcon />}
          trailingSlot={
            <button
              type="button"
              onClick={() => setShowPassword(!showPassword)}
              aria-label={showPassword ? '비밀번호 숨기기' : '비밀번호 보기'}
            >
              {showPassword ? <EyeOffIcon /> : <EyeIcon />}
            </button>
          }
          autoComplete="new-password"
        />
        <TextField
          label="비밀번호 확인"
          type={showPassword ? 'text' : 'password'}
          placeholder="다시 입력"
          value={passwordConfirm}
          onChange={(e) => setPasswordConfirm(e.currentTarget.value)}
          leadingIcon={<LockIcon />}
          trailingSlot={
            <button
              type="button"
              onClick={() => setShowPassword(!showPassword)}
              aria-label={showPassword ? '비밀번호 숨기기' : '비밀번호 보기'}
            >
              {showPassword ? <EyeOffIcon /> : <EyeIcon />}
            </button>
          }
          state={passwordMismatch ? 'error' : 'default'}
          error={passwordMismatch ? '비밀번호가 일치하지 않습니다' : undefined}
          autoComplete="new-password"
        />
      </FieldRow>

      {/* 비밀번호 강도 */}
      {password.length > 0 && (
        <PasswordStrengthMeter score={strength} hint={strengthLabels[strength]} />
      )}

      {/* 닉네임 + 몸무게 */}
      <FieldRow columns={['1fr', '150px']}>
        <TextField
          label="닉네임"
          placeholder="물마시는사람"
          maxLength={MAX_NICKNAME_LENGTH}
          value={nickname}
          onChange={(e) => setNickname(e.currentTarget.value)}
          autoComplete="nickname"
        />
        <TextField
          label="몸무게"
          optional
          type="number"
          placeholder="60"
          value={weightStr}
          onChange={(e) => setWeightStr(e.currentTarget.value)}
          suffix="kg"
          min={20}
          max={300}
        />
      </FieldRow>

      {/* 목표량 배너 */}
      <InfoBanner icon={<DropletIcon size={16} />}>
        하루 목표량 <strong>{dailyGoal.toLocaleString()} ml</strong>로 자동 설정돼요 · 나중에 변경
        가능
      </InfoBanner>

      {/* 약관 동의 */}
      <ConsentGroup
        items={consentItems}
        values={consents}
        onChange={(id, checked) => setConsents((prev) => ({ ...prev, [id]: checked }))}
      />

      {error && (
        <p className="signup-form__error" role="alert">
          {error}
        </p>
      )}

      {/* 제출 */}
      <Button type="submit" variant="primary" fullWidth disabled={!canSubmit || submitting}>
        {submitting ? '가입 중…' : '가입하기'}
      </Button>

      <Divider label="또는" />

      {/* 소셜 가입 */}
      <div className="signup-form__social">
        <SocialButton
          provider="google"
          label="Google로 가입"
          disabled={submitting}
          onClick={() => handleSocial('google')}
        />
        {/* TODO: 카카오 비즈 앱 등록 후 활성화 */}
        {/* <SocialButton provider="kakao" label="카카오로 가입" onClick={() => onSocialLogin?.('kakao')} /> */}
      </div>

      <p className="signup-form__login">
        이미 계정이 있으신가요?{' '}
        <a
          href="#"
          onClick={(e) => {
            e.preventDefault();
            onNavigateLogin?.();
          }}
        >
          로그인
        </a>
      </p>
    </form>
  );
}
