-- 마을 맵. 완성 파일에는 기본 도형으로 미리 지은 맵이 들어 있고, 3D 모형을 불러오면 같은 배치로 새로 짓습니다.
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Format = require(Shared:WaitForChild("Format"))
local Kit = require(Shared:WaitForChild("Kit"))
local Layout = require(Shared:WaitForChild("Layout"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))

local World = {}
local V, put = Vector3.new, Pieces.put
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local NEON = Enum.Material.Neon
local FRONT, BACK = Enum.NormalId.Front, Enum.NormalId.Back
local MINT, INK, CREAM, GOLD, DEEP, WHITE, YELLOW = C(99, 220, 174), C(29, 16, 48), C(255, 243, 207), C(255, 200, 70), C(91, 63, 176), C(255, 255, 255), C(255, 226, 90)
local LILAC, GREEN = C(140, 134, 200), C(140, 255, 120)
local ACCENTS = { C(255, 130, 140), C(255, 190, 90), C(120, 215, 130), C(105, 195, 255), C(185, 150, 255) }

---------------------------------------------------------------- 공통 부품
local function studs(part, color, size)
	local image = Art.single("stud")
	if image then
		local t = Instance.new("Texture")
		t.Texture = image
		t.Face = Enum.NormalId.Top
		t.StudsPerTileU, t.StudsPerTileV = size or 10, size or 10
		t.Color3 = color
		t.Parent = part
	end
end

local function solid(k, size, pos)
	local p = k:block(size, pos, INK, { trans = 1, collide = true, shadow = false })
	p.Name = "Solid"
	return p
end

local function label(part, face, name, props)
	local gui = part:FindFirstChild("Label")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Label"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = part
	end
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	t.Text = ""
	t.TextColor3 = WHITE
	for k, v in props do
		t[k] = v
	end
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 4
	s.Parent = t
	t.Parent = gui
	return t
end

-- 글자나 그림이 붙는 투명한 판
local function board(k, name, size, pos, face)
	local p = k:block(V(size.X, size.Y, 0.1), pos, INK, { trans = 1, shadow = false })
	p.Name = name
	if face == BACK then
		p:SetAttribute("Back", true)
	end
	return p
end

local function sprite(part, name)
	local props = Art.sprite(name)
	if not props then
		return false
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = FRONT
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ScaleType = Enum.ScaleType.Fit
	for key, value in props do
		image[key] = value
	end
	image.Parent = gui
	gui.Parent = part
	return true
end

-- 빛기둥이 올라오는 동그란 발판
local function pad(k, name, pos, color, size)
	size = size or 9
	k:cyl(V(size, 0.24, size), V(pos.X, 0.36, pos.Z), INK, { shadow = false })
	k:cyl(V(size * 0.93, 0.24, size * 0.93), V(pos.X, 0.42, pos.Z), WHITE, { shadow = false })
	local p = k:cyl(V(size * 0.8, 0.26, size * 0.8), V(pos.X, 0.48, pos.Z), color, { mat = NEON, trans = 0.15, shadow = false })
	p.Name = name
	return p
end
local function glow(k, pos, color, size)
	k:cyl(V(size, 7, size), V(pos.X, 4, pos.Z), color, { mat = NEON, trans = 0.88, shadow = false })
end

---------------------------------------------------------------- 목장
local GATE = 4.1 -- 입구 폭의 절반
local function buildPlot(parent, index)
	local at = Layout.plot(index)
	local k = Kit.new(`Plot{index}`, parent, at)
	local accent = ACCENTS[(index - 1) % #ACCENTS + 1]
	local W, D = Layout.Half.X, Layout.Half.Z
	if index > Config.MaxPlots then -- 사람이 더 들어왔을 때: 따로 떨어진 땅 (가게는 메뉴에서 열 수 있음)
		k:block(V(34, 2, 100), V(0, -1.05, -12), MINT, { collide = true, shadow = false })
	end
	-- 목장 바닥: 마당과 이어지는 잔디에 얇은 테두리
	k:block(V(W * 2 + 1.2, 0.34, D * 2 + 1.2), V(0, 0.02, 0), INK, { shadow = false })
	local ground = k:block(V(W * 2, 0.4, D * 2), V(0, 0.06, 0), accent, { collide = true, shadow = false })
	studs(ground, accent:Lerp(WHITE, 0.3), 8)
	-- 울타리: 앞은 가운데가 입구
	local step = W * 2 / 3
	local small = step / 12.8
	for i = 0, 2 do
		put(k.model, "fence", at * CFrame.new(W - i * step, 0.2, D), small)
	end
	for side = -1, 1, 2 do
		for i = 0, 3 do
			put(k.model, "fence", at * CFrame.new(side * W, 0.2, -D + i * D / 2) * CFrame.Angles(0, math.rad(90), 0), D / 2 / 12.8)
		end
		solid(k, V(1, 8, D * 2), V(side * W, 4, 0))
		solid(k, V(W - GATE, 8, 1), V(side * (W + GATE) / 2, 4, -D))
	end
	put(k.model, "fence", at * CFrame.new(W, 0.2, -D), (W - GATE) / 12.8)
	put(k.model, "fence", at * CFrame.new(-GATE, 0.2, -D), (W - GATE) / 12.8)
	solid(k, V(W * 2, 8, 1), V(0, 4, D))
	-- 입구 간판 (부화 장면에서는 잠시 숨깁니다)
	local gate = Kit.new("Gate", k.model, at)
	put(gate.model, "arch", at * CFrame.new(0, 0.1, -D), 0.56)
	label(board(gate, "Sign", V(6.6, 1.9, 0), V(0, 6.93, -D - 0.42)), FRONT, "Text", { TextSize = 44, Text = "빈 목장" })
	label(board(gate, "SignBack", V(6.6, 1.9, 0), V(0, 6.93, -D + 0.42), BACK), BACK, "Text", { TextSize = 50, TextColor3 = GREEN })
	-- 입구 오른쪽(마당에서 볼 때): 자리 넓히기 표지판과 방송 화면
	local slot = Layout.Markers.SlotPad
	put(k.model, "signpost", at * CFrame.new(slot.X, 0.1, slot.Z + 5), 0.66)
	local count = board(k, "SlotSign", V(5.1, 2.4, 0), V(slot.X, 3, slot.Z + 4.6))
	label(count, FRONT, "Count", { Size = UDim2.fromScale(1, 0.5), TextColor3 = WHITE, TextSize = 44 })
	label(count, FRONT, "Price", { Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.48), TextColor3 = GREEN, TextSize = 42 })
	pad(k, "SlotPad", slot, C(120, 230, 90), 7)
	put(k.model, "tv", at * CFrame.new(-19.4, 0.1, -25) * CFrame.Angles(0, math.rad(-14), 0), 0.72)
	local screen = k:block(V(4.4, 2.6, 0.1), V(-19.4, 2.7, -25.5), INK, { trans = 1, shadow = false, rot = V(0, -14, 0) })
	sprite(screen, "i_boss")
	-- 입구 왼쪽(마당에서 볼 때): 벽돌 바닥 위의 대장간, 안내판, 모루, 앞쪽 발판
	k:block(V(18.6, 0.3, 18.6), V(11.6, 0.03, -34), INK, { shadow = false })
	local patch = k:block(V(18, 0.36, 18), V(11.6, 0.08, -34), C(214, 138, 116), { collide = true, shadow = false })
	studs(patch, C(236, 170, 148), 6)
	put(k.model, "forge", at * CFrame.new(15, 0.2, -31))
	solid(k, V(8, 9, 5), V(15, 4.5, -30.2))
	put(k.model, "infoboard", at * CFrame.new(6.6, 0.2, -28))
	local info = board(k, "AnvilSign", V(5.8, 4.4, 0), V(6.6, 4.6, -28.6))
	label(info, FRONT, "Title", { Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 4), Text = "모루 바꾸기", TextSize = 38 })
	label(info, FRONT, "Item", { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 54), TextSize = 44 })
	label(info, FRONT, "Effect", { Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 102), TextSize = 21, TextColor3 = C(150, 230, 255) })
	label(info, FRONT, "Price", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 134), TextSize = 40, TextColor3 = GREEN })
	local train = Layout.Markers.Train
	local ax, az = train.X, train.Z + 4.4
	put(k.model, "stump", at * CFrame.new(ax, 0.2, az), 1.1)
	local anvil = put(k.model, "anvil_top", at * CFrame.new(ax, 1.9, az))
	for _, p in anvil:GetDescendants() do
		if p.Name == "anvil_top" and p:IsA("BasePart") then
			p.Name = "AnvilMesh"
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
			p.Color = Config.Anvils[1].color
			p.Parent = k.model
		end
	end
	solid(k, V(5, 4, 2.4), V(ax, 2, az))
	local top = board(k, "AnvilTop", V(3, 0.4, 0), V(ax, 3.7, az))
	top.Size = V(3, 0.4, 1.6)
	pad(k, "AnvilPad", Layout.Markers.AnvilPad, YELLOW, 8.4)
	-- 표식: 코드가 위치를 찾을 때 씁니다.
	for name, pos in Layout.Markers do
		if name ~= "AnvilPad" and name ~= "SlotPad" then
			local m = k:block(V(1, 1, 1), pos, accent, { trans = 1, shadow = false })
			m.Name = name
			if name == "Altar" then -- 내리칠 때는 목장 안쪽을 바라봅니다.
				m.CFrame *= CFrame.Angles(0, math.pi, 0)
			end
		end
	end
	-- 목장 뒤: 계단식 담 위의 보물 제단 (장면에서는 카메라를 가리지 않게 숨깁니다)
	local back = Kit.new("Back", k.model, at)
	back:block(V(34, 8, 7), V(0, 4, D + 4.6), LILAC, { collide = true })
	back:block(V(34.4, 0.9, 7.6), V(0, 8.2, D + 4.6), C(120, 214, 110))
	back:block(V(34, 5, 6), V(0, 10.5, D + 11), LILAC:Lerp(WHITE, 0.12))
	back:block(V(34.4, 0.9, 6.6), V(0, 13.2, D + 11), C(120, 214, 110))
	back:block(V(27, 13.4, 1.2), V(0, 20, D + 12), INK, { shadow = false })
	back:block(V(26, 12.4, 1.4), V(0, 20, D + 11.8), DEEP)
	back:block(V(23, 3.6, 1), V(0, 27.6, D + 11.4), INK, { shadow = false })
	label(board(back, "TreasureSign", V(22, 3.4, 0), V(0, 27.6, D + 10.8)), FRONT, "Text", { TextColor3 = YELLOW, TextSize = 78 })
	local niche = label(board(back, "Niche", V(25, 11.4, 0), V(0, 20, D + 11)), FRONT, "Text", { Text = "?   ?   ?   ?\n?   ?   ?", TextColor3 = C(150, 120, 235), TextSize = 96 })
	niche.Parent.PixelsPerStud = 20
	for i = 1, #Config.Treasures do
		local x = (i - (#Config.Treasures + 1) / 2) * 4.3
		back:cyl(V(3.7, 0.5, 3.7), V(x, 8.9, D + 3.6), INK, { shadow = false })
		local stand = back:block(V(2.8, 2, 2.8), V(x, 9.7, D + 3.6), CREAM)
		stand.Name = `Stand{i}`
		back:block(V(3.2, 0.45, 3.2), V(x, 10.8, D + 3.6), GOLD, { shadow = false })
		label(stand, FRONT, "Text", { Text = "?", TextColor3 = C(150, 130, 210), TextSize = 74 })
	end
	local model = k:finish()
	model:SetAttribute("OwnerId", 0)
	return model
end

---------------------------------------------------------------- 마당
local SOUTH = CFrame.Angles(0, math.pi, 0) -- 북쪽(목장 쪽)을 바라봄

local function leaderboards(k)
	for i, data in Config.Boards do
		local x, high = -15 + (i - 2) * 12.4, if i == 2 then 20 else 17
		k.origin = CFrame.new(x, 0, 6) * SOUTH
		local color = ({ C(80, 200, 255), C(120, 230, 90), C(200, 130, 255) })[i]
		for s = -1, 1, 2 do
			k:block(V(1.2, high + 1.4, 1.4), V(s * 6, (high + 1.4) / 2, 0.4), C(142, 94, 60), { collide = true })
		end
		k:block(V(12, high - 1, 0.8), V(0, high / 2 + 1, 0.4), INK, { collide = true })
		k:block(V(11, 3, 1), V(0, high - 1.4, 0.2), color)
		label(board(k, `BoardHead{i}`, V(11, 3, 0), V(0, high - 1.4, -0.4)), FRONT, "Text", { Text = data.title, TextSize = 44 })
		local face = board(k, `Board{i}`, V(10.8, high - 4.6, 0), V(0, (high - 4.6) / 2 + 1.4, -0.12))
		local common = { TextSize = 32, LineHeight = 1.2, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 8) }
		label(face, FRONT, "Names", common).TextXAlignment = Enum.TextXAlignment.Left
		local scores = label(face, FRONT, "Scores", common)
		scores.TextXAlignment = Enum.TextXAlignment.Right
		scores.TextColor3 = YELLOW
		face.Label.Names.Text = "순위를 불러오는 중…"
	end
	-- 순위표 위의 커다란 전광판과 꼬 사장
	k.origin = CFrame.new(-15, 0, 5.4) * SOUTH
	k:block(V(20, 7.6, 1.4), V(0, 25.4, 0.6), GOLD)
	k:block(V(18.8, 6.4, 1.6), V(0, 25.4, 0.5), INK)
	for i = 0, 10 do
		for s = -1, 1, 2 do
			k:ball(V(0.7, 0.7, 0.7), V(-9.4 + i * 1.88, 25.4 + s * 3.5, -0.2), C(255, 242, 180), { mat = NEON, shadow = false })
		end
	end
	local sign = board(k, "Marquee", V(18, 6, 0), V(0, 25.4, -0.4))
	label(sign, FRONT, "Title", { Size = UDim2.fromScale(1, 0.5), TextSize = 84, TextColor3 = YELLOW, Text = "꼬꼬 알 공장" })
	label(sign, FRONT, "Text", { Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.47), TextSize = 62 })
	put(k.model, "boss_yell", k.origin * CFrame.new(0, 29.2, 0.8), 1.25)
	k.origin = CFrame.identity
end

function World.build(parent)
	local k = Kit.new("Map", parent)
	local root = k.model
	local ground = k:block(V(560, 4, 420), V(0, -2, 60), MINT, { collide = true, shadow = false })
	studs(ground, MINT, 12)
	-- 담: 남쪽, 서쪽, 동쪽 (북쪽은 목장 뒤의 보물 담)
	local W, E = Layout.West, Layout.East
	local function wall(from, to, turn)
		local length = (to - from).Magnitude
		local n = math.ceil(length / 20.1)
		for i = 0, n - 1 do
			local p = from:Lerp(to, (i + 0.5) / n)
			put(root, if i % 2 == 0 then "carton1" else "carton2", CFrame.new(p) * CFrame.Angles(0, turn, 0), length / n / 17.5)
		end
		local mid = from:Lerp(to, 0.5)
		k:block(V(length, 60, 2), Vector3.zero, INK, { trans = 1, collide = true, shadow = false }).CFrame = CFrame.new(mid + V(0, 28, 0)) * CFrame.Angles(0, turn, 0)
	end
	wall(V(W, 0, 0), V(E, 0, 0), math.pi)
	wall(V(W, 0, 0), V(W, 0, 104), math.rad(-90))
	wall(V(E, 0, 104), V(E, 0, 0), math.rad(90))
	k:block(V(E - W, 60, 2), V(0, 28, 106), INK, { trans = 1, collide = true, shadow = false })
	-- 서쪽 끝: 가게 두 곳
	for i, shop in { { "HammerPad", "stall_red", "t_hammer", C(255, 110, 130), 37, "망치 공방" }, { "TrailPad", "stall_blue", "t_trail", C(100, 200, 255), 20, "꼬리빛 가게" } } do
		local cf = CFrame.new(W + 8.5, 0, shop[5]) * CFrame.Angles(0, math.rad(-90), 0)
		put(root, shop[2], cf, 1.05)
		k.origin = cf
		solid(k, V(12, 10, 6), V(0, 5, 0))
		local name = board(k, "ShopName", V(7.8, 1.9, 0), V(0, 10.9, -3.75))
		if not sprite(name, shop[3]) then
			label(name, FRONT, "Text", { Text = shop[6], TextSize = 58 })
		end
		put(root, if i == 1 then "crate" else "star_sign", cf * CFrame.new(if i == 1 then 7.6 else -7.4, 0, -3), 0.9)
		pad(k, shop[1], V(0, 0, -9), shop[4], 10)
		glow(k, V(0, 0, -9), shop[4], 9)
		k.origin = CFrame.identity
	end
	-- 남쪽, 서쪽부터: 우편함, 사장 사무실, 출근 도장판, 순위표, 전시 알 두 개, 선물, 펫 판매대, 안내판
	put(root, "mailbox", CFrame.new(-81, 0, 8) * CFrame.Angles(0, math.rad(200), 0), 0.95)
	put(root, "office", CFrame.new(-64, 0, 9) * SOUTH)
	k.origin = CFrame.new(-64, 0, 9) * SOUTH
	solid(k, V(15.6, 14, 11), V(0, 7, 0))
	label(board(k, "OfficeName", V(11, 2, 0), V(0, 8.3, -5.3)), FRONT, "Text", { Text = "사장실", TextSize = 66, TextColor3 = YELLOW })
	k.origin = CFrame.new(-45, 0, 5.4) * SOUTH
	put(root, "stampboard", k.origin, 0.95)
	solid(k, V(12, 16, 4), V(0, 8, 0))
	pad(k, "StampPad", V(0, 0, -8), C(255, 122, 89), 10)
	k.origin = CFrame.identity
	leaderboards(k)
	for i, egg in { { 8, 3, C(140, 220, 255) }, { 20.5, 7, C(255, 160, 230) } } do
		local layer = Config.Layers[egg[2]]
		k.origin = CFrame.new(egg[1], 0, 7) * SOUTH
		pad(k, `EggPad{i}`, V(0, 0, 0), egg[3], 10.5)
		glow(k, V(0, 0, 0), egg[3], 9)
		local model = EggBuilder.build(egg[2], 1.45)
		model.Name = `ShowEgg{i}`
		model:PivotTo(k.origin * CFrame.new(0, 5.6, 0))
		model.Parent = root
		label(board(k, "EggName", V(13, 4, 0), V(0, 16.6, -0.5)), FRONT, "Text", { Text = `{layer.egg}\n{Format.comma(layer.depth)} m 아래`, TextSize = 58, TextColor3 = egg[3] })
	end
	k.origin = CFrame.new(33, 0, 6.6) * SOUTH
	put(root, "giftbox", k.origin, 0.95)
	solid(k, V(6.4, 7, 6.4), V(0, 3.5, 0))
	label(board(k, "GiftName", V(12, 3, 0), V(0, 11, -1)), FRONT, "Text", { Text = "무료 선물", TextSize = 70, TextColor3 = YELLOW })
	pad(k, "GiftPad", V(0, 0, -8), YELLOW, 9)
	k.origin = CFrame.new(47, 0, 6.6) * SOUTH
	put(root, "stall_blue", k.origin)
	solid(k, V(11, 10, 6), V(0, 5, 0))
	label(board(k, "SellName", V(7.4, 1.8, 0), V(0, 10.4, -3.6)), FRONT, "Text", { Text = "펫 팔기", TextSize = 56 })
	pad(k, "SellPad", V(0, 0, -8.4), C(110, 235, 160), 9)
	k.origin = CFrame.new(60, 0, 5) * SOUTH
	put(root, "infoboard", k.origin, 1.7)
	label(board(k, "TipTitle", V(9.4, 2, 0), V(0, 10.6, -0.95)), FRONT, "Text", { Text = "알바 구함", TextSize = 66 })
	label(board(k, "Tip", V(9.6, 5, 0), V(0, 6.6, -0.6)), FRONT, "Text", { Text = "알 잘 깨는 사람\n월급은 협의\n(깎는 쪽으로)", TextSize = 46, LineHeight = 1.15 })
	-- 동쪽 끝: 광산 입구와 보물 창고
	k.origin = CFrame.new(E - 7, 0, 30) * CFrame.Angles(0, math.rad(90), 0)
	put(root, "minegate", k.origin)
	solid(k, V(38, 20, 7), V(0, 10, 2))
	label(board(k, "MineName", V(13, 1.8, 0), V(0, 12.4, -2.75)), FRONT, "Text", { Text = "땅속 입구", TextSize = 56, TextColor3 = YELLOW })
	local chest = Art.model("chest", { origin = k.origin * CFrame.new(10, 0.5, -10), scale = 1.3, parent = root })
	if not chest then
		k:block(V(6, 4.4, 4), V(10, 2.6, -10), C(176, 102, 60))
		k:block(V(6.3, 1, 4.3), V(10, 3.4, -10), GOLD)
	end
	pad(k, "TreasurePad", V(10, 0, -10), C(190, 120, 255), 11)
	glow(k, V(10, 0, -10), C(190, 120, 255), 10)
	k.origin = CFrame.identity
	-- 담 너머: 나무와 알 공장 건물, 컨베이어
	local rng = Random.new(11)
	for i = 0, 12 do
		put(root, if i % 2 == 0 then "tree" else "tree2", CFrame.new(W + 6 + i * 13.4, 0, -13 - i % 3 * 4) * CFrame.Angles(0, i, 0), 1.5)
	end
	for i = 0, 6 do
		put(root, if i % 2 == 0 then "tree2" else "tree", CFrame.new(W - 12 - i % 2 * 5, 0, 4 + i * 15), 1.5)
		put(root, if i % 2 == 0 then "tree" else "tree2", CFrame.new(E + 14 + i % 2 * 5, 0, 4 + i * 15), 1.5)
	end
	local n = 0
	local function towers(x, z, turn, scale)
		n += 1
		put(root, `tower{n % 5 + 1}`, CFrame.new(x, 0, z) * CFrame.Angles(0, turn + math.rad(rng:NextNumber(-9, 9)), 0), scale * rng:NextNumber(0.9, 1.15))
	end
	for i = 0, 10 do
		towers(-120 + i * 24, -40 - i % 2 * 26, math.pi, if i % 2 == 0 then 1.35 else 1.9)
		towers(-120 + i * 24, 134 + i % 2 * 26, 0, if i % 2 == 0 then 1.6 else 2.1)
	end
	for i = 0, 5 do
		towers(-124 - i % 2 * 26, -10 + i * 25, math.rad(-90), if i % 2 == 0 then 1.35 else 1.9)
		towers(124 + i % 2 * 26, -10 + i * 25, math.rad(90), if i % 2 == 0 then 1.35 else 1.9)
	end
	for i = 0, 3 do
		put(root, "belt", CFrame.new(-78 + i * 52, 17 + i % 2 * 5, -20) * CFrame.Angles(0, math.pi, math.rad(if i % 2 == 0 then 4 else -4)), 1.5)
	end
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = root
	for i = 1, Config.MaxPlots do
		buildPlot(plots, i)
	end
	return k:finish()
end

---------------------------------------------------------------- 운영
-- 간판 글자들. 각자의 화면에서 간판을 잠시 숨겨도 서버는 이 참조로 글자를 바꿉니다.
local signs = {}
local function signsOf(plot)
	if not signs[plot] then
		signs[plot] = { owner = plot.Gate.Sign.Label.Text, rate = plot.Gate.SignBack.Label.Text, treasure = plot.Back.TreasureSign.Label.Text, slots = plot.SlotSign.Label, anvil = plot.AnvilSign.Label }
	end
	return signs[plot]
end

function World.start()
	local map = Workspace:FindFirstChild("Map")
	if Art.load() then
		if map then
			map:Destroy()
		end
		map = nil
	end
	map = map or World.build(Workspace)
	World.map = map
	World.plots = map:FindFirstChild("Plots")
end

function World.claim(player)
	local i = 1
	while true do
		local plot = World.plots:FindFirstChild(`Plot{i}`) or buildPlot(World.plots, i)
		if plot:GetAttribute("OwnerId") == 0 then
			plot:SetAttribute("OwnerId", player.UserId)
			signsOf(plot).owner.Text = `{player.DisplayName}의 목장`
			return plot
		end
		i += 1
	end
end

function World.release(plot)
	plot:SetAttribute("OwnerId", 0)
	for _, name in { "Pets", "Held", "Treasures" } do
		plot:SetAttribute(name, nil)
	end
	World.setAnvil(plot, 1)
	signsOf(plot).owner.Text = "빈 목장"
	signsOf(plot).rate.Text = ""
	World.setSlots(plot, "", "")
	World.setTreasure(plot, "")
end

function World.setRate(plot, text)
	signsOf(plot).rate.Text = text
end

function World.setSlots(plot, count, price)
	local gui = signsOf(plot).slots
	gui.Count.Text, gui.Price.Text = count, price
end

function World.setTreasure(plot, text)
	signsOf(plot).treasure.Text = text
end

function World.setAnvil(plot, tier)
	for _, part in plot:GetChildren() do
		if part.Name == "AnvilMesh" then
			part.Color = Config.Anvils[tier].color
		end
	end
	local item = Config.Anvils[tier + 1]
	local gui = signsOf(plot).anvil
	gui.Item.Text = if item then item.name else Config.Anvils[tier].name
	gui.Effect.Text = if item then `들 때마다 경험치 +{Format.short(item.xp)}` else "가장 좋은 모루"
	gui.Price.Text = if item then `${Format.short(item.cost)}` else ""
end

return World
