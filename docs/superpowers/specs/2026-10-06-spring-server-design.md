# water-tracker 앱 전환 — 하위 프로젝트 1: Spring Boot 서버 설계

- 작성일: 2026-10-06
- 상태: 설계 승인 완료, 구현 계획 작성 전

## 1. 배경과 목표

반응형 웹(React + Supabase)으로 운영 중인 water-tracker를 Flutter 앱으로 옮긴다. 앱은 Supabase를 쓰지 않고 처음부터 자체 Spring Boot 백엔드를 쓴다. 기획서(`docs/water-tracker-planning.md`)의 "Supabase → SpringBoot 이관 전제" 방향을 앱부터 적용하는 것이다.

### 결정 사항

| 항목 | 결정 |
|---|---|
| 웹 | Supabase 유지, 이번 범위에서 변경 없음 |
| 앱 백엔드 | Spring Boot 자체 API + 자체 인증 + 별도 PostgreSQL |
| 웹·앱 데이터 | 웹 이관 전까지 분리 (계정·기록 공유 안 함). 웹 이관 시 Supabase 데이터를 Spring DB로 이관하는 별도 작업 필요 |
| 대상 플랫폼 | Android + iOS 공통 코드. 1차 배포는 Android만 (iOS는 Mac 부재로 2차에 Codemagic + TestFlight) |
| 배포 형태 | 스토어 미출시, 지인 배포 (APK 직접 공유 또는 Firebase App Distribution) |
| 호스팅 | Oracle Cloud Always Free ARM VM + Docker Compose |
| 알림 | 앱 로컬 예약 알림 (`flutter_local_notifications`), 서버 푸시 없음 |
| 인증 | 이메일/비밀번호 + 이메일 인증 + Google + Kakao |
| 진행률 기준 | 앱은 `effective_ml` 기준 (웹은 `amount_ml` 기준 — 별도 수정 건으로 분리) |

### 하위 프로젝트 분해

| 순서 | 하위 프로젝트 | 완료 기준 |
|---|---|---|
| 1 (이 문서) | `server/` API + 인증 | 로컬 Docker에서 전 API 동작, `./gradlew test` 통과, OpenAPI 명세 확정 |
| 2 | `app/` Flutter | 에뮬레이터 + 로컬 서버로 웹 기능 전체 동작 |
| 3 | `deploy/` 배포 | Oracle VM에서 HTTPS 서비스, 실기기 APK 동작, 일일 백업 |

하위 프로젝트 2·3은 각자 별도 설계 문서를 작성한다. 2는 이 문서의 API 명세 확정 후 착수한다.

## 2. 저장소 구조

```
water-tracker/
├── src/ …            # 기존 웹 (변경 없음)
├── supabase/         # 웹용 스키마 (변경 없음)
├── server/           # 신규: Spring Boot API
├── app/              # 신규: Flutter (하위 프로젝트 2)
└── deploy/           # 신규: docker-compose, Caddyfile, 백업 스크립트 (하위 프로젝트 3)
```

커밋 prefix로 영역을 구분한다. 예: `feat(server):`, `feat(app):`.

## 3. 기술 스택

- Java 21, Spring Boot 4.1.1 (2026-10-06 Initializr 기본 버전), Gradle (Kotlin DSL, wrapper 포함)
- Spring Web, Spring Security, Spring Data JPA, Bean Validation
- Flyway (스키마 마이그레이션), PostgreSQL 16
- JWT: Spring Security OAuth2 Resource Server (Nimbus). HS256 발급·검증과 Google ID 토큰 검증을 한 라이브러리로 처리
- springdoc-openapi (local 프로필에서만 `/swagger-ui` 노출)
- 자체 고정 윈도 `RateLimiter` (인메모리 요청 제한, 별도 의존성 없음)
- Spring Mail (SMTP)
- 테스트: JUnit 5, Spring Boot Test, Testcontainers (PostgreSQL)

## 4. 패키지 구조

```
server/src/main/java/com/watertracker/
├── auth/        # 가입·로그인·토큰·이메일 인증·소셜
├── profile/     # 프로필·목표 계산
├── drinklog/    # 기록 CRUD, 환산·KST 날짜
├── badge/       # 배지 판정, streak
├── subtype/     # 세부 음료 종류
├── common/      # 예외·응답 포맷·보안 설정·시간(Clock)
└── WaterTrackerApplication.java
```

- 도메인별 패키지, 레이어는 controller → service → repository
- 시간은 `Clock` 빈 주입. "오늘"에 의존하는 로직(streak, 배지, `log_date`)을 테스트에서 날짜 고정으로 검증한다
- 날짜 기준 타임존은 `Asia/Seoul` 고정

## 5. DB 스키마

Flyway `V1__init.sql`, `V2__seed_badge_templates.sql`. 웹의 `supabase/schema.sql` 구조를 계승하고 Supabase 의존 요소(`auth.users`, RLS, `auth.uid()`, 트리거)만 교체한다.

### 신규 테이블

| 테이블 | 컬럼 | 비고 |
|---|---|---|
| `users` | id uuid PK, email text unique null (이메일 가입 계정만), password_hash text null, email_verified boolean, marketing_consent boolean, created_at | `auth.users` 대체. 소셜 전용 계정은 password_hash null |
| `user_identities` | id, user_id FK, provider (`google`/`kakao`), provider_user_id, email null, created_at | (provider, provider_user_id) unique |
| `refresh_tokens` | id, user_id FK, token_hash, expires_at, revoked_at null, created_at | 회전 방식 |
| `email_verifications` | id, user_id FK, token_hash, expires_at, used_at null, created_at | 1회용 |
| `sub_types` | id, user_id FK, category_id, sub_type_id, label (≤12자), sort_order | 웹 localStorage(`water-tracker-subtypes-v3`) 대체. (user_id, category_id, sub_type_id) unique |
| `sub_type_customizations` | id, user_id FK, category_id | 카테고리 목록을 사용자가 직접 정했는지 표시. 빈 목록과 기본값 상태 구분 |

모든 FK는 `on delete cascade`.

### 계승 테이블

`profiles`, `drink_logs`, `badges`, `badge_templates` — 컬럼·기본값·CHECK·인덱스를 `supabase/schema.sql`과 동일하게 유지하고 FK 대상만 `users(id)`로 바꾼다.

- `drink_logs`: `amount_ml` 1~5000, `effective_ml` 0~`amount_ml`, `category_id` in (water, coffee, tea, drink), `log_date` 기본값 없음
- `badges`: `uq_badges_user_condition` unique (user_id, condition_type, condition_value)
- `badge_templates`: 시드 6종은 `supabase/seed-badge-templates.sql`과 동일

### 제거되는 요소

- RLS 정책 → 서버가 JWT의 userId로 모든 쿼리를 필터
- `trg_seed_badges` 트리거 → 가입 서비스 로직에서 profile 생성과 같은 트랜잭션으로 템플릿을 badges로 복사

## 6. API

prefix `/api/v1`. `/auth/*`를 제외한 모든 엔드포인트는 `Authorization: Bearer <access JWT>` 필수.

### 인증

| 메서드 | 경로 | 설명 |
|---|---|---|
| POST | `/auth/signup` | email, password, nickname, weightKg(선택), marketingConsent → 사용자·프로필·배지 생성, 인증 메일 발송 |
| POST | `/auth/login` | email, password → access·refresh. 미인증이면 403 `EMAIL_NOT_VERIFIED` |
| POST | `/auth/refresh` | refresh → 새 access·refresh (기존 refresh 폐기) |
| POST | `/auth/logout` | refresh 폐기 |
| GET | `/auth/verify?token=` | 메일 링크 대상. 처리 결과 HTML 페이지 반환 |
| POST | `/auth/resend-verification` | email → 인증 메일 재발송 (같은 이메일 1분 1회) |
| POST | `/auth/social/google` | idToken → access·refresh |
| POST | `/auth/social/kakao` | accessToken → access·refresh |

### 리소스

| 메서드 | 경로 | 설명 |
|---|---|---|
| GET | `/me/profile` | 프로필 조회 |
| PATCH | `/me/profile` | nickname, weightKg, gender, wakeTime, sleepTime, dailyGoalMl, goalIsManual, noti* 부분 수정 |
| GET | `/me/summary?date=` | 해당 날짜 합계(effective_ml)·목표·streak |
| GET | `/drink-logs?date=` | 날짜별 기록 |
| GET | `/drink-logs?from=&to=` | 기간 기록 (리포트용) |
| POST | `/drink-logs` | categoryId, amountMl, loggedAt(선택), subTypeId, subTypeLabel → `{ log, streak, newBadges }` |
| PATCH | `/drink-logs/{id}` | 수정 → `{ log, streak, newBadges }` |
| DELETE | `/drink-logs/{id}` | 삭제 → `{ streak }` |
| GET | `/me/badges` | 배지 목록 (sort_order 순) |
| GET | `/me/sub-types` | 카테고리별 세부 종류. 저장값이 없으면 기본값(웹 `DEFAULT_SUBTYPES`) 반환 |
| PUT | `/me/sub-types/{categoryId}` | 해당 카테고리 목록 전체 교체 |
| POST | `/me/reset-data` | 기록 전체 삭제 + 배지 미달성으로 초기화 |

- `effective_ml`, `log_date`는 서버가 계산한다. 클라이언트가 보낸 값은 받지 않는다
- `log_date`는 `loggedAt`(없으면 서버 현재 시각)을 `Asia/Seoul`로 변환한 날짜
- 기록 변경 응답에 streak·신규 배지를 포함해 앱이 한 번의 호출로 목표 달성·배지 모달을 띄운다

## 7. 비즈니스 규칙

웹 코드 동작을 기준으로 이식한다. 단, 진행률 기준만 `effective_ml`로 바꾼다.

| 규칙 | 내용 | 웹 원본 |
|---|---|---|
| 수분 환산 | water 1.0, coffee 0.8, tea 0.9, drink 0.9, 결과 반올림 | `src/constants/categories.ts`, `src/utils/calcEffectiveMl.ts` |
| 자동 목표 | `round(체중kg × 33)`, `goal_is_manual=false`일 때 체중 변경 시 재계산. 체중 미입력 가입 시 2000 | `profileService.calcDailyGoal`, `SignupForm.tsx` |
| 일일 합계·목표 달성 | **`effective_ml` 합계 ≥ `daily_goal_ml`** (웹은 `amount_ml` — 의도적 차이) | `badgeService.loadDailyStats` |
| streak | 달성일 오름차순 목록에서 마지막 달성일이 오늘·어제가 아니면 0, 아니면 마지막부터 연속 일수 | `src/utils/streak.ts` |
| 배지 판정 | 미달성 배지 중 `first_log`(기록 수), `daily_goal`(오늘 달성 1/0), `streak`, `total_days`(달성일 수) 값이 condition_value 이상이면 달성 처리, `achieved_at` 기록 | `badgeService.syncBadges` |
| 닉네임 | trim 후 1~12자 | `src/constants/profile.ts` |
| 비밀번호 | 8자 이상 (강도 표시는 앱 UI 몫) | `SignupForm.tsx` |
| 세부 종류 라벨 | 1~12자 | `src/constants/subtypes.ts` |

카페인 계산·사이즈 프리셋·타이틀(배지 수 기반)은 상수 계산이므로 앱에 둔다.

## 8. 인증·보안

### 이메일 가입·인증

- 가입은 `users` + `profiles` + `badges` 생성을 단일 트랜잭션으로 처리하고, 커밋 후 인증 메일을 발송한다
- 인증 토큰: 랜덤 32바이트(URL-safe), DB에는 SHA-256 해시만 저장, 24시간 만료, 1회용
- 메일 링크는 서버 확인 페이지(`GET /auth/verify`)로 연결한다. 인증 후 사용자는 앱으로 수동 복귀한다 (딥링크는 2차)
- 비밀번호는 BCrypt

### 소셜 로그인

- Google: 앱이 `google_sign_in`으로 받은 ID 토큰을 서버가 Google 공개키로 서명·`aud`(허용 클라이언트 ID 목록)·`iss`·만료를 검증한다
- Kakao: 앱이 Kakao SDK로 받은 액세스 토큰으로 서버가 `/v1/user/access_token_info`를 호출해 `app_id`가 우리 앱과 일치하는지 확인하고, `/v2/user/me`로 사용자 ID를 얻는다
- provider ID로 `user_identities`를 조회해 없으면 신규 사용자를 만든다
- 같은 이메일의 이메일 계정과 자동 병합하지 않는다 (탈취 위험). 계정 연결은 2차
- 소셜 계정은 `email_verified=true`

### 토큰

- Access: JWT HS256, 30분, subject=userId. 서명키는 환경변수
- Refresh: 랜덤 불투명 토큰, 14일, DB에는 해시만 저장. 사용할 때마다 새 토큰을 발급하고 기존 토큰을 폐기한다
- 이미 폐기된 refresh가 다시 들어오면 해당 사용자의 refresh 전체를 폐기한다 (탈취 대응)

### 접근 통제·입력 검증

- 모든 리소스 조회·수정·삭제 쿼리에 JWT의 userId 조건을 넣는다. 타인 리소스 ID 접근은 404 (존재 여부 비노출)
- 요청 본문의 userId는 받지 않는다
- Bean Validation: amountMl 1~5000, categoryId enum, 닉네임·라벨 길이, 시각 `HH:mm`, 날짜 `yyyy-MM-dd`
- 요청 제한 (자체 `RateLimiter` 인메모리): 로그인·가입·재발송을 IP+이메일 기준으로 제한. 서버 재시작 시 초기화되는 것은 허용
- CORS 불허 (앱 전용). 웹 이관 시 추가

### 비밀값·로그

- JWT 키, DB 비밀번호, SMTP, Google 클라이언트 ID, Kakao 앱 키·ID는 전부 환경변수. 저장소에는 `server/.env.example`(키 이름만)만 커밋한다
- 로그에 비밀번호·토큰·이메일 원문을 남기지 않는다

## 9. 오류 처리

`@RestControllerAdvice`로 전역 처리하고 응답을 `{ code, message, fieldErrors? }`로 통일한다.

| HTTP | code | 상황 |
|---|---|---|
| 400 | `VALIDATION_ERROR` | 입력 검증 실패 (fieldErrors 포함) |
| 401 | `UNAUTHORIZED` | 토큰 없음·위조 |
| 401 | `TOKEN_EXPIRED` | access 만료 → 앱이 refresh 1회 시도 |
| 401 | `INVALID_CREDENTIALS` | 이메일·비밀번호 불일치 |
| 401 | `INVALID_REFRESH_TOKEN` | refresh 만료·폐기 → 앱은 로그인 화면으로 |
| 403 | `EMAIL_NOT_VERIFIED` | 미인증 계정 로그인 |
| 404 | `NOT_FOUND` | 없음 또는 타인 리소스 |
| 409 | `EMAIL_ALREADY_EXISTS` | 가입 이메일 중복 |
| 429 | `TOO_MANY_REQUESTS` | 요청 제한 |
| 500 | `INTERNAL_ERROR` | 기타. 내부 메시지는 응답에 넣지 않고 서버 로그에만 |

앱은 code를 한국어 메시지로 매핑한다 (웹 `src/utils/authErrorMessage.ts` 대응).

## 10. 테스트

- 단위 (JUnit 5): 웹 Vitest 케이스를 이식한다
  - `calcEffectiveMl.test.ts`, `streak.test.ts`, `toLocalDateStr.test.ts`(KST 00:00~08:59 경계 포함)
  - 목표 계산, 배지 판정
- 통합 (Spring Boot Test + Testcontainers PostgreSQL)
  - API별 정상·검증 실패
  - 타인 리소스 접근 시 404
  - 가입 시 배지 6종 생성
  - refresh 회전, 폐기 토큰 재사용 시 전체 폐기
  - 기록 추가 시 목표 달성·배지 달성 응답
- 외부 연동(Google·Kakao 검증, SMTP)은 인터페이스로 분리하고 테스트에서는 가짜 구현을 쓴다. 실제 연동은 수동 확인 체크리스트로 검증한다
- 완료 기준: `./gradlew test` 전부 통과

## 11. 로컬 개발 환경

- `server/docker-compose.yml`: PostgreSQL 16 + Mailpit (로컬 SMTP, 수신 메일 웹 UI)
- Spring profile: `local`, `prod`
- 필요 도구: JDK 21, Docker Desktop
- Android 에뮬레이터에서 로컬 서버 접근: `http://10.0.2.2:8080`
- `server/README.md`: 실행 방법, 환경변수 목록, Google·Kakao 개발자 콘솔 설정 절차

## 12. 외부 준비물 (사용자 직접 진행)

- SMTP 계정 (운영용, 예: Gmail 앱 비밀번호 또는 AWS SES)
- Google Cloud Console OAuth 클라이언트 (Android, iOS, 웹(서버 검증용 aud))
- Kakao Developers 앱 (네이티브 앱 키, Android 키 해시, iOS 번들 ID)
- Oracle Cloud 계정 (하위 프로젝트 3, 가입 시 카드 인증 필요)

## 13. 범위 제외 (2차 이후)

- 회원 탈퇴 (웹에도 없음)
- 비밀번호 재설정 메일
- 소셜·이메일 계정 연결
- 인증 메일 딥링크
- 다크 모드, 월간 리포트
- iOS 배포
- 웹 Spring 이관 및 Supabase 데이터 이관
- 웹의 `amount_ml` 기준 진행률 계산 수정 (별도 건)

## 14. 리스크

| 리스크 | 영향 | 완화 |
|---|---|---|
| 웹(TS)·서버(Java) 비즈니스 규칙 이중 구현 | 규칙 불일치 | 웹 테스트 케이스를 JUnit으로 이식 |
| 웹·앱 진행률 기준 차이 (`amount_ml` vs `effective_ml`) | 같은 사용자라도 웹·앱 수치 다름 (현재는 데이터 분리라 직접 비교 불가) | 웹 수정 건 별도 진행, 지인 사용자 안내 |
| 인증 메일 수동 앱 복귀 | 가입 UX 저하 | 2차 딥링크 |
| 인메모리 요청 제한 | 재시작 시 초기화 | 단일 서버 소규모에선 허용 |
| Oracle Always Free 정책 변경 (2026년 ARM 한도 축소 전례) | 서버 중단 | Docker Compose로 이식성 확보, 일일 `pg_dump` 외부 백업 (하위 프로젝트 3) |
