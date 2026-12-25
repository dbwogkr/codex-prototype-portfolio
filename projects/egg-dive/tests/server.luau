-- 서버 규칙 시험: 저장, 재접속, 여러 명 접속, 부정한 요청
local E = require("./engine")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
E.storeAccess = true
E.service("Lighting")
E.addFolder("src/shared", E.service("ReplicatedStorage"), "Shared")
local server = E.addFolder("src/server", E.service("ServerScriptService"), "Server")
E.run(server.Main, "server")
E.advance(1)
local shared = E.service("ReplicatedStorage").Shared
local C = E.requireAs("server", shared.Config)
local passed = 0
local function ok(cond, what) if not cond then print("실패: " .. what) process.exit(1) end passed += 1 end
local function clean() if #E.errors > 0 then print("서버 오류: " .. E.errors[1]) process.exit(1) end end
local cb = E.state[E.service("ReplicatedStorage").Net.Call].custom._cb_OnServerInvoke.fn
local function call(p, ...) local args, out = table.pack(...), nil E.spawnAs("server", function() out = table.pack(cb(p, table.unpack(args, 1, args.n))) end) E.advance(0.05) clean() assert(out, "응답 없음") return table.unpack(out, 1, out.n) end
local function load(p) for _ = 1, 100 do local good, s, x = call(p, "load") if good then return s, x end E.advance(0.1) end error("불러오기 실패") end

-- 8명 접속: 7번째부터는 바깥 줄 목장
do local D = E.requireAs("server", server.Data) local old = D.load D.load = function(p) local x = old(p) if p.UserId == 201 then D.last = x end return x end end
local all = {}
for i = 1, 8 do all[i] = E.join("P" .. i, 200 + i, i == 1) end
E.advance(3) clean()
local plots = {}
for i, p in all do local s = load(p) ok(not plots[s.plot], "목장이 겹치지 않음") plots[s.plot] = true end
ok(plots.Plot8 ~= nil, "8번째 사람도 목장을 받음")
local a = all[1]

-- 부정한 요청
for _, bad in { 0 / 0, math.huge, -1, "x", {}, false } do call(a, "smashBegin") ok(not call(a, "smashHit", bad), "이상한 시각 거부") E.advance(0.2) end
ok(not call(a, "smashHit", 1), "시작하지 않은 내리치기 거부")
ok(not call(a, "nope"), "없는 요청 거부") ok(not call(a, 5), "이름이 숫자인 요청 거부")
ok(not call(a, "buy", "hammer"), "돈 없이 구매 거부") ok(not call(a, "buy", { "x" }), "이상한 구매 거부")
ok(not call(a, "equip", { kind = "hammer", index = 7 }), "없는 망치 장착 거부") ok(not call(a, "equip", { kind = "hammer", index = 0 / 0 }), "NaN 장착 거부")
ok(not call(a, "smashAuto"), "구매 전 자동 거부") ok(not call(a, "gift"), "시간 전 선물 거부")
ok(not call(a, "tutorial", 1), "하지 않은 튜토리얼 단계 거부") ok(not call(a, "tutorial", 7), "단계 건너뛰기 거부")
call(a, "settings", { music = 0 / 0, musicVolume = 0 / 0, sfxVolume = 99, fast = "y" })
ok(load(a).settings.sfxVolume == 1 and load(a).settings.musicVolume == 0.5 and load(a).settings.fast == false, "이상한 설정값 걸러냄")

-- 정상 내리치기와 연속 요청
local good = call(a, "smashBegin") ok(good, "내리치기 시작")
E.advance(1.8)
local hit, r = call(a, "smashHit", 1.8) ok(hit, "내리치기 성공") ok(r.pet.l == 1 and r.pet.r == 2, "첫 펫은 정해진 펫")
ok(not call(a, "smashHit", 1.8), "같은 판 두 번 인정 안 함") ok(not call(a, "smashBegin"), "대기 시간 지킴")
E.advance(6)
ok(call(a, "smashBegin"), "대기 뒤 다시 시작") E.advance(0.2) ok(not call(a, "smashHit", 9), "서버 시계와 어긋난 시각 거부")
-- 펫 들기와 놓기
local mine = E.service("Workspace").Map.Plots[load(a).plot]
local function stand(marker) a.Character:PivotTo(mine[marker].CFrame + rbx.Vector3.new(0, 3, 0)) end
ok(load(a).placedCount == 0 and load(a).rate == 0, "부화한 펫은 놓기 전까지 돈을 벌지 않음")
ok(not call(a, "place", { x = 0, z = 0 }), "들지 않고 놓기 거부") ok(not call(a, "hold", 999), "없는 펫 들기 거부")
ok(call(a, "hold", 1), "펫 들기") ok(mine:GetAttribute("Held") ~= nil, "들고 있는 펫이 모두에게 보임")
ok(not call(a, "sell", 1) and not call(a, "sell", "rest"), "들고 있는 펫은 팔리지 않음")
for _, bad in { "x", { x = 0 / 0, z = 0 }, { x = "a", z = 1 }, false } do ok(not call(a, "place", bad), "이상한 자리 거부") end
a.Character:PivotTo(rbx.CFrame.new(0, 3, -90)) ok(not call(a, "place", { x = 0, z = 0 }), "멀리서 놓기 거부")
stand("Altar") ok(call(a, "place", { x = 900, z = -900 }), "목장에 놓기") E.advance(0.3)
local spot = load(a).pets[1].at ok(math.abs(spot[1]) <= 20 and math.abs(spot[2]) <= 15, "울타리 밖으로 놓아도 안쪽으로 맞춤")
ok(load(a).placedCount == 1 and load(a).rate > 0 and mine:GetAttribute("Held") == nil, "놓은 뒤부터 돈을 범")
ok(not call(a, "sell", 1) and not call(a, "sell", "rest"), "목장에 있는 펫은 팔리지 않음")
do -- 자리가 꽉 찬 경우
	local d = E.requireAs("server", server.Data).last.Data
	for i = 1, 4 do table.insert(d.pets, { id = 100 + i, l = 1, r = 1, v = 1, z = 1 }) call(a, "hold", 100 + i) call(a, "place", { x = i * 3, z = 0 }) end
	ok(load(a).placedCount == 4, "자리 수보다 많이 놓을 수 없음") ok(select(2, call(a, "place", { x = 0, z = 0 })) == "full", "꽉 찼다고 알려 줌")
	ok(call(a, "place", { x = 0, z = 0, swap = true }) and load(a).placedCount == 4, "약한 펫과 바꾸기")
	ok(call(a, "best") and load(a).placedCount == 4, "잘 버는 펫으로 채우기") local top = load(a).pets ok(top[1].at ~= nil and top[1].r == 2, "가장 잘 버는 펫이 놓임")
	d.cash = 60 a.Character:PivotTo(rbx.CFrame.new(0, 3, -90)) ok(call(a, "buy", "anvil"), "어디서나 모루 구매 (위쪽 띠)") d.cash = 0 ok(not call(a, "buy", "anvil"), "돈이 없으면 모루 구매 거부")
end

-- 훈련: 멀리서는 안 되고, 횟수 제한이 있음
a.Character:PivotTo(rbx.CFrame.new(0, 300, 0)) ok(not call(a, "train"), "멀리서 훈련 거부")
a.Character:PivotTo(E.service("Workspace").Map.Plots[load(a).plot].Train.CFrame + rbx.Vector3.new(0, 3, 0))
E.advance(2)
local n, t0 = 0, E.now for _ = 1, 60 do if call(a, "train") then n += 1 end end
local allowed = C.TrainRate + 2 + math.ceil(E.now - t0) * C.TrainRate
ok(n <= allowed and n >= 6, `훈련 60번 요청 → {n}번만 인정 (한도 {allowed})`)

-- 많이 진행시킨 뒤 보물 보장과 가방 한도
local Data = E.requireAs("server", server.Data)
local power = load(a).power
E.advance(30)
local s = load(a) ok(s.cash > 0, "펫이 돈을 벌고 있음")
ok(call(a, "buy", "slot") == (s.cash >= 100), "목장 확장은 돈이 있을 때만")
local before = load(a)

-- 저장 후 재접속
E.leave(a) E.advance(12) clean()
local key = E.stores[C.DataStoreName] and E.stores[C.DataStoreName]["u_201"]
ok(key ~= nil, "저장소에 기록됨")
E.advance(3600)
local b = E.join("P1", 201, true) E.advance(8) clean()
local after, extra = load(b)
ok(after.power == before.power and after.petCount == before.petCount and after.smashes == before.smashes, `재접속 후 기록 유지 (힘 {after.power}, 펫 {after.petCount})`)
ok(extra.offline > 0, "자리 비운 동안 수입 있음")
local limit = after.rate * C.OfflineRate * 3700
ok(extra.offline <= limit, "자리 비운 수입이 시간에 맞음")
local c0 = load(b).cash call(b, "offline") local c1 = load(b).cash call(b, "offline") ok(c1 > c0 and load(b).cash - c1 < after.rate * 3 + 1, "자리 비운 수입은 한 번만")
-- 날씨와 순위표
local net = E.service("ReplicatedStorage").Net
local seenWeather = {} for _ = 1, 100 do E.advance(10) seenWeather[net:GetAttribute("Weather")] = true end clean()
ok(seenWeather[0] and seenWeather[1] and seenWeather[2] and seenWeather[3], "맑음과 날씨 세 가지가 번갈아 옴")
local board = E.service("Workspace").Map.Board1.Label
ok(string.find(board.Names.Text, "^1%. %w+") and string.find(board.Scores.Text, " m", 1, true), `깊이 순위표에 1등 표시 ({string.split(board.Names.Text, "\n")[1]})`)
for k, d in E.stores[C.BoardStore .. "depth"] do ok(tonumber(k) ~= nil and tonumber(d.v) ~= nil, "순위표에는 회원 번호와 점수만 저장") end
for _, p in all do if p ~= a then E.leave(p) end end
E.leave(b) E.advance(12) clean()

-- 확률: 표에 적힌 기본 확률과 실제 결과 비교 (행운 1배, 20만 번)
local F = E.requireAs("server", shared.Formulas)
local counts = { 0, 0, 0, 0, 0 }
for _ = 1, 200000 do local t = F.rollTier(C.Rarities, 1, 1, math.random) counts[t] += 1 end
for i = 2, 4 do local want = C.Rarities[i].chance * 200000 ok(math.abs(counts[i] - want) < want * 0.2 + 40, `{C.Rarities[i].name} 확률 {counts[i]} (예상 {math.floor(want)})`) end
for i, want in { 3.5, 4.5, 15.75, 70.9, 318.9, 1435, 10251.6 } do
	ok(math.abs(F.diceAverage(C.Hammers[i].dice) - want) < want * 0.01, `{C.Hammers[i].name} 행운 평균 ×{want}`)
	local total, wrong = 0, false for _ = 1, 40000 do local faces, product = F.rollDice(C.Hammers[i].dice, math.random) local p = 1 for _, n in faces do p *= n end wrong = wrong or p ~= product total += product end
	ok(not wrong and math.abs(total / 40000 - want) < want * 0.06, "주사위는 눈을 곱함")
end
print(`서버 규칙 {passed}개 항목 통과`)
