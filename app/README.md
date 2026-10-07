# 마셔야지 (water-tracker Flutter 앱)

`server/` REST API를 쓰는 Android 앱. 설계: `docs/superpowers/specs/2026-10-06-flutter-app-design.md`

## 필요 도구

- Flutter 3.47 stable, Android Studio(Android SDK·에뮬레이터)
- 로컬 서버 실행 시 `server/README.md`의 준비물 (JDK 21, Docker)

## 실행

```bash
cd app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

| 상황 | API_BASE_URL |
|---|---|
| 에뮬레이터 + 로컬 서버 | `http://10.0.2.2:8080` (기본값) |
| 실기기 + 로컬 서버 | `http://<PC 내부망 IP>:8080` (같은 Wi-Fi, debug 빌드만 http 허용) |
| 운영 | 배포된 HTTPS 주소 |

소셜 로그인까지 쓰려면 추가로 넘긴다.

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=GOOGLE_SERVER_CLIENT_ID=<웹 클라이언트 ID> --dart-define=KAKAO_NATIVE_APP_KEY=<네이티브 앱 키>
```

## 테스트

```bash
flutter test
flutter analyze
```

## 비밀값 파일 (git 제외)

| 파일 | 내용 | 예시 |
|---|---|---|
| `android/secrets.properties` | `kakaoNativeAppKey` (매니페스트 Kakao 리다이렉트 scheme) | `android/secrets.properties.example` |
| `android/key.properties` | release keystore 경로·비밀번호 | `android/key.properties.example` |

## 외부 콘솔 설정

### Google

1. Google Cloud Console → 사용자 인증 정보 → OAuth 클라이언트 ID
2. Android 클라이언트: 패키지 `com.watertracker.app` + SHA-1 (debug·release 각각 등록). SHA-1 확인: `cd android && ./gradlew signingReport`
3. 웹 애플리케이션 클라이언트: 이 ID를 앱 `GOOGLE_SERVER_CLIENT_ID`와 서버 `GOOGLE_CLIENT_IDS`에 넣는다 (ID 토큰의 aud가 이 값)

### Kakao

1. Kakao Developers → 앱 → 플랫폼 → Android: 패키지 `com.watertracker.app`, 키 해시 등록
2. 키 해시 확인: `keytool -exportcert -alias androiddebugkey -keystore %USERPROFILE%\.android\debug.keystore | openssl sha1 -binary | openssl base64` (debug 비밀번호 `android`), release 키도 같은 방식
3. 네이티브 앱 키 → `android/secrets.properties`의 `kakaoNativeAppKey`, 실행 시 `KAKAO_NATIVE_APP_KEY`
4. 앱 ID(숫자) → 서버 `KAKAO_APP_ID`

## release 빌드 (지인 배포)

1. keystore 생성 (한 번, 저장소 밖에 보관·백업):
   `keytool -genkey -v -keystore C:/Users/<사용자>/keys/water-tracker-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias water-tracker`
2. `android/key.properties` 작성 (없으면 debug 키로 서명되므로 배포용으로 쓰지 않는다)
3. 빌드: `flutter build apk --release --dart-define=API_BASE_URL=https://<운영 주소> --dart-define=GOOGLE_SERVER_CLIENT_ID=... --dart-define=KAKAO_NATIVE_APP_KEY=...`
4. `build/app/outputs/flutter-apk/app-release.apk`를 전달. 받는 쪽은 "출처를 알 수 없는 앱 설치"를 허용해야 한다
5. 이후 업데이트는 같은 keystore로 서명해야 덮어쓰기 설치된다

## 수동 확인 체크리스트

- [ ] 이메일 가입 → 인증 메일 링크 → 앱으로 돌아와 로그인
- [ ] 미인증 계정 로그인 → 인증 안내 화면, 재발송 메일 수신
- [ ] Google 로그인 (실기기), 취소 시 그대로 로그인 화면
- [ ] Kakao 로그인 (카카오톡 설치·미설치 각각), 취소 시 그대로 로그인 화면
- [ ] 홈: 물 빠른 기록, 커피 세부 선택·카페인 표시, 직접 입력, 수정·삭제
- [ ] 목표 달성 축하·배지 획득 다이얼로그
- [ ] 리포트: 일간·주간 전환, 날짜 이동, 빈 날짜
- [ ] 내 정보: 닉네임·몸무게·목표 방식·수동 목표·기상/취침 시각 저장
- [ ] 알림 켜기 → Android 13+ 권한 요청 → 설정 시각에 "마셔야지" 알림 수신 (몇 분 지연 허용)
- [ ] 기기 재부팅 후에도 알림 수신
- [ ] 로그아웃 → 알림 중단, 다른 계정 로그인 시 이전 데이터가 보이지 않음
- [ ] 서버 중지 상태에서 앱 실행 → 오류 안내와 "다시 시도"
- [ ] access 토큰 만료(30분) 후 조작 → 자동 갱신되어 계속 사용

### 친구 그룹

- [ ] 계정 A가 그룹 생성 → 초대 다이얼로그에서 코드 복사·공유 시트 열림
- [ ] 계정 B가 "코드로 참여"에 소문자로 입력해도 참여되고 상세 화면으로 이동
- [ ] B가 음수를 기록한 뒤 A의 오늘 탭을 당겨서 새로고침하면 B 수치 반영
- [ ] 목표 1,000ml 미만 사용자는 그룹 판정 목표가 1,000ml로 표시
- [ ] 랭킹 이번 주/지난 주 전환, 동점 같은 순위 표시
- [ ] A가 챌린지 생성(시작일 내일) → B 참여·취소, 시작일 이후 참여 버튼 사라짐
- [ ] B 강퇴 → B 화면 그룹 목록에서 사라짐(새로고침 후), A 방장 탈퇴 → B가 방장
- [ ] 초대코드 재발급 후 이전 코드로 참여 시 "초대코드를 다시 확인해 주세요."
