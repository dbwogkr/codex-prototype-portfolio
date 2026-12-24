-- 부화와 보물 컷신. 희귀할수록 장면이 늘어납니다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Format = require(Shared:WaitForChild("Format"))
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
local oddsBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.13, 0), Size = UDim2.fromOffset(900, 130), Parent = screen }))
local cardBox = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, 0), Size = UDim2.fromOffset(700, 190), Parent = screen }))

local function clear(box)
	box:ClearAllChildren()
	UI.autoScale(box)
end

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

local function chip(parent, text, color, x, width)
	local f = UI.panel({ Position = UDim2.fromOffset(x, 100), Size = UDim2.fromOffset(width, 40), Parent = parent }, color)
	UI.text({ Text = text, TextSize = 22, Parent = f }, 2.5)
	return f
end

local function card(result)
	clear(cardBox)
	local pet, rarity = result.pet, Config.Rarities[result.pet.r]
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = cardBox }, UI.Cream)
	UI.make("Frame", { BackgroundColor3 = rarity.color, BorderSizePixel = 0, Size = UDim2.new(1, -20, 0, 8), Position = UDim2.fromOffset(10, 10), Parent = p })
	UI.text({ RichText = true, Text = Hatch.richName(pet), TextSize = 46, Size = UDim2.new(1, -40, 0, 62), Position = UDim2.fromOffset(20, 26), Weight = Enum.FontWeight.Heavy, Parent = p }, 4)
	chip(p, rarity.name, rarity.color, 24, 110)
	chip(p, Hatch.odds(result.odds), UI.Purple, 148, 210)
	chip(p, `초당 +${Format.short(result.income)}`, UI.Green, 372, 180)
	chip(p, if result.isNew then "새로운 펫!" else "보유 중", if result.isNew then UI.Pink else UI.Gray, 566, 112)
	UI.text({ Text = if result.placed then "목장에 놓았어요  ·  눌러서 계속" else "가방에 넣었어요  ·  눌러서 계속", TextSize = 20, TextColor3 = Color3.fromRGB(120, 104, 128), Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 150), Weight = Enum.FontWeight.Bold, Parent = p }, 0)
	UI.pop(p, 0.5, 0.35)
end

-- 알이 땅에서 튀어나와 금이 가고 터질 때까지
local function crackOpen(cut, st, result, tier)
	local layer = result.layer
	local egg = st:egg(layer, 1)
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
	-- 희귀도 색 받침대 위에 올립니다.
	local podium = cut:kit("Podium", st.A)
	podium:cyl(V(8.6, 0.9, 8.6), V(0, 0.45, 0), UI.shade(best, -0.18))
	podium:cyl(V(7.8, 0.2, 7.8), V(0, 0.98, 0), best:Lerp(WHITE, 0.45), { mat = NEON, shadow = false })
	local spot = st.A * CFrame.new(0, 1.05, 0)
	local function make(silhouette, s)
		local m = PetBuilder.build(pet.l, pet.r, { variant = pet.v, scale = s, silhouette = silhouette })
		m:PivotTo(spot)
		m.Parent = cut.folder
		return m
	end
	-- 검은 실루엣 + 확률이 올라가는 숫자
	local shape = make(true, shown)
	local odds = UI.text({ Text = "", TextSize = 60, Size = UDim2.new(1, 0, 0, 80), Weight = Enum.FontWeight.Heavy, Parent = oddsBox }, 5)
	st:lift(-40) -- 플레이어는 잠시 화면 밖으로
	cut:look(st:at(0.6, 4.6, -12), st:at(0, 2, 0), 60)
	local length = if tier <= 1 and not result.isNew then 0.45 else 0.5 + tier * 0.3
	local tick = 0
	cut:anim(length, function(t)
		shape:PivotTo(spot * CFrame.Angles(0, t * math.pi * 2 * math.ceil(length), 0))
		local value = math.max(1, result.odds ^ t)
		odds.Text = if result.odds < 2 then "두근두근…" elseif value < 2 then "1분의 1" else Hatch.odds(value)
		odds.TextColor3 = WHITE:Lerp(best, t)
		if t - tick > 0.09 then
			tick = t
			Sound.play("click", 0.8 + t * 0.9, 0.7)
		end
	end, E.Quad)
	shape:Destroy()

	-- 공개
	odds.Text = Hatch.odds(result.odds)
	local model = make(false, shown)
	cut:flash(best, 0.03, 0.4)
	cut:ring(st:at(0, 0.4, 0), best, 13, 0.5)
	cut:mood(0.4, { Brightness = 0, Saturation = 0.12, TintColor = WHITE }, if tier >= 4 then nil else cut.clock)
	UI.pop(odds, 1.4, 0.3)
	Sound.play(if tier >= 4 then "fanfare" elseif tier >= 2 or result.isNew then "chimeBig" else "chime")
	if tier >= 4 then
		Sound.play("cheer")
	end
	if tier >= 3 then
		Sound.play("horn")
		cut:confetti(st:at(0, 8, 0), 30 + tier * 14, 26)
	end
	card(result)
	-- 큰 펫은 쿵, 쿵 하고 단계적으로 부풉니다.
	local back = 12
	if scale > shown then
		local steps = 3
		for i = 1, steps do
			local s = shown + (scale - shown) * i / steps
			model:Destroy()
			model = make(false, s)
			back = 13 + (s - shown) * 7.5
			cut:pan(0.2, st:at(-back * 0.2, 4 + s * 1.4, -back), st:at(0, 0.9 + s * 1.3, 0), 52)
			Sound.play("boom", 1.4 - i * 0.2)
			cut:shake(1 + i * 0.6, 0.3)
			cut:wait(0.26)
		end
	end
	-- 기뻐하며 깡충: 눌러서 닫거나 잠시 뒤 자동으로 닫힙니다.
	local start = os.clock()
	local hop = cut:also(function()
		while not cut.done do
			local t = os.clock() - start
			local y = math.abs(math.sin(t * 5)) * (if tier >= 3 then 1.5 else 0.8)
			model:PivotTo(spot * CFrame.new(0, y, 0) * CFrame.Angles(0, math.sin(t * 2.5) * 0.35, math.sin(t * 5) * 0.05))
			task.wait()
		end
	end)
	task.wait(0.35)
	Tap.wait((if tier >= 3 or result.isNew then 4 else 1.7) / cut.speed)
	task.cancel(hop)
	clear(oddsBox)
	clear(cardBox)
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
	local k = cut:kit("Chest", st.A)
	Props.chest(k)
	local box = k:finish()
	local l = cut:kit("Lid", st.A)
	Props.lid(l)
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
	Sound.play("fanfare")
	cut:flash(gold, 0.05, 0.5)
	cut:shake(1.6, 0.4)
	cut:burst(st:at(0, 3, 0), { count = 30, colors = { gold, WHITE, Color3.fromRGB(255, 170, 60) }, size = 0.8, speed = 16, up = 30, round = true, mat = NEON, life = 1.3 })
	local item = Props.treasure(index)
	item.Parent = cut.folder
	cut:pan(0.6, st:at(1, 5, -12), st:at(0, 5, 0), 54)
	cut:anim(0.6, function(a)
		pose(st.A, 112 * a)
		item:PivotTo(st.A * CFrame.new(0, 2 + 4.4 * a, 0) * CFrame.Angles(0, a * 6, 0))
	end, E.Back)
	clear(cardBox)
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = cardBox }, Color3.fromRGB(255, 240, 200))
	UI.text({ Text = `보물 발견!  {t.name}`, TextColor3 = gold, TextSize = 44, Size = UDim2.new(1, 0, 0, 64), Position = UDim2.fromOffset(0, 18), Weight = Enum.FontWeight.Heavy, Parent = p }, 4)
	UI.text({ Text = t.desc, TextSize = 32, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 84) , Parent = p }, 3)
	UI.text({ Text = "영원히 유지되는 효과예요  ·  눌러서 계속", TextSize = 20, TextColor3 = Color3.fromRGB(130, 100, 70), Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 142), Weight = Enum.FontWeight.Bold, Parent = p }, 0)
	UI.pop(p, 0.5, 0.35)
	local start = os.clock()
	local spin = cut:also(function()
		while not cut.done do
			local a = os.clock() - start
			item:PivotTo(st.A * CFrame.new(0, 6.4 + math.sin(a * 2) * 0.4, 0) * CFrame.Angles(0, a * 1.6 + 6, 0))
			task.wait()
		end
	end)
	task.wait(0.4)
	Tap.wait(5 / cut.speed)
	task.cancel(spin)
	clear(cardBox)
end

return Hatch
