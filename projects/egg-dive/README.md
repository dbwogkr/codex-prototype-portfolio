# 에그 다이브 (Egg Dive)

알을 내리쳐 땅속 7개 층을 뚫고 내려가고, 깊은 곳에서 부화한 펫으로 돈을 버는 로블록스 게임입니다.

완성 파일: [`EggDive.rbxl`](EggDive.rbxl)

## 처음 열어 보기

1. 로블록스 스튜디오를 실행합니다.
2. **파일 → 파일에서 열기**에서 `EggDive.rbxl`을 고릅니다. 마을이 바로 보입니다.
3. 위쪽의 **플레이(▶)** 또는 `F5`를 누릅니다. 오프닝 컷신부터 시작합니다.

출력 창에 `Roblox API services unavailable - data will not be saved`가 나오는 것은 정상입니다. 게시하기 전에는 기록이 저장되지 않습니다.

## 조작

| 동작 | PC | 휴대폰 |
|---|---|---|
| 내리치기, 망치 들기 | `E` 또는 큰 버튼 | 큰 버튼 |
| 조준 멈추기 | 클릭, `E`, `스페이스` | 화면 누르기 |
| 가게 이용 | 가게 앞 원판에 올라서기 | 같음 |

## 게시하기 전에 할 일

1. **저장 켜기:** 게시한 뒤 `파일 → 게임(Experience) 설정 → 보안`에서 **Studio의 API 서비스 접근 허용**을 켜면 스튜디오에서도 저장을 시험할 수 있습니다. 실제 서버에서는 자동으로 저장됩니다.
2. **서버 인원:** 6명을 권장합니다. 더 들어와도 바깥 줄에 목장이 새로 생기지만, 휴대폰에서 느려질 수 있습니다.
3. **콘텐츠 등급 설문**에 답합니다. 로블록스 공식 문서에 따르면 처음 출시한 게임은 나이를 확인한 16세 이상에게만 공개되며, 그보다 어린 이용자에게 공개하려면 별도의 나이 인증 절차가 필요합니다. (2026년 12월 확인)

## 자주 바꾸는 것

| 바꿀 것 | 위치 |
|---|---|
| 가격, 확률, 층, 망치, 꼬리빛, 보물 | `ReplicatedStorage > Shared > Config` |
| 배경음악 | `StarterPlayerScripts > Client > Sound`의 `Sound.Tracks` |
| 펫 모양 | `ReplicatedStorage > Shared > PetSpecs` |
| 튜토리얼 문장 | `StarterPlayerScripts > Client > Tutorial`의 `STEPS` |
| 게임 이름 | `Config.GameName` |

`Config.DataStoreName`을 바꾸면 모든 플레이어의 기록이 처음부터 시작됩니다.

## 저장하는 정보

로블록스 회원 번호별로 게임 진행 상황(돈, 힘, 펫, 설정, 마지막 접속 시각)만 로블록스 DataStore에 저장합니다. 이름, 이메일 같은 정보는 저장하지 않습니다.

## 개발자용

```bash
API_DUMP=/경로/API-Dump.json ./build.sh
```

```bash
API_DUMP=/경로/API-Dump.json ./tests/all.sh
```

[Rojo](https://github.com/rojo-rbx/rojo) 7.8과 [Lune](https://github.com/lune-org/lune) 0.11이 필요합니다. `API-Dump.json`은 로블록스가 스튜디오 버전마다 공개하는 API 목록입니다. 시험은 이 목록과 대조하는 모의 엔진(`tests/engine.luau`)에서 실행합니다. 실제 로블록스 엔진이 아니므로 물리, 조명, 소리, 실제 기기 성능은 확인하지 못합니다.
