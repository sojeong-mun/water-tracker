import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AuthLayout } from '../components/AuthLayout/AuthLayout';
import { LoginForm } from '../components/LoginForm/LoginForm';
import { signIn, signInWithSocial } from '../services/authService';
import { useAuth } from '../contexts/AuthContext';
import { toAuthErrorMessage } from '../utils/authErrorMessage';

export function Login() {
  const navigate = useNavigate();
  const { setUser } = useAuth();
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (email: string, password: string, _keepLoggedIn: boolean) => {
    // TODO: keepLoggedIn 처리 (세션 지속 설정)
    setError(null);
    try {
      const profile = await signIn(email, password);
      setUser(profile);
      navigate('/', { replace: true });
    } catch (err) {
      setError(toAuthErrorMessage(err, '로그인에 실패했어요. 잠시 후 다시 시도해 주세요.'));
    }
  };

  const handleSocialLogin = async (provider: 'google' | 'kakao') => {
    setError(null);
    try {
      await signInWithSocial(provider);
    } catch (err) {
      setError(toAuthErrorMessage(err, '소셜 로그인에 실패했어요. 잠시 후 다시 시도해 주세요.'));
    }
  };

  return (
    <AuthLayout>
      <LoginForm
        onSubmit={handleSubmit}
        onSocialLogin={handleSocialLogin}
        onNavigateSignUp={() => navigate('/signup')}
        error={error ?? undefined}
      />
    </AuthLayout>
  );
}
