-- 한 판의 전체 흐름: 조준 → 내리치기 → 낙하 → 부화 → 보물
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Dive = require(script.Parent:WaitForChild("Dive"))
local Hammers = require(script.Parent:WaitForChild("Hammers"))
local Hatch = require(script.Parent:WaitForChild("Hatch"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local Tap = require(script.Parent:WaitForChild("Tap"))
local UI = require(script.Parent:WaitForChild("UI"))

local Smash = { busy = false, readyAt = 0, combo = 0, onDone = {} }
local plots = nil

local screen = UI.screen("Smash", 42)
screen.Enabled = false
local gaugeBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.69, 0.5), Size = UDim2.fromOffset(110, 440), Parent = screen }))
local gradeBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromOffset(900, 150), Parent = screen }))

local BAR = 400
local bar = UI.panel({ Position = UDim2.fromOffset(24, 0), Size = UDim2.fromOffset(62, BAR), ClipsDescendants = false, Parent = gaugeBox }, Color3.new(1, 1, 1))
bar.UICorner.CornerRadius = UDim.new(0, 14)
UI.make("UIGradient", { Rotation = 90, Parent = bar, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 225, 255)), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(120, 230, 110)),
	ColorSequenceKeypoint.new(0.62, Color3.fromRGB(255, 220, 80)), ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 80, 70)),
}) })
local zoneHeight = math.floor(BAR * (1 - Config.Grades[4].from))
local zone = UI.make("Frame", { Name = "Zone", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, zoneHeight + 4), ZIndex = 2, Parent = bar })
UI.corner(12).Parent = zone
UI.make("UIGradient", { Parent = zone, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 140)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 220, 90)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(110, 235, 160)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 130, 255)),
}) })
local zoneGlow = UI.stroke(UI.Yellow, 0, true)
zoneGlow.Parent = zone
local marker = UI.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(92, 16), ZIndex = 5, Parent = bar }, Color3.new(1, 1, 1))
marker.UICorner.CornerRadius = UDim.new(0, 8)
local hint = UI.text({ Text = "탭!", TextSize = 34, Size = UDim2.fromOffset(300, 40), Position = UDim2.fromOffset(-95, BAR + 6), Parent = gaugeBox }, 4)

function Smash.plot()
	if not plots then
		local map = workspace:WaitForChild("Map", 60)
		plots = map:WaitForChild("Plots")
	end
	return plots:WaitForChild(Net.state.plot)
end

local function showGrade(cut, grade)
	gradeBox:ClearAllChildren()
	UI.autoScale(gradeBox)
	local g = Config.Grades[grade]
	local holder = UI.group({ Size = UDim2.fromScale(1, 1), Parent = gradeBox })
	UI.text({ Text = g.name, TextColor3 = g.color, TextSize = 74, Size = UDim2.new(1, 0, 0, 92), Weight = Enum.FontWeight.Heavy, Parent = holder }, 6)
	Smash.combo = if grade >= 4 then Smash.combo + 1 else 0
	local sub = `깊이 ×{g.mult}`
	if Smash.combo >= 2 then
		sub ..= `   ·   {Smash.combo}번 연속 완벽!`
	end
	UI.text({ Text = sub, TextSize = 30, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 94), Parent = holder }, 3)
	UI.pop(holder, 0.2, 0.35)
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
	local st, result, failure = nil, nil, nil
	local success, err = xpcall(function()
		st = Stage.new(cut, Smash.plot())
		local index = Net.state.hammer
		local tool = st:tool(if index <= 2 then index else 1)
		st:egg(0, 0.8)
		st:grip(tool, 25)
		Sound.scene("tense")
		cut:look(st:at(10.5, 5.8, -10), st:at(-0.6, 3.6, 1.6), 58)
		cut:pan(info.period * 2, st:at(9.4, 4.6, -8.6), st:at(-0.6, 3.5, 1.6), 55, Enum.EasingStyle.Sine)
		gradeBox:ClearAllChildren()
		UI.autoScale(gradeBox)
		screen.Enabled = true
		gaugeBox.Visible = true
		if guide then
			cut:say(guide)
		end
		hint.Text = "탭!"

		-- 조준: 흰 막대가 오르내립니다.
		local stopped = false
		local lastTick = 0
		cut:also(function()
			while not stopped do
				local pos = Formulas.gaugePos(os.clock() - began, info.period)
				marker.Position = UDim2.new(0.5, 0, 1 - pos, 0)
				local hot = pos >= Config.Grades[4].from
				zoneGlow.Thickness = if hot then 7 else 0
				marker.BackgroundColor3 = if hot then UI.Yellow else Color3.new(1, 1, 1)
				st:grip(tool, 25 + pos * 16)
				if math.abs(pos - lastTick) > 0.12 then
					lastTick = pos
					Sound.play("click", 0.7 + pos * 0.8, 0.45)
				end
				task.wait()
			end
		end)
		local at = Tap.wait(11)
		stopped = true
		local elapsed = (at or os.clock()) - began
		local pos = Formulas.gaugePos(elapsed, info.period)
		marker.Position = UDim2.new(0.5, 0, 1 - pos, 0)
		showGrade(cut, Formulas.gradeIndex(pos))
		cut:say(nil)
		task.spawn(function()
			local good, value = Net.call("smashHit", elapsed)
			if good then
				result = value
				Smash.readyAt = os.clock() + value.wait
			else
				failure = value
			end
		end)
		cut:wait(0.45)
		while not result and not failure do
			task.wait()
		end
		if failure then
			return
		end
		task.delay(0.3 / cut.speed, function()
			gaugeBox.Visible = false
		end)
		task.delay(0.75 / cut.speed, function()
			gradeBox:ClearAllChildren()
			UI.autoScale(gradeBox)
		end)

		-- 내리치기
		if result.hammer > 2 then
			tool:Destroy()
			tool = st:tool(result.hammer)
			tool:PivotTo(st.A * CFrame.new(0, 200, 0))
		end
		Hammers[result.hammer](cut, st, tool)
		screen.Enabled = false
		st:impact(result.hammer + (if result.grade >= 4 then 2 else 0), Config.Grades[result.grade].color)
		tool:Destroy()
		cut:flash(Color3.fromRGB(40, 26, 20), 0.05, 0.3)
		-- 여기서부터 건너뛸 수 있습니다.
		cut:allowSkip()
		Dive.play(cut, result)
		if Hatch.tier(result.pet) >= 4 then
			cut.skipped = false -- 영웅·전설 장면은 건너뛰던 중에도 보여 줍니다.
		end
		Hatch.play(cut, st, result)
		cut.skipped = false
		if result.treasure then
			Hatch.treasure(cut, st, result.treasure)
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
	done(result)
	return failure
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
