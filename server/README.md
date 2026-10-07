# water-tracker 서버 (Spring Boot)

Flutter 앱용 REST API. 설계: `docs/superpowers/specs/2026-10-06-spring-server-design.md`

운영 배포(Oracle VM, HTTPS, 백업)는 `deploy/README.md`를 따른다.

## 필요 도구

- JDK 21
- Docker Desktop (로컬 DB·메일, 통합 테스트)

## 로컬 실행

프로필을 명시하지 않으면 JWT 시크릿이 비어 기동에 실패한다(의도된 fail-closed 동작). 로컬은 반드시 `local` 프로필로 실행한다.

```bash
docker compose -f server/docker-compose.yml up -d
cd server
SPRING_PROFILES_ACTIVE=local ./gradlew bootRun
```

PowerShell:

```powershell
docker compose -f server/docker-compose.yml up -d
cd server
$env:SPRING_PROFILES_ACTIVE="local"; .\gradlew.bat bootRun
```

- API: `http://localhost:8080/api/v1`
- Swagger UI: `http://localhost:8080/swagger-ui.html` (local 프로필 전용), OpenAPI JSON: `http://localhost:8080/v3/api-docs`
- 수신 메일 확인(Mailpit): `http://localhost:8025`
- Android 에뮬레이터에서 접근: `http://10.0.2.2:8080`

## 테스트

```bash
cd server
./gradlew test
```

통합 테스트는 Testcontainers로 PostgreSQL을 띄우므로 Docker가 실행 중이어야 한다.

## 환경변수

운영은 `SPRING_PROFILES_ACTIVE=prod`, 로컬은 `SPRING_PROFILES_ACTIVE=local`. 프로필 미지정 시 기동 실패가 의도된 동작이다(운영에서 기본 시크릿으로 뜨는 사고 방지).

| 키 | 설명 |
|---|---|
| `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` | PostgreSQL 접속 정보 |
| `JWT_SECRET` | base64 인코딩된 32바이트 이상 임의 값. 생성: `openssl rand -base64 48` |
| `PUBLIC_BASE_URL` | 인증 메일 링크의 서버 주소 (예: `https://api.example.com`) |
| `MAIL_FROM` | 발신 주소 |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` | SMTP 계정 |
| `GOOGLE_CLIENT_IDS` | 허용할 Google OAuth 클라이언트 ID 목록 (쉼표 구분, Android·iOS·웹 클라이언트) |
| `KAKAO_APP_ID` | Kakao Developers 앱 ID (숫자) |

prod 프로필에서 `DB_*`, `SMTP_*`, `PUBLIC_BASE_URL`, `MAIL_FROM`, `JWT_SECRET`은 모두 필수이며 기본값이 없다. 하나라도 누락되면 기동에 실패한다(기본값으로 조용히 오동작하는 사고 방지). `GOOGLE_CLIENT_IDS`·`KAKAO_APP_ID`는 소셜 로그인을 쓸 때만 설정한다.

값은 저장소에 커밋하지 않는다. 키 목록은 `.env.example` 참고.

## 외부 콘솔 설정

### Google

1. Google Cloud Console → API 및 서비스 → 사용자 인증 정보 → OAuth 클라이언트 ID 생성
2. Android 클라이언트: 패키지명 + 디버그/릴리스 키스토어 SHA-1
3. iOS 클라이언트: 번들 ID (2차 iOS 배포 때)
4. 웹 애플리케이션 클라이언트: 앱의 `serverClientId`로 사용 → ID 토큰의 `aud`가 이 값이 된다
5. 사용하는 클라이언트 ID를 `GOOGLE_CLIENT_IDS`에 쉼표로 등록

### Kakao

1. Kakao Developers → 내 애플리케이션 → 앱 추가
2. 앱 키의 네이티브 앱 키는 Flutter 앱에서 사용, 앱 ID는 `KAKAO_APP_ID`에 등록
3. 플랫폼 → Android: 패키지명 + 키 해시 등록
4. 카카오 로그인 활성화, 동의 항목에 닉네임 설정 (이메일은 비즈 앱 전환 필요 — 없어도 로그인 가능)

## 수동 확인 체크리스트 (외부 연동은 자동 테스트에서 가짜 구현 사용)

- [ ] 실제 SMTP로 인증 메일 수신, 링크 클릭 시 인증 완료
- [ ] 실제 Google ID 토큰으로 `POST /api/v1/auth/social/google` 성공
- [ ] 다른 클라이언트 ID로 발급된 Google 토큰은 401 `INVALID_SOCIAL_TOKEN`
- [ ] 실제 Kakao 액세스 토큰으로 `POST /api/v1/auth/social/kakao` 성공
- [ ] 다른 Kakao 앱의 토큰은 401 `INVALID_SOCIAL_TOKEN`

## API 요약

| 메서드 | 경로 | 인증 |
|---|---|---|
| POST | `/api/v1/auth/signup` | - |
| GET | `/api/v1/auth/verify?token=` | - |
| POST | `/api/v1/auth/resend-verification` | - |
| POST | `/api/v1/auth/login` | - |
| POST | `/api/v1/auth/refresh` | - |
| POST | `/api/v1/auth/logout` | - |
| POST | `/api/v1/auth/social/google` | - |
| POST | `/api/v1/auth/social/kakao` | - |
| GET/PATCH | `/api/v1/me/profile` | Bearer |
| GET | `/api/v1/me/summary?date=` | Bearer |
| GET | `/api/v1/me/badges` | Bearer |
| GET | `/api/v1/me/sub-types` | Bearer |
| PUT | `/api/v1/me/sub-types/{categoryId}` | Bearer |
| POST | `/api/v1/me/reset-data` | Bearer |
| GET | `/api/v1/drink-logs?date=` 또는 `?from=&to=` | Bearer |
| POST | `/api/v1/drink-logs` | Bearer |
| PATCH/DELETE | `/api/v1/drink-logs/{id}` | Bearer |
| GET/POST | `/api/v1/groups` | Bearer |
| POST | `/api/v1/groups/join` | Bearer |
| GET/PATCH/DELETE | `/api/v1/groups/{id}` | Bearer |
| POST | `/api/v1/groups/{id}/invite-code` | Bearer |
| DELETE | `/api/v1/groups/{id}/members/me` | Bearer |
| DELETE | `/api/v1/groups/{id}/members/{userId}` | Bearer |
| GET | `/api/v1/groups/{id}/ranking?week=this\|last` | Bearer |
| GET/POST | `/api/v1/groups/{groupId}/challenges` | Bearer |
| GET/DELETE | `/api/v1/challenges/{id}` | Bearer |
| POST/DELETE | `/api/v1/challenges/{id}/participants/me` | Bearer |

오류 응답: `{ "code": "...", "message": "...", "fieldErrors": {...} | null }`. 코드 목록은 `common/ErrorCode.java`.
