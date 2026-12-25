-- 낙하 컷신: 땅속 층을 뚫고 내려가서 주사위를 굴리고 다시 솟아오릅니다.
local RunService = game:GetService("RunService")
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
local GRAY = Color3.fromRGB(205, 205, 215)
-- 어둡게 덮는 막 (숫자와 주사위가 잘 보이게)
local dim = UI.make("Frame", { Name = "Dim", BackgroundColor3 = Color3.fromRGB(12, 6, 16), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = screen })
-- 깊이 눈금: 화면 높이 34%, 좌우 3%~97%
local ruler = UI.make("Frame", { Name = "Ruler", BackgroundColor3 = GRAY, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.03, 0.34), Size = UDim2.new(0.94, 0, 0, 5), ZIndex = 2, Parent = screen })
for i = 0, 1 do
	UI.make("Frame", { BackgroundColor3 = GRAY, BorderSizePixel = 0, AnchorPoint = Vector2.new(i, 0.5), Position = UDim2.fromScale(i, 0.5), Size = UDim2.fromOffset(5, 20), ZIndex = 2, Parent = ruler })
end
local depthBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.33, 0), Size = UDim2.fromOffset(400, 44), ZIndex = 3, Parent = screen }))
local depthText = UI.text({ Text = "0 m", TextSize = 34, Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = depthBox }, 4)
-- 왼쪽: 새 층에 닿을 때마다 뜨는 기록
local mileBox = UI.autoScale(UI.group({ Position = UDim2.fromScale(0.02, 0.185), Size = UDim2.fromOffset(330, 78), ZIndex = 3, Parent = screen }))
-- 가운데 위: 행운
local luckBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.115), Size = UDim2.fromOffset(520, 120), ZIndex = 4, Parent = screen }))
-- 알 아래: 주사위
local diceBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(900, 120), ZIndex = 4, Parent = screen }))

local EGG_ICONS = { "moss", "shroom", "crystal", "lake", "lava", "ruin", "star" }
local function milestone(index)
	UI.reset(mileBox)
	local layer = Config.Layers[index]
	local g = UI.group({ Position = UDim2.fromOffset(-360, 0), Size = UDim2.fromScale(1, 1), Parent = mileBox })
	local tile = UI.panel({ Size = UDim2.fromOffset(78, 78), Parent = g }, layer.glow, 0.6)
	UI.icon(`i_egg_{EGG_ICONS[index]}`, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(66, 66), ZIndex = 2, Parent = tile }, "🥚")
	UI.text({ Text = if index == 1 then "첫 땅파기" else `{layer.name} 도착`, TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(240, 34), Position = UDim2.fromOffset(92, 8), Weight = Enum.FontWeight.Heavy, Parent = g }, 3)
	UI.text({ Text = if index == 1 then "2 m" else `{Format.comma(layer.depth)} m`, TextSize = 22, TextColor3 = UI.Yellow, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(240, 28), Position = UDim2.fromOffset(92, 42), Weight = Enum.FontWeight.Heavy, Parent = g }, 3)
	UI.tween(g, 0.3, { Position = UDim2.fromOffset(0, 0) }, E.Back)
	task.delay(1.6, function()
		if g.Parent then
			UI.tween(g, 0.25, { Position = UDim2.fromOffset(-380, 0) })
		end
	end)
end

-- 행운 글자: 화면 가운데에서 크게 떴다가 위로 올라가 작아집니다.
local LUCK_COLORS = { Color3.fromRGB(120, 255, 90), Color3.fromRGB(110, 170, 255), Color3.fromRGB(200, 110, 255), Color3.fromRGB(255, 200, 70), Color3.fromRGB(255, 110, 170) }
local function luckColor(value)
	return LUCK_COLORS[math.clamp(math.floor(math.log10(math.max(value, 1)) * 1.6) + 1, 1, #LUCK_COLORS)]
end
local function luckText(value, center)
	UI.reset(luckBox)
	local color = luckColor(value)
	local text = `행운 ×{Format.short(value)}`
	local g = UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = luckBox })
	UI.text({ Text = text, TextSize = 54, TextColor3 = color, Weight = Enum.FontWeight.Heavy, ZIndex = 5, Parent = g }, 5)
	for s = -1, 1, 2 do
		UI.icon("i_clover", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, s * (utf8.len(text) * 17 + 62), 0.5, 0), Size = UDim2.fromOffset(100, 100), Rotation = s * 8, ZIndex = 5, Parent = g }, "🍀")
	end
	luckBox.Position = UDim2.fromScale(0.5, if center then 0.45 else 0.14)
	UI.pop(g, 0.3, 0.3)
	task.delay(if center then 0.45 else 0.7, function()
		if g.Parent then
			UI.tween(luckBox, 0.25, { Position = UDim2.fromScale(0.5, 0.115) })
			UI.tween(g.Pop, 0.25, { Scale = 0.55 })
		end
	end)
end

---------------------------------------------------------------- 오른쪽 위 알 카드 (낙하부터 부화까지 계속 보임)
local cardScreen = UI.screen("EggCard", 46)
local cardBox = UI.autoScale(UI.group({ Name = "Card", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.995, 0.06), Size = UDim2.fromOffset(340, 160), Parent = cardScreen }))
local cardLuck = nil
function Dive.card(layer, luck)
	UI.reset(cardBox)
	local l = Config.Layers[layer]
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = cardBox }, Color3.fromRGB(44, 34, 74), 0.9)
	local tile = UI.panel({ Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(82, 80), ZIndex = 2, Parent = p }, UI.Cream, 0.6)
	UI.icon(`i_egg_{EGG_ICONS[layer]}`, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(72, 72), ZIndex = 3, Parent = tile }, "🥚")
	UI.text({ Text = l.egg, TextSize = 27, TextColor3 = UI.Yellow, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(220, 34), Position = UDim2.fromOffset(106, 14), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = p }, 3)
	local place = UI.pill({ Position = UDim2.fromOffset(106, 54), Size = UDim2.fromOffset(162, 34), ZIndex = 2, Parent = p }, l.accent, 0.5)
	UI.text({ Text = l.name, TextSize = 19, Size = UDim2.new(1, 0, 1, -4), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = place }, 2.5)
	UI.icon("i_clover", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38, 121), Size = UDim2.fromOffset(48, 48), ZIndex = 3, Parent = p }, "🍀")
	cardLuck = UI.text({ Text = "", TextSize = 38, Size = UDim2.fromOffset(180, 48), Position = UDim2.fromOffset(58, 97), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = p }, 4)
	UI.text({ Text = "펫 행운", TextSize = 18, TextColor3 = Color3.fromRGB(190, 210, 255), Size = UDim2.fromOffset(90, 40), Position = UDim2.fromOffset(238, 102), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = p }, 2.5)
	Dive.cardLuck(luck or 1)
end
function Dive.cardLuck(value)
	if cardLuck and cardLuck.Parent then
		cardLuck.Text = if value < 1000 then string.format("%.2f배", value) else `{Format.short(value)}배`
		cardLuck.TextColor3 = if value <= 1 then GRAY else Color3.fromRGB(120, 255, 90)
		UI.pop(cardLuck, 1.3, 0.25)
	end
end
-- 검은 띠가 있는 장면에서는 카드를 그 아래로 내립니다.
function Dive.cardLow(on)
	UI.tween(cardBox, 0.2, { Position = UDim2.fromScale(0.995, if on then 0.112 else 0.06) })
end

-- 주사위: 알 아래에서 구르다가 하나씩 멈추며, 눈을 곱해 행운이 커집니다. step 은 구르는 동안 매 프레임 부름
function Dive.dice(cut, result, step)
	UI.reset(diceBox)
	local n = #result.faces
	local kinds = Config.Hammers[result.hammer].dice
	local size = math.min(112, 620 / n)
	local faces, stopped = {}, {}
	for i = 1, n do
		faces[i] = UI.die({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), Position = UDim2.new(0.5, (i - (n + 1) / 2) * (size + 12), 0, -30), ZIndex = 5, Parent = diceBox }, kinds[i])
		UI.tween(faces[i], 0.4, { Position = UDim2.new(0.5, (i - (n + 1) / 2) * (size + 12), 0.5, 0) }, E.Bounce)
	end
	Sound.play("dice")
	local start, last = os.clock(), 0
	local roll = 0.7 / cut.speed
	local gap = (if n > 4 then 0.13 else 0.2) / cut.speed
	local total = 1
	while not cut.skipped and #stopped < n do
		local now = os.clock() - start
		step(now)
		if now - last > 0.06 then
			last = now
			for i = #stopped + 1, n do
				local list = Config.Dice[kinds[i]].faces
				UI.pips(faces[i], list[math.random(1, #list)])
				faces[i].Rotation = math.random(-28, 28)
			end
		end
		if now > roll + #stopped * gap then
			local i = #stopped + 1
			stopped[i] = true
			total *= result.faces[i]
			UI.pips(faces[i], result.faces[i])
			faces[i].Rotation = 0
			UI.pop(faces[i], 1.35, 0.3)
			-- 배수가 주사위 위로 떴다가 오른쪽 위 카드로 날아감
			local label = UI.text({ Text = `×{result.faces[i]}`, TextSize = 46, TextColor3 = luckColor(result.faces[i] * 20), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(120, 56), Position = faces[i].Position - UDim2.fromOffset(0, size * 0.78), Weight = Enum.FontWeight.Heavy, ZIndex = 7, Parent = diceBox }, 4)
			UI.pop(label, 0.3, 0.2)
			task.delay(0.28 / cut.speed, function()
				if label.Parent then
					UI.tween(label, 0.28, { Position = UDim2.fromOffset(980, -330), TextTransparency = 0.4 }, E.Quad, Enum.EasingDirection.In)
					task.wait(0.28)
					Dive.cardLuck(total)
					label:Destroy()
				end
			end)
			Sound.play("dice", 0.9 + i * 0.08)
			if result.faces[i] == 6 then
				Sound.play("chime", 1.3, 0.6)
			end
		end
		RunService.PreRender:Wait()
	end
end

local function sky(cut)
	cut:mood(0.2, { Brightness = 0, Saturation = 0.08, TintColor = WHITE })
end

-- 알은 화면 가운데(높이 45%)에 머물고, 배경과 속도선과 숫자만 빠르게 지나갑니다.
function Dive.play(cut, result)
	Shaft.show(true)
	screen.Enabled = true
	cut:bars(false)
	cut:clearSfx() -- 충돌 때의 큰 글자가 눈금을 가리지 않게
	UI.reset(diceBox)
	UI.reset(luckBox)
	UI.reset(mileBox)
	Sound.scene("dive", result.layer)
	sky(cut)
	dim.BackgroundTransparency = 0.66
	ruler.Visible = true
	Dive.card(1, 1)
	Dive.cardLow(false)

	local egg, eggLayer = nil, -1
	local pivot = CFrame.new(Shaft.Top)
	local function become(layer)
		if eggLayer ~= layer then
			eggLayer = layer
			if egg then
				egg:Destroy()
			end
			egg = EggBuilder.build(layer, 0.9, "shock")
			egg:PivotTo(pivot)
			egg.Parent = cut.folder
		end
	end

	-- 꼬리빛과 속도선
	local k = cut:kit("Speed")
	local trail = if result.trail > 0 then Config.Trails[result.trail] else { a = WHITE, b = Color3.fromRGB(220, 230, 255) }
	local streaks = {}
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		streaks[i] = { p = k:block(V(0.16, 7, 0.16), V(0, 0, 0), WHITE, { mat = NEON, trans = 0.45, shadow = false }), x = math.cos(a) * (7 + i % 4 * 4), z = math.sin(a) * 5 + 3, o = i * 5.3 }
	end
	local tail = k:cyl(V(0.7, 34, 0.7), V(0, 0, 0), trail.a, { mat = NEON, trans = 0.25, shadow = false })
	local glow = k:cyl(V(1.7, 34, 1.7), V(0, 0, 0), trail.b, { mat = NEON, trans = 0.7, shadow = false })

	local current = 0
	local function enter(layer)
		current = layer
		local l = Config.Layers[layer]
		become(layer)
		Dive.card(layer, 1)
		milestone(layer)
		if layer > 1 then
			Sound.play("smash", 0.9 + layer * 0.06, 0.8)
			cut:flash(l.wall:Lerp(Color3.new(0, 0, 0), 0.4), 0.05, 0.25, 1)
			cut:shake(1.2, 0.3)
		end
	end
	-- 층 안의 위치 u(0~1), 방향(1 아래로, -1 위로)
	local function put(layer, u, direction, spin)
		local pos = Shaft.position(layer + Shaft.Focus) - V(0, (u - 0.5) * 5, 0)
		pivot = CFrame.new(pos) * CFrame.Angles(math.sin(spin * 1.7) * 0.28, spin, math.sin(spin * 1.3) * 0.22) * CFrame.new(0, -2.4, 0)
		egg:PivotTo(pivot)
		tail.CFrame = CFrame.new(pos + V(0, 18.6 * direction, 0.6)) * CFrame.Angles(0, 0, math.rad(90))
		glow.CFrame = tail.CFrame
		for _, s in streaks do
			local slide = (os.clock() * 95 + s.o * 9) % 46 - 23
			s.p.CFrame = CFrame.new(pos + V(s.x, slide * direction, s.z))
		end
		-- 카메라: 알보다 조금 위에서, 화면 가운데보다 살짝 위에 알이 오게
		local focus = Shaft.position(layer + Shaft.Focus)
		cut.cf = CFrame.lookAt(focus + V(0, 6.4, -33.5), focus + V(0, -1.6, 0))
		cut.fov = 50
	end
	depthText.TextColor3 = WHITE

	local newBest = result.previousBest > 0 and result.depth > result.previousBest
	local broke = false
	local function count(depth)
		depthText.Text = if depth < 1000 then string.format("%.2f m", depth) else `{Format.comma(depth)} m`
		if newBest and not broke and depth > result.previousBest then
			broke = true
			Sound.play("chime", 1.2)
			depthText.TextColor3 = UI.Yellow
			cut:sfx("x_record", "신기록!!", { x = 0.8, y = 0.44, h = 110, rot = 7, time = 1 })
		end
	end

	Sound.play("whoosh", 0.8)
	enter(1)
	put(1, 0, 1, 0)
	luckText(1, true)
	local last = result.layer
	local spin = 0
	-- 마지막 층 앞까지는 층마다 짧게 통과
	for layer = 1, last - 1 do
		if layer > 1 then
			enter(layer)
		end
		local from, to = Config.Layers[layer].depth, Config.Layers[layer + 1].depth
		cut:anim(math.max(0.34, 0.8 - last * 0.06), function(t)
			spin += 0.12
			put(layer, t, 1, spin)
			count(from + (to - from) * t)
		end)
	end
	-- 마지막 층: 주사위가 구르는 동안 천천히 멈춥니다.
	if last > 1 then
		enter(last)
		if result.newLayer then
			Sound.play("fanfare")
			cut:sfx("x_new", "새로운 층!!", { x = 0.5, y = 0.8, h = 110, rot = -4, time = 1.2 })
			cut:say(`꼬 사장: {Story.Layers[last][1]}`, UI.Yellow)
		end
	end
	local from = Config.Layers[last].depth
	local length = 0.7 + #result.faces * (if #result.faces > 4 then 0.13 else 0.2)
	local function slow(now)
		local t = math.min(1, now * cut.speed / length)
		local eased = 1 - (1 - t) ^ 2.2
		spin += 0.1 * (1 - t) + 0.015
		put(last, eased, 1, spin)
		count(from + (result.depth - from) * eased)
	end
	Dive.dice(cut, result, slow)
	count(result.depth)
	local settle = os.clock()
	while not cut.skipped and os.clock() - settle < 0.6 / cut.speed do
		spin += 0.012
		put(last, 1, 1, spin)
		RunService.PreRender:Wait()
	end

	-- 행운이 정해지고 다시 땅 위로
	if not cut.skipped then
		luckText(result.luck, false)
		Dive.cardLuck(result.luck)
		Sound.play("chimeBig", 1.1)
		Sound.play("whoosh", 1.3)
		dim.BackgroundTransparency = 0.88
		cut:say(nil)
		UI.tween(diceBox, 0.45, { Position = UDim2.fromScale(0.5, 1.2) }, E.Quad, Enum.EasingDirection.In)
		local up = 0.55 + last * 0.09
		cut:anim(up, function(t)
			spin += 0.16
			local depth = result.depth * (1 - t)
			local layer = math.max(1, math.min(last, math.ceil((1 - t) * last)))
			if layer ~= current then
				current = layer
				cut:flash(Config.Layers[layer].wall, 0, 0.12, 0.7)
			end
			put(layer, 1 - (t * last) % 1, -1, spin)
			depthText.Text = if depth < 1000 then string.format("%.2f m", depth) else `{Format.comma(depth)} m`
		end, E.Quad, Enum.EasingDirection.In)
	end
	cut:say(nil)
	Dive.card(last, result.luck)
	cut:flash(WHITE, 0.04, 0.35)
	egg:Destroy()
	k.model:Destroy()
	screen.Enabled = false
	diceBox.Position = UDim2.fromScale(0.5, 0.62)
	Shaft.show(false)
	cut:bars(true)
	Dive.cardLow(true)
end

function Dive.close()
	screen.Enabled = false
	UI.reset(cardBox)
	Shaft.show(false)
end

return Dive
