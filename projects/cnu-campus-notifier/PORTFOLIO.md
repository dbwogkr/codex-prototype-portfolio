# 캠퍼스 알리미

> **예시 모드·서버 테스트 검증 · Work in progress**

과제·강의 기한 관리와 캘린더·카카오 알림 연동을 실험한 서버 및 대시보드. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

Node.js · JavaScript · SQLite · ICS

## 실행과 확인

Node.js 24 권장. `npm ci --ignore-scripts` 후 `.env.example`을 `.env`로 복사합니다. `TOKEN_ENCRYPTION_KEY`는 README의 방법으로 새로 생성하고 `npm start`를 실행합니다.

## 구현 범위와 제한

학교 공식 SSO·개인 일정 API 제공 여부와 실제 카카오 발송은 별도 확인이 필요합니다. 예시 모드와 실제 연동의 범위를 README에서 구분합니다. 실제 일정·계정·토큰 데이터베이스는 포함하지 않습니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
