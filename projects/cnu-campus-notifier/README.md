# 캠퍼스 알리미 · 충남대

충남대 과제·온라인 강의 기한을 한곳에서 확인하고, 개인 카카오톡 **나와의 채팅**으로 알림을 보내는 웹앱과 Node 서버입니다.

**현재 상태:** 실행 가능한 서버, 대시보드, 예시 모드, OIDC 로그인 어댑터, 카카오 공식 OAuth/메시지 API, 일정 동기화와 알림 스케줄러를 구현했습니다. 충남대의 실제 개인 LMS API와 외부 SSO 명세·권한은 제공받지 않았으므로 실제 학교 로그인/데이터 수집/카카오 발송을 검증하지 않았습니다. 공개 미리보기는 소유자 전용 예시 화면이며 실제 알림 서버는 아래 소스를 직접 실행해야 합니다.

## 바로 실행

Node.js **22.13 이상**을 설치한 뒤 이 폴더에서 PowerShell로 실행합니다.

```powershell
npm.cmd ci --ignore-scripts
npm.cmd start
```

[http://localhost:4317](http://localhost:4317)에서 예시 모드로 열립니다. 설치 후 인터넷 없이도 예시 화면은 실행할 수 있습니다. 알림 설정·확인 표시·예시 알림 기록은 로컬 SQLite에 저장됩니다. 종료는 터미널에서 Ctrl+C입니다.

첫 실행에서는 `.env` 없이 동작하며 **실제 계정 연결과 외부 메시지 전송은 사용할 수 없습니다.** `node:sqlite`는 테스트한 Node 22.13에서 실험적 API 경고가 나옵니다. 한 Node 프로세스로 운영하는 소규모 설치를 대상으로 합니다.

## 구현한 기능

- 개인별 과제/강의 목록, 기한순 정렬, 검색, 과목 필터, 주간 캘린더
- 48/24/6/1시간 전 알림 설정, 과목별 제외, 한국 시간 기준 조용한 시간
- 하루 한 번의 일정 요약, 완료된 일정 제외, 같은 기한·알림 시점의 중복 전송 방지
- 알림 기록과 전송 실패/결과 확인 필요 상태
- 공식 로그인 화면으로 이동하는 학교 OIDC 연결 어댑터, PKCE·nonce·JWT 서명 검증
- 카카오 OAuth 연결, `talk_message` 동의 확인, 액세스 토큰 갱신, 나에게 메시지 API
- 승인된 개인 JSON API 어댑터, 허용된 학교 호스트의 개인 ICS 캘린더 동기화, ICS 파일 가져오기
- 사용자별 데이터 분리, CSRF 보호, HttpOnly 쿠키, 토큰/개인 캘린더 URL 암호화
- 일정/설정 JSON 내보내기, 카카오 연결 해제, 일정 연결 해제, 계정 데이터 삭제

이 도구의 **확인 표시**는 과제 제출이나 강의 수강 완료를 학교에 기록하지 않습니다. ICS 데이터는 일반적으로 제출·시청 여부를 확인할 수 없어 `학교 완료 여부 미확인`으로 표시합니다. 샘플의 제출/수강 상태는 예시입니다.

## 실제 연동 설정

```powershell
Copy-Item -LiteralPath .env.example -Destination .env
node -e "console.log(require('node:crypto').randomBytes(32).toString('base64'))"
```

생성된 값을 `.env`의 `TOKEN_ENCRYPTION_KEY`에 입력합니다. 이 키로 카카오/학교 액세스 토큰과 비공개 캘린더 주소를 AES-256-GCM 암호화합니다. 키를 바꾸면 기존 연결 정보를 복호화할 수 없어 계정을 다시 연결해야 합니다. 키·토큰·학교 비밀번호를 채팅이나 Git에 올리지 마세요.

### 1. 학교 포털 로그인

학교 정보화본부/사이버캠퍼스 운영팀에서 다음 정보를 확인·발급받아야 합니다.

1. 외부 서비스의 개인 LMS 일정 조회 허용 여부, 대상 데이터와 API 명세
2. 외부 서비스용 SSO 프로토콜과 클라이언트 등록 절차
3. 승인된 인증/토큰/JWKS 주소, client ID/secret, 허용된 redirect URI

학교가 **OpenID Connect**를 제공하는 경우 `.env`의 `CNU_OIDC_*` 값을 실제 발급 정보로 설정합니다. 현재 어댑터는 HTTPS `cnu.ac.kr`/하위 도메인, authorization code + S256 PKCE, RS256/ES256 ID 토큰, issuer/audience/nonce/만료 검증을 지원합니다. 기본 token 인증 방식은 `client_secret_basic`이며 `client_secret_post`도 지원합니다.

Redirect URI:

```text
https://실제서비스도메인/auth/portal/callback
```

**이 변수들이 충남대의 실제 OIDC 지원을 의미하지는 않습니다.** SAML, CAS, 자체 SSO 또는 별도 외부 IdP를 제공한다면 발급받은 명세에 맞게 `src/integrations.mjs`의 `portalStart`/`portalCallback`을 교체해야 합니다. 포털 비밀번호를 이 서비스에서 받거나 로그인 세션을 우회하는 방식은 구현하지 않았습니다. 개인화에는 ID 토큰의 `sub`와 표시 이름만 사용하며 학번·성적은 수집하지 않습니다.

### 2. 개인 과제/강의 일정

**승인된 API 방식:** 실제 개인 API를 정규화해 아래 형식으로 반환하는 어댑터를 연결합니다. `.env`의 `CNU_PERSONAL_API_ENDPOINT`에는 승인된 HTTPS 학교 주소를 입력합니다. 서버는 로그인 사용자의 OIDC `access_token`을 Bearer로 전달합니다. 사용자별 API 권한 scope가 다르면 `scope` 및 인증 방식을 학교 문서에 맞게 수정해야 합니다.

```json
{
  "events": [
    {
      "id": "과목과활동을포함한고유ID",
      "kind": "assignment",
      "title": "과제 제목",
      "course": "과목명",
      "dueAt": "2026-10-15T23:59:00+09:00",
      "sourceStatus": "pending",
      "url": "https://학교의실제주소/활동경로"
    }
  ]
}
```

이것은 **이 앱의 어댑터 계약이며 충남대 공식 API 명세가 아닙니다.** `kind`는 `assignment` 또는 `lecture`, `sourceStatus`는 `pending`/`submitted`/`completed`/`cancelled`/`unknown`입니다. `dueAt`에는 시간대가 반드시 필요합니다. ID는 사용자 내에서 중복되면 안 됩니다. 날짜가 변경되면 새 기한에 대한 알림이 다시 생성됩니다. 전체 스냅샷 교체 방식이므로 페이지네이션이 있는 실제 API는 모든 페이지를 가져와 결합해야 합니다.

API 토큰이 만료되면 동기화를 중지하고 재로그인을 안내합니다. 학교 토큰 자동 갱신은 학교가 허용한 갱신 정책을 확인한 뒤 추가해야 합니다.

**개인 캘린더 방식:** 학교가 개인 ICS 내보내기 URL을 제공하는 경우에만 사용할 수 있습니다. 운영자가 검증한 정확한 호스트를 `CNU_CALENDAR_ALLOWED_HOSTS`에 쉼표로 구분해 등록합니다. 포털 로그인 후 `계정 연결 → 개인 캘린더 주소`에서 연결합니다. URL은 암호화되며 브라우저 응답이나 로그에 반환하지 않습니다. HTTPS, DNS의 공인 IP, 검증한 IP로의 직접 연결, 리다이렉트 거부로 요청 범위를 제한합니다. 학교의 캘린더 내보내기 기능 존재 여부는 아직 검증하지 않았습니다.

**파일 방식:** 개인 ICS 파일은 계정 연결 창에서 가져올 수 있습니다. 반복 일정은 잘못된 기한 생성을 피하기 위해 명시적으로 거부하며 개별 일정을 지원합니다. 날짜만 있는 종료일은 직전 날짜 23:59:59 한국 시간으로 처리합니다. 시간대가 없는 일정은 한국 시간으로 해석합니다. 파일에는 실제 학습 상태가 없으므로 완료 여부는 미확인입니다. 가져온 파일은 자동 갱신되지 않습니다.

### 3. 카카오톡

1. [Kakao Developers](https://developers.kakao.com/)에서 앱을 만들고 카카오 로그인을 활성화합니다.
2. REST API 키를 `KAKAO_CLIENT_ID`, 활성화한 Client secret을 `KAKAO_CLIENT_SECRET`에 입력합니다.
3. Redirect URI에 `APP_ORIGIN/auth/kakao/callback`을 등록합니다.
4. 동의 항목 `talk_message`를 설정하고, 제품 링크에 `APP_ORIGIN` 도메인을 등록합니다.
5. 학교 포털 로그인 후 앱에서 `카카오톡 연결`을 누르고 본인이 동의합니다.
6. `알림 설정 → 테스트 알림 보내기`로 나와의 채팅에 도착하는지 확인합니다.

사용 API: `POST https://kapi.kakao.com/v2/api/talk/memo/default/send`. 카카오 비즈니스 알림톡/친구·단체방 발송은 이 구현에 포함되지 않습니다. 카카오가 설정한 제공량·이용 정책을 적용받습니다.

공식 문서: [카카오 로그인 REST API](https://developers.kakao.com/docs/ko/kakaologin/rest-api), [카카오톡 메시지 REST API](https://developers.kakao.com/docs/ko/kakaotalk-message/rest-api).

### 4. 운영

`NODE_ENV=production`, HTTPS `APP_ORIGIN`, 고정 암호화 키를 설정하고 HTTPS reverse proxy 뒤에서 Node 서버를 계속 실행합니다. `DEMO_ENABLED=false`를 권장합니다. 화면을 닫아도 서버가 살아 있으면 스케줄러가 동작합니다. 컴퓨터/서버를 종료하면 알림도 멈춥니다. 호스팅된 예시 화면에는 이 백그라운드 서버가 없습니다.

기본 동기화는 15분, 알림 확인은 1분 간격입니다. 설정한 여러 알림 시점이 모두 지난 경우 가장 가까운 한 시점만 보냅니다. 조용한 시간에 미뤄진 알림은 조용한 시간이 끝난 뒤 아직 기한이 남아 있으면 보냅니다. 이미 지난 기한은 발송하지 않습니다. 원본 동기화 실패 또는 30분 이상 된 API/캘린더 스냅샷에서는 알림을 잠시 멈춥니다. 정적 ICS 파일은 자동 갱신되지 않는 것으로 취급합니다.

전송 상태가 불확실하면 `결과 확인 필요`로 기록하고 자동 재전송하지 않습니다. 이 선택은 중복 발송을 줄이지만 일부 알림이 누락될 수 있습니다. 연결 해제는 저장된 토큰을 삭제합니다. 카카오 동의를 완전히 철회하려면 카카오계정의 연결된 서비스에서도 해제하세요.

HTTP 제한은 단일 Node 프로세스의 IP별 메모리 제한입니다. 공용 서비스나 여러 인스턴스로 확장할 때는 reverse proxy/공유 저장소 기반 제한, 명확한 학교 API 허용 정책, 실제 SSO/발송 검증을 먼저 추가해야 합니다. 스케줄러 잠금도 단일 프로세스 운영을 기준으로 검증했습니다.

예시 사용자 데이터는 2일, 세션은 14일, 알림 기록은 90일 후 제거합니다. 실제 계정 데이터는 계정 삭제 시 제거하며 서버 운영자의 백업이 있다면 별도 백업 보존·삭제 정책이 필요합니다. SQLite에는 일정/이름이 평문으로 저장되므로 운영 디스크와 백업도 보호해야 합니다.

## 검증

```powershell
npm.cmd test
npm.cmd audit --omit=dev --audit-level=high
```

암호화, 한국 시간과 조용한 시간, 완료·과목 제외, 중복 알림 예약, ICS 시간 해석, URL 제한, 사용자 격리, OAuth 상태/재사용 방지, HTTP CSRF/데이터 소유권, 예시 메시지의 외부 발송 차단을 검증합니다. 실제 학교/Kakao 계정 연동은 키와 학교 승인 정보를 받은 뒤 별도로 검증해야 합니다.

파일 구조:

```text
public/             대시보드, 화면 스타일, 브라우저 동작
src/server.mjs      HTTP 서버와 계정별 API
src/core.mjs        설정 검증, 날짜/알림 규칙, 암호화, ICS, HTTPS 요청
src/store.mjs       SQLite 스키마, 세션, 사용자/일정/전송 기록
src/integrations.mjs 학교 SSO/API/캘린더, Kakao, 백그라운드 스케줄러
test/               핵심 규칙과 HTTP 보호 테스트
.env.example        서버 연동 설정 이름
```

패키지: [jose](https://github.com/panva/jose), [ical.js](https://github.com/kewisch/ical.js). `.npmrc`에서 설치 스크립트를 비활성화하고 `package-lock.json`에 버전을 고정했습니다.
