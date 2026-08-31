import type { UserProfile } from '../types';
import { supabase } from './supabaseClient';
import { toProfile } from './mappers';
import { calcDailyGoal } from './profileService';

/** 현재 로그인한 사용자 프로필을 가져온다 */
export async function getCurrentUser(): Promise<UserProfile | null> {
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return null;

  const { data } = await supabase.from('profiles').select('*').eq('user_id', user.id).maybeSingle();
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

  const profile = await ensureProfile(authData.user.id, authData.user.user_metadata);
  return profile;
}

/** 회원가입한다 (이메일 확인 필요 — 프로필은 첫 로그인 시 생성) */
export async function signUp(
  email: string,
  password: string,
  metadata: { nickname: string; weightKg: number | null; marketingConsent: boolean },
): Promise<void> {
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: {
        nickname: metadata.nickname,
        weight_kg: metadata.weightKg,
        // 동의 이력은 profiles에 컬럼이 없어 auth 메타데이터에 남긴다
        marketing_consent: metadata.marketingConsent,
        marketing_consent_at: new Date().toISOString(),
      },
      emailRedirectTo: `${window.location.origin}/auth/callback`,
    },
  });
  if (error) throw new Error(error.message);

  // Supabase는 이메일 열거를 막으려고 중복 가입에도 에러 대신 성공을 돌려준다.
  // 이미 가입된 주소일 때만 identities가 빈 배열로 오는 점이 유일한 구분 단서다.
  // 문구 매핑을 재사용하려고 Supabase 원문과 같은 메시지를 던진다.
  if (data.user && data.user.identities?.length === 0) {
    throw new Error('User already registered');
  }
}

/** 가입 인증 메일을 다시 보낸다 */
export async function resendSignUpEmail(email: string): Promise<void> {
  const { error } = await supabase.auth.resend({
    type: 'signup',
    email,
    options: { emailRedirectTo: `${window.location.origin}/auth/callback` },
  });
  if (error) throw new Error(error.message);
}

/** 프로필이 없으면 생성하고, 있으면 조회한다 */
export async function ensureProfile(
  userId: string,
  metadata: Record<string, unknown> = {},
): Promise<UserProfile> {
  const { data: existing } = await supabase
    .from('profiles')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();

  if (existing) return toProfile(existing);

  const weightKg = metadata.weight_kg ? Number(metadata.weight_kg) : null;
  const insert: Record<string, unknown> = { user_id: userId };
  // 소셜 로그인은 nickname 대신 name/full_name으로 온다
  const nickname = metadata.nickname ?? metadata.full_name ?? metadata.name;
  if (typeof nickname === 'string' && nickname.trim()) insert.nickname = nickname.trim();
  if (weightKg && weightKg > 0) {
    insert.weight_kg = weightKg;
    insert.daily_goal_ml = calcDailyGoal(weightKg);
  }

  const { data, error } = await supabase
    .from('profiles')
    .upsert(insert, { onConflict: 'user_id' })
    .select()
    .single();
  if (error || !data) throw new Error(`프로필 생성 실패: ${error?.message ?? 'data is null'}`);

  return toProfile(data);
}

/** 소셜 로그인 (Google / Kakao) */
export async function signInWithSocial(provider: 'google' | 'kakao'): Promise<void> {
  const options: Record<string, unknown> = {
    redirectTo: `${window.location.origin}/auth/callback`,
  };
  if (provider === 'kakao') {
    options.scopes = 'profile_nickname profile_image';
  }
  const { error } = await supabase.auth.signInWithOAuth({
    provider,
    options,
  });
  if (error) throw new Error(error.message);
}

/** 로그아웃한다 */
export async function signOut(): Promise<void> {
  const { error } = await supabase.auth.signOut();
  if (error) throw new Error(error.message);
}
