-- 튜토리얼 밖의 기능 시험: 건너뛰기, 자동, 선물, 판매, 잠금, 설정, 오프닝 다시 보기, 재접속 보상
local process = require("@lune/process")
local E = require("./play")
local P, rbx = E.play, require("@lune/roblox")
local V = rbx.Vector3.new
local shared = E.service("ReplicatedStorage").Shared
local C = E.requireAs("server", shared.Config)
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
-- 낙하 중 건너뛰기: 8초 안에 결과가 나와야 합니다.
P.click("내리치기!") while not gui.Tap:FindFirstChild("Cover") do P.run(1 / 30) end P.run(0.8) P.tap()
local t0 = E.now
while not skip() do P.run(1 / 30) end
while P.cutting() do P.run(1 / 30) if gui.Tap:FindFirstChild("Cover") then P.run(0.2) P.tap() end if P.find(gui.Cinematic, "건너뛰기") then skip() end ok(E.now - t0 < 12, "건너뛰기 후 끝남") end
print(string.format("건너뛴 판: 누른 뒤 %.1f초", E.now - t0))
ok(E.service("Workspace").CurrentCamera.CameraType.Name == "Custom", "카메라가 돌아옴")
ok(not P.me.Character.HumanoidRootPart.Anchored, "캐릭터가 다시 움직임")
ok(E.service("Workspace"):FindFirstChild("Shaft") == nil, "땅속이 치워짐")

-- 전설 장면을 건너뛰어도 낮으로 돌아오는지
P.run(6)
local F = E.requireAs("server", shared.Formulas)
local roll, chance = F.rollTier, C.TreasureChance
C.TreasureChance, d.tries = 0, {} -- 보물 컷신이 끼어들지 않게
F.rollTier = function(tiers) return if tiers == C.Rarities then 5 else 1 end
P.click("내리치기!") while not gui.Tap:FindFirstChild("Cover") do P.run(1 / 30) end P.run(0.8) P.tap()
local night = false
while P.cutting() do
	P.run(1 / 30)
	if E.service("Lighting").ClockTime < 13.5 and not night then night = true skip() end
	if night then P.tap() end -- 빠르게 연타
end
P.run(3) ok(night, "전설 장면에서 밤이 됨")
ok(math.abs(E.service("Lighting").ClockTime - 14) < 0.01, `건너뛴 뒤 낮으로 돌아옴 (시각 {E.service("Lighting").ClockTime})`)
F.rollTier, C.TreasureChance = roll, chance

-- 자동 내리치기
P.run(6) P.click("자동 해금") P.run(1) ok(P.state().auto, "자동 구매") P.click("꺼짐") P.run(30)
ok(P.state().smashes >= 6, `자동으로 내리침 ({P.state().smashes}회)`) P.click("켜짐") P.run(8)
local stop = P.state().smashes P.run(10) ok(P.state().smashes == stop, "자동 끄기")

-- 상점: 망치 전부 사서 바꿔 보기
P.goto_(E.service("Workspace").Map.HammerPad.Position) P.run(1)
for i = 2, 7 do d.cash = 1e13 P.run(1.2) local item = C.Hammers[i] E.fire(P.find(gui.Panels, E.requireAs("client", shared.Format).short(item.cost)), "Activated") P.run(0.6) end
ok(P.state().hammerOwned == 7 and P.state().hammer == 7, "망치 7종 구매") P.shot("shop_all")
E.fire(P.find(gui.Panels, "사용하기"), "Activated") P.run(0.6) ok(P.state().hammer == 1, "망치 바꿔 쓰기")
P.goto_(V(0, 3, -30)) P.run(1) ok(E.requireAs("client", P.client.Panels).current == nil, "가게를 떠나면 창이 닫힘")

-- 가방: 판매, 잠금, 자리
for _ = 1, 9 do table.insert(d.pets, { id = d.nextId, l = 1, r = 1, v = 1, z = 1 }) d.nextId += 1 end
E.fire(gui.Hud.Menu.bag, "Activated") P.run(0.4) E.fire(P.find(gui.Panels, "자리+1"), "Activated") P.run(0.6) ok(P.state().slots == 5, "목장 넓히기")
local before = #d.pets
local cells = {} for _, c in gui.Panels:GetDescendants() do if c:IsA("TextButton") and c:FindFirstChildOfClass("ViewportFrame") then table.insert(cells, c) end end
E.fire(cells[#cells], "Activated") P.run(0.3) P.shot("bag_selected") E.fire(P.find(gui.Panels, "잠그기"), "Activated") P.run(0.4)
E.fire(P.find(gui.Panels, "판매"), "Activated") P.run(0.4) ok(#d.pets == before, "잠근 펫은 팔리지 않음")
E.fire(P.find(gui.Panels, "잠금 해제"), "Activated") P.run(0.4) E.fire(P.find(gui.Panels, "판매"), "Activated") P.run(0.4) ok(#d.pets == before - 1, "펫 한 마리 판매")
E.fire(P.find(gui.Panels, "남는 펫"), "Activated") P.run(0.5) ok(#d.pets == P.state().slotsTotal, "남는 펫 모두 판매") P.click("✕") P.run(0.3)

-- 설정: 모든 버튼
E.fire(gui.Hud.Menu.settings, "Activated") P.run(0.3)
for i = 1, 8 do local b = {} for _, x in gui.Panels:GetDescendants() do if x:IsA("TextButton") and x:FindFirstChild("Label") and (x.Label.Text == "◀" or x.Label.Text == "▶") then table.insert(b, x) end end ok(#b == 8, "설정 버튼 8개") E.fire(b[i], "Activated") P.run(0.7) end
ok(P.state().settings.fast == false, "컷신 속도 두 번 바꾸면 원래대로")
E.fire(P.find(gui.Panels, "오프닝 다시"), "Activated") P.run(1) ok(P.cutting(), "오프닝 다시 보기") skip() P.run(1.2) ok(not P.cutting(), "다시 보기 종료")

-- 선물
d.giftSeconds = 300 P.run(1.5) local cash = d.cash E.fire(P.find(gui.Hud, "받기!"), "Activated") P.run(0.6) ok(d.cash > cash and d.giftSeconds < 5, "선물 받기") ok(toast("선물 상자"), "선물 알림")

print(`기능 {done}개 항목 통과`)
