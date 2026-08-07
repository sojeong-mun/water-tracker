import { useNavigate } from 'react-router-dom';
import { AuthLayout } from '../components/AuthLayout/AuthLayout';
import { SignupForm, type SignupPayload } from '../components/SignupForm/SignupForm';
import { signUp } from '../services/authService';
import { updateProfile } from '../services/profileService';
import { calcDailyGoal } from '../services/profileService';
import { useAuth } from '../contexts/AuthContext';

const signupBrand = {
  headline: (
    <>
      3초면 끝나는
      <br />
      가입 한 번
    </>
  ),
  sub: '몸무게만 알려주면 하루 목표량을 자동으로 계산해 드려요',
  features: ['목표 자동 계산', '기상·취침 맞춤 알림', '첫 기록에 배지 획득'],
};

export function Signup() {
  const navigate = useNavigate();
  const { setUser } = useAuth();

  const handleSubmit = async (payload: SignupPayload) => {
    // TODO: 실제 API 연동
    try {
      const profile = await signUp(payload.email, payload.password);

      // 닉네임·몸무게·목표량 업데이트
      const updates: Record<string, unknown> = { currentTitle: payload.nickname };
      if (payload.weightKg) {
        updates.weightKg = payload.weightKg;
        updates.dailyGoalMl = calcDailyGoal(payload.weightKg);
      }
      const updated = await updateProfile(profile.userId, updates);

      setUser(updated);
      navigate('/', { replace: true });
    } catch (err) {
      alert(err instanceof Error ? err.message : '회원가입에 실패했습니다');
    }
  };

  return (
    <AuthLayout
      headline={signupBrand.headline}
      sub={signupBrand.sub}
      features={signupBrand.features}
    >
      <SignupForm
        onSubmit={handleSubmit}
        onNavigateLogin={() => navigate('/login')}
      />
    </AuthLayout>
  );
}
