import { useState, type FormEvent } from 'react';
import { TextField } from '../TextField/TextField';
import { Button } from '../Button/Button';
import { SocialButton } from '../SocialButton/SocialButton';
import { Checkbox } from '../Checkbox/Checkbox';
import { Divider } from '../Divider/Divider';
import { MailIcon } from '../icons/MailIcon';
import { LockIcon } from '../icons/LockIcon';
import { EyeIcon } from '../icons/EyeIcon';
import { EyeOffIcon } from '../icons/EyeOffIcon';
import './LoginForm.css';

interface LoginFormProps {
  onSubmit: (email: string, password: string, keepLoggedIn: boolean) => void | Promise<void>;
  onSocialLogin?: (provider: 'google' | 'kakao') => void | Promise<void>;
  onNavigateSignUp?: () => void;
  error?: string;
}

export function LoginForm({
  onSubmit,
  onSocialLogin,
  onNavigateSignUp,
  error,
}: LoginFormProps) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [keepLoggedIn, setKeepLoggedIn] = useState(true);
  const [submitting, setSubmitting] = useState(false);

  const isValid = email.trim().length > 0 && password.length > 0;

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (!isValid || submitting) return;
    setSubmitting(true);
    try {
      await onSubmit(email, password, keepLoggedIn);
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
    <form className="login-form" onSubmit={handleSubmit} noValidate>
      <div className="login-form__header">
        <h2 className="login-form__title">로그인</h2>
        <p className="login-form__desc">계정으로 기록을 이어서 관리하세요</p>
      </div>

      <div className="login-form__fields">
        <TextField
          label="이메일"
          type="email"
          placeholder="you@example.com"
          value={email}
          onChange={(e) => setEmail(e.currentTarget.value)}
          leadingIcon={<MailIcon />}
          autoComplete="email"
        />
        <TextField
          label="비밀번호"
          type={showPassword ? 'text' : 'password'}
          placeholder="비밀번호를 입력하세요"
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
          autoComplete="current-password"
        />
      </div>

      <div className="login-form__options">
        <Checkbox label="로그인 상태 유지" checked={keepLoggedIn} onChange={setKeepLoggedIn} />
        <a href="#" className="login-form__forgot">
          비밀번호 찾기
        </a>
      </div>

      {error && (
        <p className="login-form__error" role="alert">
          {error}
        </p>
      )}

      <Button type="submit" variant="primary" fullWidth disabled={!isValid || submitting}>
        {submitting ? '로그인 중…' : '로그인'}
      </Button>

      <Divider label="또는" />

      <div className="login-form__social">
        <SocialButton provider="google" disabled={submitting} onClick={() => handleSocial('google')} />
        {/* TODO: 카카오 비즈 앱 등록 후 활성화 */}
        {/* <SocialButton provider="kakao" onClick={() => onSocialLogin?.('kakao')} /> */}
      </div>

      <p className="login-form__signup">
        계정이 없으신가요?{' '}
        <a
          href="#"
          onClick={(e) => {
            e.preventDefault();
            onNavigateSignUp?.();
          }}
        >
          회원가입
        </a>
      </p>
    </form>
  );
}
