#!/usr/bin/env bash
# 모든 시험을 실행합니다. API_DUMP 에 로블록스 API-Dump.json 경로를 넣으세요.
set -uo pipefail
cd "$(dirname "$0")/.."
log=$(mktemp -d)
run() { local name=$1; shift; if env "$@" >"$log/$name" 2>&1; then echo "통과  $name: $(tail -1 "$log/$name")"; else echo "실패  $name"; head -8 "$log/$name"; touch "$log/failed"; fi; }
run 완성파일 PLACE=EggDive.rbxl lune run tests/play.luau - 5 &
run 지연신호 DEFERRED=1 PLACE=EggDive.rbxl lune run tests/play.luau - 6 &
run 휴대폰 VIEW=844x390 PLACE=EggDive.rbxl lune run tests/play.luau - 7 &
run 재접속 RETURNING=1 PLACE=EggDive.rbxl lune run tests/play.luau - 8 &
wait
# ART=1: 그림과 모형을 올린 상태
run 그림_PC ART=1 PLACE=EggDive.rbxl lune run tests/play.luau - 5 &
run 그림_휴대폰_지연 ART=1 DEFERRED=1 VIEW=844x390 PLACE=EggDive.rbxl lune run tests/play.luau - 6 &
run 모형_실패 ART=broken PLACE=EggDive.rbxl lune run tests/play.luau - 5 &
run 그림_재접속 ART=1 RETURNING=1 PLACE=EggDive.rbxl lune run tests/play.luau - 8 &
run 그림_기능 ART=1 PLACE=EggDive.rbxl lune run tests/features.luau - 7 lib &
wait
run 기능 PLACE=EggDive.rbxl lune run tests/features.luau - 7 lib &
run 기능_지연 DEFERRED=1 PLACE=EggDive.rbxl lune run tests/features.luau - 9 lib &
run 서버규칙 lune run tests/server.luau &
run 성장속도 lune run tests/economy.luau &
wait
printf '%s\n' h1 h2 h3 h4 h5 h6 h7 new4 deep7 legend giant treasure | xargs -P 4 -I{} sh -c 'ART=1 PLACE=EggDive.rbxl lune run tests/scenes.luau - 5 lib {} >"$0/s_{}" 2>&1 && echo "통과  컷신 $(tail -1 $0/s_{})" || { echo "실패  컷신 {}"; head -6 "$0/s_{}"; touch "$0/failed"; }' "$log"
if [ -e "$log/failed" ]; then echo "== 실패한 시험이 있습니다"; exit 1; fi
echo "== 전부 통과"
