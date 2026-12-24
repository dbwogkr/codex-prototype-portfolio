#!/usr/bin/env bash
# 완성 파일 만들기: 맵을 굽고(lune) 게임 파일로 묶습니다(rojo). API_DUMP 에는 로블록스 API-Dump.json 경로를 넣습니다.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p assets
lune run tests/bake.luau
rojo build -o EggDive.rbxl
