import type { UserProfile } from '../types';
import { supabase } from './supabaseClient';
import { toProfile } from './mappers';

/** 현재 로그인한 사용자 프로필을 가져온다 */
export async function getCurrentUser(): Promise<UserProfile | null> {
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return null;

  const { data } = await supabase.from('profiles').select('*').eq('user_id', user.id).single();
  if (!data) return null;

  return toProfile(data);
}

/** 이메일/비밀번호로 로그인한다 */
export async function signIn(email: string, password: string): Promise<UserProfile> {
  const { data: authData, error: authError } = await supabase.auth.signInWithPassword({
    email,
    password,
  });
  if (authError || !authData.user) throw new Error(authError?.message ?? '로그인 실패');

  const { data, error } = await supabase
    .from('profiles')
    .select('*')
    .eq('user_id', authData.user.id)
    .single();
  if (error || !data) throw new Error('프로필 조회 실패');

  return toProfile(data);
}

/** 회원가입한다 */
export async function signUp(email: string, password: string): Promise<UserProfile> {
  const { data: authData, error: authError } = await supabase.auth.signUp({ email, password });
  if (authError || !authData.user) throw new Error(authError?.message ?? '회원가입 실패');

  const { data, error } = await supabase
    .from('profiles')
    .insert({ user_id: authData.user.id })
    .select()
    .single();
  if (error || !data) throw new Error('프로필 생성 실패');

  return toProfile(data);
}

/** 로그아웃한다 */
export async function signOut(): Promise<void> {
  const { error } = await supabase.auth.signOut();
  if (error) throw new Error(error.message);
}
