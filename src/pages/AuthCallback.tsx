import { useEffect } from 'react';
import { useNavigate } from 'react-router-dom';

export function AuthCallback() {
  const navigate = useNavigate();

  useEffect(() => {
    // Supabase JS 클라이언트가 URL 해시의 토큰을 자동으로 처리함
    // AuthContext의 onAuthStateChange가 세션을 감지하면 user가 설정됨
    // 잠시 대기 후 홈으로 이동
    const timer = setTimeout(() => {
      navigate('/', { replace: true });
    }, 500);

    return () => clearTimeout(timer);
  }, [navigate]);

  return (
    <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh' }}>
      <p>로그인 처리 중...</p>
    </div>
  );
}
