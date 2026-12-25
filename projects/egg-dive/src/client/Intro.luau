-- 오프닝: 만화책 네 컷이 펼쳐지고, 마지막 컷 속으로 빨려 들어가면 게임 속 세상입니다. (약 21초, 건너뛰기 가능)
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Shaft = require(script.Parent:WaitForChild("Shaft"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local Story = require(script.Parent:WaitForChild("Story"))
local UI = require(script.Parent:WaitForChild("UI"))

local Intro = {}
local V = Vector3.new
local E = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)

---------------------------------------------------------------- 만화책
local comic = UI.screen("Comic", 47)
comic.Enabled = false
local GAP, ROW = 22, 326
-- 칸: x, y, 너비, 그림 번호, 등장 방향
local PANELS = { { 0, 0, 724, 1, -1 }, { 724 + GAP, 0, 452, 2, 1 }, { 0, ROW + GAP, 452, 3, -1 }, { 452 + GAP, ROW + GAP, 724, 4, 1 } }

local function narration(parent, x, y, width, word, text, rot)
	local f = UI.make("Frame", { BackgroundColor3 = UI.Yellow, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, 46), Rotation = rot, ZIndex = 6, Parent = parent })
	UI.stroke(UI.Ink, 5, true).Parent = f
	UI.word(word, text, 34, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 0, ZIndex = 7, Parent = f }, width - 26)
	UI.pop(f, 0.4, 0.25)
end

local function shout(parent, x, y, word, text, height, rot)
	local label = UI.word(word, text, height, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Rotation = rot + 10, ZIndex = 8, Parent = parent }, 700)
	UI.pop(label, 2.4, 0.26)
	UI.tween(label, 0.6, { Rotation = rot }, E.Elastic)
	return label
end

local function avatar()
	return `rbxthumb://type=Avatar&id={Players.LocalPlayer.UserId}&w=420&h=420`
end

local function comicBook(cut)
	pcall(ContentProvider.PreloadAsync, ContentProvider, { avatar() })
	comic:ClearAllChildren()
	comic.Enabled = true
	local paper = UI.make("Frame", { BackgroundColor3 = UI.Cream, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = comic })
	UI.dots(paper, 0.95, 24)
	local holder = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1198, ROW * 2 + GAP), Parent = comic }))
	local page = UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = holder })
	local zoom = UI.make("UIScale", { Parent = page })
	local images = {}

	local function panel(i)
		local d = PANELS[i]
		local f = UI.make("Frame", { Name = `Panel{i}`, BackgroundColor3 = UI.Ink, BorderSizePixel = 0, Position = UDim2.fromOffset(d[1] + d[5] * 1300, d[2]), Size = UDim2.fromOffset(d[3], ROW), Parent = page })
		local inside = UI.make("Frame", { BackgroundColor3 = UI.Ink, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), ClipsDescendants = true, Parent = f })
		local image = UI.make("ImageLabel", { BackgroundTransparency = 1, Image = Art.comic(d[4]), ScaleType = Enum.ScaleType.Crop, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.16, 1.16), Parent = inside })
		UI.tween(f, 0.32, { Position = UDim2.fromOffset(d[1], d[2]) }, E.Back)
		UI.tween(image, 5, { Size = UDim2.fromScale(1, 1) }, E.Linear)
		images[i] = image
		Sound.play("whoosh", 1.5, 0.6)
		return f
	end

	-- 1컷: 낮잠
	Sound.scene("lobby")
	local p = panel(1)
	cut:wait(0.35)
	narration(p, 18, 20, 292, "c_cap1", "꼬꼬 알 공장, 아주 평화로운 오후.", -2)
	cut:wait(0.5)
	shout(p, 588, 74, "x_snore", "드르렁~", 86, -8)
	Sound.play("horn", 0.45, 0.5)
	cut:wait(1.45)
	-- 2컷: 알이 전부 굴러떨어짐
	p = panel(2)
	Sound.scene("tense")
	cut:wait(0.3)
	shout(p, 226, 246, "x_tumble", "와르르르!!", 118, -6)
	Sound.play("rock")
	Sound.play("crack3", 1.2)
	for i = 1, 14 do -- 떨리는 칸
		p.Position = UDim2.fromOffset(PANELS[2][1] + math.random(-5, 5), math.random(-5, 5))
		cut:wait(0.045)
		if i == 5 then
			Sound.play("dice")
		end
	end
	p.Position = UDim2.fromOffset(PANELS[2][1], 0)
	cut:wait(0.9)
	-- 3컷: 야!! 알바!!!
	p = panel(3)
	Sound.scene("silent")
	cut:wait(0.3)
	shout(p, 350, 74, "x_yell", "야!!", 116, 7)
	Sound.play("hit", 1.2)
	cut:wait(0.42)
	shout(p, 344, 178, "x_alba", "알바!!!", 108, 6)
	Sound.play("hit", 0.9)
	Sound.play("horn", 0.8)
	for _ = 1, 10 do
		p.Position = UDim2.fromOffset(math.random(-6, 6), ROW + GAP + math.random(-6, 6))
		cut:wait(0.045)
	end
	p.Position = UDim2.fromOffset(0, ROW + GAP)
	cut:wait(0.75)
	-- 4컷: 첫 출근
	p = panel(4)
	-- 알바생은 따로 그리지 않고, 지금 접속한 사람의 아바타를 그대로 보여 줍니다.
	local me = UI.make("ImageLabel", { Name = "Avatar", BackgroundTransparency = 1, Image = avatar(), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(150, 330), Size = UDim2.fromOffset(292, 292), ZIndex = 4, Parent = p })
	UI.pop(me, 0.8, 0.35)
	cut:wait(0.35)
	narration(p, 14, 262, 296, "c_cap2", "첫 출근 3분 만의 일이었다.", 1)
	cut:wait(0.55)
	local bubble = UI.panel({ Position = UDim2.fromOffset(420, 18), Size = UDim2.fromOffset(266, 104), ZIndex = 6, Parent = p }, WHITE, 0.95)
	UI.word("c_say1", "내려가서 다 주워 와!", 38, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.29, 0), ZIndex = 7, Parent = bubble }, 226)
	UI.word("c_say2", "안 그러면 월급 없어!", 38, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.62, 0), ZIndex = 7, Parent = bubble }, 226)
	UI.pop(bubble, 0.3, 0.3)
	Sound.play("click", 0.7)
	cut:wait(2)
	-- 4컷 속으로 빨려 들어가기
	Sound.play("riser", 1.4)
	Sound.play("whoosh", 0.7)
	local d = PANELS[4]
	local center = Vector2.new(d[1] + d[3] / 2 - 599, d[2] + ROW / 2 - (ROW + GAP / 2))
	cut:anim(0.7, function(t)
		zoom.Scale = 1 + 1.5 * t
		page.Position = UDim2.new(0.5, -center.X * zoom.Scale * t, 0.5, -center.Y * zoom.Scale * t)
	end, E.Quint, Enum.EasingDirection.In)
	cut:flash(WHITE, 0.06, 0.4)
	comic.Enabled = false
	comic:ClearAllChildren()
end

-- 그림 속과 같은 구도의 3D 장면: 알바, 알, 꼬 사장
local function workplace(cut, plot)
	local st = Stage.new(cut, plot)
	local tool = st:tool(1)
	st:egg(1, 0.8)
	st:move(0, 1)
	st:grip(tool, 30)
	local boss = Story.boss("yell", 1)
	if boss then
		boss.Parent = cut.folder
	end
	cut:also(function()
		while not cut.done do
			local t = os.clock()
			if boss then
				boss:PivotTo(st.A * CFrame.new(0.5, math.abs(math.sin(t * 9)) * 0.8, -8.2) * CFrame.Angles(0, math.rad(-125), math.sin(t * 9) * 0.06))
			end
			st:grip(tool, 30 + math.sin(t * 5) * 6)
			task.wait()
		end
	end)
	Sound.scene("lobby")
	Sound.play("fanfare")
	cut:look(st:at(13.4, 4.2, -2), st:at(0, 3.6, -1.6), 60)
	cut:pan(3.6, st:at(19, 5.2, -5), st:at(0, 8.2, -1.6), 62, E.Quad)
	cut:wait(0.4)
	cut:sfx("logo", Config.GameName, { x = 0.5, y = 0.24, h = 210, rot = -3, time = 2.7 })
	cut:shake(0.6, 0.3)
	cut:confetti(st:at(0, 9, 0), 50, 34)
	cut:wait(0.45)
	cut:sfx("logo_sub", "꼬 사장의 알바생", { x = 0.5, y = 0.43, h = 80, rot = 2, time = 2.2 })
	Sound.play("chimeBig")
	cut:wait(2.6)
	tool:Destroy()
	if boss then
		boss:Destroy()
	end
	return st
end

function Intro.play(plot)
	if Cinematic.active then
		return
	end
	local full = Art.hasImages and Art.ready()
	local cut = Cinematic.begin({ speed = 1, bars = not full })
	local st = nil
	local ok, err = xpcall(function()
		if full then
			comicBook(cut)
		else
			cut:say("첫 출근 날, 알이 전부 땅속으로 굴러떨어졌어요!")
		end
		st = workplace(cut, plot)

		-- 땅속 일곱 층을 단숨에 통과
		Shaft.show(true)
		Sound.scene("dive", 7)
		cut:flash(WHITE, 0.04, 0.3)
		cut:boss("총 일곱 층이야! 빠짐없이 주워 와!")
		cut:lines(4)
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

		-- 맨 아래에서 잠든 별의 용이 눈을 뜬다
		Sound.scene("silent")
		cut:boss("그리고 맨 아래에는… 아, 아무것도 아니야!", "_shock")
		local home = CFrame.new(Shaft.position(7.55) + V(0, -7, 0))
		local size = if Art.ready() then 2.2 else 3
		local shadow = PetBuilder.build(7, 5, { silhouette = true, scale = size })
		shadow:PivotTo(home)
		shadow.Parent = cut.folder
		local tall = PetBuilder.height(7, 5) * size
		cut:look(home.Position + V(0, 5, -34), home.Position + V(0, tall * 0.5, 0), 50)
		cut:pan(2.4, home.Position + V(0, tall * 0.55, -24), home.Position + V(0, tall * 0.55, 0), 46, E.Sine)
		cut:wait(1.7)
		-- 어둠 속에서 진짜 모습이 한순간 번쩍
		shadow:Destroy()
		local real = PetBuilder.build(7, 5, { scale = size })
		real:PivotTo(home)
		real.Parent = cut.folder
		Sound.play("hit", 0.6)
		cut:flash(Color3.fromRGB(255, 230, 110), 0, 0.5, 0.7)
		cut:shake(1.2, 0.5)
		cut:wait(0.9)
		cut:flash(WHITE, 0.1, 0.5)
		Sound.play("boom", 0.8)
		cut:say(nil)
	end, function(message)
		return `{message}\n{debug.traceback()}`
	end)
	comic.Enabled = false
	comic:ClearAllChildren()
	Shaft.show(false)
	cut:finish()
	if st then
		st:restore()
	end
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
		local began = os.clock()
		local at = pet.model:GetPivot().Position
		-- 카메라는 목장 안에: 입구 쪽 펫은 안쪽에서, 안쪽 펫은 입구 쪽에서 봅니다.
		local toward = base.LookVector * (if base:PointToObjectSpace(at).Z < 3 then -1 else 1)
		cut:also(function() -- 돌아다니는 펫을 따라갑니다.
			while not cut.done do
				local t = math.min(1, (os.clock() - began) / 1.8)
				local ease = 1 - (1 - t) ^ 3
				at = at:Lerp(pet.model:GetPivot().Position, 0.12)
				cut.cf = CFrame.lookAt(at + toward * (19 - 8 * ease) + V(5 - 2 * ease, 10 - 6 * ease, 0), at + V(0, 1.8, 0))
				cut.fov = 58 - 8 * ease
				task.wait()
			end
		end)
		cut:boss("오, 진짜로 깨웠네? 잘 놨다!")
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
