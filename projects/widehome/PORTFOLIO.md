# 넓은 화면

> **Android 설정 안내 프로토타입 · Work in progress**

안드로이드 홈 화면 배치 미리보기와 설정 안내 도구. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

Java · Android SDK

## 실행과 확인

Android Studio에서 프로젝트를 열고 Android SDK 36 및 JDK를 구성합니다. `gradlew.bat assembleDebug`. 순수 Java 배치 규칙은 PowerShell에서 `./test.ps1`로 검증합니다.

## 구현 범위와 제한

홈 배치 미리보기와 설정 안내가 중심이며 삼성 홈의 실제 배열을 자동 변경하지 않습니다. 개인 서명 키와 APK는 포함하지 않습니다. 실기기 동작은 이번 공개 과정에서 재검증하지 않았습니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
