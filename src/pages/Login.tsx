import { useNavigate } from 'react-router-dom';
import { AuthLayout } from '../components/AuthLayout/AuthLayout';
import { LoginForm } from '../components/LoginForm/LoginForm';
import { signIn, signInWithSocial } from '../services/authService';
import { useAuth } from '../contexts/AuthContext';

export function Login() {
  const navigate = useNavigate();
  const { setUser } = useAuth();

  const handleSubmit = async (email: string, password: string, _keepLoggedIn: boolean) => {
    // TODO: keepLoggedIn 처리 (세션 지속 설정)
    try {
      const profile = await signIn(email, password);
      setUser(profile);
      navigate('/', { replace: true });
    } catch (err) {
      alert(err instanceof Error ? err.message : '로그인에 실패했습니다');
    }
  };

  const handleSocialLogin = async (provider: 'google' | 'kakao') => {
    try {
      console.log('[SocialLogin] starting:', provider);
      await signInWithSocial(provider);
      console.log('[SocialLogin] redirect initiated');
    } catch (err) {
      console.error('[SocialLogin] error:', err);
      alert(err instanceof Error ? err.message : '소셜 로그인에 실패했습니다');
    }
  };

  return (
    <AuthLayout>
      <LoginForm
        onSubmit={handleSubmit}
        onSocialLogin={handleSocialLogin}
        onNavigateSignUp={() => navigate('/signup')}
      />
    </AuthLayout>
  );
}
