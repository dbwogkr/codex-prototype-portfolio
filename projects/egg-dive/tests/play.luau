-- 처음 접속한 플레이어가 튜토리얼을 끝까지 해내는지 가상으로 실행합니다.
-- 사용: lune run tests/play.luau [장면 저장 폴더]
local E = require("./engine")
local fs = require("@lune/fs")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local OUT = if process.args[1] ~= "-" then process.args[1] else nil
math.randomseed(tonumber(process.args[2] or "5"))
local V = rbx.Vector3.new
local ws, players = E.service("Workspace"), E.service("Players")
local L = E.service("Lighting") L.ClockTime = 14 L.Brightness = 2.4 L.OutdoorAmbient = rbx.Color3.fromRGB(140, 140, 158)
local PLACE = process.env.PLACE -- 지정하면 원본 코드 대신 완성 파일을 불러와 시험합니다.
if PLACE then E.loadPlace(PLACE) print("완성 파일로 시험: " .. PLACE) else E.addFolder("src/shared", E.service("ReplicatedStorage"), "Shared") end
if process.env.ART then -- 그림과 모형을 올린 상태를 흉내 냅니다.
	local ids = { sheets = {}, comic = {}, single = {}, palette = {}, models = {} }
	local last = 0 for _, p in E.requireAs("server", E.service("ReplicatedStorage").Shared.ArtSprites) do last = math.max(last, p[1]) end for i = 1, last do ids.sheets[i] = 9100 + i end for i = 1, 4 do ids.comic[i] = 9200 + i end for i, n in { "burst", "dots", "speed", "stripe", "stud", "vignette" } do ids.single[n] = 9300 + i end
	for i = 1, 5 do ids.palette[i] = 9400 + i end for i, n in { "Pets", "Eggs", "Props", "World" } do ids.models[n] = 9500 + i E.assets[9500 + i] = n end
	if process.env.ART == "broken" then E.assets[9504] = nil end -- 마을 묶음만 실패하는 상황
	local sh = E.service("ReplicatedStorage").Shared
	E.sources[sh.ArtIds] = "return " .. E.luaTable(ids)
	E.artData = E.requireAs("server", sh.ArtData)
end
local server = if PLACE then E.service("ServerScriptService").Server else E.addFolder("src/server", E.service("ServerScriptService"), "Server")
local Data = E.requireAs("server", server.Data) -- 저장 데이터를 시험에서 바꿔 보기 위해 가로챕니다.
local load_ = Data.load
Data.load = function(p)
	local profile = load_(p) E.profile = profile
	if process.env.RETURNING then -- 한 시간 만에 돌아온 플레이어
		local d = profile.Data d.tutorial, d.introSeen, d.smashes, d.power, d.lastSeen, d.nextId = 8, true, 9, 40, 1_700_000_000 - 3600, 2
		d.pets = { { id = 1, l = 2, r = 3, v = 2, z = 3 } }
	end
	return profile
end
if process.env.ART == "boards" then -- 순위표 모양 확인용 가짜 점수
	E.storeAccess = true
	for n, key in { "depth", "rate", "luck" } do local t = {} E.stores["EggDive_rank_v1_" .. key] = t for i = 1, 12 do t[tostring(1000 + i)] = { v = tostring(math.floor(({ 41234, 9.1e8, 11200 })[n] / i ^ 1.4)) } end end
end
E.run(server.Main, "server")
E.advance(1)
local me = E.join("Tester", 101, true)
local client
if PLACE then client = E.service("StarterPlayer").Client client.Parent = me else client = E.addFolder("src/client", me, "Client") end
E.run(client.Main, "client")

local shots = {}
local function check(where)
	for w in E.warnings do if string.find(w, "오류", 1, true) or string.find(w, "실패", 1, true) then table.insert(E.errors, w) end end
	if #E.errors > 0 then
		print(`!! {where}: 오류 {#E.errors}건`)
		for i = 1, math.min(4, #E.errors) do print(E.errors[i]) end
		process.exit(1)
	end
end
local function follow() -- 실제 게임의 기본 시점처럼 캐릭터 뒤에서 봅니다.
	if ws:FindFirstChild("Cut") or not me.Character then return end
	local root = me.Character.HumanoidRootPart.Position
	-- 목장 안에서는 마당 쪽을, 마당에서는 목장 쪽을 보는 기본 시점
	local inside = root.Z > 58
	ws.CurrentCamera.CFrame = rbx.CFrame.lookAt(root + V(if inside then 3 else -5, 8, if inside then 15 else -15), root + V(0, 2.4, 0))
end
local function shot(name, opts) if not (opts and opts.free) then follow() end if OUT then E.snapshot(`{OUT}/{name}.json`, opts) table.insert(shots, name) end end
local function run(seconds) E.advance(seconds) check(`t={string.format("%.1f", E.now)}`) end
local gui = me.PlayerGui
local function find(root, text)
	for _, d in root:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, text, 1, true) and d.Parent:IsA("GuiButton") then return d.Parent end end
end
local function visible(o) while o and not o:IsA("ScreenGui") do if o:IsA("GuiObject") and not o.Visible then return false end o = o.Parent end return o ~= nil and o.Enabled end
local function click(text)
	local b = assert(find(gui, text), `버튼 없음: {text}`)
	assert(visible(b), `보이지 않는 버튼: {text}`)
	E.fire(b, "Activated")
end
local function tap() local c = gui.Tap:FindFirstChild("Cover") if c then E.fire(c, "MouseButton1Down", 0, 0) return true end return false end
local function state() return E.requireAs("client", client.Net).state end
local function cutting() return ws:FindFirstChild("Cut") ~= nil end
local function goto_(pos) me.Character:PivotTo(rbx.CFrame.new(pos.X, 3, pos.Z)) end
local function cam() return ws.CurrentCamera end
E.play = { E = E, me = me, client = client, run = run, shot = shot, click = click, tap = tap, state = state, cutting = cutting, goto_ = goto_, gui = gui, check = check, find = find, shots = shots, server = server }

-- 게이지가 지정한 위치에 올 때 누르고, 컷신을 끝까지 봅니다.
function E.play.smash(at, marks, prefix)
	click("내리쳐!")
	local waited = 0
	while not gui.Tap:FindFirstChild("Cover") do run(1 / 30) waited += 1 assert(waited < 90, "조준 화면이 나타나지 않음") end
	run(0.4)
	if prefix then shot(prefix .. "_aim") end
	local marker
	for _, d in gui.Smash:GetDescendants() do if d.Name == "Zone" then marker = d.Parent end end
	local target = 0
	while true do
		local pos = 0
		for _, c in marker:GetChildren() do if c:IsA("Frame") and c.AnchorPoint.X == 0.5 then pos = 1 - c.Position.Y.Scale end end
		if pos >= at then break end
		E.step(1 / 60) target += 1
		assert(target < 1200, "게이지가 목표에 닿지 않음")
	end
	tap()
	local t0, i = E.now, 1
	while cutting() do
		run(1 / 30)
		local t = E.now - t0
		if marks and marks[i] and t >= marks[i] then shot(`{prefix}_{string.format("%04.1f", marks[i])}`) i += 1 end
		if t > 6 and gui.Hatch:FindFirstChildWhichIsA("Frame", true) then
			local open = false
			for _, d in gui.Hatch:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, "눌러서 계속", 1, true) then open = true end end
			if open and gui.Tap:FindFirstChild("Cover") and not (marks and marks[i]) then run(0.6) tap() end
		end
		assert(t < 60, "컷신이 끝나지 않음")
	end
	run(0.5)
	return E.now - t0
end

if process.args[3] == "lib" then return E end

if process.env.RETURNING then
	run(2) assert(not cutting(), "돌아온 사람에게 오프닝이 다시 나옴") shot("returning")
	assert(find(gui.Popup, "받기"), "자리 비운 보상 창이 없음") local c = state().cash
	click("받기") run(1) assert(state().cash > c + 1000, "자리 비운 보상이 들어오지 않음")
	print("통과: 재접속 보상") return
end
---------------------------------------------------------------- 시작
run(0.7)
for _, m in { 1.6, 3.4, 5.4, 7.9, 8.6, 9.8, 12.3, 13.4, 15.4, 17.6, 18.9 } do
	while E.now < 1.2 + m do run(1 / 30) end
	shot(`intro_{string.format("%04.1f", m)}`)
end
local guard = 0
while cutting() do run(0.1) guard += 1 assert(guard < 300, "오프닝이 끝나지 않음") end
print(string.format("오프닝 종료 t=%.1f", E.now))
run(1.5)
shot("hud_step1")
assert(state().tutorial == 1, "튜토리얼 1단계가 아님")
local length = E.play.smash(0.95, { 0.2, 0.6, 0.88, 0.97, 1.15, 1.5, 2.1, 2.6, 3.1, 3.6, 4.3, 4.8, 5.4, 6.2, 7.0, 7.8, 8.6, 9.2 }, "smash1")
print(string.format("첫 판 길이 %.1f초, 펫 %d마리, 최고 깊이 %.1f", length, state().petCount, state().bestDepth))
assert(state().petCount == 1 and state().pets[1].r == 2, "첫 펫 고정 보상이 다름")
assert(state().held == state().pets[1].id and state().rate == 0, "부화한 펫을 들고 있어야 함") run(0.5) shot("holding")
assert(ws:FindFirstChild("Held"), "머리 위에 펫이 보이지 않음")
click("펫 놓기") run(2) assert(state().placedCount == 1 and not ws:FindFirstChild("Held"), "펫을 놓지 못함") shot("first_pet")
guard = 0
while cutting() or state().tutorial < 3 do run(0.1) guard += 1 assert(guard < 200, `튜토리얼 2단계에서 멈춤 ({state().tutorial})`) end
run(0.6) shot("hud_step3")
goto_(E.requireAs("client", client.Smash).plot().Train.Position)
run(0.5)
guard = 0
while state().tutorial == 3 do click("망치 들기!") run(0.3) guard += 1 if guard == 5 then shot("train") end assert(guard < 60, "훈련이 끝나지 않음") end
print("훈련 횟수", guard, "힘", state().power)
run(1)
assert(state().cash >= 50, "모루 살 돈이 없음")
goto_(E.requireAs("client", client.Smash).plot().AnvilPad.Position) run(0.4) shot("anvil_pad") click("모루 사기") run(1)
assert(state().anvil == 2 and state().tutorial == 5, `모루 단계 실패 anvil={state().anvil} tut={state().tutorial}`)
goto_(E.requireAs("client", client.Smash).plot().Altar.Position + V(0, 0, 0)) run(0.6)
E.play.smash(0.5)
run(1.5)
click("펫 놓기") run(0.5) assert(state().placedCount == 2, "두 번째 펫을 놓지 못함")
assert(state().tutorial == 6, `5단계 실패 {state().tutorial}`)
goto_(ws.Map.TrailPad.Position) run(1.2)
shot("shop_trail")
click("$300") run(1.2)
assert(state().trailOwned == 1, "꼬리빛 구매 실패")
goto_(V(-20, 3, 24)) run(1.5)
shot("tutorial_end")
click("출근하기!") run(1.5)
assert(state().tutorial == 8, `튜토리얼이 끝나지 않음 {state().tutorial}`)
shot("hud_free")
print("튜토리얼 완료 t=" .. math.floor(E.now) .. "초")
for _, name in { "index", "bag", "treasure", "settings" } do
	E.fire(gui.Hud:FindFirstChild(name, true), "Activated") run(0.6) shot("panel_" .. name)
	E.fire(gui.Hud:FindFirstChild(name, true), "Activated") run(0.2)
end
goto_(ws.Map.HammerPad.Position) run(1) shot("shop_hammer") goto_(V(-20, 3, 24)) run(0.5)
-- 참고 영상과 같은 자리에서 본 마을
for name, v in {
	map_top = { V(0, 150, -70), V(0, 0, 45) }, map_west = { V(-6, 9, 38), V(-86, 5, 30) }, map_long = { V(60, 9, 30), V(-86, 6, 31) }, map_ranch = { V(66, 10, 8), V(-10, 9, 62) },
	map_south = { V(-22, 9, 52), V(-14, 11, 0) }, map_gate = { V(-31, 8, 30), V(-34, 6.5, 60) }, map_east = { V(-6, 9, 26), V(80, 7, 24) }, map_eggs = { V(4, 9, 32), V(40, 8, 2) },
} do cam().CFrame = rbx.CFrame.lookAt(v[1], v[2]) cam().FieldOfView = if name == "map_top" then 60 else 70 shot(name, { noGui = true, free = true }) end
E.leave(me) run(1)
check("퇴장")
for w in E.warnings do print("경고:", w) end
if OUT then fs.writeFile(OUT .. "/list.txt", table.concat(shots, "\n")) end
print("통과: 접속 → 오프닝 → 튜토리얼 7단계 → 창 6종 → 퇴장")
