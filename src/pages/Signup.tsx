import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AuthLayout } from '../components/AuthLayout/AuthLayout';
import { SignupForm, type SignupPayload } from '../components/SignupForm/SignupForm';
import { signUp, signInWithSocial } from '../services/authService';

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

  const handleSubmit = async (payload: SignupPayload) => {
    try {
      await signUp(payload.email, payload.password, {
        nickname: payload.nickname,
        weightKg: payload.weightKg,
        marketingConsent: payload.marketingConsent,
      });
      setSentEmail(payload.email);
    } catch (err) {
      alert(err instanceof Error ? err.message : '회원가입에 실패했습니다');
    }
  };

  if (sentEmail) {
    return (
      <AuthLayout
        headline="이메일을 확인해주세요"
        sub={`${sentEmail}로 인증 링크를 보냈습니다`}
        features={['메일함에서 인증 링크를 클릭하면 가입이 완료됩니다']}
      >
        <div style={{ textAlign: 'center', padding: 'var(--space-6) 0' }}>
          <p style={{ color: 'var(--color-text-secondary)', marginBottom: 'var(--space-4)' }}>
            메일이 오지 않았다면 스팸함을 확인해주세요
          </p>
          <a
            href="#"
            onClick={(e) => {
              e.preventDefault();
              navigate('/login');
            }}
            style={{ color: 'var(--color-accent)', fontWeight: 600 }}
          >
            로그인 페이지로 이동
          </a>
        </div>
      </AuthLayout>
    );
  }

  return (
    <AuthLayout
      size="wide"
      headline={signupBrand.headline}
      sub={signupBrand.sub}
      features={signupBrand.features}
    >
      <SignupForm
        onSubmit={handleSubmit}
        onSocialLogin={async (provider) => {
          try {
            await signInWithSocial(provider);
          } catch (err) {
            alert(err instanceof Error ? err.message : '소셜 가입에 실패했습니다');
          }
        }}
        onNavigateLogin={() => navigate('/login')}
      />
    </AuthLayout>
  );
}
