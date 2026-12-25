-- 튜토리얼 밖의 기능 시험: 건너뛰기, 자동, 선물, 판매, 잠금, 설정, 오프닝 다시 보기, 재접속 보상
local process = require("@lune/process")
local E = require("./play")
local P, rbx = E.play, require("@lune/roblox")
local V = rbx.Vector3.new
local shared = E.service("ReplicatedStorage").Shared
local C = E.requireAs("server", shared.Config)
C.WeatherGap, C.WeatherLength = 12, 8 -- 시험 시간을 줄이려고 날씨를 자주 바꿉니다. (첫 날씨는 원래 간격)
local gui = P.gui
local done = 0
local function ok(c, what) if not c then print("실패: " .. what) process.exit(1) end done += 1 end
local function skip() local b = P.find(gui.Cinematic, "건너뛰기") if b then E.fire(b, "Activated") return true end return false end
local function toast(text) for _, d in gui.Toast:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, text, 1, true) then return true end end return false end
P.run(2) ok(skip(), "오프닝 건너뛰기 버튼") P.run(1) ok(not P.cutting(), "오프닝이 바로 끝남")
ok(E.requireAs("client", P.client.Net).state.tutorial == 1, "튜토리얼 시작")
P.run(1)
E.fire(P.find(gui.Hud, "안내 건너뛰기"), "Activated") P.run(0.4) E.fire(P.find(gui.Popup, "건너뛰기"), "Activated") P.run(0.6)
ok(P.state().tutorial == 8, "튜토리얼 건너뛰기")

local d = E.profile.Data
d.cash, d.power, d.smashes = 1e12, 400, 3
local ws = E.service("Workspace")
local net = E.service("ReplicatedStorage").Net
local plot = E.requireAs("client", P.client.Smash).plot()
local function leave() local b = P.find(gui.Cinematic, "나가기") if b then E.fire(b, "Activated") return true end return false end
local function mainText() return gui.Hud:FindFirstChild("Big", true).Label.Text end
local function aim() P.click("내리쳐!") while not gui.Tap:FindFirstChild("Cover") do P.run(1 / 30) end P.run(0.8) end
local F = E.requireAs("server", shared.Formulas)
local roll, chance = F.rollTier, C.TreasureChance
C.TreasureChance, d.tries = 0, {} -- 보물이 끼어들지 않게

-- 치기 전에 나가면 없던 일
aim() ok(leave(), "나가기 버튼") P.run(1) ok(not P.cutting() and d.smashes == 3, "치기 전에 나가면 횟수가 줄지 않음")
ok(ws.CurrentCamera.CameraType.Name == "Custom" and not P.me.Character.HumanoidRootPart.Anchored, "나가면 바로 움직일 수 있음")

-- 낙하 중 나가기: 밖에서 부화를 기다림
aim() P.tap() local t0 = E.now P.run(2.6) ok(leave(), "낙하 중 나가기") P.run(0.6)
ok(not P.cutting() and ws:FindFirstChild("Shaft") == nil, "장면이 바로 끝나고 땅속이 치워짐")
P.shot("hatching") ok(string.find(mainText(), "알 떨어지는 중", 1, true) or string.find(mainText(), "부화 중", 1, true), `남은 시간이 버튼에 보임 ({mainText()})`)
ok(P.state().held == nil, "부화 전에는 펫을 들지 않음") E.fire(gui.Hud:FindFirstChild("Big", true), "Activated") P.run(0.3) ok(not P.cutting(), "부화 중에는 또 내리칠 수 없음")
local seenHatch = false while P.state().held == nil do P.run(0.1) seenHatch = seenHatch or string.find(mainText(), "부화 중", 1, true) ~= nil assert(E.now - t0 < 20, "부화가 끝나지 않음") end
print(string.format("나간 뒤 부화까지: 친 시점부터 %.1f초", E.now - t0)) ok(seenHatch, "'부화 중' 표시") ok(E.now - t0 > 6, "나간다고 더 빨리 부화하지 않음")
P.run(0.5) ok(ws:FindFirstChild("Held") ~= nil, "부화한 펫이 머리 위에 나타남")
P.goto_(V(-20, 3, 22)) P.run(0.6) ok(mainText() ~= "펫 놓기", "목장에서 멀면 놓기 버튼이 나오지 않음") P.goto_(plot.Altar.Position) P.run(0.6) P.click("펫 놓기") P.run(0.5) ok(P.state().placedCount == 1, "펫 놓기")

-- 전설 장면 도중에 나가도 낮으로 돌아오는지
P.run(6)
F.rollTier = function(tiers) return if tiers == C.Rarities then 5 else 1 end
aim() P.tap()
local night = false
while P.cutting() do
	P.run(1 / 30)
	if gui.Hatch.Dark.BackgroundTransparency < 0.5 and not night then night = true leave() end
	if night then P.tap() end -- 빠르게 연타
end
P.run(3) ok(night, "전설 장면에서 화면이 어두워짐") ok(gui.Hatch.Dark.BackgroundTransparency == 1 and gui.Hatch.Vignette.ImageTransparency == 1 and not E.service("Lighting").CutFocus.Enabled, "나간 뒤 어둠과 흐림이 걷힘")
ok(math.abs(E.service("Lighting").ClockTime - 14) < 0.01, `나간 뒤 낮으로 돌아옴 (시각 {E.service("Lighting").ClockTime})`)
F.rollTier = roll
while P.state().held == nil do P.run(0.2) end P.run(0.4) P.click("펫 놓기") P.run(0.5)

-- 목장이 꽉 찬 경우
for i = 1, 4 do table.insert(d.pets, { id = 500 + i, l = 1, r = 1, v = 1, z = 1 }) end d.nextId = 600
while P.state().placedCount < P.state().slotsTotal do E.fire(gui.Hud:FindFirstChild("bag", true), "Activated") P.run(0.4) E.fire(P.find(gui.Panels, "잘 버는 펫 놓기"), "Activated") P.run(0.4) P.click("✕") P.run(0.3) end
local function hold(id) E.spawnAs("client", function() E.requireAs("client", P.client.Net).call("hold", id) end) P.run(0.5) end
local free = nil for _, p in d.pets do if not p.at then free = p.id end end
hold(free) P.click("펫 놓기") P.run(0.5) local full = gui.Popup:FindFirstChild("Full") ok(full ~= nil, "꽉 찼다는 창") P.shot("ranch_full")
local slots = P.state().slots E.fire(full:FindFirstChild("Expand", true), "Activated") P.run(0.8) ok(P.state().slots == slots + 1 and P.state().held == nil and P.state().placedCount == P.state().slotsTotal, "자리를 넓히고 바로 놓음")
table.insert(d.pets, { id = 700, l = 3, r = 4, v = 1, z = 1 }) hold(700) P.click("펫 놓기") P.run(0.5) E.fire(gui.Popup.Full:FindFirstChild("Swap", true), "Activated") P.run(0.6)
local there = false for _, p in P.state().pets do if p.id == 700 and p.at then there = true end end ok(there and P.state().placedCount == P.state().slotsTotal, "약한 펫과 바꾸기")
free = nil for _, p in d.pets do if not p.at then free = p.id end end hold(free) P.click("펫 놓기") P.run(0.5) E.fire(P.find(gui.Popup.Full, "✕"), "Activated") P.run(0.6) ok(P.state().held == nil and gui.Popup:FindFirstChild("Full") == nil, "가방에 넣기")

-- 확장 표지판과 모루 발판
slots = P.state().slots P.goto_(plot.SlotPad.Position) P.run(0.6) P.shot("slot_pad") P.click("자리 넓히기") P.run(0.6) ok(P.state().slots == slots + 1, "표지판 발판에서 자리 넓히기")
ok(string.find(plot.SlotSign.Label.Count.Text, tostring(P.state().slotsTotal), 1, true) ~= nil, "표지판 숫자가 바뀜")
local anvil = P.state().anvil P.goto_(plot.AnvilPad.Position) P.run(0.6) P.click("모루 사기") P.run(0.6) ok(P.state().anvil == anvil + 1, "발판에서 모루 사기")

-- 보물 제단
d.treasures["3"] = true E.spawnAs("client", function() E.requireAs("client", P.client.Net).call("best") end) P.run(0.6) ok(plot.Back.Stand3.Label.Text.Text == "" and plot.Back.Stand1.Label.Text.Text == "?", "찾은 보물만 제단에 놓임") P.goto_(V(-20, 3, 22))

-- 날씨
local seen = {} for _ = 1, 700 do P.run(0.5) local w = net:GetAttribute("Weather") if w > 0 and not seen[w] then seen[w] = true P.run(1.2) ok(ws:FindFirstChild("Weather") ~= nil, "날씨가 화면에 내림") P.shot("weather" .. w) end if seen[1] and seen[2] and seen[3] then break end end
ok(seen[1] and seen[2] and seen[3], "날씨 세 가지가 모두 옴")
d.treasures = {} C.TreasureChance = chance

-- 자동 내리치기
P.run(6) P.click("자동") P.run(1) ok(P.state().auto, "자동 구매") P.click("자동") P.run(30)
ok(P.state().smashes >= 7, `자동으로 내리침 ({P.state().smashes}회)`) P.click("자동") P.run(8)
local stop = P.state().smashes P.run(10) ok(P.state().smashes == stop, "자동 끄기")

-- 상점: 망치 전부 사서 바꿔 보기
P.goto_(E.service("Workspace").Map.HammerPad.Position) P.run(1)
for i = 2, 7 do d.cash = 1e13 P.run(1.2) local item = C.Hammers[i] E.fire(P.find(gui.Panels, E.requireAs("client", shared.Format).short(item.cost)), "Activated") P.run(0.6) end
ok(P.state().hammerOwned == 7 and P.state().hammer == 7, "망치 7종 구매") P.shot("shop_all")
E.fire(P.find(gui.Panels, "사용하기"), "Activated") P.run(0.6) ok(P.state().hammer == 1, "망치 바꿔 쓰기")
P.goto_(V(-20, 3, 22)) P.run(1) ok(E.requireAs("client", P.client.Panels).current == nil, "가게를 떠나면 창이 닫힘")

-- 가방: 판매, 잠금, 자리
for _ = 1, 9 do table.insert(d.pets, { id = d.nextId, l = 1, r = 1, v = 1, z = 1 }) d.nextId += 1 end
E.fire(gui.Hud:FindFirstChild("bag", true), "Activated") P.run(0.4) slots = P.state().slots E.fire(P.find(gui.Panels, "자리+1"), "Activated") P.run(0.6) ok(P.state().slots == slots + 1, "가방에서 목장 넓히기")
local before = #d.pets
local cells = {} for _, c in gui.Panels:GetDescendants() do if c:IsA("TextButton") and c.Name == "Pet" then table.insert(cells, c) end end
E.fire(cells[#cells], "Activated") P.run(0.3) P.shot("bag_selected") E.fire(P.find(gui.Panels, "잠그기"), "Activated") P.run(0.4)
E.fire(P.find(gui.Panels, "판매"), "Activated") P.run(0.4) ok(#d.pets == before, "잠근 펫은 팔리지 않음")
E.fire(P.find(gui.Panels, "잠금 해제"), "Activated") P.run(0.4) E.fire(P.find(gui.Panels, "판매"), "Activated") P.run(0.4) ok(#d.pets == before - 1, "펫 한 마리 판매")
E.fire(P.find(gui.Panels, "남는 펫"), "Activated") P.run(0.5) ok(#d.pets == P.state().placedCount, "남는 펫 모두 판매") P.click("✕") P.run(0.3)

-- 설정: 모든 버튼
E.fire(gui.Hud:FindFirstChild("settings", true), "Activated") P.run(0.3)
for i = 1, 8 do local b = {} for _, x in gui.Panels:GetDescendants() do if x:IsA("TextButton") and x:FindFirstChild("Label") and (x.Label.Text == "◀" or x.Label.Text == "▶") then table.insert(b, x) end end ok(#b == 8, "설정 버튼 8개") E.fire(b[i], "Activated") P.run(0.7) end
ok(P.state().settings.fast == false, "컷신 속도 두 번 바꾸면 원래대로")
E.fire(P.find(gui.Panels, "오프닝 다시"), "Activated") P.run(1) ok(P.cutting(), "오프닝 다시 보기") skip() P.run(1.2) ok(not P.cutting(), "다시 보기 종료")

-- 선물
d.giftSeconds = 300 P.run(1.5) local cash = d.cash E.fire(gui.Hud:FindFirstChild("Gift", true), "Activated") P.run(0.6) ok(d.cash > cash and d.giftSeconds < 5, "선물 받기") ok(toast("선물 상자"), "선물 알림")

-- 화면의 새 버튼들: 상점, 목장으로, 아래 펫 칸, 위쪽 띠에서 모루 사기
local function press(name) E.fire(gui.Hud:FindFirstChild(name, true), "Activated") P.run(0.6) end
local panels = E.requireAs("client", P.client.Panels)
P.goto_(V(-20, 3, 22)) P.run(0.5) press("shop") ok(panels.current == "hammer", "상점 버튼") press("shop") ok(panels.current == "trail", "상점 버튼을 다시 누르면 꼬리빛 가게") P.click("✕") P.run(0.3)
press("home") ok((P.me.Character.HumanoidRootPart.Position - plot.Spawn.Position).Magnitude < 6, "목장으로 돌아가기")
table.insert(d.pets, { id = 900, l = 1, r = 2, v = 1, z = 1 }) E.spawnAs("client", function() E.requireAs("client", P.client.Net).call("best") end) P.run(0.5)
table.insert(d.pets, { id = 901, l = 1, r = 1, v = 1, z = 1 }) hold(901) E.spawnAs("client", function() E.requireAs("client", P.client.Net).call("stow") end) P.run(0.5)
P.shot("hotbar") press("Slot1") ok(P.state().held ~= nil, "아래 칸을 눌러 펫 들기") press("Slot1") ok(P.state().held == nil, "한 번 더 눌러 내려 두기")
d.hammerOwned, d.trailOwned, d.slots, d.cash = 7, 7, C.MaxSlots, 1e13 local tier = P.state().anvil P.run(1.5)
if tier < #C.Anvils then local offer = gui.Hud:FindFirstChild("Offer", true) ok(offer.Visible, "위쪽 띠에 모루 구매 버튼") P.shot("offer") E.fire(offer, "Activated") P.run(0.6) ok(P.state().anvil == tier + 1, "위쪽 띠에서 모루 사기") end

-- 발판에 올라서면 창이 열림
for name, want in { StampPad = "stamp", SellPad = "bag", TreasurePad = "treasure", TrailPad = "trail" } do P.goto_(ws.Map[name].Position) P.run(0.8) ok(panels.current == want, `{name} 창`) if want == "stamp" then P.shot("panel_stamp") end P.goto_(V(-20, 3, 22)) P.run(0.6) ok(panels.current == nil, `{name} 떠나면 닫힘`) end

-- 출근 도장: 하루 한 번, 7일 뒤 처음부터
local function stampNow() P.goto_(ws.Map.StampPad.Position) P.run(0.8) local b = P.find(gui.Panels, "도장 받기") if b then E.fire(b, "Activated") P.run(0.6) end P.goto_(V(-20, 3, 22)) P.run(0.5) return b ~= nil end
cash = d.cash ok(stampNow() and d.cash > cash and d.stampCount == 1, "출근 도장 받기") ok(not stampNow() and d.stampCount == 1, "같은 날 두 번은 안 됨")
d.stampDay -= 1 d.stampCount = 7 E.spawnAs("client", function() E.requireAs("client", P.client.Net).call("stow") end) P.run(0.6) ok(stampNow() and d.stampCount == 1, "7일을 채우면 첫날부터")

print(`기능 {done}개 항목 통과`)
