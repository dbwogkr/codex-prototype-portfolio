-- 부화와 보물 컷신. 희귀할수록 장면이 늘어납니다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Props = require(script.Parent:WaitForChild("Props"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Tap = require(script.Parent:WaitForChild("Tap"))
local UI = require(script.Parent:WaitForChild("UI"))

local Hatch = {}
local V = Vector3.new
local E = Enum.EasingStyle
local NEON = Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)

local screen = UI.screen("Hatch", 45)
-- 가장자리를 어둡게 하는 막과, 확률이 치솟을 때 화면을 덮는 어둠
local vignette = UI.make("ImageLabel", { Name = "Vignette", BackgroundTransparency = 1, Image = Art.single("vignette") or "", ImageTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = screen })
local dark = UI.make("Frame", { Name = "Dark", BackgroundColor3 = Color3.fromRGB(6, 3, 14), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = screen })
-- 글자는 펫 위쪽, 화면 가운데 위: 이름은 높이 21%, 그 아래 줄은 29%
local nameBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.212), Size = UDim2.fromOffset(760, 76), ZIndex = 3, Parent = screen }))
local subBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.292), Size = UDim2.fromOffset(760, 50), ZIndex = 3, Parent = screen }))
local cardBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.965, 0), Size = UDim2.fromOffset(690, 196), ZIndex = 3, Parent = screen }))

local clear = UI.reset

function Hatch.tier(pet)
	return math.max(pet.r, pet.v, pet.z)
end

function Hatch.odds(n)
	n = math.floor(n + 0.5)
	if n < 2 then
		return "흔한 펫"
	elseif n >= 1e8 then
		return `{Format.comma(n / 1e8)}억분의 1`
	elseif n >= 1e7 then
		return `{Format.comma(n / 1e4)}만분의 1`
	end
	return `{Format.comma(n)}분의 1`
end

local function hex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

function Hatch.richName(pet)
	local words = {}
	local size, variant = Config.Sizes[pet.z].name, Config.Variants[pet.v]
	if size ~= "" then
		table.insert(words, `<font color="#FFB07A">{size}</font>`)
	end
	if variant.name ~= "" then
		table.insert(words, `<font color="{hex(variant.color)}">{variant.name}</font>`)
	end
	table.insert(words, Config.Pets[pet.l][pet.r])
	return table.concat(words, " ")
end

local function pills(parent, y, items)
	local total = -14
	for _, it in items do
		total += it[3] + 14
	end
	local x = -total / 2
	for _, it in items do
		local f = UI.pill({ Position = UDim2.new(0.5, x, 0, y), Size = UDim2.fromOffset(it[3], 50), ZIndex = 3, Parent = parent }, it[2], 0.7)
		UI.text({ Text = it[1], TextSize = 25, Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = f }, 3)
		x += it[3] + 14
	end
end

-- 이름 한 줄: "커다란 황금 별의 용"
local function nameplate(pet)
	clear(nameBox)
	local fit = UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = nameBox })
	local g = UI.group({ Size = UDim2.fromScale(1, 1), Parent = fit })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
	local size, variant = Config.Sizes[pet.z].name, Config.Variants[pet.v]
	for i, w in { { size, Color3.fromRGB(255, 176, 122) }, { variant.name, variant.color } } do
		if w[1] ~= "" then
			UI.text({ LayoutOrder = i, Text = w[1], TextColor3 = w[2], TextSize = 46, Size = UDim2.fromOffset((utf8.len(w[1]) - select(2, string.gsub(w[1], " ", "")) * 0.7) * 44 + 8, 70), Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = g }, 4.5)
		end
	end
	UI.word(`n_p{pet.l}_{pet.r}`, Config.Pets[pet.l][pet.r], 72, { LayoutOrder = 3, ZIndex = 4, Parent = g }, 420)
	-- 긴 이름은 오른쪽 위 알 카드에 닿지 않게 줄입니다.
	local width = -12
	for _, c in g:GetChildren() do
		if c:IsA("GuiObject") then
			width += c.Size.X.Offset + 12
		end
	end
	UI.make("UIScale", { Name = "Fit", Scale = math.min(1, 560 / width), Parent = fit })
	UI.pop(g, 0.4, 0.3)
end

local function line(box, text, color, size)
	clear(box)
	local label = UI.text({ RichText = true, Text = text, TextColor3 = color, TextSize = size, Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = box }, 4)
	return label
end

-- 알이 땅에서 튀어나와 금이 가고 터질 때까지
local function crackOpen(cut, st, result, tier)
	local layer = result.layer
	local color = Config.Rarities[tier].color
	st:move(-60, 0) -- 플레이어는 잠시 화면 밖으로
	st:hide("Gate")
	st:blur(16.4, 0.6)
	st:shot("egg")
	local egg = st:egg(layer, 1, "shock")
	Sound.scene("silent")
	st:crater(Config.Layers[layer].glow)
	cut:burst(st:at(0, 0.5, 0), { count = 14, colors = { Config.Layers[layer].accent, Color3.fromRGB(150, 112, 78) }, size = 0.8, speed = 14, up = 22 })
	cut:ring(st:at(0, 0.3, 0), WHITE, 9, 0.45)
	Sound.play("boom", 1.5, 0.5)
	cut:shake(0.7, 0.3)
	cut:anim(0.34, function(t)
		egg:PivotTo(st.A * CFrame.new(0, 1.7 * math.sin(t * math.pi), 0) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.1 * (1 - t)))
	end)

	local cracks = EggBuilder.cracks(cut.folder, st.A, WHITE)
	for _, c in cracks do
		c.Transparency = 1
		c:SetAttribute("Local", st.A:ToObjectSpace(c.CFrame))
	end
	local function pose(cf)
		egg:PivotTo(cf)
		for _, c in cracks do
			c.CFrame = cf * c:GetAttribute("Local")
		end
	end
	-- 금이 갈수록 뒤에서 빛살이 세지고 알이 커집니다.
	local rays = cut:rays(st:at(0, 2.7, 0), 6, 34, color:Lerp(WHITE, 0.55))
	local beats = if tier <= 1 then 2 else math.min(4, 1 + tier)
	for beat = 1, beats do
		Sound.play(`crack{(beat - 1) % 3 + 1}`, 0.85 + beat * 0.09)
		if tier >= 3 then
			Sound.play("chime", 0.6 + beat * 0.16, 0.6)
		end
		cut:sfx("x_crack", "쩌적!!", { x = if beat % 2 == 1 then 0.2 else 0.78, y = 0.42 + beat % 3 * 0.12, h = 84 + beat * 14, rot = if beat % 2 == 1 then -9 else 8, time = 0.36 })
		for i = 1, math.floor(#cracks * beat / beats) do
			cracks[i].Transparency = 0
			cracks[i].Color = color:Lerp(WHITE, 0.45)
		end
		if rays then
			rays.set(0.9 - 0.55 * beat / beats)
		end
		cut:burst(st:at(0, 3, -1.4), { count = 5 + tier, colors = { color, WHITE }, size = 0.4, speed = 10, up = 12, mat = NEON, life = 0.6 })
		cut:shake(0.25 + beat * 0.15, 0.25)
		local side = if beat % 2 == 1 then 1 else -1
		local grow = 0.5 * beat / beats
		cut:anim(0.5, function(t)
			pose(st.A * CFrame.new(0, grow * 0.6, -grow * 2.4 * t) * CFrame.Angles(0, 0, side * math.rad(9) * math.sin(t * math.pi) + math.sin(t * 40) * 0.02))
		end)
	end
	return egg, cracks, rays
end

function Hatch.play(cut, st, result)
	local pet = result.pet
	local tier = Hatch.tier(pet)
	local best = Config.Rarities[tier].color
	clear(nameBox)
	clear(subBox)
	clear(cardBox)
	local egg, cracks, rays = crackOpen(cut, st, result, tier)
	-- 터짐: 하얗게 번쩍인 뒤 그림자가 남습니다.
	cut:flash(WHITE, 0.08, 0.5)
	Sound.play("boom", 1.2)
	Sound.play("crack3", 0.8)
	cut:shake(1 + tier * 0.4, 0.5)
	local layer = Config.Layers[result.layer]
	cut:burst(st:at(0, 3, 0), { count = 22, colors = { layer.eggA, layer.eggB, layer.eggC }, size = 0.8, speed = 18, up = 22, life = 1 })
	egg:Destroy()
	for _, c in cracks do
		c:Destroy()
	end
	if rays then
		rays.part:Destroy()
	end

	-- 같은 자리를 비스듬히 위에서: 뒤에 마을이 보입니다.
	local scale = Config.Sizes[pet.z].scale
	local shown = math.min(scale, 1.35)
	local extent = PetBuilder.extent(pet.l, pet.r)
	st:blur(nil)
	st:reveal(extent * shown)
	UI.tween(vignette, 0.2, { ImageTransparency = 0.15 })
	local spot = st.A * CFrame.new(0, 0.05, 0)
	local facing = CFrame.Angles(0, math.rad(-14), 0)
	local shadowKit = cut:kit("Shade", st.A)
	shadowKit:cyl(V(extent * shown * 1.1, 0.08, extent * shown * 1.1), V(0, 0.12, 0), Color3.new(0, 0, 0), { trans = 0.72, shadow = false })

	-- 룰렛: 이 층의 펫 그림자가 바뀌다 하나로 멈춥니다.
	local shape = nil
	local function silhouette(rarity)
		if shape then
			shape:Destroy()
		end
		shape = PetBuilder.build(pet.l, rarity, { scale = extent / PetBuilder.extent(pet.l, rarity) * shown, silhouette = true })
		shape:PivotTo(spot * facing * CFrame.Angles(0, math.rad(math.random(-30, 30)), 0))
		shape.Parent = cut.folder
		local info = Config.Rarities[rarity]
		UI.pop(line(nameBox, info.name, info.color, 50), 1.25, 0.14)
		line(subBox, if rarity == 1 then "흔함" else Hatch.odds(Formulas.oddsOf(pet.l, rarity, 1, 1)), WHITE, 32)
		Sound.play("click", 0.8 + rarity * 0.14, 0.8)
	end
	local spins = 5 + math.min(tier, 3)
	local before = pet.r
	for i = 1, spins do
		if cut.skipped then
			break
		end
		local rarity = pet.r
		if i < spins then
			-- 바로 앞과 다른 펫. 마지막 직전에는 결과와 다른 펫이 지나가게 합니다.
			repeat
				rarity = math.random(1, 5)
			until rarity ~= before and (i < spins - 1 or rarity ~= pet.r)
		end
		before = rarity
		silhouette(rarity)
		cut:wait(0.18 + 0.4 * (i / spins) ^ 2)
	end
	if cut.skipped then
		silhouette(pet.r)
	end

	-- 황금·유리 같은 변형이나 큰 크기, 귀한 펫이면 화면이 어두워지며 확률이 치솟습니다.
	local special = if pet.v > 1 then `v_{pet.v}` elseif pet.z > 1 then `z_{pet.z}` else nil
	if special or pet.r >= 4 then
		clear(subBox)
		local start = if special then Formulas.oddsOf(pet.l, pet.r, 1, 1) else 1
		local length = 1 + tier * 0.45
		UI.tween(dark, 0.25, { BackgroundTransparency = 0.38 })
		Sound.play("riser", 0.9)
		local odds = line(nameBox, "", WHITE, 56)
		cut:sfx("x_heart", "두근!", { x = 0.24, y = 0.55, h = 110, rot = -10, time = length * 0.42 })
		task.delay(length * 0.5 / cut.speed, function()
			if not cut.done then
				cut:sfx("x_heart", "두근!", { x = 0.76, y = 0.55, h = 130, rot = 9, time = length * 0.42 })
			end
		end)
		local tick = 0
		cut:anim(length, function(t)
			shape:PivotTo(spot * facing * CFrame.new(math.sin(t * 70) * 0.05 * t, 0, 0))
			odds.Text = Hatch.odds(math.max(2, start * (result.odds / start) ^ (t ^ 1.6)))
			if t - tick > 0.06 then
				tick = t
				Sound.play("click", 0.8 + t * 0.9, 0.7)
			end
		end)
		UI.pop(odds, 1.4, 0.25)
		cut:wait(0.25)
		clear(nameBox)
		UI.tween(dark, 0.05, { BackgroundTransparency = 1 })
	else
		cut:wait(0.15)
	end
	shape:Destroy()

	-- 공개: 하얀 번쩍임 뒤 빛기둥 속에 펫이 서 있습니다.
	cut:flash(WHITE, 0.12, 0.35)
	local function make(s)
		local m = PetBuilder.build(pet.l, pet.r, { variant = pet.v, scale = s })
		m:PivotTo(spot * facing)
		m.Parent = cut.folder
		return m
	end
	local model = make(shown)
	-- 황금·유리 같은 변형이면 먼저 "유리!!" 하고 외친 다음 이름과 빛기둥이 나옵니다.
	if special and not cut.skipped then
		local words = { v = Config.Variants[pet.v].name, z = Config.Sizes[pet.z].name }
		cut:sfx(special, `{words[string.sub(special, 1, 1)]}!!`, { x = 0.5, y = 0.22, h = 120, rot = -4, time = 0.8 })
		cut:burst(st:at(0, 1 + extent * shown * 0.4, 0), { count = 24, colors = { best, WHITE }, size = 0.4, speed = 11, up = 12, mat = NEON, life = 0.9 })
		Sound.play("chimeBig", 1.2)
		cut:shake(1, 0.35)
		cut:wait(0.85)
		cut:flash(WHITE, 0, 0.25, 0.6)
	end
	local beam = cut:kit("Beam", st.A)
	local wide = extent * shown * 0.95
	beam:cyl(V(wide, 60, wide), V(0, 30, 1.5), best:Lerp(WHITE, 0.6), { mat = NEON, trans = 0.72, shadow = false })
	beam:cyl(V(wide * 0.55, 60, wide * 0.55), V(0, 30, 1.5), WHITE, { mat = NEON, trans = 0.6, shadow = false })
	beam:cyl(V(wide * 1.5, 0.1, wide * 1.5), V(0, 0.16, 0), best:Lerp(WHITE, 0.5), { mat = NEON, trans = 0.45, shadow = false })
	local halo = cut:rays(st:at(0, 1 + extent * shown * 0.5, 0), 4, extent * shown * 5, best:Lerp(WHITE, 0.4))
	if halo then
		halo.set(if tier >= 3 then 0.55 else 0.8)
	end
	nameplate(pet)
	line(subBox, `<font color="{hex(Config.Rarities[pet.r].color)}">{Config.Rarities[pet.r].name}</font>  ·  {Hatch.odds(result.odds)}`, WHITE, 36)
	cut:ring(st:at(0, 0.4, 0), best, 11, 0.5)
	Sound.play(if tier >= 4 then "fanfare" elseif tier >= 2 or result.isNew then "chimeBig" else "chime")
	if tier >= 4 then
		Sound.play("cheer")
	end
	if tier >= 3 then
		Sound.play("horn")
		cut:lines(0.7)
		cut:confetti(st:at(0, 8, 0), 30 + tier * 14, 22)
	end
	if result.isNew then
		cut:sfx("m_new", "새 펫!", { x = 0.5, y = 0.84, h = 60, rot = -3, time = 1.6 })
	end
	result.revealed = true
	-- 큰 펫은 쿵, 쿵 하고 단계적으로 부풉니다.
	if scale > shown then
		local steps = 3
		for i = 1, steps do
			local s = shown + (scale - shown) * i / steps
			model:Destroy()
			model = make(s)
			cut:sfx("x_grow", "쿵!", { x = 0.2 + i % 2 * 0.6, y = 0.55, h = 110 + i * 34, rot = -8 + i * 5, time = 0.3 })
			st:reveal(extent * s, 0.2)
			Sound.play("boom", 1.4 - i * 0.2)
			cut:shake(1 + i * 0.6, 0.3)
			cut:wait(0.26)
		end
	end
	local began = os.clock()
	local hop = cut:also(function()
		while not cut.done do
			local t = os.clock() - began
			local y = math.abs(math.sin(t * 5)) * (if tier >= 3 then 0.9 else 0.45)
			model:PivotTo(spot * facing * CFrame.new(0, y, 0) * CFrame.Angles(0, math.sin(t * 2.5) * 0.3, math.sin(t * 5) * 0.05))
			task.wait()
		end
	end)
	local function left()
		return cut.exited
	end
	Tap.wait((if tier >= 3 then 3 elseif result.isNew then 2.4 else 1.6) / cut.speed, left)
	task.cancel(hop)
	clear(nameBox)
	clear(subBox)
	UI.tween(vignette, 0.2, { ImageTransparency = 1 })
	model:Destroy()
	beam.model:Destroy()
	shadowKit.model:Destroy()
	if halo then
		halo.part:Destroy()
	end
	st:move(0, 0)
end

function Hatch.close()
	clear(nameBox)
	clear(subBox)
	clear(cardBox)
	-- 진행 중이던 어두워지는 움직임까지 덮어써야 나간 뒤 화면이 어둡게 남지 않습니다.
	UI.tween(vignette, 0.1, { ImageTransparency = 1 })
	UI.tween(dark, 0.1, { BackgroundTransparency = 1 })
end

-- 보물 상자가 구멍에서 딸려 나옵니다.
function Hatch.treasure(cut, st, index)
	local t = Config.Treasures[index]
	local gold = Color3.fromRGB(255, 215, 100)
	cut:look(st:at(3.5, 3.4, -11.6), st:at(0, 3, 0), 62)
	cut:mood(0.4, { Brightness = -0.06, TintColor = Color3.fromRGB(255, 236, 200) })
	cut:say("구멍에서 뭔가 딸려 올라왔어요!")
	cut:boss("어? 그거 뭐야? 내 거 아니야…?", "_shock")
	local mesh = Art.model("chest", { scale = 0.95, parent = cut.folder })
	local k = cut:kit("Chest", st.A)
	if not mesh then
		Props.chest(k)
	end
	local box = mesh or k:finish()
	local l = cut:kit("Lid", st.A)
	if not mesh then
		Props.lid(l)
	end
	local lid = l:finish()
	local function pose(cf, open)
		box:PivotTo(cf)
		lid:PivotTo(cf * CFrame.new(0, 2.6, 1.7) * CFrame.Angles(math.rad(open), 0, 0))
	end
	Sound.play("rock")
	cut:shake(0.8, 0.6)
	cut:anim(0.7, function(a)
		pose(st.A * CFrame.new(math.sin(a * 40) * 0.12, -4.6 + 4.6 * a, 0), 0)
	end, E.Quad)
	for i = 1, 3 do
		cut:wait(0.16)
		Sound.play(`crack{i}`, 0.7)
		cut:pan(0.2, st:at(3 - i, 3.4, -11.8 + i * 0.8), st:at(0, 2.6, 0), 54 - i * 3)
		cut:anim(0.22, function(a)
			pose(st.A * CFrame.new(0, math.sin(a * math.pi) * 0.7, 0) * CFrame.Angles(0, 0, math.sin(a * 12) * 0.12 * (1 - a)), 0)
		end)
	end
	cut:say(nil)
	cut:boss(nil)
	Sound.play("fanfare")
	cut:flash(gold, 0.05, 0.5)
	cut:shake(1.6, 0.4)
	cut:burst(st:at(0, 3, 0), { count = 30, colors = { gold, WHITE, Color3.fromRGB(255, 170, 60) }, size = 0.8, speed = 16, up = 30, round = true, mat = NEON, life = 1.3 })
	local item = Props.treasure(index)
	item.Parent = cut.folder
	cut:pan(0.6, st:at(1, 5.6, -13.5), st:at(0, 3.9, 0), 54)
	cut:anim(0.6, function(a)
		pose(st.A, 112 * a)
		item:PivotTo(st.A * CFrame.new(0, 1.6 + 2.6 * a, -0.6) * CFrame.Angles(0, a * 6, 0))
	end, E.Back)
	cut:sfx("x_found", "보물 발견!!", { x = 0.5, y = 0.13, h = 130, rot = -3, time = 30 })
	cut:bars(false)
	local burst = cut:sunburst(st:at(0, 5, 0), 9, 74, Color3.fromRGB(226, 150, 20), Color3.fromRGB(255, 214, 90))
	clear(cardBox)
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = cardBox }, UI.Cream, 0.95)
	UI.word(`n_treasure{index}`, t.name, 78, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), ZIndex = 3, Parent = p }, 600)
	pills(p, 92, { { t.desc, UI.Orange, math.max(220, utf8.len(t.desc) * 24 + 50) } })
	UI.text({ Text = "영원히 유지되는 효과예요  ·  눌러서 계속", TextSize = 19, TextColor3 = Color3.fromRGB(120, 96, 140), Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 148), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = p }, 0)
	UI.pop(p, 0.5, 0.35)
	local start = os.clock()
	local spin = cut:also(function()
		while not cut.done do
			local a = os.clock() - start
			item:PivotTo(st.A * CFrame.new(0, 4.2 + math.sin(a * 2) * 0.3, -0.6) * CFrame.Angles(0, a * 1.6 + 6, 0))
			task.wait()
		end
	end)
	task.wait(0.4)
	Tap.wait(5 / cut.speed, function()
		return cut.exited
	end)
	task.cancel(spin)
	clear(cardBox)
	cut:bars(true)
	cut:clearSfx()
	if burst then
		burst:Destroy()
	end
	item:Destroy()
end

return Hatch
