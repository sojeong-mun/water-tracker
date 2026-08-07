import { createContext, useContext, useState, useEffect, type ReactNode } from 'react';
import type { UserProfile } from '../types';
import { supabase } from '../services/supabaseClient';
import { toProfile } from '../services/mappers';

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
    supabase.auth.getUser().then(({ data: { user: authUser } }) => {
      if (!authUser) {
        setLoading(false);
        return;
      }
      supabase
        .from('profiles')
        .select('*')
        .eq('user_id', authUser.id)
        .single()
        .then(({ data }) => {
          if (data) setUser(toProfile(data));
          setLoading(false);
        });
    });

    // auth 상태 변화 구독
    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((_event, session) => {
      if (!session?.user) {
        setUser(null);
        return;
      }
      supabase
        .from('profiles')
        .select('*')
        .eq('user_id', session.user.id)
        .single()
        .then(({ data }) => {
          if (data) setUser(toProfile(data));
        });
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
