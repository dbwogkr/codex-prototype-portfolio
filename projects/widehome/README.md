# 넓은 화면 — Galaxy Jump3 설정 도우미

기존 삼성 홈 화면을 유지하면서 화면 확대·홈 배열·앱스 배열 설정을 찾고, 변경할 배치를 미리 비교하는 Android 앱입니다.

## 실제로 하는 일

- 디스플레이 설정을 열고 화면 확대·글자 크기 변경 방법을 안내합니다.
- 현재 기본 홈 앱이 공개한 설정 바로가기를 먼저 시도합니다. 바로가기가 없으면 삼성 설정을 열고 `홈 화면` 메뉴를 선택하도록 안내합니다.
- 홈과 앱스의 배치 계획을 따로 저장합니다. 열·행 수, 아이콘 크기, 좌우 여백, 이름 표시를 앱 안에서 비교할 수 있습니다.
- 변경 전 앱 화면 너비·글자 배율과 사용자가 적은 원래 설정을 기기에 저장합니다.
- 선택한 경우에만 Good Lock 앱이나 Galaxy Store의 공식 상품 페이지를 엽니다. Jump3/Home Up 지원은 보장하지 않습니다.

**미리보기 값은 삼성 홈에 자동 적용되지 않습니다.** 실제 배열 목록·아이콘 크기 옵션은 설치된 One UI와 홈 앱이 결정합니다. 이 앱은 DPI를 강제로 쓰거나 삼성 홈의 비공개 설정을 변경하지 않습니다.

## 실행 환경

- Android 10(API 29) 이상, compile/target SDK 36
- Galaxy Jump3(`SM-M446*`) 모델명 표시 지원
- Java 17 소스, Android 기본 UI만 사용, 외부 앱 라이브러리 없음
- 인터넷·시스템 쓰기·접근성·전체 앱 조회 권한 없음
- 메모와 미리보기는 SharedPreferences에만 저장, 백업 비활성화

## Android Studio 빌드

이 폴더를 프로젝트로 열고 API 36 SDK와 Build Tools 36.0.0을 설치한 뒤 실행하세요. Gradle Wrapper는 8.13, Android Gradle Plugin은 8.13.0, JDK는 17 이상입니다. 첫 Gradle 빌드는 공식 저장소에 대한 인터넷 연결이 필요합니다.

```powershell
.\gradlew.bat assembleDebug
```

결과: `app/build/outputs/apk/debug/app-debug.apk`.

## Gradle 없이 Windows에서 빌드

PowerShell 7과 JDK 17 이상이 필요합니다. Android SDK(API 36, Build Tools 36.0.0)를 설치한 뒤:

```powershell
.\build.ps1 -SdkPath 'C:\Android\Sdk'
```

결과: `build/manual/WideHome-1.0.0.apk`.

이 스크립트는 리소스 컴파일, Java 컴파일, DEX 생성, 정렬, 로컬 서명, 서명 검증을 순서대로 실행합니다. `build/manual/local-debug.keystore`는 로컬에서 생성되며 소스 패키지에 포함되지 않습니다. 다른 키로 재빌드한 앱은 기존 설치본 위에 업데이트할 수 없으므로, 메모를 별도로 옮기고 기존 설치본을 제거해야 할 수 있습니다.

## 순수 Java 검증

```powershell
.\test.ps1
```

잘못 저장된 설정 값의 범위 제한, 홈·앱스 격자의 독립성, 밀도 프리셋의 표시 칸 수를 확인합니다. 실행/실기기 검증 범위는 함께 제공되는 `검증결과.md`에 적혀 있습니다.

## 구조

- `MainActivity.java`: 설정 연결, 안내, 미리보기 조작, 메모
- `ScreenPreview.java`: 실제 앱 정보를 읽지 않는 추상 아이콘 미리보기
- `LayoutPlan.java`: 별도의 홈·앱스 배치 계획 및 범위 제한
- `AndroidManifest.xml`: 일반 앱 런처 진입점, 제한된 패키지 가시성, 요청 권한 없음

## 참고한 공식 문서

- [삼성 Galaxy Jump3 지원](https://www.samsung.com/sec/support/model/SM-M446KZKAKTC/)
- [삼성 홈 화면 관리](https://www.samsung.com/us/support/answer/ANS10001898/)
- [삼성 Good Lock/Home Up 배열 안내](https://www.samsung.com/ae/support/mobile-devices/restoring-your-previous-home-screen-layout-in-one-ui-7/)
- [Android 디스플레이 설정 Intent](https://developer.android.com/reference/android/provider/Settings#ACTION_DISPLAY_SETTINGS)
- [Android 앱 설정 Intent](https://developer.android.com/reference/android/content/Intent#ACTION_APPLICATION_PREFERENCES)

Gradle Wrapper는 Gradle 프로젝트에서 생성한 도구이며 [Apache License 2.0](https://github.com/gradle/gradle/blob/master/LICENSE)의 적용을 받습니다.
