-- 튜토리얼 7단계와, 끝난 뒤의 다음 목표 안내
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Kit = require(Shared:WaitForChild("Kit"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Intro = require(script.Parent:WaitForChild("Intro"))
local Net = require(script.Parent:WaitForChild("Net"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Ranch = require(script.Parent:WaitForChild("Ranch"))
local Smash = require(script.Parent:WaitForChild("Smash"))
local Story = require(script.Parent:WaitForChild("Story"))
local Sound = require(script.Parent:WaitForChild("Sound"))

local Tutorial = { target = nil, highlight = nil }
local V = Vector3.new
local LAST = 7

-- 바닥 화살표 길 + 목적지 위에서 통통 튀는 화살표
local kit = Kit.new("Guide")
local YELLOW = Color3.fromRGB(255, 226, 90)
local chevrons = {}
for i = 1, 9 do
	chevrons[i] = {}
	for s = -1, 1, 2 do
		chevrons[i][s] = kit:block(V(0.5, 0.14, 2), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })
	end
end
local stem = kit:block(V(0.6, 1.2, 0.6), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })
local headA = kit:wedge(V(0.6, 1, 0.9), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })
local headB = kit:wedge(V(0.6, 1, 0.9), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })

local function drawGuide()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target = Tutorial.target
	local arrived = target and root and V(root.Position.X - target.X, 0, root.Position.Z - target.Z).Magnitude < 9
	Hud.point(if Cinematic.active or Panels.current or arrived then nil else target)
	if not target or not root or Cinematic.active or Panels.current then
		kit.model.Parent = nil
		return
	end
	kit.model.Parent = Workspace
	local t = os.clock()
	for _, part in { stem, headA, headB } do -- 도착하면 화면을 가리지 않게 숨김
		part.Transparency = if arrived then 1 else 0
	end
	local top = target + V(0, 3.4 + math.sin(t * 5) * 0.4, 0)
	stem.CFrame = CFrame.new(top + V(0, 1.1, 0)) * CFrame.Angles(0, t * 2, 0)
	local spin = CFrame.new(top) * CFrame.Angles(0, t * 2, 0) * CFrame.Angles(math.rad(180), 0, 0)
	headA.CFrame = spin * CFrame.new(0, 0, -0.45)
	headB.CFrame = spin * CFrame.Angles(0, math.rad(180), 0) * CFrame.new(0, 0, -0.45)
	local from = V(root.Position.X, 0.5, root.Position.Z)
	local to = V(target.X, 0.5, target.Z)
	local delta = to - from
	local distance = delta.Magnitude
	for i, pair in chevrons do
		local along = ((i - 1) * 5 + t * 9 % 5) + 3
		local visible = distance > 7 and along < distance - 3
		for s, part in pair do
			part.Transparency = if visible then 0.1 else 1
			if visible then
				local at = from + delta.Unit * along
				part.CFrame = CFrame.lookAt(at, at + delta) * CFrame.Angles(0, math.rad(s * 38), 0) * CFrame.new(s * 0.1, 0, 0.9)
			end
		end
	end
end

local function marker(name)
	return Smash.plot():WaitForChild(name).Position
end
local function pad(name)
	return (Workspace:WaitForChild("Map"):WaitForChild(name) :: BasePart).Position
end

local STEPS = {
	[1] = { done = function(s) return s.smashes >= 1 end },
	[2] = { at = function() return marker("Ranch") end, done = function(s) return s.placedCount >= 1 end },
	[3] = { at = function() return marker("Train") end, done = function(s) return s.power >= 3 end, progress = function(s) return (s.power - 1 + s.xp / s.xpNeed) / 2 end },
	[4] = { at = function() return marker("AnvilPad") end, done = function(s) return s.anvil >= 2 end },
	[5] = { done = function(s) return s.smashes >= 2 end },
	[6] = { at = function() return pad("TrailPad") end, done = function(s) return s.trailOwned >= 1 end },
	[7] = { done = function() return true end },
}

function Tutorial.step()
	local s = Net.state
	return if s.tutorial <= LAST then s.tutorial else nil
end

-- 첫 판의 조준 안내 문장
function Tutorial.smashGuide()
	local step = Tutorial.step()
	if step == 1 then
		return "흰 막대가 별에 닿을 때 눌러!"
	elseif step == 5 then
		return "별에 딱 맞추면 깊이 1.2배다!"
	end
	return nil
end

local working = false
local function advance()
	local step = Tutorial.step()
	if not step or working or Smash.busy or Cinematic.active then
		return
	end
	if not STEPS[step].done(Net.state) then
		return
	end
	working = true
	if step == 2 then
		local tries = 0
		while not Ranch.firstPet(Smash.plot()) and tries < 40 do
			tries += 1
			task.wait(0.1)
		end
		Intro.firstPet(Ranch.firstPet(Smash.plot()))
	elseif step == 7 then
		Sound.play("win")
		local closed = false
		Panels.popup("준비 끝! 이것만 기억하세요", {
			"⛏️ 깊은 층일수록 돈을 훨씬 많이 버는 펫이 나와요",
			"🎲 망치를 바꾸면 주사위가 늘어 희귀한 펫이 잘 나와요",
			"💎 층마다 숨은 보물이 하나씩, 효과는 영원해요",
		}, "출근하기!", function()
			closed = true
		end, "t_ready", "b_start")
		while not closed do
			task.wait(0.1)
		end
	else
		Sound.play("win", 1.1)
	end
	local ok = Net.call("tutorial", step)
	if ok and step == 5 then
		Hud.toast(`꼬리빛 값으로 ${Config.TutorialReward} 을 받았어요!`, Color3.fromRGB(104, 214, 92))
	end
	task.wait(0.3)
	working = false
end

-- 지금 살 수 있는 것이 있으면 그곳으로 안내합니다.
local function shopping(s)
	local anvil, trail, hammer = Config.Anvils[s.anvil + 1], Config.Trails[s.trailOwned + 1], Config.Hammers[s.hammerOwned + 1]
	if s.placedCount >= s.slotsTotal and s.slots < Config.MaxSlots and s.cash >= Formulas.slotCost(s.slots) and s.petCount > s.placedCount then
		return "목장이 좁다! 초록 발판에서 넓혀!", `${Format.short(Formulas.slotCost(s.slots))} · 펫을 한 마리 더 놓을 수 있어요`, marker("SlotPad"), "목장 자리를 넓히세요!"
	elseif hammer and s.cash >= hammer.cost then
		return `돈 모았네! {Format.josa(hammer.name, "을", "를")} 사 와!`, `망치 공방 ${Format.short(hammer.cost)} · 행운 약 ×{Formulas.luckText(hammer.dice)}`, pad("HammerPad"), `{Format.josa(hammer.name, "을", "를")} 사세요!`
	elseif trail and s.cash >= trail.cost then
		return `꼬리빛 가게 가서 '{trail.name}' 사 와!`, `${Format.short(trail.cost)} · 훈련 경험치 ×{trail.mult}`, pad("TrailPad"), "꼬리빛을 사세요!"
	elseif anvil and s.cash >= anvil.cost then
		return `{Format.josa(anvil.name, "을", "를")} 들여놓자! 노란 발판이야!`, `${Format.short(anvil.cost)} · 들 때마다 경험치 +{Format.short(anvil.xp)}`, marker("AnvilPad"), "모루를 바꾸세요!"
	end
	return nil
end

local function nextGoal(s)
	if s.held then
		Tutorial.target = marker("Ranch")
		Hud.goal("펫 들고 어디 가! 목장에 내려놔!", "목장 앞에서 '펫 놓기'를 누르세요 · 놓은 펫만 돈을 벌어요", nil, false, nil)
		return
	end
	local title, sub, target, short = shopping(s)
	if title then
		Tutorial.target = target
		Hud.goal(title, sub, nil, false, short)
		-- 새 모루를 살 수 있으면 위쪽 띠에서 바로 살 수 있게
		local anvil = Config.Anvils[s.anvil + 1]
		if anvil and s.cash >= anvil.cost then
			Hud.offer(anvil)
		end
		return
	end
	for i, layer in Config.Layers do
		if i > s.bestLayer then
			local need = math.ceil(layer.depth / (4 * Config.Grades[4].mult * (1 + s.boosts.depth)))
			if s.power >= need then
				Hud.goal(`야, 이제 {i}층 갈 수 있어! 얼른 내리쳐!`, `'{layer.name}' {Format.comma(layer.depth)} m · '완벽해!!'를 노리면 더 깊이 가요`, 1)
			else
				Hud.goal(`다음은 {i}층 '{layer.name}'이다! 힘 키워!`, `힘 {Format.comma(need)} 이 되면 갈 수 있어요 · 지금 {Format.comma(s.power)}`, s.power / need)
			end
			return
		end
	end
	local found = 0
	for _ in s.seen do
		found += 1
	end
	Hud.goal(if found >= 35 then "다 주웠네! …고맙다, 알바." else `아직 {35 - found}마리 남았다! 다 주워 와!`, `도감 {found} / 35 · 최고 기록 {Format.comma(s.bestDepth)} m`, found / 35)
end

function Tutorial.refresh(s)
	local step = Tutorial.step()
	if step then
		local def = STEPS[step]
		Tutorial.target = if def.at then def.at() else nil
		Hud.goal(Story.Steps[step][1], Story.Steps[step][2], if def.progress then def.progress(s) else (step - 1) / 6, true, Story.Steps[step][3])
		task.spawn(advance)
	else
		Tutorial.target = nil
		nextGoal(s)
	end
end

function Tutorial.start()
	Hud.onSkipTutorial = function()
		Panels.popup("안내를 건너뛸까요?", { "나중에 다시 볼 수는 없어요." }, "건너뛰기", function()
			Net.call("tutorial", "skip")
		end)
	end
	table.insert(Smash.onDone, function()
		task.wait(0.4)
		Tutorial.refresh(Net.state)
	end)
	RunService.PreRender:Connect(drawGuide)
end

return Tutorial
