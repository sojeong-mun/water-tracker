-- ============================================================
-- water-tracker 스키마 스냅샷
-- ============================================================
-- 추출일 2026-08-31 / 원본: 운영 Supabase 프로젝트 public 스키마
-- 2026-10-12: 배지 제거(migrations/20261012-drop-badges.sql) 반영
-- 새 프로젝트의 SQL Editor에서 이 파일을 위에서 아래로 실행하면 동일한 구조가 만들어진다.
--
-- auth.users는 Supabase가 관리하므로 여기 포함하지 않는다 (FK로 참조만 한다).
--
-- 이 파일은 빈 프로젝트를 세우는 용도다. 이미 객체가 있는 DB에 재실행하면
-- 제약·정책에서 "already exists" 에러가 난다. 기존 DB에 변경을 적용할 때는
-- migrations/ 아래 파일을 쓴다(그쪽은 재실행해도 안전하게 작성돼 있다).

-- ============================================================
-- 1. 테이블
-- ============================================================

-- nickname은 가입 시 입력한 이름이다.
create table if not exists public.profiles (
  id                uuid not null default gen_random_uuid(),
  user_id           uuid not null,
  weight_kg         numeric not null default 60,
  gender            text not null default 'male'::text,
  wake_time         text not null default '07:00'::text,
  sleep_time        text not null default '23:00'::text,
  daily_goal_ml     integer not null default 2000,
  goal_is_manual    boolean not null default false,
  nickname          text not null default ''::text,
  noti_enabled      boolean not null default false,
  noti_start        text not null default '08:00'::text,
  noti_end          text not null default '22:00'::text,
  noti_interval_min integer not null default 60,
  created_at        timestamp with time zone not null default now()
);

-- log_date에 기본값을 두지 않는다. default CURRENT_DATE는 서버 TZ(UTC) 기준이라
-- 대시보드에서 직접 INSERT하면 KST 00:00~08:59가 전날로 기록되기 때문이다.
-- 앱은 addDrinkLog에서 KST 날짜를 항상 명시한다 (P3 반영, 2026-08-31).
create table if not exists public.drink_logs (
  id             uuid not null default gen_random_uuid(),
  user_id        uuid not null,
  logged_at      timestamp with time zone not null default now(),
  category_id    text not null,
  amount_ml      integer not null,
  effective_ml   integer not null,
  log_date       date not null,
  sub_type_id    text,
  sub_type_label text
);

-- ============================================================
-- 2. 제약조건
-- ============================================================

alter table public.profiles add constraint profiles_pkey primary key (id);
alter table public.profiles add constraint profiles_user_id_key unique (user_id);
alter table public.profiles add constraint profiles_user_id_fkey
  foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.profiles add constraint profiles_gender_check
  check ((gender = any (array['male'::text, 'female'::text])));

alter table public.drink_logs add constraint drink_logs_pkey primary key (id);
alter table public.drink_logs add constraint drink_logs_user_id_fkey
  foreign key (user_id) references auth.users(id) on delete cascade;

-- RLS는 "누구의 행인지"만 막는다. 값이 말이 되는지는 CHECK가 막는다 (P2-1 반영).
-- 상한 5000은 코드의 MAX_AMOUNT_ML과 같은 값이다 (constants/categories.ts).
-- 카테고리 계수 최대가 1.0이라 effective_ml <= amount_ml이 항상 성립한다.
alter table public.drink_logs add constraint drink_logs_amount_check
  check (amount_ml > 0 and amount_ml <= 5000);
alter table public.drink_logs add constraint drink_logs_effective_check
  check (effective_ml >= 0 and effective_ml <= amount_ml);
alter table public.drink_logs add constraint drink_logs_category_check
  check (category_id in ('water', 'coffee', 'tea', 'drink'));

-- ============================================================
-- 3. 인덱스 (제약이 자동 생성하는 것 제외)
-- ============================================================

create index if not exists idx_drink_logs_user_date
  on public.drink_logs using btree (user_id, log_date);

-- ============================================================
-- 4. RLS 활성화
-- ============================================================

alter table public.profiles   enable row level security;
alter table public.drink_logs enable row level security;

-- ============================================================
-- 5. RLS 정책
-- ============================================================
-- profiles에 DELETE 정책이 없는 것은 의도다. 데이터 초기화는
-- drink_logs DELETE로만 동작한다 (MyPage.tsx:handleDataReset).

create policy "profiles_select" on public.profiles
  as permissive for select to public using (auth.uid() = user_id);
create policy "profiles_insert" on public.profiles
  as permissive for insert to public with check (auth.uid() = user_id);
create policy "profiles_update" on public.profiles
  as permissive for update to public using (auth.uid() = user_id);

create policy "drink_logs_select" on public.drink_logs
  as permissive for select to public using (auth.uid() = user_id);
create policy "drink_logs_insert" on public.drink_logs
  as permissive for insert to public with check (auth.uid() = user_id);
create policy "drink_logs_update" on public.drink_logs
  as permissive for update to public using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "drink_logs_delete" on public.drink_logs
  as permissive for delete to public using (auth.uid() = user_id);

-- ============================================================
-- 6. 권한
-- ============================================================
-- Supabase 신규 프로젝트의 기본 권한과 동일하다. 보통 자동 적용되지만
-- 스냅샷의 완결성을 위해 명시한다. 실제 접근 통제는 위 RLS가 담당한다.

grant all on table public.profiles   to anon, authenticated, service_role;
grant all on table public.drink_logs to anon, authenticated, service_role;
