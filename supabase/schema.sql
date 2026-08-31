-- ============================================================
-- water-tracker 스키마 스냅샷
-- ============================================================
-- 추출일 2026-08-31 / 원본: 운영 Supabase 프로젝트 public 스키마
-- 새 프로젝트의 SQL Editor에서 이 파일을 위에서 아래로 실행하면 동일한 구조가 만들어진다.
-- 배지 데이터는 seed-badge-templates.sql을 이어서 실행한다.
--
-- auth.users는 Supabase가 관리하므로 여기 포함하지 않는다 (FK로 참조만 한다).
--
-- 이 파일은 빈 프로젝트를 세우는 용도다. 이미 객체가 있는 DB에 재실행하면
-- 제약·정책에서 "already exists" 에러가 난다. 기존 DB에 변경을 적용할 때는
-- migrations/ 아래 파일을 쓴다(그쪽은 재실행해도 안전하게 작성돼 있다).

-- ============================================================
-- 1. 테이블
-- ============================================================

-- nickname은 가입 시 입력한 이름이다. 화면의 "타이틀"은 여기 저장하지 않고
-- 획득 배지 수에서 파생 계산한다 (constants/titles.ts).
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

create table if not exists public.badges (
  id              uuid not null default gen_random_uuid(),
  user_id         uuid not null,
  label           text not null,
  description     text not null default ''::text,
  condition_type  text not null,
  condition_value integer not null,
  achieved        boolean not null default false,
  achieved_at     timestamp with time zone,
  sort_order      integer not null default 0
);

create table if not exists public.badge_templates (
  condition_type  text not null,
  condition_value integer not null,
  label           text not null,
  description     text not null default ''::text,
  sort_order      integer not null default 0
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

alter table public.badges add constraint badges_pkey primary key (id);
alter table public.badges add constraint badges_user_id_fkey
  foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.badges add constraint badges_condition_type_check
  check ((condition_type = any (array['daily_goal'::text, 'streak'::text, 'total_days'::text, 'first_log'::text])));

alter table public.badge_templates add constraint badge_templates_pkey
  primary key (condition_type, condition_value);

-- badges와 동일한 CHECK를 템플릿에도 건다. 이게 없으면 오타난 condition_type이 템플릿에
-- 들어갔을 때 가입 트리거의 badges INSERT가 CHECK 위반으로 롤백되어 가입 자체가 막힌다.
alter table public.badge_templates add constraint badge_templates_condition_type_check
  check ((condition_type = any (array['daily_goal'::text, 'streak'::text, 'total_days'::text, 'first_log'::text])));

-- ============================================================
-- 3. 인덱스 (제약이 자동 생성하는 것 제외)
-- ============================================================

-- 유니크 "제약"이 아니라 유니크 "인덱스"다. 트리거의 on conflict 대상이라 반드시 필요하다.
create unique index if not exists uq_badges_user_condition
  on public.badges using btree (user_id, condition_type, condition_value);

create index if not exists idx_badges_user
  on public.badges using btree (user_id);

create index if not exists idx_drink_logs_user_date
  on public.drink_logs using btree (user_id, log_date);

-- ============================================================
-- 4. RLS 활성화
-- ============================================================

alter table public.profiles        enable row level security;
alter table public.drink_logs      enable row level security;
alter table public.badges          enable row level security;
alter table public.badge_templates enable row level security;

-- ============================================================
-- 5. RLS 정책
-- ============================================================
-- profiles/badges에 DELETE 정책이 없는 것은 의도다. 데이터 초기화는
-- drink_logs DELETE + badges UPDATE로만 동작한다 (MyPage.tsx:handleDataReset).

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

create policy "badges_select" on public.badges
  as permissive for select to public using (auth.uid() = user_id);
create policy "badges_insert" on public.badges
  as permissive for insert to public with check (auth.uid() = user_id);
create policy "badges_update" on public.badges
  as permissive for update to public using (auth.uid() = user_id);

create policy "badge_templates_select" on public.badge_templates
  as permissive for select to authenticated using (true);

-- ============================================================
-- 6. 권한
-- ============================================================
-- Supabase 신규 프로젝트의 기본 권한과 동일하다. 보통 자동 적용되지만
-- 스냅샷의 완결성을 위해 명시한다. 실제 접근 통제는 위 RLS가 담당한다.

grant all on table public.profiles        to anon, authenticated, service_role;
grant all on table public.drink_logs      to anon, authenticated, service_role;
grant all on table public.badges          to anon, authenticated, service_role;
grant all on table public.badge_templates to anon, authenticated, service_role;

-- ============================================================
-- 7. 함수
-- ============================================================
-- 가입 시 badge_templates의 배지를 신규 사용자에게 자동 지급한다.
-- security definer + search_path 고정으로 검색 경로 하이재킹을 막는다.

create or replace function public.seed_badges_for_profile()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  insert into badges (user_id, label, description, condition_type, condition_value, sort_order)
  select new.user_id, t.label, t.description, t.condition_type, t.condition_value, t.sort_order
  from badge_templates t
  on conflict (user_id, condition_type, condition_value) do nothing;
  return new;
end;
$function$;

-- ============================================================
-- 8. 트리거
-- ============================================================

drop trigger if exists trg_seed_badges on public.profiles;
create trigger trg_seed_badges
  after insert on public.profiles
  for each row execute function public.seed_badges_for_profile();
