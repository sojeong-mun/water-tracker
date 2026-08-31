# Supabase 스키마 관리

이 폴더가 이 프로젝트 DB 구조의 **단일 근거**다. 대시보드에서 즉흥적으로 SQL을
실행하지 않는다. 대시보드에만 존재하는 스키마는 복구할 수도, 다른 프로젝트에
재현할 수도 없다.

```
supabase/
├── schema.sql                  빈 프로젝트를 세우는 전체 구조 (최종 상태)
├── seed-badge-templates.sql    배지 6종. 없으면 가입해도 배지가 0개가 된다
└── migrations/                 기존 DB에 적용하는 변경분. 재실행해도 안전하다
```

`schema.sql`은 **최종 상태**를 담는다. `migrations/`의 내용은 이미 반영돼 있으므로
새 프로젝트에서는 `schema.sql`만 실행하면 된다.

## 적용 상태

| 마이그레이션 | 운영 | dev |
| --- | --- | --- |
| `20260831-badge-templates-condition-check` | ✅ 2026-08-31 | ✅ schema.sql에 포함 |
| `20260831-drink-logs-integrity-checks` | ✅ 2026-08-31 | ✅ schema.sql에 포함 |
| `20260831-drink-logs-drop-logdate-default` | ✅ 2026-08-31 | ✅ schema.sql에 포함 |
| `20260831-profiles-rename-current-title-to-nickname` | ✅ 2026-08-31 | ✅ 2026-08-31 |

dev는 2026-08-31에 `schema.sql`로 세웠으므로 앞의 세 마이그레이션이 이미 반영된 상태다.
이후 추가되는 마이그레이션만 양쪽에 따로 적용한다.

> 리네임 마이그레이션은 배포된 번들이 컬럼명을 직접 쓰기 때문에 **DB 적용과 재배포를
> 붙여서** 진행했다(2026-08-31 완료). 같은 유형의 변경을 다시 할 때도 같은 순서를 지킨다 —
> DB만 먼저 바꾸면 재배포 전까지 신규 가입이 실패한다.
>
> **적용 완료 후 `mappers.toProfile`의 `row.current_title` 폴백은 제거했다**(`3f3e4a7`).
> 마이그레이션 창구간용 장치였으므로 남겨두면 죽은 코드가 된다.

## 새 프로젝트 세우기

### 1. 프로젝트 생성

이름을 운영과 구별되게 짓는다(`water-tracker-dev`). 대시보드에서 두 프로젝트를
헷갈리면 테스트 데이터가 운영에 들어간다.

### 2. 스키마 실행

SQL Editor에서 순서대로. **각각 따로 실행한다** — 여러 문을 한 번에 돌리면
마지막 결과만 보여서 앞 문장의 실패를 놓친다.

1. `schema.sql`
2. `seed-badge-templates.sql`

### 3. 확인

```sql
-- 테이블 4개 + RLS 전부 true
select c.relname, c.relrowsecurity
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' order by c.relname;

-- 정책 11건
select count(*) from pg_policies where schemaname = 'public';

-- CHECK 제약 6건 (profiles_gender, badges_condition_type,
-- badge_templates_condition_type, drink_logs_amount/effective/category)
select cl.relname, co.conname
from pg_constraint co
join pg_class cl on cl.oid = co.conrelid
join pg_namespace ns on ns.oid = cl.relnamespace
where ns.nspname = 'public' and co.contype = 'c'
order by cl.relname, co.conname;

-- 트리거 1건 + 배지 템플릿 6건
select tgname from pg_trigger where tgname = 'trg_seed_badges';
select count(*) from badge_templates;
```

### 4. Auth 설정

Authentication → URL Configuration

| 항목 | 값 |
| --- | --- |
| Site URL | `http://localhost:5173` |
| Redirect URLs | `http://localhost:5173/**` |

포트는 `npm run dev` 출력에 맞춘다(Vite 기본 5173).

Providers → Email의 이메일 확인 사용 여부를 **운영과 동일하게** 맞춘다. 다르면
가입 플로우 검증 결과가 운영과 달라진다.

> SMTP는 설정하지 않는다. 기본 발송 경로를 쓴다. 2026-08-28에 Custom SMTP Host에
> 사이트 주소를 잘못 넣어 인증 메일이 500으로 실패한 적이 있다.

### 5. 소셜 로그인 (dev에서 검증할 때만)

Google·Kakao는 각 개발자 콘솔에도 새 콜백 URL을 등록해야 한다.

```
https://<project-ref>.supabase.co/auth/v1/callback
```

- Google Cloud Console → OAuth 클라이언트 → 승인된 리디렉션 URI
- Kakao Developers → 카카오 로그인 → Redirect URI

등록 후 Supabase Providers에 Client ID/Secret을 넣는다. dev에서 소셜을 쓰지
않으면 이 단계는 건너뛴다. 이메일 로그인만으로 대부분의 검증이 가능하다.

### 6. 앱 연결

`.env.development`의 두 값을 새 프로젝트 것으로 바꾼다. 이 파일은 git 추적
대상이 아니므로 커밋할 것이 없다. `.env.production`은 건드리지 않는다.

Vite가 모드에 따라 알아서 고른다 — `npm run dev`는 `.env.development`,
`npm run build`는 `.env.production`. 코드 수정은 필요 없다.

전환 후 **브라우저 사이트 데이터를 반드시 지운다.** 기존 세션 토큰이 이전
프로젝트 것이라, 지우지 않으면 로그인된 것처럼 보이면서 요청만 실패한다.
DevTools → Application → Storage → Clear site data.

빌드가 여전히 운영을 가리키는지 확인한다.

```bash
npm run build
grep -c "<dev-project-ref>" dist/assets/*.js   # 0 이어야 정상
```

## 스키마를 바꿀 때

1. `migrations/`에 `YYYYMMDD-설명.sql`로 파일을 만든다. **왜 필요한지**를 주석에
   남긴다. 제약 추가는 `pg_constraint` 존재 확인으로 감싸 재실행에 안전하게 한다.
2. dev → 운영 순서로 적용한다.
3. `schema.sql`에 최종 상태를 반영한다.
4. 위 "적용 상태" 표를 갱신한다.

## 배지를 추가할 때

`badge_templates`에 INSERT하고 `sort_order`를 지정한 뒤, 기존 사용자 백필만
재실행한다. 신규 가입자는 트리거가 처리하므로 코드 수정은 필요 없다. 자세한
쿼리는 `seed-badge-templates.sql` 하단 주석에 있다.

`condition_type`은 `daily_goal` / `streak` / `total_days` / `first_log` 넷 중
하나여야 한다. 벗어나면 가입 트리거가 롤백되어 **신규 가입이 막힌다**.
