import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AuthLayout } from '../components/AuthLayout/AuthLayout';
import { SignupForm, type SignupPayload } from '../components/SignupForm/SignupForm';
import { EmailVerifyModal } from '../components/EmailVerifyModal/EmailVerifyModal';
import { signUp, signInWithSocial, resendSignUpEmail } from '../services/authService';
import { toAuthErrorMessage } from '../utils/authErrorMessage';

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
  const [sentEmail, setSentEmail] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (payload: SignupPayload) => {
    setError(null);
    try {
      await signUp(payload.email, payload.password, {
        nickname: payload.nickname,
        weightKg: payload.weightKg,
        marketingConsent: payload.marketingConsent,
      });
      setSentEmail(payload.email);
    } catch (err) {
      setError(toAuthErrorMessage(err, '회원가입에 실패했어요. 잠시 후 다시 시도해 주세요.'));
    }
  };

  const handleSocialSignup = async (provider: 'google' | 'kakao') => {
    setError(null);
    try {
      await signInWithSocial(provider);
    } catch (err) {
      setError(toAuthErrorMessage(err, '소셜 가입에 실패했어요. 잠시 후 다시 시도해 주세요.'));
    }
  };

  return (
    <>
      <AuthLayout
        size="wide"
        headline={signupBrand.headline}
        sub={signupBrand.sub}
        features={signupBrand.features}
      >
        <SignupForm
          onSubmit={handleSubmit}
          onSocialLogin={handleSocialSignup}
          onNavigateLogin={() => navigate('/login')}
          error={error ?? undefined}
        />
      </AuthLayout>

      <EmailVerifyModal
        open={sentEmail !== null}
        email={sentEmail ?? ''}
        onClose={() => setSentEmail(null)}
        onGoLogin={() => navigate('/login')}
        onResend={resendSignUpEmail}
      />
    </>
  );
}
