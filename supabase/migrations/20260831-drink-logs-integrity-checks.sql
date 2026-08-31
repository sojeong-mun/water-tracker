-- drink_logs 데이터 무결성 CHECK 추가 (선행 TODO P2-1)
--
-- 왜: amount_ml·effective_ml·category_id에 제약이 하나도 없었다. RLS는 "누구의 행인지"만
-- 막을 뿐 "값이 말이 되는지"는 막지 못한다. 자기 계정에 비정상 값을 넣어 배지·연속
-- 달성일을 조작할 수 있는 상태였다.
--
-- 근거:
--   amount_ml    1회 기록 상한 5000ml. 코드의 MAX_AMOUNT_ML과 같은 값이다
--                (constants/categories.ts). 스테퍼도 이 값에서 멈춘다.
--   effective_ml 카테고리 계수 최대가 1.0(water)이라 항상 amount_ml 이하다
--                (calcEffectiveMl = round(amount * factor), factor <= 1.0).
--   category_id  constants/categories.ts의 4종.
--
-- 적용 상태: 운영 ✅ 2026-08-31 (제약 3건 카탈로그 확인) / dev ✅ 2026-08-31 (schema.sql로 구축 시 포함)
--
-- 실행 전 확인 — 세 값이 모두 0이어야 한다. 하나라도 0이 아니면 기존 데이터가
-- 제약을 위반하는 것이므로, 그 행을 먼저 확인해야 한다.
--
--   select
--     count(*) filter (where amount_ml <= 0 or amount_ml > 5000)               as bad_amount,
--     count(*) filter (where effective_ml < 0 or effective_ml > amount_ml)     as bad_effective,
--     count(*) filter (where category_id not in ('water','coffee','tea','drink')) as bad_category
--   from public.drink_logs;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'drink_logs_amount_check') then
    alter table public.drink_logs add constraint drink_logs_amount_check
      check (amount_ml > 0 and amount_ml <= 5000);
  end if;

  if not exists (select 1 from pg_constraint where conname = 'drink_logs_effective_check') then
    alter table public.drink_logs add constraint drink_logs_effective_check
      check (effective_ml >= 0 and effective_ml <= amount_ml);
  end if;

  if not exists (select 1 from pg_constraint where conname = 'drink_logs_category_check') then
    alter table public.drink_logs add constraint drink_logs_category_check
      check (category_id in ('water', 'coffee', 'tea', 'drink'));
  end if;
end $$;
