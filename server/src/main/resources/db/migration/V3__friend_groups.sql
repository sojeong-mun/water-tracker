-- 테이블명 groups는 SQL 키워드(GROUPS)와 겹쳐 friend_groups로 둔다.
create table friend_groups (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 1 and 20),
  invite_code text not null unique,
  owner_id    uuid not null references users(id) on delete cascade,
  created_at  timestamptz not null default now()
);

create table group_members (
  id        uuid primary key default gen_random_uuid(),
  group_id  uuid not null references friend_groups(id) on delete cascade,
  user_id   uuid not null references users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  unique (group_id, user_id)
);
create index idx_group_members_user on group_members (user_id);

-- 그룹 판정 전용. 그날 처음 기록하거나 목표를 바꾼 시점의 목표를 남겨 지난 날 판정을 고정한다.
create table daily_goals (
  id       uuid primary key default gen_random_uuid(),
  user_id  uuid not null references users(id) on delete cascade,
  log_date date not null,
  goal_ml  integer not null check (goal_ml between 100 and 10000),
  unique (user_id, log_date)
);

create table challenges (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references friend_groups(id) on delete cascade,
  creator_id  uuid not null references users(id) on delete cascade,
  title       text not null check (char_length(title) between 1 and 20),
  bet_text    text not null default '' check (char_length(bet_text) <= 50),
  start_date  date not null,
  end_date    date not null,
  target_days integer not null,
  created_at  timestamptz not null default now(),
  constraint challenges_period_check check (end_date >= start_date and end_date - start_date < 31),
  constraint challenges_target_check check (target_days >= 1 and target_days <= end_date - start_date + 1)
);
create index idx_challenges_group on challenges (group_id, end_date);

create table challenge_participants (
  id           uuid primary key default gen_random_uuid(),
  challenge_id uuid not null references challenges(id) on delete cascade,
  user_id      uuid not null references users(id) on delete cascade,
  joined_at    timestamptz not null default now(),
  unique (challenge_id, user_id)
);
