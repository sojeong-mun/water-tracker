-- badge_templates.condition_type에 badges와 동일한 CHECK 추가
--
-- 왜: 가입 트리거(trg_seed_badges)가 badge_templates를 badges로 복사하는데,
-- badges에만 CHECK가 있고 템플릿에는 없었다. 템플릿에 오타난 condition_type이
-- 들어가면 트리거의 INSERT가 CHECK 위반 → 트랜잭션 롤백 → 프로필 생성 실패 →
-- 가입 자체가 막힌다. 배지를 추가할 때만 발현되는 함정이라 미리 막는다.
--
-- 적용 상태: 운영 ✅ 2026-08-31 (확인 완료) / dev ✅ 2026-08-31 (schema.sql로 구축 시 포함)
-- 기존 행이 하나라도 위반하면 실패한다. 실패하면 그 자체가 발견 사항이다.
--
-- 확인 (실행 전): 결과가 4종 안에 있어야 한다
-- select distinct condition_type from public.badge_templates;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'badge_templates_condition_type_check'
  ) then
    alter table public.badge_templates
      add constraint badge_templates_condition_type_check
      check ((condition_type = any (array['daily_goal'::text, 'streak'::text, 'total_days'::text, 'first_log'::text])));
  end if;
end $$;
