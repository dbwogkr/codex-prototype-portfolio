-- 오프닝 컷신 (약 16초, 건너뛰기 가능)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Shaft = require(script.Parent:WaitForChild("Shaft"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Intro = {}
local V = Vector3.new
local E = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)

local screen = UI.screen("Intro", 55)
local titleBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(1000, 260), Parent = screen }))

local function title()
	titleBox:ClearAllChildren()
	UI.autoScale(titleBox)
	local g = UI.group({ Size = UDim2.fromScale(1, 1), Parent = titleBox })
	local t = UI.text({ Text = Config.GameName, TextSize = 100, TextColor3 = WHITE, Size = UDim2.new(1, 0, 0, 160), Weight = Enum.FontWeight.Heavy, Parent = g }, 9)
	UI.gradient(Color3.fromRGB(255, 240, 140), Color3.fromRGB(255, 130, 90)).Parent = t
	UI.text({ Text = "내리치고, 뚫고, 깨워라!", TextSize = 38, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 166), Parent = g }, 4)
	UI.pop(g, 0.1, 0.6)
end

function Intro.play(plot)
	if Cinematic.active then
		return
	end
	local cut = Cinematic.begin({ speed = 1 })
	local ok, err = xpcall(function()
		-- 1. 마을 하늘: 거대한 알과 제목
		Sound.scene("lobby")
		cut:look(V(150, 96, 150), V(0, 20, 0), 60)
		cut:pan(4.6, V(-52, 26, 58), V(0, 12, 0), 56, E.Sine)
		cut:wait(0.9)
		title()
		Sound.play("fanfare")
		cut:wait(3.4)
		titleBox:ClearAllChildren()
		UI.autoScale(titleBox)

		-- 2. 펫들이 목장에서 뛰놀기
		local ranch = plot:WaitForChild("Ranch").CFrame
		local pets = {}
		for i, p in { { 1, 3 }, { 2, 1 }, { 4, 4 }, { 3, 4 }, { 5, 1 }, { 1, 5 } } do
			local m = PetBuilder.build(p[1], p[2])
			m.Parent = cut.folder
			pets[i] = m
		end
		local dance = cut:also(function()
			while not cut.done do
				local t = os.clock()
				for i, m in pets do
					local x = -12.5 + (i - 1) * 5
					m:PivotTo(ranch * CFrame.new(x, math.abs(math.sin(t * 6 + i * 0.8)) * 1.8, i % 2 * 3) * CFrame.Angles(0, math.sin(t * 3 + i) * 0.4, 0))
				end
				task.wait()
			end
		end)
		cut:flash(WHITE, 0, 0.3)
		Sound.play("horn")
		cut:look((ranch * CFrame.new(-13, 5, -17)).Position, (ranch * CFrame.new(-3, 2.4, 0)).Position, 58)
		cut:pan(3, (ranch * CFrame.new(13, 5, -17)).Position, (ranch * CFrame.new(3, 2.4, 0)).Position, 58, E.Sine)
		cut:say("펫이 많을수록 돈을 많이 벌어요")
		cut:wait(3)
		task.cancel(dance)

		-- 3. 땅속 일곱 층을 단숨에 통과
		Shaft.show(true)
		Sound.scene("dive", 7)
		cut:flash(WHITE, 0.04, 0.3)
		cut:say("땅속에는 일곱 개의 세계가 있고…")
		local egg = EggBuilder.build(7)
		egg.Parent = cut.folder
		local last = 0
		cut:anim(4.2, function(t)
			local progress = 1 + 6.55 * t
			local pos = Shaft.position(progress)
			egg:PivotTo(CFrame.new(pos) * CFrame.Angles(t * 14, t * 24, 0))
			cut.cf = CFrame.lookAt(pos + V(math.sin(t * 5) * 14, 9, -36), pos + V(0, -4, 0))
			cut.fov = 74
			local layer = math.floor(progress)
			if layer ~= last then
				last = layer
				Sound.play("smash", 0.9 + layer * 0.06, 0.7)
				cut:flash(Config.Layers[math.min(layer, 7)].glow, 0, 0.2, 0.35)
				cut:shake(1.4, 0.3)
			end
		end, E.Quad, Enum.EasingDirection.InOut)
		egg:Destroy()

		-- 4. 맨 아래에서 잠든 별의 용이 눈을 뜬다
		Sound.scene("silent")
		cut:say("맨 아래에는… 무언가 잠들어 있어요")
		local home = CFrame.new(Shaft.position(7.55) + V(0, -7, 0))
		local shadow = PetBuilder.build(7, 5, { silhouette = true, scale = 3 })
		shadow:PivotTo(home)
		shadow.Parent = cut.folder
		cut:look(home.Position + V(0, 5, -30), home.Position + V(0, 7, 0), 50)
		cut:pan(2.4, home.Position + V(0, 7, -21), home.Position + V(0, 8, 0), 46, E.Sine)
		cut:wait(1.7)
		local eyes = cut:kit("Eyes", home)
		for s = -1, 1, 2 do
			eyes:ball(V(1.7, 2, 0.8), V(s * 2.16, 9.36, -6.3), Color3.fromRGB(255, 230, 110), { mat = Enum.Material.Neon, shadow = false })
		end
		Sound.play("hit", 0.6)
		cut:shake(1.2, 0.5)
		cut:wait(0.9)
		cut:flash(WHITE, 0.1, 0.5)
		Sound.play("boom", 0.8)
		cut:say(nil)
	end, function(message)
		return `{message}\n{debug.traceback()}`
	end)
	titleBox:ClearAllChildren()
	UI.autoScale(titleBox)
	Shaft.show(false)
	cut:finish()
	Sound.scene("lobby")
	if not ok then
		warn("오프닝 오류:", err)
	end
end

-- 첫 펫이 목장에 도착하는 짧은 장면 (튜토리얼)
function Intro.firstPet(pet, base)
	if Cinematic.active or not pet then
		return
	end
	local cut = Cinematic.begin({ speed = 1 })
	local ok, err = xpcall(function()
		local toward = base.LookVector
		local began = os.clock()
		local at = pet.model:GetPivot().Position
		cut:also(function() -- 돌아다니는 펫을 따라갑니다.
			while not cut.done do
				local t = math.min(1, (os.clock() - began) / 1.8)
				local ease = 1 - (1 - t) ^ 3
				at = at:Lerp(pet.model:GetPivot().Position, 0.12)
				cut.cf = CFrame.lookAt(at + toward * (26 - 14 * ease) + V(7 - 3 * ease, 13 - 8.5 * ease, 0), at + V(0, 1.8, 0))
				cut.fov = 58 - 8 * ease
				task.wait()
			end
		end)
		cut:say("방금 태어난 펫이 목장에 왔어요!")
		Sound.play("horn")
		cut:confetti(at + V(0, 7, 0), 40, 20)
		cut:wait(2.4)
		cut:say("펫은 가만히 두어도 1초마다 돈을 벌어요", UI.Green)
		Sound.play("coin")
		cut:wait(2.6)
	end, debug.traceback)
	cut:finish()
	if not ok then
		warn("첫 펫 장면 오류:", err)
	end
end

return Intro
