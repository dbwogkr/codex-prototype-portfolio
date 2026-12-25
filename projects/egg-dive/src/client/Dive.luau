-- 낙하 컷신: 땅속 층을 뚫고 내려가서 주사위를 굴리고 다시 솟아오릅니다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Format = require(Shared:WaitForChild("Format"))
local Shaft = require(script.Parent:WaitForChild("Shaft"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Story = require(script.Parent:WaitForChild("Story"))
local UI = require(script.Parent:WaitForChild("UI"))

local Dive = {}
local V = Vector3.new
local E = Enum.EasingStyle
local NEON = Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)

local screen = UI.screen("Dive", 40)
screen.Enabled = false
local depthBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.11, 0), Size = UDim2.fromOffset(560, 130), Parent = screen }))
local depthText = UI.text({ Text = "0 m", TextSize = 68, Size = UDim2.new(1, 0, 0, 76), Weight = Enum.FontWeight.Heavy, Parent = depthBox }, 5)
local layerText = UI.text({ Text = "", TextSize = 28, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 76), Parent = depthBox }, 3)
local stampBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(900, 200), Parent = screen }))
local diceBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromOffset(900, 190), Parent = screen }))

-- 새 층 이름: 별 모양 폭발 위에 큰 글자
local function banner(index, seconds, cut)
	UI.reset(stampBox)
	local layer = Config.Layers[index]
	local g = UI.group({ Size = UDim2.fromScale(1, 1), Parent = stampBox })
	local star = UI.icon("u_boomstar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(980, 400), Rotation = 4, ImageColor3 = layer.accent, Parent = g }, "")
	if star:IsA("ImageLabel") then
		star.ScaleType = Enum.ScaleType.Stretch
	end
	UI.word("x_new", "새로운 층!!", 66, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 20), Rotation = -4, ZIndex = 3, Parent = g }, 420)
	UI.word(`n_layer{index}`, layer.name, 150, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 104), Rotation = -2, ZIndex = 3, Parent = g }, 640)
	local tag = UI.pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 172), Size = UDim2.fromOffset(420, 50), ZIndex = 3, Parent = g }, UI.Night, 0.7)
	UI.text({ Text = layer.line, TextSize = 25, ZIndex = 4, Parent = tag }, 3)
	UI.pop(g, 0.2, 0.4)
	task.delay(seconds / cut.speed, function()
		g:Destroy()
	end)
end

-- 주사위: 모두 함께 구르다가 하나씩 멈추며, 눈을 곱해 행운이 커집니다.
function Dive.dice(cut, result)
	UI.reset(diceBox)
	local n = #result.faces
	local kinds = Config.Hammers[result.hammer].dice
	local faces, stopped = {}, {}
	for i = 1, n do
		faces[i] = UI.die({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(92, 96), Position = UDim2.new(0.5, (i - (n + 1) / 2) * 102, 0, 40), Parent = diceBox }, kinds[i])
	end
	local sumPill = UI.pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 102), Size = UDim2.fromOffset(300, 74), Parent = diceBox }, UI.Night, 0.9)
	UI.icon("i_clover", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 12, 0.5, -4), Size = UDim2.fromOffset(98, 98), Rotation = -10, ZIndex = 4, Parent = sumPill }, "🍀")
	local sumLabel = UI.text({ Text = "행운 ×1", TextColor3 = UI.Yellow, TextSize = 44, Position = UDim2.fromOffset(22, -3), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = sumPill }, 4)
	Sound.play("dice")
	local start, last = os.clock(), 0
	local roll = 0.6 / cut.speed
	local gap = (if n > 4 then 0.12 else 0.17) / cut.speed
	local total = 1
	while not cut.skipped and #stopped < n do
		local now = os.clock() - start
		if now - last > 0.05 then
			last = now
			for i = #stopped + 1, n do
				local list = Config.Dice[kinds[i]].faces
				UI.pips(faces[i], list[math.random(1, #list)])
				faces[i].Rotation = math.random(-22, 22)
			end
		end
		if now > roll + #stopped * gap then
			local i = #stopped + 1
			stopped[i] = true
			total *= result.faces[i]
			UI.pips(faces[i], result.faces[i])
			faces[i].Rotation = 0
			UI.pop(faces[i], 1.35, 0.3)
			sumLabel.Text = `행운 ×{Format.short(total)}`
			UI.pop(sumPill, 1.12 + i * 0.04, 0.25)
			Sound.play("dice", 0.9 + i * 0.08)
			if result.faces[i] == 6 then
				Sound.play("chime", 1.3, 0.6)
			end
		end
		task.wait()
	end
	cut:wait(0.12)
	if result.luck > total * 1.01 then -- 보물과 날씨 효과
		sumPill.Size = UDim2.fromOffset(520, 74)
		sumLabel.Text = `행운 ×{Format.short(result.luck)} ({if result.weather == 1 then "알 소나기!" else "보물 효과!"})`
	end
	UI.pop(sumLabel, 1.3, 0.3)
	cut:wait(0.35)
end

local function sky(cut)
	cut:mood(0.2, { Brightness = 0, Saturation = 0.08, TintColor = WHITE })
end

function Dive.play(cut, result)
	Shaft.show(true)
	screen.Enabled = true
	UI.reset(diceBox)
	Sound.scene("dive", result.layer)
	sky(cut)

	local target = Shaft.progressOf(result.depth)
	local before = if result.previousBest > 0 then Shaft.progressOf(result.previousBest) else nil
	local egg, eggLayer = nil, -1
	local pivot = CFrame.new(Shaft.Top)
	local function become(layer)
		if eggLayer == layer then
			return
		end
		eggLayer = layer
		if egg then
			egg:Destroy()
		end
		egg = EggBuilder.build(layer, 0.9, "shock")
		egg:PivotTo(pivot)
		egg.Parent = cut.folder
	end
	become(0)

	-- 꼬리빛과 속도선
	local k = cut:kit("Speed")
	local trail = if result.trail > 0 then Config.Trails[result.trail] else { a = WHITE, b = Color3.fromRGB(220, 230, 255) }
	local streaks = {}
	for i = 1, 14 do
		streaks[i] = { p = k:block(V(0.35, 9, 0.35), V(0, 0, 0), if i % 2 == 0 then trail.a else trail.b, { mat = NEON, trans = 0.25, shadow = false }), a = i / 14 * math.pi * 2, r = 1 + i % 4 * 0.45, o = i % 5 * 1.7 }
	end
	local tail = k:cyl(V(1.5, 26, 1.5), V(0, 0, 0), trail.a, { mat = NEON, trans = 0.35, shadow = false })

	if before then
		local line = cut:kit("Best", CFrame.new(Shaft.position(before)))
		line:block(V(60, 0.3, 0.3), V(0, 0, 8.6), UI.Yellow, { mat = NEON, shadow = false })
		local flag = line:block(V(13, 3, 0.3), V(17, 1.8, 8.4), UI.Ink, { shadow = false })
		local gui = UI.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, Parent = flag })
		UI.text({ Text = `내 기록 {Format.comma(result.previousBest)} m`, TextColor3 = UI.Yellow, TextSize = 62, Parent = gui }, 0)
	end

	local broke = result.previousBest <= 0
	local announced = 0
	local function put(progress, spin, direction)
		local pos = Shaft.position(progress)
		pivot = CFrame.new(pos) * CFrame.Angles(spin * 0.7, spin, 0) * CFrame.new(0, -2.4, 0)
		local layer = math.clamp(math.floor(progress), 1, 7)
		if direction > 0 and layer ~= announced then
			announced = layer
			become(layer)
			layerText.Text = if result.newLayer and layer == result.layer then "" else Config.Layers[layer].name
			layerText.TextColor3 = Config.Layers[layer].glow
			UI.pop(layerText, 0.4, 0.3)
			if layer > 1 then
				Sound.play("smash", 0.9 + layer * 0.06, 0.8)
				cut:flash(Config.Layers[layer].glow, 0, 0.22, 0.4)
				cut:shake(1.6, 0.35)
				cut:burst(pos, { count = 14, colors = { Config.Layers[layer].accent, Config.Layers[layer].wall }, size = 2, speed = 26, up = 22, life = 0.9 })
			end
		end
		egg:PivotTo(pivot)
		tail.CFrame = CFrame.new(pos + V(0, 15 * direction, 0)) * CFrame.Angles(0, 0, math.rad(90))
		for _, s in streaks do
			local slide = (os.clock() * 60 + s.o * 9) % 24
			s.p.CFrame = CFrame.new(pos + V(math.cos(s.a) * s.r, (slide + 2) * direction, math.sin(s.a) * s.r))
		end
		local from = Config.Layers[layer].depth
		local to = if Config.Layers[layer + 1] then Config.Layers[layer + 1].depth else Config.BottomDepth
		local depth = from + (progress - layer) * (to - from)
		depthText.Text = `{Format.comma(math.min(depth, result.depth))} m`
		if direction > 0 and not broke and before and progress > before then
			broke = true
			Sound.play("chime", 1.2)
			cut:sfx("x_record", "신기록!!", { x = 0.72, y = 0.36, h = 150, rot = 7, time = 1 })
			depthText.TextColor3 = UI.Yellow
		end
		return pos
	end
	depthText.TextColor3 = WHITE

	local function camera(pos, blend, wide)
		local above = CFrame.lookAt(pos + V(1.5, 17, -5), pos + V(0, -30, 0))
		local side = CFrame.lookAt(pos + V(5, 4, -(wide or 34)), pos + V(0, -3.5, 0))
		cut.cf = above:Lerp(side, blend)
		cut.fov = 92 - 26 * blend
	end

	Sound.play("whoosh", 0.8)
	cut:lines(1.6)
	local spin = 0
	local stopAt = if result.newLayer then result.layer - 0.055 else target
	local length = math.clamp(1.35 + (stopAt - 1) * 0.5, 1.4, 4)
	cut:anim(length, function(t)
		local eased = if result.newLayer then t ^ 1.15 else 1 - (1 - t) ^ 1.9
		spin = t * length * 7
		local pos = put(1 + (stopAt - 1) * eased, spin, 1)
		camera(pos, math.clamp((t - 0.2) / 0.22, 0, 1))
	end)

	if result.newLayer and not cut.skipped then
		-- 처음 만나는 층: 단단한 바닥에 막혔다가 뚫고 들어갑니다.
		local layer = Config.Layers[result.layer]
		local slabKit = cut:kit("Slab", CFrame.new(Shaft.position(result.layer)))
		for x = -1, 1 do
			slabKit:block(V(6.2, 3.2, 12), V(x * 6, 0, 3), layer.wall:Lerp(layer.accent, 0.5))
		end
		local glow = slabKit:block(V(18, 0.4, 12.4), V(0, 1.7, 3), layer.glow, { mat = NEON, trans = 0.2, shadow = false })
		tail.Transparency = 1
		for _, s in streaks do
			s.p.Transparency = 1
		end
		layerText.Text = ""
		Sound.scene("silent")
		Sound.play("hit", 0.8)
		cut:shake(2.4, 0.5)
		local hold = Shaft.position(result.layer) + V(0, 3.4, 0)
		for i = 1, 3 do
			cut:look(hold + V(4 - i, 5 - i, -20 + i * 2.6), hold + V(0, -1, 0), 58 - i * 4)
			Sound.play(`crack{i}`, 0.9 + i * 0.1)
			cut:sfx("x_crack", "쩌적!!", { x = 0.3 + (i - 1) * 0.2, y = 0.62 - i * 0.1, h = 80 + i * 26, rot = -10 + i * 6, time = 0.42 })
			cut:shake(0.8 + i * 0.6, 0.3)
			glow.Transparency = 0.2 - i * 0.06
			cut:wait(0.34)
		end
		slabKit.model:Destroy()
		Sound.play("boom", 0.8)
		Sound.play("smash", 0.7)
		cut:flash(layer.glow, 0.05, 0.6, 0.85)
		cut:shake(3.2, 0.9)
		cut:burst(hold, { count = 44, colors = { layer.wall, layer.accent, layer.glow }, size = 3, speed = 34, up = 30, life = 1.6 })
		Sound.scene("dive", result.layer)
		Sound.play("fanfare")
		banner(result.layer, 2.2, cut)
		cut:boss(Story.Layers[result.layer][1], Story.Layers[result.layer][2])
		cut:lines(1)
		tail.Transparency = 0.35
		cut:anim(2.3, function(t) -- 넓게 물러나며 새 층을 보여 줍니다.
			local pos = put(result.layer + 0.03 + 0.42 * t, spin + t * 5, 1)
			local mid = Shaft.position(result.layer + 0.36)
			local back = CFrame.lookAt(mid + V(16 - 30 * t, 12 - 10 * t, -40 - 22 * math.sin(t * math.pi / 2)), mid:Lerp(pos, 0.45))
			cut.cf = back
			cut.fov = 70
		end, E.Sine)
		for _, s in streaks do
			s.p.Transparency = 0.25
		end
	end
	if result.newLayer then
		local from = result.layer + 0.45
		cut:anim(0.6, function(t)
			local p = from + (target - from) * t
			camera(put(p, spin + t * 4, 1), 1, 38)
		end, E.Quad)
	end

	-- 바닥에 쿵
	local floor = put(target, spin, 1)
	cut:boss(nil)
	depthText.Text = `{Format.comma(result.depth)} m`
	UI.pop(depthText, 1.3, 0.35)
	tail.Transparency = 1
	for _, s in streaks do
		s.p.Transparency = 1
	end
	Sound.play("rock")
	Sound.play("boom", 1.3, 0.5)
	cut:shake(1.8, 0.4)
	local glow = Config.Layers[result.layer].glow
	local ledge = cut:kit("Ledge", CFrame.new(floor))
	ledge:ball(V(18, 4, 12), V(0, -4.4, 1), Config.Layers[result.layer].wall:Lerp(Config.Layers[result.layer].accent, 0.35))
	cut:ring(floor + V(0, -2.4, 0), glow, 14, 0.5)
	cut:pan(0.4, floor + V(3, 3.5, -21), floor + V(0, -1.5, 0), 56)
	egg:PivotTo(CFrame.new(floor + V(0, -2.7, 0)))
	pivot = egg:GetPivot()
	Dive.dice(cut, result)

	-- 행운이 알로 빨려 들어갑니다.
	Sound.play("chimeBig", 1.1)
	cut:burst(floor, { count = 16, colors = { UI.Yellow, UI.Green, glow }, size = 0.9, speed = 13, up = 16, round = true, mat = NEON, life = 0.7 })
	cut:wait(0.25)
	UI.reset(diceBox)

	-- 다시 땅 위로
	Sound.play("whoosh", 1.3)
	tail.Transparency = 0.35
	layerText.Text = ""
	cut:anim(math.clamp(0.55 + (target - 1) * 0.12, 0.6, 1.3), function(t)
		local p = target + (0.95 - target) * t
		local pos = put(p, t * 16, -1)
		camera(pos, 1, 30)
	end, E.Quad, Enum.EasingDirection.In)
	cut:flash(WHITE, 0.04, 0.35)
	egg:Destroy()
	k.model:Destroy()
	screen.Enabled = false
	Shaft.show(false)
end

function Dive.close()
	screen.Enabled = false
	Shaft.show(false)
end

return Dive
