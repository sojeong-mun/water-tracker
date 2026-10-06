# water-tracker 앱 전환 — 하위 프로젝트 2: Flutter 앱 설계

- 작성일: 2026-10-06
- 상태: 설계 승인 완료, 구현 계획 작성 전
- 선행: 하위 프로젝트 1 서버 (`docs/superpowers/specs/2026-10-06-spring-server-design.md`, `server/` 구현 완료)

## 1. 목표와 결정 사항

기존 반응형 웹(`src/`)의 기능을 Flutter 앱(`app/`)으로 옮긴다. 앱은 Supabase를 쓰지 않고 `server/`의 REST API만 사용한다.

| 항목 | 결정 |
|---|---|
| 플랫폼 | Android 1차 배포. iOS는 공통 코드만 유지하고 빌드·배포는 2차 |
| 앱 ID / 이름 | `com.watertracker.app` / "마셔야지" |
| UI | Material 3 컴포넌트 + 웹 색·폰트 토큰 (시안 B안) |
| 네트워크 | 온라인 전용. 오프라인 저장 없음 |
| 구조 | 기능별 폴더 + Riverpod 수동 작성 + 모델 `fromJson` 직접 작성 (코드 생성 도구 없음) |
| 알림 | 기기 로컬 예약 알림 |
| 진행률·리포트 기준 | `effective_ml` (카페인만 `amount_ml`) |
| 개발 환경 | Flutter 3.47.6 stable, Android Studio, Android SDK·에뮬레이터 (설치 확인됨) |

## 2. 기술 스택

- 상태: `flutter_riverpod`
- 라우팅: `go_router`
- HTTP: `dio`
- 토큰 저장: `flutter_secure_storage`
- 차트: `fl_chart`
- 알림: `flutter_local_notifications` + `timezone`
- 소셜: `google_sign_in`, `kakao_flutter_sdk_user`
- 폰트: 플랫폼 기본 한글 폰트 (Android 기본이 Noto Sans CJK KR이라 번들하지 않음)
- 테스트: `flutter_test`, 가짜 HTTP 어댑터, provider override

버전은 구현 계획 단계에서 pub.dev 최신 안정판을 확인해 고정한다.

## 3. 폴더 구조

```
app/
├── pubspec.yaml
├── android/                 # applicationId com.watertracker.app
├── ios/                     # 공통 코드 유지만
├── lib/
│   ├── main.dart
│   ├── app.dart             # MaterialApp.router, 테마
│   ├── core/
│   │   ├── api/             # ApiClient(dio), 토큰 갱신 인터셉터, ApiException·NetworkException
│   │   ├── auth/            # TokenStorage, authStateProvider
│   │   ├── config.dart      # API_BASE_URL (--dart-define)
│   │   ├── router.dart      # go_router + 인증 redirect
│   │   ├── theme.dart       # 웹 tokens.css 대응 색·radius·spacing
│   │   └── error_messages.dart  # 오류 code → 한국어 문구
│   ├── shared/
│   │   ├── categories.dart  # 카테고리 4종(id, 이름, 계수, 색, 아이콘)
│   │   ├── subtypes.dart    # 기본 세부 종류, 사이즈 프리셋, 카페인·추가 권장 수분량 계산
│   │   ├── titles.dart      # 배지 수 → 타이틀
│   │   └── widgets/         # 오류·빈 상태·로딩 공용 위젯
│   ├── data/                # 모델·Repository·공용 데이터 provider (홈·내 정보가 함께 씀)
│   └── features/
│       ├── auth/            # 로그인·가입·인증 안내
│       ├── home/            # 오늘 요약·빠른 기록·기록 목록·수정
│       ├── report/          # 일간·주간
│       ├── my/              # 프로필·목표·알림·배지·초기화
│       └── notifications/   # 예약 시각 계산·등록
└── test/
```

기능 폴더 내부는 컨트롤러(provider), `screens/`, `widgets/`로 나눈다. 모델·Repository는 여러 기능이 함께 쓰므로 `lib/data/`에 모은다.

## 4. 화면·내비게이션

### 라우트

| 경로 | 화면 | 웹 대응 |
|---|---|---|
| `/splash` | 저장된 토큰 확인 후 이동 | — |
| `/login` | 이메일 로그인, Google·Kakao 버튼 | `/login` |
| `/signup` | 이메일·비밀번호·비밀번호 확인·닉네임·체중(선택)·약관 동의(필수: 이용약관, 선택: 마케팅), 비밀번호 강도 표시 | `/signup` |
| `/verify-pending` | 메일 확인 후 돌아와 로그인하라는 안내, 재발송 버튼 | `EmailVerifyModal` |
| `/` 탭 셸 | 하단 Material 3 내비게이션: 홈·리포트·내 정보 | `AppShell` + `TabBar` |

- 로그아웃 상태로 탭 셸에 접근하면 `/login`으로 이동한다.
- 비밀번호 강도는 웹 규칙과 같다. 8자 이상, 대소문자 혼용, 숫자 또는 특수문자를 각각 1점으로 센다(0~3점).

### 홈

- 진행 링: 오늘 effective 합계 / 목표, 달성률(%), 연속일 칩
- 빠른 기록 칩 5개: 물 200ml, 물 500ml, 커피 200ml, 차 200ml, 음료 200ml (웹 `QuickAddGrid`와 같음)
- `+` 버튼 → 직접 입력 바텀시트: 카테고리, 양(1~5000ml), 시각, 세부 종류
- 오늘 기록 목록 → 항목을 누르면 수정·삭제 바텀시트
- 커피·차·음료: 세부 종류 선택, 사이즈 프리셋, 카페인과 추가 권장 수분량 표시, 세부 종류 편집 (웹 `DrinkDetailSheet`, `SubTypeEditModal`. 기본값·프리셋·카페인 수치는 웹 `src/constants/subtypes.ts`를 그대로 사용)
- 축하 다이얼로그
  - 기록 응답의 `newBadges`가 비어 있지 않으면 배지 획득 다이얼로그
  - 기록 전 오늘 합계 < 목표이고 기록 후 합계 ≥ 목표이면 목표 달성 다이얼로그 (기록 날짜가 오늘이고, 앱 실행 중 그날 아직 띄우지 않았을 때 1회 — 웹 `goalShownRef`와 같음)

### 리포트 (웹 `Report.tsx` 지표 기준)

- 일간/주간 전환, 날짜 이동. 오늘(이번 주)이면 다음 이동 비활성화
- 주간 범위는 월~일
- 일간
  - 총 섭취량 / 목표 게이지
  - 어제 대비 증감(ml)
  - 카페인 섭취(mg)와 전날 대비 증감
  - 시간대별 막대 차트(시간대별 최다 카테고리 색) + 기록 횟수·평균 섭취 간격·최다 섭취 시간
  - 카테고리 도넛 + 물 비율(%)
- 주간
  - 요일별 막대 차트 + 목표선
  - 하루 평균, 목표 달성일(n/7), 최대 섭취량
  - 전주 대비 증감(ml, %)
  - 카페인 섭취와 전주 대비 증감
  - 카테고리 도넛
- 기록이 없으면 빈 상태 카드

### 내 정보

- 프로필 카드: 닉네임(수정), 타이틀 (배지 0개 "물 새내기", 1개 이상 "초보 마심이", 3개 이상 "열심 마심이", 5개 이상 "프로 마심이", 6개 "수분 마스터")
- 목표: 몸무게, 자동/수동 전환, 수동 목표 입력(100~10000ml)
- 생활 패턴: 기상·취침 시각 (웹 MyPage와 같음)
- 알림: 켜기·끄기, 시작·종료 시각, 간격(30·60·90·120·180분)
- 배지 목록 (달성·미달성)
- 로그아웃, 데이터 초기화 (확인 다이얼로그)

### 웹과 의도적으로 다른 점

- 진행률·리포트는 `effective_ml` 기준 (웹은 `amount_ml`)
- 알림: 웹은 페이지가 열려 있을 때만 동작하는 브라우저 알림, 앱은 OS 예약 알림
- 알림 간격: 웹은 자유 입력, 앱은 5개 선택지
- 데스크톱 사이드바·모달 없음. 모바일 바텀시트로 통일

## 5. 데이터 흐름·상태

### 계층

```
화면(Widget) → Provider(Riverpod) → Repository → ApiClient → server/
```

- 화면은 API를 직접 호출하지 않는다.
- Repository: `AuthRepository`, `ProfileRepository`, `DrinkLogRepository`, `BadgeRepository`, `SummaryRepository`, `SubTypeRepository`
- API 응답은 모델 클래스로 바꾼다. 서버는 시각을 ISO-8601 문자열, 날짜를 `yyyy-MM-dd` 문자열로 보낸다.

### 인증

- `authStateProvider`: 미확인 / 로그인 / 로그아웃. go_router redirect가 이 값으로 이동한다.
- access·refresh 토큰을 `flutter_secure_storage`에 저장한다.
- dio 인터셉터
  - 모든 요청에 `Authorization: Bearer` 헤더를 붙인다 (`/auth/*` 제외).
  - `401 TOKEN_EXPIRED`이면 refresh를 1회 시도하고 원래 요청을 다시 보낸다.
  - 동시에 여러 요청이 만료되면 refresh는 한 번만 보내고 나머지는 그 결과를 기다린다. 서버는 이미 폐기된 refresh가 다시 오면 사용자의 모든 세션을 폐기하기 때문이다.
  - refresh 실패 시 토큰을 지우고 로그아웃 상태로 바꾼다.
- 로그아웃: `/auth/logout` 호출(실패해도 진행), 토큰 삭제, 예약 알림 전부 취소

### 화면별 상태 (`AsyncNotifier`)

- 홈 `todayProvider`: `/me/summary` + `/drink-logs?date=오늘`
  - 기록 추가·수정·삭제는 서버 응답을 받은 뒤 목록·연속일을 갱신하고, 합계는 요약을 다시 불러와 서버 값에 맞춘다.
- 리포트 `reportProvider(기간, 기준일)`
  - 일간: 기준일과 전날 기록, 주간: 해당 주와 전주 기록을 `from`/`to` 범위로 조회한다.
  - 집계는 웹 `aggregate.ts`·`Report.tsx` 계산을 Dart 순수 함수로 옮긴다.
- 내 정보: `profileProvider`, `badgesProvider`, `subTypesProvider`
- 기록 변경·데이터 초기화·프로필 변경 후 관련 provider를 무효화해 다시 불러온다.

### 설정

- `API_BASE_URL`은 `--dart-define`으로 주입한다.
  - 기본값(에뮬레이터): `http://10.0.2.2:8080`
  - 실기기 + 로컬 서버: PC 내부망 IP
  - 운영: 하위 프로젝트 3에서 정하는 HTTPS 주소

## 6. 오류 처리

- `ApiClient`가 서버 오류 `{ code, message, fieldErrors }`를 `ApiException`으로, 연결 실패·시간 초과를 `NetworkException`으로 바꾼다.
- `core/error_messages.dart`가 code를 한국어 문구로 매핑한다. 웹 `src/utils/authErrorMessage.ts` 문구를 옮기고, 매핑이 없으면 서버 `message`를 쓴다.

| 상황 | 처리 |
|---|---|
| 첫 로딩 실패 | 화면 중앙 오류 안내 + "다시 시도" |
| 데이터가 있는 상태에서 새로고침 실패 | 기존 데이터 유지 + SnackBar |
| 기록 추가·수정·삭제 실패 | SnackBar, 화면은 변경 전 상태 유지 |
| `VALIDATION_ERROR` + fieldErrors | 해당 입력칸 아래 문구 |
| `EMAIL_NOT_VERIFIED` | `/verify-pending` 이동 |
| `TOO_MANY_REQUESTS` | "잠시 후 다시 시도해 주세요" |
| 토큰 갱신 실패 | 로그인 화면 이동 + "다시 로그인해 주세요" |

- 요청 중에는 실행 버튼을 비활성화하고 로딩을 표시한다(중복 요청 방지).
- 토큰·비밀번호·이메일을 로그에 남기지 않는다. 디버그 HTTP 로그도 `Authorization` 헤더와 요청 본문을 가린다.

## 7. 로컬 예약 알림

- 규칙(웹 `notificationService.ts`): 설정 간격마다, 시작~종료 시간대 안에서만 알린다. 종료가 시작보다 이르면 자정을 넘는 구간이다.
- 문구: 제목 "마셔야지", 본문 "물 마실 시간이에요!"
- 등록 방식: 시작 시각부터 간격을 더해 시간대 안의 시각 목록을 만들고 각각 매일 반복 알림으로 등록한다.
  - 예: 08:00~22:00, 60분 → 08:00 ~ 22:00 매일 15개
  - 시작과 종료가 같으면 그 시각 하나만 등록한다.
- 제약 대응

| 제약 | 대응 | 감수할 점 |
|---|---|---|
| iOS 예약 알림 최대 64개 | 하루 최대 48개로 자름 | 짧은 간격·긴 시간대면 뒤쪽 시각 누락 |
| 서버는 간격 1~1440분 허용 | 앱 UI는 30·60·90·120·180분만 선택. 서버 값이 그 외면 가장 가까운 선택지로 표시 | 웹 자유 입력과 다름 |
| Android 정확한 알람은 별도 권한 | 일반(비정확) 알람 사용 | 절전 상태에 따라 몇 분 지연 가능 |
| Android 13+ 알림 권한 | 토글을 켤 때 요청, 거부 시 토글을 끄고 설정 이동 안내 | — |
| 재부팅 시 예약 소실 | 플러그인의 부팅 후 재등록 기능 사용 | — |

- 재등록 시점: 로그인 직후, 앱 시작 시, 알림 설정 저장 시. 로그아웃 시 전부 취소.
- 알림 시각은 기기 시간대 기준이다.

## 8. 테스트

| 종류 | 대상 | 방식 |
|---|---|---|
| 단위 | 리포트 집계(웹 `aggregate.test.ts` 이식), 카페인·추가 수분량, 타이틀(웹 `titles.test.ts`), 세부 종류 기본값(웹 `subtypes.test.ts`), 알림 시각 계산(자정 넘김·48개 제한·간격 선택지 보정), 오류 문구 매핑 | `flutter test` |
| 데이터 계층 | 모델 `fromJson`, Repository, 토큰 갱신 인터셉터(만료 → refresh 1회 → 재요청, 동시 만료 시 refresh 1번, 실패 시 로그아웃) | 가짜 HTTP 어댑터 |
| 위젯 | 로그인·가입 폼 검증, 홈 요약·빠른 기록·축하 다이얼로그, 리포트 빈 상태, 내 정보 목표 전환 | 가짜 Repository provider override |
| 수동 | 에뮬레이터 + 로컬 서버 전체 흐름, Google·Kakao 실제 로그인, 실제 알림 수신 | `app/README.md` 체크리스트 |

- 완료 기준: `flutter test` 전부 통과, `flutter analyze` 경고 0, 수동 체크리스트 통과
- 에뮬레이터 자동 조작 통합 테스트(integration_test)는 1차 제외

## 9. 빌드·서명

- Android는 기본적으로 http를 막는다. debug 빌드에서만 http를 허용하고 release는 HTTPS만 허용한다.
- release 서명 키(keystore)는 저장소 밖에 보관하고 `android/key.properties`(git 제외)로 경로·비밀번호를 읽는다. 키를 잃으면 기존 설치본을 업데이트할 수 없으므로 백업한다.
- Google 로그인: debug·release 서명 키 SHA-1을 Google Cloud 콘솔 Android 클라이언트에 등록. 앱은 웹 클라이언트 ID를 `serverClientId`로 써서 ID 토큰의 `aud`가 서버 `GOOGLE_CLIENT_IDS`와 맞게 한다.
- Kakao: 네이티브 앱 키를 `--dart-define`으로 주입, 키 해시를 Kakao Developers에 등록.
- 배포(1차): `flutter build apk --release` → APK 직접 전달. Firebase App Distribution은 제외.

## 10. 사용자 준비물

- Google Cloud OAuth 클라이언트 (Android debug·release SHA-1, 웹 클라이언트 ID)
- Kakao 네이티브 앱 키, 키 해시 등록
- release keystore 생성·보관

## 11. 범위 제외 (2차 이후)

- iOS 빌드·배포
- 다크 모드, 월간 리포트
- 오프라인 저장
- 회원 탈퇴, 비밀번호 재설정 (서버 미지원)
- 인증 메일 딥링크
- FCM 푸시, 홈 화면 위젯
- Firebase App Distribution

## 12. 리스크

| 리스크 | 영향 | 완화 |
|---|---|---|
| 웹(TS)과 앱(Dart)의 집계·카페인·타이틀 로직 이중 구현 | 계산 불일치 | 웹 Vitest 케이스를 Dart 테스트로 이식 |
| 웹은 `amount_ml`, 앱은 `effective_ml` 기준 | 같은 데이터라도 웹·앱 수치 다름 (현재 데이터는 분리돼 직접 비교 불가) | 웹 수정 건 별도 진행 |
| 소셜 로그인 콘솔 설정 오류 | 실기기에서 로그인 실패 | README 설정 절차 + 수동 체크리스트 |
| 비정확 알람 | 알림 몇 분 지연 | 감수 (정확 알람 권한 요청은 하지 않음) |
| 무료 서버 일시 중단 | 앱 사용 불가 | 온라인 전용 오류 안내 + 재시도, 서버 측 백업은 하위 프로젝트 3 |
