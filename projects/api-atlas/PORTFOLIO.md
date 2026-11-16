# API Atlas

> **로컬 실행·빌드 검증 · Work in progress**

API 목록 탐색, 필터, 비용 계산과 공식 출처 확인을 제공하는 웹 도구. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

JavaScript · HTML/CSS · Node.js · Worker

## 실행과 확인

Node.js 24에서 `node scripts/build.mjs` 후 `node scripts/preview.mjs`. 브라우저에서 `http://127.0.0.1:8941`을 엽니다. npm 패키지 설치는 필요하지 않습니다.

## 구현 범위와 제한

API 가격과 목록은 README에 표시된 과거 조사 시점의 스냅샷입니다. 현재 요금이나 이용 가능 여부를 보장하지 않습니다. 개인 키를 포함하지 않습니다. 호스팅 계정 설정 없이 로컬 빌드가 가능하도록 공개본 빌드·검증 스크립트를 조정했습니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
