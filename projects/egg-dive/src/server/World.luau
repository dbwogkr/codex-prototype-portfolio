--!strict
-- 마을 맵. 완성 파일에는 미리 만들어진 맵이 들어 있고, 없으면 이 코드가 같은 맵을 만듭니다.
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local Kit = require(Shared:WaitForChild("Kit"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Fixtures = require(script.Parent:WaitForChild("Fixtures"))
local Layout = require(Shared:WaitForChild("Layout"))
local WorldArt = require(script.Parent:WaitForChild("WorldArt"))

local World = {}
local V = Vector3.new
local function C(r: number, g: number, b: number)
	return Color3.fromRGB(r, g, b)
end
local GRASS, GRASS2, PATH = C(126, 206, 96), C(142, 218, 108), C(238, 218, 176)
local WOOD, WOOD2, CREAM = C(176, 122, 78), C(142, 94, 60), C(255, 246, 226)
local ACCENTS = { C(255, 120, 130), C(255, 180, 70), C(110, 200, 120), C(90, 185, 255), C(175, 140, 255), C(255, 140, 210) }
local NEON = Enum.Material.Neon

local function label(part: BasePart, face: Enum.NormalId, text: string, color: Color3, size: number)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	t.Text = text
	t.TextColor3 = color
	t.TextSize = size
	t.TextWrapped = true
	t.Parent = gui
	local s = Instance.new("UIStroke")
	s.Color = C(70, 42, 30)
	s.Thickness = 3
	s.Parent = t
	gui.Parent = part
	return t
end

local function tree(k: any, x: number, z: number, scale: number, leaf: Color3)
	k:cyl(V(1.6, 7, 1.6) * scale, V(x, 3.5 * scale, z), WOOD2, { collide = true })
	k:ball(V(8, 6.5, 8) * scale, V(x, 9 * scale, z), leaf)
	k:ball(V(6, 5, 6) * scale, V(x + 2.4 * scale, 11 * scale, z + 0.8 * scale), leaf:Lerp(Color3.new(1, 1, 1), 0.14))
	k:ball(V(5, 4, 5) * scale, V(x - 2.6 * scale, 10.6 * scale, z - scale), leaf:Lerp(Color3.new(1, 1, 1), 0.07))
end

local function flower(k: any, x: number, z: number, color: Color3)
	k:block(V(0.16, 0.9, 0.16), V(x, 0.45, z), C(80, 160, 70), { shadow = false })
	k:ball(V(0.95, 0.4, 0.95), V(x, 0.95, z), color, { shadow = false })
	k:ball(V(0.4, 0.3, 0.4), V(x, 1.14, z), C(255, 235, 130), { shadow = false })
end

local function lamp(k: any, x: number, z: number)
	k:cyl(V(0.5, 7, 0.5), V(x, 3.5, z), WOOD2)
	k:ball(V(1.7, 1.9, 1.7), V(x, 7.5, z), C(255, 232, 150), { mat = NEON })
	k:cyl(V(2, 0.35, 2), V(x, 8.5, z), WOOD)
end

local function stall(k: any, name: string, title: string, color: Color3)
	k:block(V(17, 0.6, 9), V(0, 0.3, 0), WOOD, { collide = true })
	k:block(V(16, 3.2, 2), V(0, 2.2, -2.8), CREAM, { collide = true })
	k:block(V(17, 0.5, 2.8), V(0, 4, -2.8), WOOD, { collide = true })
	k:block(V(16, 9, 0.6), V(0, 4.8, 3.6), WOOD2, { collide = true })
	k:pair(function(s)
		k:block(V(0.8, 10, 0.8), V(s * 7.8, 5, -3.6), CREAM, { collide = true })
	end)
	for i = 0, 7 do
		k:block(V(2.2, 0.5, 9.4), V(-7.7 + i * 2.2, 10.2, -0.6), if i % 2 == 0 then color else CREAM, { rot = V(-14, 0, 0) })
		k:ball(V(2.2, 1.3, 1), V(-7.7 + i * 2.2, 8.95, -5.2), if i % 2 == 0 then color else CREAM)
	end
	local sign = k:block(V(12, 2.9, 0.6), V(0, 13, -2.6), WOOD)
	label(sign, Enum.NormalId.Front, title, C(255, 250, 230), 88)
	local pad = k:cyl(V(12, 0.3, 12), V(0, 0.22, -11), color, { mat = NEON, trans = 0.35, shadow = false })
	pad.Name = name
	k:cyl(V(13.4, 0.24, 13.4), V(0, 0.16, -11), Color3.new(1, 1, 1), { shadow = false })
end

local function buildPlot(parent: Instance, index: number): Model
	local k = Kit.new(`Plot{index}`, parent, Layout.plot(index))
	local accent = ACCENTS[(index - 1) % #ACCENTS + 1]
	local W, D = Layout.Half.X, Layout.Half.Z
	-- 로컬 좌표: -Z 가 마을 중심 방향
	k:block(V(W * 2 + 1, 0.5, D * 2 + 1), V(0, 0.05, 0), GRASS2:Lerp(Color3.new(1, 1, 1), 0.12), { collide = true })
	k:block(V(W * 2, 0.4, Layout.Yard), V(0, 0.05, -D - Layout.Yard / 2 - 0.5), PATH, { collide = true })
	for i = 0, 8 do
		local x = -W + i * W / 4
		for _, z in { D, if math.abs(x) > 8 then -D else nil } do
			k:block(V(0.9, 3.4, 0.9), V(x, 1.7, z), CREAM, { collide = true })
			k:ball(V(1.2, 1.2, 1.2), V(x, 3.6, z), accent)
		end
	end
	for i = 1, 6 do
		k:pair(function(side)
			k:block(V(0.9, 3.4, 0.9), V(side * W, 1.7, -D + i * D * 2 / 7), CREAM, { collide = true })
			k:ball(V(1.2, 1.2, 1.2), V(side * W, 3.6, -D + i * D * 2 / 7), accent)
		end)
	end
	for _, y in { 1.2, 2.4 } do
		k:block(V(W * 2, 0.5, 0.4), V(0, y, D), CREAM, { collide = true })
		k:pair(function(side)
			k:block(V(0.4, 0.5, D * 2), V(side * W, y, 0), CREAM, { collide = true })
			k:block(V(W - 8, 0.5, 0.4), V(side * (W + 8) / 2, y, -D), CREAM, { collide = true })
		end)
	end
	-- 입구 아치와 주인 이름
	k:pair(function(side)
		k:cyl(V(1.5, 13, 1.5), V(side * 8, 6.5, -D), WOOD, { collide = true })
		k:ball(V(2.6, 2.6, 2.6), V(side * 8, 13.4, -D), accent)
	end)
	local sign = k:block(V(16, 4.2, 0.9), V(0, 11.4, -D), WOOD)
	sign.Name = "Sign"
	label(sign, Enum.NormalId.Front, "빈 목장", C(255, 250, 230), 74)
	local back = k:block(V(15.4, 3.6, 0.2), V(0, 11.4, -D + 0.5), WOOD2)
	back.Name = "SignBack"
	label(back, Enum.NormalId.Back, "", C(150, 255, 150), 66)
	-- 내리치는 자리
	local at = Layout.Markers.Altar
	k:cyl(V(13, 0.5, 13), V(at.X, 0.4, at.Z), C(255, 238, 190), { collide = true })
	k:cyl(V(10.5, 1, 10.5), V(at.X, 0.7, at.Z), accent, { collide = true })
	k:cyl(V(8, 1.1, 8), V(at.X, 0.85, at.Z), CREAM, { collide = true })
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k:ball(V(1, 1, 1), V(at.X + math.cos(a) * 6.1, 0.85, at.Z + math.sin(a) * 6.1), C(255, 220, 110), { mat = NEON })
	end
	-- 훈련장: 모루와 화덕
	local tx, tz = Layout.Markers.Train.X, Layout.Markers.Train.Z + 4.5
	local ring2 = k:cyl(V(11, 0.3, 11), V(tx, 0.4, tz - 1.5), C(255, 196, 90), { mat = NEON, trans = 0.45, shadow = false })
	ring2.Name = "TrainRing"
	k:block(V(3.4, 1.2, 2.4), V(tx, 1.1, tz), WOOD2, { collide = true })
	local anvil = k:block(V(2.2, 1.1, 1.6), V(tx, 2.2, tz), Config.Anvils[1].color, { collide = true })
	anvil.Name = "AnvilNeck"
	local top = k:block(V(4.6, 1, 2.2), V(tx, 3.2, tz), Config.Anvils[1].color, { collide = true })
	top.Name = "AnvilTop"
	local horn = k:ball(V(2.6, 0.9, 1.7), V(tx - 2.6, 3.2, tz), Config.Anvils[1].color)
	horn.Name = "AnvilHorn"
	local fx, fz = 19, -D - 4.5
	k:block(V(7, 6, 4.4), V(fx, 3.2, fz), C(196, 92, 76), { collide = true })
	k:block(V(3.6, 2.8, 0.6), V(fx, 2.4, fz - 2), C(60, 34, 34))
	k:ball(V(2.8, 2, 0.8), V(fx, 2, fz - 2.1), C(255, 150, 50), { mat = NEON })
	k:block(V(7.8, 0.9, 5.2), V(fx, 6.5, fz), CREAM, { collide = true })
	k:block(V(3, 5, 3), V(fx, 9, fz + 0.4), C(176, 80, 68), { collide = true })
	Fixtures.plot(k, accent)
	flower(k, -W + 2, D - 3, accent)
	flower(k, W - 2, D - 3, C(255, 255, 255))
	local model = k:finish()
	model:SetAttribute("OwnerId", 0)
	return model
end

function World.build(parent: Instance): Model
	local k = Kit.new("Map", parent)
	k:cyl(V(620, 4, 620), V(0, -2.2, 0), GRASS, { collide = true, shadow = false })
	k:cyl(V(660, 10, 660), V(0, -9.3, 0), C(150, 108, 74), { shadow = false })
	-- 길: 가운데 광장과 목장으로 가는 길
	k:cyl(V(64, 0.3, 64), V(0, -0.1, 0), PATH, { collide = true, shadow = false })
	k:cyl(V(52, 0.3, 52), V(0, -0.04, 0), C(250, 234, 198), { collide = true, shadow = false })
	for i = 1, Config.MaxPlots do
		k:block(V(11, 0.3, 52), Vector3.zero, PATH, { shadow = false }).CFrame = Layout.plot(i) * CFrame.new(0, -0.08, -68)
	end
	-- 광장 한가운데: 거대한 알과 둥지
	for i = 0, 17 do
		local a = math.rad(i * 20)
		k:block(V(7.4, 1.8, 2), V(math.cos(a) * 10.5, 1 + (i % 3) * 0.7, math.sin(a) * 10.5), if i % 2 == 0 then WOOD else C(204, 154, 98), { rot = V((i % 3) * 8, 90 - i * 20 + (i % 2) * 14, 8 - (i % 4) * 5), collide = true })
	end
	k:cyl(V(19, 1.6, 19), V(0, 0.8, 0), C(228, 190, 120), { collide = true })
	local egg = EggBuilder.build(7, 3.3)
	egg.Name = "GiantEgg"
	egg:PivotTo(CFrame.new(0, 1.2, 0))
	egg.Parent = k.model
	-- 가게
	for i, shop in { { "HammerPad", "망치 공방", C(255, 110, 120) }, { "TrailPad", "꼬리빛 가게", C(110, 170, 255) } } do
		-- 가게는 목장 맞은편에서 목장을 바라봅니다.
		k.origin = WorldArt.shop(i)
		stall(k, shop[1] :: string, shop[2] :: string, shop[3] :: Color3)
	end
	k.origin = CFrame.identity
	Fixtures.boards(k)
	for i = 0, 5 do
		local a = math.rad(i * 36)
		lamp(k, math.cos(a) * 34, math.sin(a) * 34)
	end
	-- 풍경: 나무, 꽃, 언덕, 구름
	local rng = Random.new(7)
	local leaves = { C(96, 190, 92), C(120, 206, 96), C(255, 170, 190), C(86, 176, 128) }
	for i = 0, 35 do
		local a = math.rad(i * 10 + 4)
		local r = 172 + rng:NextNumber(0, 34)
		tree(k, math.sin(a) * r, math.cos(a) * r, rng:NextNumber(0.9, 1.7), leaves[i % 4 + 1])
	end
	for i = 0, 5 do
		local a = math.rad(({ 108, 144, 180, 216, 252, 180 })[i + 1])
		local far = if i == 5 then 146 else 118
		tree(k, math.sin(a) * far, math.cos(a) * far, 1.15, leaves[i % 4 + 1])
	end
	local petals = { C(255, 150, 170), C(255, 255, 255), C(255, 210, 90), C(170, 160, 255) }
	for i = 1, 70 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(160, 172)
		flower(k, math.sin(a) * r, math.cos(a) * r, petals[i % 4 + 1])
	end
	for i = 0, 13 do
		local a = math.rad(i * 360 / 14)
		local w = rng:NextNumber(90, 130)
		k:ball(V(w, rng:NextNumber(50, 90), w), V(math.sin(a) * 268, -6, math.cos(a) * 268), GRASS:Lerp(C(90, 170, 150), rng:NextNumber(0, 0.7)), { shadow = false })
	end
	for _ = 1, 16 do
		local a, r, y = rng:NextNumber(0, math.pi * 2), rng:NextNumber(150, 330), rng:NextNumber(85, 135)
		local x, z = math.sin(a) * r, math.cos(a) * r
		for j = -1, 1 do
			local s = if j == 0 then 26 else 17
			k:ball(V(s * 1.4, s * 0.75, s), V(x + j * 15, y - math.abs(j) * 2.5, z), C(232, 241, 250), { mat = NEON, shadow = false })
		end
	end
	-- 마을 밖으로 떨어지지 않게 막는 투명한 벽
	for i = 0, 35 do
		local a = math.rad(i * 10)
		local wall = k:block(V(38, 60, 2), Vector3.zero, WOOD, { trans = 1, collide = true, shadow = false })
		wall.CFrame = CFrame.Angles(0, a, 0) * CFrame.new(0, 28, 212)
		wall.Name = "Border"
	end
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = k.model
	for i = 1, Config.MaxPlots do
		buildPlot(plots, i)
	end
	return k:finish()
end

function World.start()
	local map = Workspace:FindFirstChild("Map") :: any
	if Art.load() then
		if map then
			map:Destroy()
		end
		map = WorldArt.build(Workspace)
	end
	map = map or World.build(Workspace)
	World.map = map
	World.plots = map:FindFirstChild("Plots") :: Folder
end

-- 비어 있는 목장을 찾고, 모두 찼으면 바깥 줄에 새로 만듭니다.
function World.claim(player: Player): Model
	local i = 1
	while true do
		local plot = World.plots:FindFirstChild(`Plot{i}`) or (if Art.ready() then WorldArt.plot(World.plots, i) else buildPlot(World.plots, i))
		if plot:GetAttribute("OwnerId") == 0 then
			plot:SetAttribute("OwnerId", player.UserId)
			plot.Sign.Label.Text.Text = `{player.DisplayName}의 목장`
			return plot
		end
		i += 1
	end
end

function World.release(plot: Model)
	plot:SetAttribute("OwnerId", 0)
	plot:SetAttribute("Pets", nil)
	World.setAnvil(plot, 1)
	local p = plot :: any
	p.Sign.Label.Text.Text = "빈 목장"
	p.SignBack.Label.Text.Text = ""
	plot:SetAttribute("Held", nil)
	plot:SetAttribute("Treasures", nil)
	World.setSlots(plot, "", "")
	World.setTreasure(plot, "")
end

function World.setSlots(plot: Model, count: string, price: string)
	local gui = (plot :: any).SlotSign.Label
	gui.Count.Text, gui.Price.Text = count, price
end

function World.setTreasure(plot: Model, text: string)
	(plot :: any).TreasureSign.Label.Text.Text = text
end

function World.setRate(plot: Model, text: string)
	(plot :: any).SignBack.Label.Text.Text = text
end

function World.setAnvil(plot: Model, tier: number)
	local mesh = plot:FindFirstChild("AnvilMesh")
	if mesh and mesh:IsA("BasePart") then
		mesh.Color = Config.Anvils[tier].color
		return
	end
	for _, name in { "AnvilNeck", "AnvilTop", "AnvilHorn" } do
		local part = plot:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Color = Config.Anvils[tier].color
			part.Material = if tier >= 5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

World.map = nil :: any
World.plots = nil :: any
return World
