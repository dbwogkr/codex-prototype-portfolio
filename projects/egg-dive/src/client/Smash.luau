-- 한 판의 전체 흐름: 조준 → 내리치기 → 낙하 → 부화 → 보물
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Carry = require(script.Parent:WaitForChild("Carry"))
local Dive = require(script.Parent:WaitForChild("Dive"))
local Hammers = require(script.Parent:WaitForChild("Hammers"))
local Hatch = require(script.Parent:WaitForChild("Hatch"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local Story = require(script.Parent:WaitForChild("Story"))
local Tap = require(script.Parent:WaitForChild("Tap"))
local UI = require(script.Parent:WaitForChild("UI"))

-- hatching: 장면에서 나간 뒤 부화를 기다리는 동안의 정보 { from, untilTime }
local Smash = { busy = false, readyAt = 0, combo = 0, onDone = {}, hatching = nil }
local plots = nil

local screen = UI.screen("Smash", 42)
screen.Enabled = false
-- 자리: 화면 너비의 65.6%, 높이의 26~76%. 글자(탭!, 판정)는 그 바로 아래
local gaugeBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.656, 0.51), Size = UDim2.fromOffset(110, 370), Parent = screen }))
local gradeBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.656, 0.82), Size = UDim2.fromOffset(420, 60), Parent = screen }))

local BAR = 356
local bar = UI.panel({ Name = "Gauge", Position = UDim2.fromOffset(12, -7), Size = UDim2.fromOffset(86, BAR + 24), Parent = gaugeBox }, UI.Night, 0.8)
local track = UI.make("Frame", { Name = "Track", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(70, BAR), ZIndex = 2, ClipsDescendants = false, Parent = bar }, { UI.corner(12) })
local trackColor = UI.make("UIGradient", { Rotation = 90, Parent = track })
local NORMAL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 240, 190)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(190, 235, 110)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 190, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 70, 60)),
})
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 130)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 240, 150)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 190, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 110, 255)),
})
trackColor.Color = NORMAL
local zoneHeight = math.floor(BAR * (1 - Config.Grades[4].from))
local zone = UI.make("Frame", { Name = "Zone", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, zoneHeight + 4), ZIndex = 4, Parent = track }, { UI.corner(10) })
UI.make("UIGradient", { Parent = zone, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 140)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 220, 90)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(110, 235, 160)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 130, 255)),
}) })
local zoneGlow = UI.stroke(UI.Yellow, 0, true)
zoneGlow.Parent = zone
local marker = UI.pill({ Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(106, 26), ZIndex = 7, Parent = track }, Color3.new(1, 1, 1), 0.42)
local hint = nil
local function showHint()
	UI.reset(gradeBox)
	trackColor.Color = NORMAL
	hint = UI.word("b_tap", "탭!", 42, { Name = "Hint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gradeBox }, 200)
end

function Smash.plot()
	if not plots then
		local map = workspace:WaitForChild("Map", 60)
		plots = map:WaitForChild("Plots")
	end
	return plots:WaitForChild(Net.state.plot)
end

local function showGrade(cut, grade)
	UI.reset(gradeBox)
	local g = Config.Grades[grade]
	local word = UI.word(`g_{grade}`, g.name, if grade >= 4 then 52 else 46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gradeBox }, 400)
	UI.pop(word, 2, 0.25)
	Smash.combo = if grade >= 4 then Smash.combo + 1 else 0
	if Smash.combo >= 2 or grade >= 4 then
		UI.text({ Text = if Smash.combo >= 2 then `{Smash.combo}번 연속! 깊이 ×{g.mult}` else `깊이 ×{g.mult}`, TextSize = 18, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -8), Weight = Enum.FontWeight.Heavy, Parent = gradeBox }, 3)
	end
	if grade >= 4 then -- 막대가 무지개로 차오르고 별이 둘러쌈
		trackColor.Color = RAINBOW
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2
			local star = UI.icon("u_star5", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(34, 34), ImageColor3 = UI.Yellow, ZIndex = 8, Parent = bar }, "⭐")
			UI.tween(star, 0.35, { Position = UDim2.new(0.5, math.cos(a) * 66, 0, math.sin(a) * 34) }, Enum.EasingStyle.Back)
			task.delay(1.2, star.Destroy, star)
		end
	end
	if grade >= 4 then
		Sound.play("chimeBig", 0.9 + math.min(Smash.combo, 6) * 0.1)
		cut:flash(g.color, 0, 0.35, 0.45)
		cut:shake(0.8, 0.25)
	elseif grade == 1 then
		Sound.play("swish", 0.6)
	else
		Sound.play("chime", 0.8 + grade * 0.1)
	end
end

-- 부화한 펫을 머리 위로 들고, 자리가 없으면 물어봅니다.
local function deliver(result)
	if result.pet.v > 1 or result.pet.z > 1 or result.pet.r >= 4 then
		Hud.lucky(Hatch.richName(result.pet), Hatch.odds(result.odds), Config.Rarities[result.pet.r].color)
	end
	Carry.take(result.pet.id)
	if Net.state.placedCount >= Net.state.slotsTotal and Carry.onFull then
		Carry.onFull()
	end
end

local function done(result)
	Smash.busy = false
	for _, fn in Smash.onDone do
		task.spawn(fn, result)
	end
end

-- guide: 튜토리얼 첫 판에서 보여 줄 안내 문장
function Smash.start(guide)
	if Smash.busy or Cinematic.active then
		return
	end
	if os.clock() < Smash.readyAt then
		return
	end
	Smash.busy = true
	local ok, info = Net.call("smashBegin")
	if not ok then
		done(nil)
		return info
	end
	local began = os.clock()
	local cut = Cinematic.begin({ skip = false })
	cut:allowExit()
	local st, result, failure = nil, nil, nil
	local hitAt = 0
	local success, err = xpcall(function()
		st = Stage.new(cut, Smash.plot())
		local index = Net.state.hammer
		local tool = st:tool(if index <= 2 then index else 1, 1.18)
		st:egg(0, 0.57)
		st:hold(tool, 0, index == 2)
		st:blur(17)
		Sound.scene("tense")
		st:shot("aim")
		showHint()
		screen.Enabled = true
		gaugeBox.Visible = true
		if guide then
			cut:boss(guide)
		end

		-- 조준: 흰 막대가 오르내립니다.
		local stopped = false
		local lastTick = 0
		cut:also(function()
			while not stopped do
				local pos = Formulas.gaugePos(os.clock() - began, info.period)
				marker.Position = UDim2.new(0.5, 0, 1 - pos, 0)
				local hot = pos >= Config.Grades[4].from
				zoneGlow.Thickness = if hot then 7 else 0
				UI.paint(marker, if hot then UI.Yellow else Color3.new(1, 1, 1))
				if hint then
					hint.Rotation = math.sin(os.clock() * 9) * 4
				end
				st:hold(tool, math.sin(os.clock() * 3) * 2, index == 2)
				if math.abs(pos - lastTick) > 0.12 then
					lastTick = pos
					Sound.play("click", 0.7 + pos * 0.8, 0.45)
				end
				task.wait()
			end
		end)
		local at = Tap.wait(11, function()
			return cut.exited
		end)
		stopped = true
		if cut.exited then -- 치기 전에 나가면 없던 일로
			return
		end
		hitAt = os.clock()
		local elapsed = (at or os.clock()) - began
		local pos = Formulas.gaugePos(elapsed, info.period)
		marker.Position = UDim2.new(0.5, 0, 1 - pos, 0)
		showGrade(cut, Formulas.gradeIndex(pos))
		cut:boss(nil)
		task.spawn(function()
			local good, value = Net.call("smashHit", elapsed)
			if good then
				result = value
				Smash.readyAt = os.clock() + value.wait
			else
				failure = value
			end
		end)
		cut:wait(0.12)
		while not result and not failure do
			task.wait()
		end
		if failure then
			return
		end

		-- 내리치기
		if result.hammer > 1 then -- 긴 장면에서는 막대를 먼저 치웁니다.
			task.delay(0.35 / cut.speed, function()
				screen.Enabled = false
			end)
		end
		if result.hammer > 2 then
			tool:Destroy()
			tool = st:tool(result.hammer)
			tool:PivotTo(st.A * CFrame.new(0, 200, 0))
		end
		Hammers[result.hammer](cut, st, tool)
		screen.Enabled = false
		st:impact(result.hammer + (if result.grade >= 4 then 2 else 0), Config.Grades[result.grade].color)
		tool:Destroy()
		cut:flash(Color3.fromRGB(40, 26, 20), 0.02, 0.2)
		if not cut.exited then
			Dive.play(cut, result)
		end
		if not cut.exited then
			Hatch.play(cut, st, result)
		end
		if result.treasure and not cut.exited then
			Hatch.treasure(cut, st, result.treasure)
			result.treasureSeen = true
		end
		if result.isNew and result.pet.l == 7 and result.pet.r == 5 and not cut.exited then
			result.reunited = true
			Story.reunion(cut, st, Smash.plot())
		end
	end, function(message)
		return `{message}\n{debug.traceback()}`
	end)
	screen.Enabled = false
	Dive.close()
	Hatch.close()
	cut:finish()
	if st then
		st:restore()
	end
	Sound.scene("lobby")
	if not success then
		warn("컷신 오류:", err)
	end
	if not result then
		done(nil)
		return failure
	end
	if cut.exited and not result.revealed then
		-- 밖에서 기다리는 시간: 장면을 끝까지 본 것과 비슷하게
		local total = 7 + result.layer * 0.5 + Hatch.tier(result.pet) * 1.1
		local wait = math.max(2.5, total - (os.clock() - hitAt))
		Smash.hatching = { from = os.clock(), untilTime = os.clock() + wait }
		task.wait(wait)
		Smash.hatching = nil
		local tier = Hatch.tier(result.pet)
		if tier >= 3 then
			Hud.shout(`r_{result.pet.r}`, Config.Rarities[result.pet.r].name)
		end
		Sound.play(if tier >= 4 then "fanfare" elseif tier >= 2 then "chimeBig" else "chime")
		Hud.toast(`{string.gsub(Hatch.richName(result.pet), "<[^>]+>", "")} · {Hatch.odds(result.odds)}`, Config.Rarities[tier].color:Lerp(UI.Ink, 0.45))
	end
	if result.newLayer and cut.exited then
		Hud.toast(`새로운 층! {Config.Layers[result.layer].name}`, UI.Purple)
	end
	if result.treasure and not result.treasureSeen then
		Sound.play("win")
		Hud.toast(`보물 발견! {Config.Treasures[result.treasure].name} · {Config.Treasures[result.treasure].desc}`, UI.Purple)
	end
	if result.isNew and result.pet.l == 7 and result.pet.r == 5 and not result.reunited then
		-- 결말은 놓치지 않게, 나가 있었어도 보여 줍니다.
		local scene = Cinematic.begin({ skip = false })
		local stage = Stage.new(scene, Smash.plot())
		local good, trouble = xpcall(Story.reunion, debug.traceback, scene, stage, Smash.plot())
		scene:finish()
		stage:restore()
		if not good then
			warn("결말 장면 오류:", trouble)
		end
	end
	deliver(result)
	done(result)
	return nil
end

-- 자동 내리치기: 컷신 없이 결과만 알려 줍니다.
function Smash.auto()
	if Smash.busy or os.clock() < Smash.readyAt then
		return nil
	end
	local ok, value = Net.call("smashAuto")
	if ok then
		Smash.readyAt = os.clock() + value.wait
		return value
	end
	Smash.readyAt = os.clock() + 1
	return nil, if value ~= "wait" then value else nil
end

return Smash
