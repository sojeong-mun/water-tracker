-- 웹 supabase/schema.sql 구조를 계승한다. auth.users → users, RLS → 서버 쿼리 필터, 배지 지급 트리거 → BadgeSeeder.

create table users (
  id                uuid primary key default gen_random_uuid(),
  -- 이메일 가입 계정만 저장한다. 소셜 계정 이메일은 user_identities.email에 둔다 (자동 병합 금지 규칙과 unique 충돌 방지).
  email             text unique,
  password_hash     text,
  email_verified    boolean not null default false,
  marketing_consent boolean not null default false,
  created_at        timestamptz not null default now()
);

create table user_identities (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references users(id) on delete cascade,
  provider         text not null check (provider in ('google', 'kakao')),
  provider_user_id text not null,
  email            text,
  created_at       timestamptz not null default now(),
  unique (provider, provider_user_id)
);

create table refresh_tokens (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references users(id) on delete cascade,
  token_hash  text not null unique,
  expires_at  timestamptz not null,
  revoked_at  timestamptz,
  created_at  timestamptz not null default now()
);
create index idx_refresh_tokens_user on refresh_tokens (user_id);

create table email_verifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references users(id) on delete cascade,
  token_hash  text not null unique,
  expires_at  timestamptz not null,
  used_at     timestamptz,
  created_at  timestamptz not null default now()
);
create index idx_email_verifications_user on email_verifications (user_id, created_at);

create table profiles (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null unique references users(id) on delete cascade,
  weight_kg         numeric not null default 60,
  gender            text not null default 'male' check (gender in ('male', 'female')),
  wake_time         text not null default '07:00',
  sleep_time        text not null default '23:00',
  daily_goal_ml     integer not null default 2000,
  goal_is_manual    boolean not null default false,
  nickname          text not null default '',
  noti_enabled      boolean not null default false,
  noti_start        text not null default '08:00',
  noti_end          text not null default '22:00',
  noti_interval_min integer not null default 60,
  created_at        timestamptz not null default now()
);

-- log_date 기본값 없음: 서버가 KST 날짜를 항상 명시한다.
create table drink_logs (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references users(id) on delete cascade,
  logged_at      timestamptz not null default now(),
  category_id    text not null check (category_id in ('water', 'coffee', 'tea', 'drink')),
  amount_ml      integer not null check (amount_ml > 0 and amount_ml <= 5000),
  effective_ml   integer not null,
  log_date       date not null,
  sub_type_id    text,
  sub_type_label text,
  constraint drink_logs_effective_check check (effective_ml >= 0 and effective_ml <= amount_ml)
);
create index idx_drink_logs_user_date on drink_logs (user_id, log_date);

create table badge_templates (
  condition_type  text not null check (condition_type in ('daily_goal', 'streak', 'total_days', 'first_log')),
  condition_value integer not null,
  label           text not null,
  description     text not null default '',
  sort_order      integer not null default 0,
  primary key (condition_type, condition_value)
);

create table badges (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references users(id) on delete cascade,
  label           text not null,
  description     text not null default '',
  condition_type  text not null check (condition_type in ('daily_goal', 'streak', 'total_days', 'first_log')),
  condition_value integer not null,
  achieved        boolean not null default false,
  achieved_at     timestamptz,
  sort_order      integer not null default 0
);
create unique index uq_badges_user_condition on badges (user_id, condition_type, condition_value);
create index idx_badges_user on badges (user_id);

-- 웹 localStorage(water-tracker-subtypes-v3)를 대체한다.
create table sub_types (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references users(id) on delete cascade,
  category_id  text not null check (category_id in ('coffee', 'tea', 'drink')),
  sub_type_id  text not null,
  label        text not null check (char_length(label) between 1 and 12),
  sort_order   integer not null default 0,
  unique (user_id, category_id, sub_type_id)
);

-- 행이 있으면 "사용자가 이 카테고리 목록을 직접 정했다"는 뜻이다. 목록을 전부 지운 상태와 기본값 상태를 구분한다.
create table sub_type_customizations (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references users(id) on delete cascade,
  category_id  text not null check (category_id in ('coffee', 'tea', 'drink')),
  unique (user_id, category_id)
);
