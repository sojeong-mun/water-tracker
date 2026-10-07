# water-tracker 앱 전환 — 하위 프로젝트 3: 배포 설계

- 작성일: 2026-10-07
- 상태: 설계 승인 완료, 구현 계획 작성 전
- 선행: 하위 프로젝트 1 서버(`docs/superpowers/specs/2026-10-06-spring-server-design.md`), 하위 프로젝트 2 앱(`docs/superpowers/specs/2026-10-06-flutter-app-design.md`) 구현·`main` 병합 완료

## 1. 목표와 결정 사항

`server/`를 Oracle Cloud 무료 VM에 HTTPS로 운영하고, release APK가 실기기에서 운영 서버로 동작하게 한다. DB는 매일 백업해 Oracle 밖에도 보관한다.

| 항목 | 결정 | 이유 |
|---|---|---|
| 호스팅 | Oracle Cloud Always Free ARM VM (Ubuntu) + Docker Compose | 서버 설계 결정 그대로. compose 파일과 백업만으로 다른 VM에 이식 가능 |
| 도메인 | DuckDNS 무료 하위 도메인 `<이름>.duckdns.org` | 비용 없음. 자체 도메인은 2차 |
| HTTPS | Caddy 자동 인증서(Let's Encrypt, HTTP-01) | 발급·갱신 자동, 설정 파일이 짧음 |
| 배포 방식 | VM에서 `git pull` 후 직접 이미지 빌드 | 배포 빈도가 낮고 추가 서비스(CI, 이미지 저장소) 불필요. 필요 시 GHCR 방식으로 전환 |
| 구성 배치 | 컨테이너 3개(caddy·server·postgres) + 호스트 cron(백업·DuckDNS 갱신) | 비밀값을 호스트의 정해진 파일에 모아 관리 지점 단순화 |
| 메일 | Gmail + 앱 비밀번호 | 자체 도메인이 없어 발신 도메인 인증이 필요 없는 방식. 지인 규모 한도 충분 |
| 백업 | `pg_dump -Fc` 매일 04:00 KST, VM 7일 + Google Drive 30일(`rclone crypt` 암호화) | 실수 복구는 VM, 계정·VM 상실은 Drive. 개인정보 포함이라 암호화 |
| APK 전달 | release APK 파일 직접 공유 | 지인 소수 규모. Firebase App Distribution은 2차 |
| Oracle 계정 | 미보유 → 가입부터 사용자 직접 단계로 문서화 | 카드 인증·로그인은 사용자만 가능 |

### 완료 기준

서버 설계 문서 기준 그대로: **Oracle VM에서 HTTPS 서비스, 실기기 APK 동작, 일일 백업**. 8장 VM 체크리스트를 모두 통과해야 완료다.

## 2. 파일 구조

```
deploy/
├── docker-compose.yml     # caddy, server, postgres
├── Caddyfile              # {$DOMAIN} → server:8080 (/api/* 만)
├── .env.example           # 운영 환경변수 목록 (값 없음, 커밋)
├── scripts/
│   ├── backup.sh          # pg_dump → VM 보관(7일) → rclone crypt 업로드(30일)
│   ├── restore.sh         # 백업 파일로 DB 복원
│   ├── duckdns-update.sh  # 공인 IP 갱신 (고정 IP를 못 받을 때)
│   └── deploy.sh          # 배포 직전 백업 → git pull → 빌드 → 재기동 → 헬스체크
└── README.md              # VM 준비 ~ 운영 명령 ~ 복구 ~ 이전 절차 ~ 점검 항목
server/Dockerfile           # multi-stage: Gradle 빌드 → JRE 21 실행 (linux/arm64)
```

- `deploy/.env`(실제 값)는 VM에만 둔다. 저장소 `.gitignore`의 `.env` 규칙으로 제외된다(`.env.example`은 커밋 대상).

## 3. 구성 요소

### 컨테이너

| 서비스 | 이미지 | 외부 공개 | 볼륨 | 재시작 |
|---|---|---|---|---|
| `caddy` | `caddy:2` | 80, 443 | `caddy_data`, `caddy_config` | `unless-stopped` |
| `server` | `server/Dockerfile`을 VM에서 빌드 | 없음 (내부 8080) | 없음 | `unless-stopped` |
| `postgres` | `postgres:16-alpine` | 없음 | `pgdata` | `unless-stopped` |

- `server`는 `postgres`의 `pg_isready` 헬스체크 통과 후 시작한다(`depends_on: condition: service_healthy`).
- `server` 헬스체크는 내부에서 `/actuator/health`를 호출한다. 실행 이미지에 `curl`·`wget`이 없으면 Dockerfile에서 설치한다(이미지별 차이 — 구현 시 확인).
- 컨테이너 간 통신은 compose 기본 내부 네트워크만 사용한다.

### 서버 쪽 변경

- `spring-boot-starter-actuator` 추가, 노출 엔드포인트는 `health`만(`management.endpoints.web.exposure.include=health`).
- `/actuator/**`는 Caddy가 넘기지 않으므로 외부에서 접근 불가. compose 헬스체크 전용이다.
- 기존 보안 설정이 `/actuator/health`를 인증 없이 허용하는지 구현 시 확인한다. 막혀 있으면 해당 경로만 허용한다.
- `server/Dockerfile`: 빌드 단계(Gradle wrapper, `bootJar`) → 실행 단계(JRE 21). Gradle 캐시 계층을 분리해 재빌드 시간을 줄인다.

### Caddyfile

- 사이트 주소는 `.env`의 `DOMAIN`(예: `wt-example.duckdns.org`)을 읽는다.
- `/api/*` → `server:8080` 리버스 프록시. 그 외 경로는 404.
- Caddy가 `X-Forwarded-For`를 설정한다. 서버는 `server.forward-headers-strategy: native`(이미 설정됨)로 이를 신뢰한다.

### VM 사양 가정

- VM에서 Gradle 빌드를 하므로 메모리 **4GB 이상**을 가정한다(정확한 필요량은 구현 시 실측).
- 무료 ARM VM 1~2 OCPU, 6~12GB를 목표로 한다. 가입 시점의 실제 무료 한도는 Oracle 화면에서 확인해 확정한다(2026년 한도 축소 전례).

## 4. 네트워크·보안

### 포트

| 포트 | 용도 | 허용 |
|---|---|---|
| 22 | SSH | 키 인증만 |
| 80 | 인증서 발급(HTTP-01), HTTPS 리다이렉트 | 전체 |
| 443 | API | 전체 |

- 5432(PostgreSQL), 8080(서버)은 외부에 열지 않는다.
- Oracle은 **VCN 보안 목록**과 **VM 내부 방화벽(`iptables`)** 두 곳을 모두 열어야 한다. Oracle Ubuntu 이미지는 기본 `iptables` 규칙이 80·443을 막는 것으로 알려져 있다(실제 VM에서 확인). 누락 시 인증서 발급이 실패하므로 README 절차에 명시한다.

### SSH

- 키 로그인만 허용, 비밀번호 로그인 비활성(Oracle Ubuntu 기본값 확인).
- 키는 사용자 PC에서 생성, 개인 키는 PC에만 보관.
- 22번 포트를 특정 IP로 제한하지 않는다(집 IP 변경 시 접속 불가 위험). 키 인증으로 대응.

### 비밀값

| 비밀값 | 위치 | 권한 |
|---|---|---|
| `DB_PASSWORD`, `JWT_SECRET`, `SMTP_PASSWORD`(Gmail 앱 비밀번호), `DUCKDNS_TOKEN`, `GOOGLE_CLIENT_IDS`, `KAKAO_APP_ID` | `deploy/.env` | `600` |
| Google Drive 인증, `rclone crypt` 키 | `~/.config/rclone/rclone.conf` | `600` |
| GitHub 배포 키(읽기 전용) | `~/.ssh/` | `600` |

- `JWT_SECRET`, `DB_PASSWORD`는 `openssl rand`로 생성한다(명령은 `.env.example` 주석과 README에).
- `rclone crypt` 비밀번호는 **VM 밖(비밀번호 관리자 등)에 반드시 별도 보관**한다. 분실 시 Drive 백업은 복원할 수 없다.
- 서버 `prod` 프로필은 필수 값이 비면 기동 실패하므로 누락이 즉시 드러난다.

### 기타

- `unattended-upgrades`로 OS 보안 업데이트 자동 적용.
- Swagger는 `local` 프로필 전용이라 운영에서 비활성.
- 요청 제한이 실제 클라이언트 IP로 동작하려면 Docker 내부 네트워크 IP가 서버(Tomcat RemoteIpValve)의 신뢰 프록시 범위에 들어가야 한다. 구현 시 확인하고, 벗어나면 신뢰 범위를 설정한다. 확인하지 않으면 모든 요청이 Caddy IP로 보여 요청 제한이 전체 사용자에게 함께 걸린다.

## 5. 배포 절차

### 5-1. 최초 설치

| 순서 | 작업 | 수행 |
|---|---|---|
| 1 | Oracle Cloud 가입(카드 인증), 홈 리전 선택 | 사용자 |
| 2 | PC에서 SSH 키 생성 → ARM VM(Ubuntu) 생성 시 등록, 공인 IP 고정(Reserved) 시도 | 사용자 |
| 3 | VCN 보안 목록에 80·443 수신 허용 | 사용자 |
| 4 | DuckDNS 가입 → 하위 도메인 생성 → VM IP 입력, 토큰 보관 | 사용자 |
| 5 | Gmail 2단계 인증 → 앱 비밀번호 발급 (필요 시 서비스 전용 Gmail 계정) | 사용자 |
| 6 | VM 접속 → 시간대 `Asia/Seoul`, Docker·Git 설치, `iptables` 80·443 허용, `unattended-upgrades` | README 명령 복사 실행 |
| 7 | GitHub 배포 키(읽기 전용) 등록 → 저장소 clone | 사용자 + README 명령 |
| 8 | `deploy/.env` 작성 (`.env.example` 복사, 비밀값 생성 명령 사용) | 사용자 |
| 9 | `rclone config`: Google Drive 원격 → 그 위에 `crypt` 원격, crypt 비밀번호 별도 보관 | 사용자 |
| 10 | `deploy/scripts/deploy.sh` 실행 → HTTPS 응답 확인 | 스크립트 |
| 11 | cron 등록: 백업 매일 04:00, DuckDNS 갱신(고정 IP가 없을 때 5분마다) | README 명령 |

### 5-2. 업데이트

`main` 병합 후 VM에서 `deploy/scripts/deploy.sh` 실행:

1. 배포 직전 백업(`backup.sh predeploy`)
2. `git pull --ff-only`
3. `docker compose build server`
4. `docker compose up -d`
5. `server` 헬스체크 통과 대기(제한 시간 내)
6. 실패 시 `server` 로그 마지막 부분 출력 후 종료 코드 1

- 단일 서버라 재기동 중 수십 초 중단(추정, 구현 시 실측). 지인 규모라 허용.
- DB 스키마 변경은 서버 기동 시 Flyway가 적용한다.

### 5-3. 되돌리기

- 이전 커밋으로 `git checkout` 후 `deploy.sh` 재실행.
- **Flyway 마이그레이션이 추가된 배포는 코드만 되돌리면 안 된다**(마이그레이션은 앞으로만 적용). 배포 직전 백업으로 `restore.sh` 후 이전 커밋을 배포한다.

### 5-4. 앱 release 빌드 (PC)

- 키스토어 생성·`app/android/key.properties` 작성: `app/README.md` 절차.
- `flutter build apk --release --dart-define=API_BASE_URL=https://<이름>.duckdns.org` (+ 소셜 로그인을 쓰면 `GOOGLE_SERVER_CLIENT_ID`, `KAKAO_NATIVE_APP_KEY`).
- 소셜 로그인 사용 시 release 키 SHA-1·키 해시를 Google·Kakao 콘솔에 등록하고 서버 `.env`의 `GOOGLE_CLIENT_IDS`·`KAKAO_APP_ID`를 채운다. 키가 없는 쪽은 앱에서 버튼이 숨겨진다.
- 결과 APK를 파일로 직접 공유. 이후 업데이트도 같은 키스토어로 서명해야 덮어쓰기 설치된다.

## 6. 백업·복구

### 6-1. 백업

- 매일 04:00 KST, VM cron → `deploy/scripts/backup.sh`.
- `docker compose exec -T postgres pg_dump -Fc` (PostgreSQL 압축 형식, `pg_restore`로 부분 복원 가능).
- 파일명: `watertracker-YYYYMMDD-HHMM.dump`, 배포 직전 백업은 `watertracker-YYYYMMDD-HHMM-predeploy.dump`.

### 6-2. 보관

| 위치 | 경로 | 기간 | 정리 |
|---|---|---|---|
| VM | `~/backups/` | 7일 | `find ~/backups -name '*.dump' -mtime +7 -delete` |
| Google Drive | `rclone crypt` 원격의 `water-tracker-backups/` | 30일 | `rclone delete --min-age 30d` |

- `caddy_data`(인증서)는 백업하지 않는다. 새 VM에서 자동 재발급된다.

### 6-3. 실패 감지

- 결과(성공·실패, 파일 크기, 업로드 결과)를 `~/backups/backup.log`에 기록.
- 업로드 실패 시에도 VM 로컬 백업은 남긴다(로컬 → 업로드 순서).
- 알림 서비스는 두지 않는다. README 점검 항목: **주 1회 로그와 Drive 확인**. 조용한 실패 리스크는 필요해지면 무료 핑 서비스로 보완.

### 6-4. 복원 (`deploy/scripts/restore.sh <파일>`)

1. 현재 DB를 먼저 백업(복원을 되돌릴 수 있게).
2. `server` 중지.
3. `pg_restore --clean --if-exists`로 덮어쓰기.
4. `server` 시작, 헬스체크 확인.

- Drive 백업은 `rclone copy`로 VM에 받은 뒤 같은 스크립트로 복원.
- **새 VM으로 이전**: 5-1 절차로 새 VM 준비 → Drive 백업 복원 → DuckDNS IP 변경. README에 절차 포함.

### 6-5. 복원 시험

- 구현 단계에서 1회: 백업 → 기록 추가 → 복원 → 추가 기록이 사라졌는지 확인.
- 이후 분기 1회 복원 시험을 README 점검 항목에 포함.

## 7. 저장소에서 미리 하는 검증 (PC)

- `server`: actuator 추가 후 `./gradlew test` 전부 통과.
- `server/Dockerfile`: PC Docker에서 빌드·기동 확인(x86. ARM 동작은 VM에서 확인).
- `docker compose -f deploy/docker-compose.yml config`로 문법·변수 확인.
- 로컬 리허설: `deploy` compose를 PC에서 기동(Caddy는 `localhost` + 내부 인증서 테스트 설정)
  - `/api/*` 프록시 동작, `/actuator/health` 외부 404
  - `backup.sh` → `restore.sh` 왕복 동작
  - Drive 업로드 단계는 리허설에서 생략 가능하도록 스크립트에 옵션을 둔다.

## 8. VM 체크리스트 (완료 기준)

- [ ] `https://<이름>.duckdns.org` 인증서 정상(브라우저 경고 없음)
- [ ] `/actuator/health` 외부 404
- [ ] 실제 Gmail로 인증 메일 수신, 링크로 인증 완료
- [ ] 실기기 release APK: 가입·로그인 → 기록·리포트·내 정보 동작
- [ ] 요청 제한이 실제 클라이언트 IP 기준으로 동작
- [ ] 다음 날 백업 파일이 VM과 Drive(암호화)에 모두 존재
- [ ] Drive 백업으로 복원 시험 1회 성공
- [ ] VM 재부팅 후 세 컨테이너 자동 기동
- [ ] 작은 변경 `main` 병합 → `deploy.sh`로 반영, 배포 직전 백업 생성

## 9. 범위 제외 (2차 이후)

- CI/CD 자동 배포(GitHub Actions + GHCR), 실패 알림 서비스
- 스테이징 서버, 무중단 배포, 다중 서버
- 자체 도메인, Firebase App Distribution, iOS 배포
- 웹(Supabase)의 Spring 이관

## 10. 리스크

| 리스크 | 영향 | 완화 |
|---|---|---|
| Oracle의 저사용 무료 VM 회수 정책(정확한 조건 불확실) | 서버 중단 | Drive 백업으로 새 VM 복구, README 이전 절차 |
| 무료 ARM 재고 부족으로 VM 생성 실패 | 착수 지연 | 시간대 바꿔 재시도. 소형 x86 무료 VM은 메모리가 작아 VM 빌드가 어려울 수 있음(불확실) |
| VM 메모리 부족으로 Gradle 빌드 실패 | 배포 실패 | Docker 빌드 메모리 조정, 안 되면 GHCR 방식 전환 |
| DuckDNS 장애·정책 변경 | 접속 불가 | 주소 변경 시 앱 재빌드 필요. 장기적으로 자체 도메인 |
| Gmail 발송 한도·차단 | 가입 인증 불가 | SMTP 환경변수만 바꿔 발송 서비스 전환 |
| `rclone crypt` 비밀번호 분실 | Drive 백업 복원 불가 | VM 밖 별도 보관을 README 필수 단계로 |
| 백업 조용한 실패 | 복구 시점 손실 | 주 1회 점검, 필요 시 핑 서비스 |
| 요청 제한 IP 신뢰 범위 오설정 | 전체 사용자에게 제한이 함께 걸림 | 8장 체크리스트로 확인 |
