# 경우의 수 — 웹 버전

> **호스팅 연동형 개발본 · Work in progress**

예시 데이터와 계정별 저장을 사용하는 시나리오 비교 웹앱 소스. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

React · TypeScript · Vinext · Cloudflare D1

## 실행과 확인

Node.js 24 권장. `npm ci --ignore-scripts` 후 `npm run dev`. 전체 인증·저장은 Sites/Vinext와 Cloudflare D1 환경 및 마이그레이션 설정이 별도로 필요합니다. 계산·저장 정책 테스트는 `node --test tests/core.test.mjs`.

## 구현 범위와 제한

기존 호스팅 프로젝트 식별자와 관리자의 개인 연락처를 제거했습니다. 개인정보 안내의 연락처는 예시 값이므로 운영 시 실제 운영자 정보로 교체해야 합니다. 실제 계정 로그인과 배포를 이번 공개 과정에서 검증하지 않았습니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
