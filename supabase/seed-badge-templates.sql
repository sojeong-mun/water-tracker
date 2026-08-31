-- ============================================================
-- badge_templates 시드 — 배지 6종
-- ============================================================
-- 추출일 2026-08-31 / 원본: 운영 Supabase 프로젝트
-- schema.sql을 먼저 실행한 뒤 이 파일을 실행한다.
--
-- 이 6줄이 들어 있어야 가입 트리거(trg_seed_badges)가 신규 사용자에게
-- 배지를 지급한다. 비어 있으면 가입은 되지만 배지가 0개가 된다.
-- (2026-08-28에 운영에서 실제로 났던 결함이다.)

insert into public.badge_templates (condition_type, condition_value, label, description, sort_order) values
  ('first_log',   1,  '이제 마셔야지',   '처음으로 음료를 기록했을 때 획득',  1),
  ('daily_goal',  1,  '오늘도 마셔야지', '하루 목표량을 처음 달성했을 때 획득', 2),
  ('streak',      5,  '계속 마셔야지',   '연속 5일 이상 목표 달성 시 획득',   3),
  ('total_days',  10, '자주 마셔야지',   '목표 달성일이 10일 쌓였을 때 획득',  4),
  ('streak',      30, '꾸준히 마셔야지', '연속 30일 목표 달성 시 획득',      5),
  ('total_days',  30, '늘 마셔야지',     '목표 달성일이 30일 쌓였을 때 획득',  6)
on conflict (condition_type, condition_value) do nothing;

-- ============================================================
-- 배지를 추가할 때의 운영 절차
-- ============================================================
-- 1) 위 INSERT에 새 줄을 추가하고 sort_order를 지정한다
-- 2) 아래 백필을 실행해 기존 사용자에게도 지급한다 (idempotent)
--    신규 가입자는 트리거가 알아서 처리하므로 코드 수정은 필요 없다
--
-- insert into public.badges (user_id, label, description, condition_type, condition_value, sort_order)
-- select p.user_id, t.label, t.description, t.condition_type, t.condition_value, t.sort_order
-- from public.profiles p cross join public.badge_templates t
-- on conflict (user_id, condition_type, condition_value) do nothing;
