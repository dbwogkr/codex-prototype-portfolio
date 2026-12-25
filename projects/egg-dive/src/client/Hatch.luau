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
local IN = Enum.EasingDirection.In
local NEON = Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)

local screen = UI.screen("Hatch", 45)
local oddsBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.03, 0), Size = UDim2.fromOffset(900, 150), Parent = screen }))
local cardBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.965, 0), Size = UDim2.fromOffset(690, 196), Parent = screen }))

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

-- 펫 이름: 변형과 크기를 앞에 붙입니다.
local function nameplate(parent, pet)
	local g = UI.group({ Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 10), ZIndex = 3, Parent = parent })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
	local size, variant = Config.Sizes[pet.z].name, Config.Variants[pet.v]
	local long = if size ~= "" and variant.name ~= "" then 31 else 42
	for i, w in { { size, Color3.fromRGB(255, 176, 122) }, { variant.name, variant.color } } do
		if w[1] ~= "" then
			UI.text({ LayoutOrder = i, Text = w[1], TextColor3 = w[2], TextSize = long, Size = UDim2.fromOffset((utf8.len(w[1]) - select(2, string.gsub(w[1], " ", "")) * 0.7) * long * 0.94 + 8, 70), Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = g }, 4)
		end
	end
	UI.word(`n_p{pet.l}_{pet.r}`, Config.Pets[pet.l][pet.r], 76, { LayoutOrder = 3, ZIndex = 4, Parent = g }, if long == 31 then 330 elseif size ~= "" then 400 else 470)
end

local function card(result)
	UI.reset(cardBox)
	local pet = result.pet
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = cardBox }, UI.Cream, 0.95)
	nameplate(p, pet)
	local list = {
		{ Hatch.odds(result.odds), UI.Purple, math.max(170, utf8.len(Hatch.odds(result.odds)) * 23 + 44) },
		{ `초당 +${Format.short(result.income)}`, UI.Green, 210 },
	}
	if result.isNew then
		table.insert(list, { "새 펫!", UI.Pink, 122 })
	end
	pills(p, 92, list)
	UI.text({ Text = "눌러서 계속", TextSize = 19, TextColor3 = Color3.fromRGB(120, 96, 140), Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 148), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = p }, 0)
	UI.pop(p, 0.5, 0.35)
end

-- 알이 땅에서 튀어나와 금이 가고 터질 때까지
local function crackOpen(cut, st, result, tier)
	local layer = result.layer
	local egg = st:egg(layer, 1, "shock")
	st:lift(0)
	st:arms(160)
	cut:look(st:at(2.5, 4.5, -12), st:at(0, 6, 0), 76)
	Sound.scene("silent")
	st:crater(Config.Layers[layer].glow)
	cut:burst(st:at(0, 0.5, 0), { count = 14, colors = { Config.Layers[layer].accent, Color3.fromRGB(150, 112, 78) }, size = 1.1, speed = 16, up = 34 })
	cut:anim(0.32, function(t)
		egg:PivotTo(st.A * CFrame.new(0, 12 * t, 0) * CFrame.Angles(0, t * 6.28, 0))
	end, E.Quad)
	cut:anim(0.3, function(t)
		egg:PivotTo(st.A * CFrame.new(0, 12 * (1 - t), 0))
	end, E.Quad, IN)
	Sound.play("boom", 1.5, 0.5)
	cut:shake(1, 0.3)
	cut:ring(st:at(0, 0.3, 0), WHITE, 10, 0.4)

	local cracks = EggBuilder.cracks(cut.folder, st.A, WHITE)
	for _, c in cracks do
		c.Transparency = 1
	end
	local function pose(cf)
		egg:PivotTo(cf)
		for _, c in cracks do
			c.CFrame = cf * c:GetAttribute("Local")
		end
	end
	for _, c in cracks do
		c:SetAttribute("Local", st.A:ToObjectSpace(c.CFrame))
	end

	local beats = if tier <= 1 and not result.isNew then 2 else 2 + tier
	for beat = 1, beats do
		local color = Config.Rarities[math.clamp(math.floor(beat / beats * tier + 0.5), 1, tier)].color
		local last = beat == beats
		cut:pan(0.25, st:at(2.4 - beat * 0.3, 3.6, -13 + beat * 0.75), st:at(0, 2.9, 0), 54 - beat * 2)
		Sound.play(`crack{(beat - 1) % 3 + 1}`, 0.85 + beat * 0.09)
		cut:sfx("x_crack", "쩌적!!", { x = if beat % 2 == 1 then 0.22 else 0.79, y = 0.3 + beat % 3 * 0.12, h = 96 + beat * 16, rot = if beat % 2 == 1 then -9 else 8, time = 0.4 })
		if tier >= 3 then
			Sound.play("chime", 0.6 + beat * 0.16, 0.6)
		end
		local upTo = math.floor(#cracks * beat / beats)
		for i = 1, upTo do
			cracks[i].Transparency = 0
			cracks[i].Color = color:Lerp(WHITE, 0.35)
		end
		if tier >= 2 then
			cut:burst(st:at(0, 3, -1.4), { count = 5 + tier, colors = { color, WHITE }, size = 0.55, speed = 12, up = 14, mat = NEON, life = 0.7 })
		end
		cut:shake(0.35 + beat * 0.2, 0.25)
		local swing = math.rad(5 + beat * 2)
		cut:anim(0.34, function(t)
			pose(st.A * CFrame.Angles(0, 0, math.sin(t * math.pi * 4) * swing * (1 - t)))
		end)
		if not last then
			cut:wait(math.max(0.06, 0.22 - beat * 0.03))
		end
	end
	return egg, cracks, pose
end

-- 영웅 이상: 밤이 되고 빛기둥이 솟습니다.
local function ascend(cut, st, tier, pose)
	local color = Config.Rarities[tier].color
	Sound.play("drum")
	Sound.play("riser", 0.8)
	st:lift(-40)
	cut:mood(0.7, { Brightness = -0.08, Saturation = 0.2, TintColor = WHITE:Lerp(color, 0.22) }, 0)
	local k = cut:kit("Ascend", st.A)
	local rays = {}
	for i = 1, 9 do
		rays[i] = k:block(V(0.6, 40, 0.6), V(0, 0, 0), color:Lerp(WHITE, 0.3), { mat = NEON, trans = 0.45, shadow = false })
	end
	local pillar = k:cyl(V(1, 160, 1), V(0, 80, 0), color, { mat = NEON, trans = 1, shadow = false })
	cut.camToken = nil
	cut:anim(if tier >= 5 then 2.2 else 1.6, function(t)
		local a = -math.pi / 2 + t * math.pi * 2
		cut.cf = CFrame.lookAt(st:at(math.cos(a) * (11 + t * 3), 3 + t * 2.5, math.sin(a) * (11 + t * 3)), st:at(0, 3.4, 0))
		cut.fov = 56 + 8 * t
		pose(st.A * CFrame.new(0, t * 1.8, 0) * CFrame.Angles(math.sin(t * 60) * 0.05 * t, t * 3, math.cos(t * 55) * 0.05 * t))
		for i, r in rays do
			r.CFrame = st.A * CFrame.new(0, 3 + t * 1.8, 0) * CFrame.Angles(i * 0.9 + t * 1.6, i * 1.7 + t * 2.2, 0) * CFrame.new(0, 21, 0)
			r.Transparency = 0.85 - 0.5 * t
		end
	end, E.Sine)
	if tier >= 5 and not cut.skipped then
		-- 전설: 마을 전체에서 보이는 빛기둥
		Sound.play("boom", 0.6)
		cut:look(st:at(-30, 34, -120), st:at(0, 26, 0), 60)
		cut:shake(2, 1.2)
		cut:say("마을 전체가 환해졌어요")
		cut:anim(1.3, function(t)
			pillar.Size = V(160, 2 + 16 * t, 2 + 16 * t)
			pillar.Transparency = 0.55 - 0.35 * t
			cut.cf = CFrame.lookAt(st:at(-30 + t * 12, 34, -120 + t * 16), st:at(0, 26 + t * 10, 0))
		end, E.Quad)
		cut:say(nil)
		pillar.Transparency = 1
	end
	cut:look(st:at(1, 5, -12.5), st:at(0, 4.6, 0), 52)
	return k
end

function Hatch.play(cut, st, result)
	local pet = result.pet
	local tier = Hatch.tier(pet)
	local best = Config.Rarities[tier].color
	clear(oddsBox)
	clear(cardBox)
	local egg, cracks, pose = crackOpen(cut, st, result, tier)
	local extra = nil
	if tier >= 4 then
		extra = ascend(cut, st, tier, pose)
	elseif tier == 3 then
		cut:mood(0.3, { Brightness = -0.1, TintColor = WHITE:Lerp(best, 0.15) })
		cut:wait(0.3)
	end
	-- 터짐
	cut:flash(WHITE, 0.08, 0.5)
	Sound.play("boom", 1.2)
	Sound.play("crack3", 0.8)
	cut:shake(1.5 + tier * 0.5, 0.6)
	local layer = Config.Layers[result.layer]
	cut:burst(st:at(0, 3, 0), { count = 26, colors = { layer.eggA, layer.eggB, layer.eggC }, size = 0.85, speed = 22, up = 28, life = 1 })
	egg:Destroy()
	for _, c in cracks do
		c:Destroy()
	end
	if extra then
		extra.model:Destroy()
	end

	local scale = Config.Sizes[pet.z].scale
	local shown = math.min(scale, 1.35)
	-- 하늘 높이에 따로 차린 무대: 희귀도 색 받침대와 화면을 가득 채우는 햇살
	local A = st.A + V(0, 420, 0)
	local function at(x, y, z)
		return (A * CFrame.new(x, y, z)).Position
	end
	local podium = cut:kit("Podium", A)
	podium:cyl(V(9.2, 0.7, 9.2), V(0, 0.3, 0), UI.Ink, { shadow = false })
	podium:cyl(V(8.6, 0.9, 8.6), V(0, 0.45, 0), UI.shade(best, -0.18))
	podium:cyl(V(12.6, 0.7, 12.6), V(0, -0.5, 0), UI.Ink, { shadow = false })
	podium:cyl(V(12, 0.8, 12), V(0, -0.45, 0), UI.shade(best, -0.45))
	podium:cyl(V(7.8, 0.2, 7.8), V(0, 0.98, 0), best:Lerp(WHITE, 0.45), { mat = NEON, shadow = false })
	local spot = A * CFrame.new(0, 1.05, 0)
	local function make(silhouette, s)
		local m = PetBuilder.build(pet.l, pet.r, { variant = pet.v, scale = s, silhouette = silhouette })
		m:PivotTo(spot)
		m.Parent = cut.folder
		return m
	end
	local middle = PetBuilder.height(pet.l, pet.r) * shown * 0.5 + 1
	st:lift(-40) -- 플레이어는 잠시 화면 밖으로
	cut:bars(false)
	-- 펫 크기에 맞춰 글자와 카드 사이에 꽉 차게
	local extent = PetBuilder.extent(pet.l, pet.r)
	local function frame(s)
		local d = math.max(7.5, extent * s * 2.15)
		return at(d * 0.05, 1.05 + PetBuilder.height(pet.l, pet.r) * s * 0.62, -d), at(0, 1.05 + PetBuilder.height(pet.l, pet.r) * s * 0.42, 0)
	end
	local eye, focus = frame(shown)
	cut:look(eye, focus, 60)
	local size = 3 * (extent * scale * 3.15 + 14) -- 넓은 화면에서도 가장자리가 보이지 않게
	local wall = cut:sunburst(at(0, middle, 0), 7 + extent, size, Color3.fromRGB(58, 34, 110), Color3.fromRGB(84, 54, 150))
	local oddsPill = UI.pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(500, 84), Parent = oddsBox }, UI.Night, 0.95)
	local odds = UI.text({ Text = "", TextSize = 44, Size = UDim2.new(1, 0, 1, -8), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = oddsPill }, 4)

	-- 룰렛: 이 층의 펫 그림자가 돌아가다 하나로 멈춥니다.
	local shape = nil
	local function silhouette(rarity)
		if shape then
			shape:Destroy()
		end
		local fit = extent / PetBuilder.extent(pet.l, rarity) * shown
		shape = PetBuilder.build(pet.l, rarity, { scale = fit, silhouette = true })
		shape:PivotTo(spot * CFrame.Angles(0, math.rad(math.random(-35, 35)), 0))
		shape.Parent = cut.folder
		local chance = Formulas.oddsOf(pet.l, rarity, 1, 1)
		odds.Text = `{Config.Rarities[rarity].name} · {if rarity == 1 then "흔함" else Hatch.odds(chance)}`
		odds.TextColor3 = Config.Rarities[rarity].color
		UI.pop(oddsPill, 1.12, 0.14)
		Sound.play("click", 0.8 + rarity * 0.14, 0.8)
	end
	local spins = 4 + math.min(tier, 4)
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
		cut:wait(0.09 + 0.3 * (i / spins) ^ 2.2)
	end
	if cut.skipped then
		silhouette(pet.r)
	end

	-- 황금·유리 같은 변형이나 큰 크기면 어두워지며 확률이 치솟습니다.
	local special = if pet.v > 1 then `v_{pet.v}` elseif pet.z > 1 then `z_{pet.z}` else nil
	local start = Formulas.oddsOf(pet.l, pet.r, 1, 1)
	if special or pet.r >= 4 then
		local length = 0.7 + tier * 0.28
		cut:mood(0.2, { Brightness = -0.16, TintColor = WHITE:Lerp(best, 0.2) })
		cut:sfx("x_heart", "두근!", { x = 0.2, y = 0.5, h = 130, rot = -10, time = length * 0.45 })
		task.delay(length * 0.5 / cut.speed, function()
			if not cut.done then
				cut:sfx("x_heart", "두근!", { x = 0.8, y = 0.5, h = 160, rot = 9, time = length * 0.45 })
			end
		end)
		local tick = 0
		local from = if special then start else 1
		cut:anim(length, function(t)
			shape:PivotTo(spot * CFrame.new(math.sin(t * 70) * 0.06 * t, 0, 0) * CFrame.Angles(0, t * math.pi * 2, 0))
			odds.Text = Hatch.odds(math.max(2, from * (result.odds / from) ^ t))
			odds.TextColor3 = WHITE:Lerp(best, t)
			if t - tick > 0.07 then
				tick = t
				Sound.play("click", 0.8 + t * 0.9, 0.7)
			end
		end, E.Quad)
		if special then
			local words = { v = Config.Variants[pet.v].name, z = Config.Sizes[pet.z].name }
			cut:flash(best, 0, 0.3, 0.8)
			cut:sfx(special, `{words[string.sub(special, 1, 1)]}!!`, { x = 0.5, y = 0.46, h = 220, rot = -6, time = 0.75 })
			Sound.play("chimeBig", 1.2)
			cut:shake(1.2, 0.35)
			cut:wait(0.7)
		end
	else
		cut:wait(0.25)
	end
	shape:Destroy()
	if wall then
		wall:Destroy()
	end

	-- 공개: 희귀도 색 햇살과 큰 글자
	clear(oddsBox)
	local word = UI.word(`r_{pet.r}`, Config.Rarities[pet.r].name, 128 + pet.r * 8, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 60), Rotation = 8, Parent = oddsBox }, 900)
	UI.pop(word, 2.6, 0.3)
	UI.tween(word, 0.7, { Rotation = -4 }, E.Elastic)
	local model = make(false, shown)
	local deep = UI.shade(best, if tier == 1 then -0.32 else -0.3)
	local rays = cut:sunburst(at(0, middle, 0), 7 + extent * scale, size, deep, UI.shade(best, 0.06))
	cut:lines(0.7)
	cut:flash(best, 0.03, 0.4)
	cut:ring(at(0, 0.4, 0), best, 13, 0.5)
	cut:mood(0.4, { Brightness = 0, Saturation = 0.12, TintColor = WHITE }, if tier >= 4 then nil else cut.clock)
	Sound.play(if tier >= 4 then "fanfare" elseif tier >= 2 or result.isNew then "chimeBig" else "chime")
	if tier >= 4 then
		Sound.play("cheer")
	end
	if tier >= 3 then
		Sound.play("horn")
		cut:confetti(at(0, 8, 0), 30 + tier * 14, 26)
	end
	card(result)
	-- 큰 펫은 쿵, 쿵 하고 단계적으로 부풉니다.
	if scale > shown then
		local steps = 3
		for i = 1, steps do
			local s = shown + (scale - shown) * i / steps
			model:Destroy()
			model = make(false, s)
			cut:sfx("x_grow", "쿵!", { x = 0.2 + i % 2 * 0.6, y = 0.4, h = 120 + i * 40, rot = -8 + i * 5, time = 0.3 })
			local from, toward = frame(s)
			cut:pan(0.2, from, toward, 60)
			Sound.play("boom", 1.4 - i * 0.2)
			cut:shake(1 + i * 0.6, 0.3)
			cut:wait(0.26)
		end
	end
	-- 기뻐하며 깡충: 눌러서 닫거나 잠시 뒤 자동으로 닫힙니다.
	local began = os.clock()
	local hop = cut:also(function()
		while not cut.done do
			local t = os.clock() - began
			local y = math.abs(math.sin(t * 5)) * (if tier >= 3 then 1.5 else 0.8)
			model:PivotTo(spot * CFrame.new(0, y, 0) * CFrame.Angles(0, math.sin(t * 2.5) * 0.35, math.sin(t * 5) * 0.05))
			task.wait()
		end
	end)
	result.revealed = true
	local function left()
		return cut.exited
	end
	if not left() then
		task.wait(0.35)
	end
	Tap.wait((if tier >= 3 or result.isNew then 4 else 1.7) / cut.speed, left)
	task.cancel(hop)
	clear(oddsBox)
	clear(cardBox)
	cut:bars(true)
	if rays then
		rays:Destroy()
	end
	model:Destroy()
	podium.model:Destroy()
	st:lift(0)
end

function Hatch.close()
	clear(oddsBox)
	clear(cardBox)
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
