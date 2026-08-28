import { createContext, useContext, useState, useEffect, type ReactNode } from 'react';
import type { UserProfile } from '../types';
import { supabase } from '../services/supabaseClient';
import { ensureProfile } from '../services/authService';

interface AuthContextValue {
  user: UserProfile | null;
  loading: boolean;
  setUser: (user: UserProfile | null) => void;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<UserProfile | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // 초기 세션 확인
    supabase.auth
      .getUser()
      .then(({ data: { user: authUser } }) =>
        authUser ? ensureProfile(authUser.id, authUser.user_metadata) : null,
      )
      .then((profile) => setUser(profile))
      .catch((err) => {
        console.error('[AuthContext] 초기 세션 확인 실패:', err);
        setUser(null);
      })
      .finally(() => setLoading(false));

    // auth 상태 변화 구독 (INITIAL_SESSION은 위의 getUser에서 처리하므로 제외)
    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((event, session) => {
      if (event === 'INITIAL_SESSION') return;
      if (!session?.user) {
        setUser(null);
        return;
      }
      ensureProfile(session.user.id, session.user.user_metadata)
        .then((profile) => setUser(profile))
        .catch((err) => console.error('[AuthContext] ensureProfile failed:', err));
    });

    return () => subscription.unsubscribe();
  }, []);

  return (
    <AuthContext.Provider value={{ user, loading, setUser }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
