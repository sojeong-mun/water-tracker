import type { UserProfile } from '../types';

/** 현재 로그인한 사용자 프로필을 가져온다 */
export async function getCurrentUser(): Promise<UserProfile | null> {
  // TODO: Supabase auth + profiles 테이블 조회
  return null;
}

/** 이메일/비밀번호로 로그인한다 */
export async function signIn(_email: string, _password: string): Promise<UserProfile> {
  // TODO: Supabase auth signInWithPassword
  throw new Error('Not implemented');
}

/** 회원가입한다 */
export async function signUp(_email: string, _password: string): Promise<UserProfile> {
  // TODO: Supabase auth signUp + 프로필 생성
  throw new Error('Not implemented');
}

/** 로그아웃한다 */
export async function signOut(): Promise<void> {
  // TODO: Supabase auth signOut
}
