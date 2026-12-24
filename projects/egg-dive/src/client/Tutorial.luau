-- 튜토리얼 7단계와, 끝난 뒤의 다음 목표 안내
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Kit = require(Shared:WaitForChild("Kit"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Intro = require(script.Parent:WaitForChild("Intro"))
local Net = require(script.Parent:WaitForChild("Net"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Ranch = require(script.Parent:WaitForChild("Ranch"))
local Smash = require(script.Parent:WaitForChild("Smash"))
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
local stem = kit:block(V(1.1, 2.6, 1.1), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })
local headA = kit:wedge(V(1.1, 1.8, 1.6), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })
local headB = kit:wedge(V(1.1, 1.8, 1.6), V(0, 0, 0), YELLOW, { mat = Enum.Material.Neon, shadow = false })

local function drawGuide()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target = Tutorial.target
	if not target or not root or Cinematic.active or Panels.current then
		kit.model.Parent = nil
		return
	end
	kit.model.Parent = Workspace
	local t = os.clock()
	local top = target + V(0, 7.5 + math.sin(t * 5) * 0.8, 0)
	stem.CFrame = CFrame.new(top + V(0, 2.4, 0)) * CFrame.Angles(0, t * 2, 0)
	local spin = CFrame.new(top) * CFrame.Angles(0, t * 2, 0) * CFrame.Angles(math.rad(180), 0, 0)
	headA.CFrame = spin * CFrame.new(0, 0, -0.8)
	headB.CFrame = spin * CFrame.Angles(0, math.rad(180), 0) * CFrame.new(0, 0, -0.8)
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
	[1] = { text = "아래 '내리치기!' 버튼을 눌러 보세요", sub = "튜토리얼 1/6 · 알을 땅속으로 떨어뜨리는 버튼이에요", done = function(s) return s.smashes >= 1 end },
	[2] = { text = "첫 펫을 만나 보세요", sub = "튜토리얼 2/6", done = function(s) return s.petCount >= 1 end },
	[3] = { text = "모루 옆에서 망치를 들어 힘을 키우세요", sub = "튜토리얼 3/6 · 힘이 셀수록 알이 더 깊이 내려가요", at = function() return marker("Train") end, done = function(s) return s.power >= 3 end, progress = function(s) return (s.power - 1 + s.xp / s.xpNeed) / 2 end },
	[4] = { text = "파란 '모루 강화' 버튼을 눌러 돌 모루를 사세요", sub = "튜토리얼 4/6 · 한 번에 얻는 경험치가 10에서 35로 늘어요", at = function() return marker("Train") end, done = function(s) return s.anvil >= 2 end },
	[5] = { text = "힘이 세졌어요! 다시 내리쳐 보세요", sub = "튜토리얼 5/6 · 막대가 무지개 칸에 있을 때 누르면 더 깊이 가요", done = function(s) return s.smashes >= 2 end },
	[6] = { text = "꼬리빛 가게에서 '민들레 홀씨'를 사세요", sub = "튜토리얼 6/6 · 앞으로 훈련 경험치가 1.5배가 돼요", at = function() return pad("TrailPad") end, done = function(s) return s.trailOwned >= 1 end },
	[7] = { text = "잘하셨어요!", sub = "", done = function() return true end },
}

function Tutorial.step()
	local s = Net.state
	return if s.tutorial <= LAST then s.tutorial else nil
end

-- 첫 판의 조준 안내 문장
function Tutorial.smashGuide()
	local step = Tutorial.step()
	if step == 1 then
		return "흰 막대가 맨 위 무지개 칸에 들어올 때 누르세요!"
	elseif step == 5 then
		return "무지개 칸에 딱 맞추면 깊이 1.2배!"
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
		}, "시작하기!", function()
			closed = true
		end)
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

local function nextGoal(s)
	for i, layer in Config.Layers do
		if i > s.bestLayer then
			local need = math.ceil(layer.depth / (4 * Config.Grades[4].mult * (1 + s.boosts.depth)))
			if s.power >= need then
				Hud.goal(`이제 {i}층 '{layer.name}'에 갈 수 있어요!`, "'완벽해요'를 노려서 내리쳐 보세요", 1)
			else
				Hud.goal(`다음 목표: {i}층 '{layer.name}' ({Format.comma(layer.depth)} m)`, `힘 {Format.comma(need)} 이 되면 갈 수 있어요 · 지금 {Format.comma(s.power)}`, s.power / need)
			end
			return
		end
	end
	local found = 0
	for _ in s.seen do
		found += 1
	end
	Hud.goal(if found >= 35 then "도감 완성! 최고 깊이에 도전하세요" else `도감을 완성해 보세요 ({found} / 35)`, `최고 기록 {Format.comma(s.bestDepth)} m`, found / 35)
end

function Tutorial.refresh(s)
	local step = Tutorial.step()
	if step then
		local def = STEPS[step]
		Tutorial.target = if def.at then def.at() else nil
		Hud.goal(def.text, def.sub, if def.progress then def.progress(s) else (step - 1) / 6, true)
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
