-- 꼬꼬 알 공장 마을. 직접 만든 3D 모형으로 짓습니다. (모형을 올리기 전에는 World 의 기본 도형 마을을 씁니다)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local Kit = require(Shared:WaitForChild("Kit"))

local WorldArt = {}
local V = Vector3.new
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local NEON = Enum.Material.Neon
local MINT, CREAM, SUN, INK = C(99, 220, 174), C(255, 243, 207), C(255, 229, 154), C(29, 16, 48)
local ACCENTS = { C(255, 130, 140), C(255, 190, 90), C(120, 215, 130), C(105, 195, 255), C(185, 150, 255), C(255, 155, 215) }
WorldArt.PlotSize = V(64, 0, 51.2)

local function studs(part, color, size)
	local t = Instance.new("Texture")
	t.Texture = Art.single("stud")
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU = size or 10
	t.StudsPerTileV = size or 10
	t.Color3 = color
	t.Parent = part
end

local function put(parent, name, cf, scale)
	return Art.model(name, { origin = cf, scale = scale, parent = parent })
end

-- 모형에는 충돌이 없으므로 보이지 않는 상자로 막습니다.
local function solid(k, size, pos, turn)
	local p = k:block(size, pos, INK, { trans = 1, collide = true, shadow = false, rot = turn })
	p.Name = "Solid"
	return p
end

local function letters(part, face, sprite)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ScaleType = Enum.ScaleType.Fit
	for key, value in Art.sprite(sprite) do
		image[key] = value
	end
	image.Parent = gui
	gui.Parent = part
end

local function label(part, face, color, size)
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
	t.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	t.Text = ""
	t.TextColor3 = color
	t.TextSize = size
	t.TextWrapped = true
	t.Parent = gui
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 5
	s.Parent = t
	gui.Parent = part
end

function WorldArt.plot(parent, index)
	local ring, spot = (index - 1) // Config.MaxPlots, (index - 1) % Config.MaxPlots
	local angle = math.rad(spot * 60 + (if ring % 2 == 1 then 30 else 0))
	local radius = 94 + ring * 120
	local at = CFrame.new(math.sin(angle) * radius, 0, math.cos(angle) * radius) * CFrame.Angles(0, angle, 0)
	local k = Kit.new(`Plot{index}`, parent, at)
	local accent = ACCENTS[(index - 1) % #ACCENTS + 1]
	local W, D = 32, 25.6
	k:block(V(W * 2 + 1.6, 0.5, D * 2 + 1.6), V(0, 0.02, 0), INK, { shadow = false })
	local ground = k:block(V(W * 2, 0.6, D * 2), V(0, 0.1, 0), accent, { collide = true, shadow = false })
	studs(ground, accent:Lerp(Color3.new(1, 1, 1), 0.35), 8)
	-- 울타리: 뒤 5칸, 양옆 4칸, 앞은 가운데 한 칸이 입구
	for i = 0, 4 do
		put(k.model, "fence", at * CFrame.new(W - i * 12.8, 0.3, D))
		if i ~= 2 then
			put(k.model, "fence", at * CFrame.new(W - i * 12.8, 0.3, -D))
		end
	end
	for i = 0, 3 do
		for s = -1, 1, 2 do
			put(k.model, "fence", at * CFrame.new(s * W, 0.3, -D + i * 12.8) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
	solid(k, V(W * 2, 8, 1), V(0, 4, D))
	for s = -1, 1, 2 do
		solid(k, V(1, 8, D * 2), V(s * W, 4, 0))
		solid(k, V(25.6, 8, 1), V(s * 19.2, 4, -D))
	end
	put(k.model, "arch", at * CFrame.new(0, 0.2, -D))
	for s = -1, 1, 2 do
		solid(k, V(2, 12, 2), V(s * 7, 6, -D))
	end
	local front = k:block(V(12, 2.7, 0.1), V(0, 9.2, -D - 0.75), INK, { trans = 1, shadow = false })
	front.Name = "Sign"
	label(front, Enum.NormalId.Front, Color3.new(1, 1, 1), 76)
	front.Label.Text.Text = "빈 목장"
	local back = k:block(V(12, 2.7, 0.1), V(0, 9.2, -D + 0.68), INK, { trans = 1, shadow = false })
	back.Name = "SignBack"
	label(back, Enum.NormalId.Back, C(150, 255, 130), 76)
	-- 내리치는 원판, 대장간, 모루
	put(k.model, "altar", at * CFrame.new(-17, 0.35, -11), 1.12)
	solid(k, V(11, 1.4, 11), V(-17, 0.7, -11))
	put(k.model, "forge", at * CFrame.new(22, 0.4, -3) * CFrame.Angles(0, math.rad(22), 0))
	solid(k, V(8, 10, 5), V(22.2, 5, -2), V(0, 22, 0))
	put(k.model, "stump", at * CFrame.new(15, 0.4, -10.5), 1.15)
	local anvil = put(k.model, "anvil_top", at * CFrame.new(15, 2.2, -10.5))
	for _, p in anvil:GetChildren() do
		if p.Name == "anvil_top" then
			p.Name = "AnvilMesh"
			p.TextureID = ""
			p.Color = Config.Anvils[1].color
			p.Parent = k.model
		end
	end
	solid(k, V(5, 4, 2.4), V(15, 2.2, -10.5))
	local top = k:block(V(3, 0.4, 1.6), V(15, 4, -10.5), INK, { trans = 1, shadow = false })
	top.Name = "AnvilTop"
	local ring2 = k:cyl(V(13, 0.2, 13), V(15, 0.42, -13), C(255, 206, 90), { mat = NEON, trans = 0.45, shadow = false })
	ring2.Name = "TrainRing"
	put(k.model, "crate", at * CFrame.new(28, 0.4, -20) * CFrame.Angles(0, math.rad(-20), 0))
	put(k.model, "crate", at * CFrame.new(-28.5, 0.4, -21) * CFrame.Angles(0, math.rad(35), 0), 0.8)
	for name, pos in { Altar = V(-17, 1.85, -11), Train = V(15, 0.6, -15), Ranch = V(0, 0.42, 10), Spawn = V(0, 3.4, -15) } do
		local m = k:block(V(1, 1, 1), pos, accent, { trans = 1, shadow = false })
		m.Name = name
	end
	local model = k:finish()
	model:SetAttribute("OwnerId", 0)
	return model
end

function WorldArt.build(parent)
	local k = Kit.new("Map", parent)
	local root = k.model
	local ground = k:block(V(520, 4, 520), V(0, -2, 0), MINT, { collide = true, shadow = false })
	studs(ground, MINT)
	-- 가운데 광장: 둥지 위의 꼬 사장
	for _, d in { { 66, INK, -0.02 }, { 64, SUN, 0.03 }, { 53, INK, 0.05 }, { 52, CREAM, 0.08 } } do
		k:cyl(V(d[1], 0.3, d[1]), V(0, d[3], 0), d[2], { collide = true, shadow = false })
	end
	for i = 0, 5 do
		local cf = CFrame.Angles(0, math.rad(i * 60), 0)
		k:block(V(14, 0.3, 44), Vector3.zero, INK, { shadow = false }).CFrame = cf * CFrame.new(0, -0.05, 49)
		k:block(V(12.8, 0.3, 44), Vector3.zero, SUN, { shadow = false }).CFrame = cf * CFrame.new(0, 0, 49)
	end
	put(root, "nest", CFrame.new(0, 0.2, 0), 1.25)
	solid(k, V(17, 7, 17), V(0, 3.5, 0), V(0, 45, 0))
	local boss = put(root, "boss_yell", CFrame.new(0, 4.9, 0), 2)
	boss.Name = "Boss"
	-- 가게 두 곳
	for i, shop in { { "HammerPad", "stall_red", "t_hammer", C(255, 110, 130) }, { "TrailPad", "stall_blue", "t_trail", C(100, 170, 255) } } do
		local a = math.rad(if i == 1 then 30 else 330)
		local cf = CFrame.new(math.sin(a) * 47, 0, math.cos(a) * 47) * CFrame.Angles(0, a, 0)
		put(root, shop[2], cf * CFrame.new(0, 0, 2), 1.25)
		put(root, if i == 1 then "tool1" else "star_sign", cf * CFrame.new(0, 14.2, 0.4) * CFrame.Angles(0, 0, if i == 1 then math.rad(-28) else 0), if i == 1 then 1.1 else 1)
		k.origin = cf
		solid(k, V(14, 12, 7), V(0, 6, 2))
		local board = k:block(V(9.4, 2.2, 0.1), V(0, 13, -2.62), INK, { trans = 1, shadow = false })
		letters(board, Enum.NormalId.Front, shop[3])
		k:cyl(V(13.4, 0.24, 13.4), V(0, 0.14, -9.5), INK, { shadow = false })
		k:cyl(V(12.6, 0.24, 12.6), V(0, 0.2, -9.5), Color3.new(1, 1, 1), { shadow = false })
		local pad = k:cyl(V(11.4, 0.26, 11.4), V(0, 0.26, -9.5), shop[4], { mat = NEON, trans = 0.25, shadow = false })
		pad.Name = shop[1]
		k.origin = CFrame.identity
	end
	-- 달걀판 벽
	for i = 0, 48 do
		local a = math.rad(i * 360 / 49)
		put(root, if i % 2 == 0 then "carton1" else "carton2", CFrame.new(math.sin(a) * 138, 0, math.cos(a) * 138) * CFrame.Angles(0, a, 0))
	end
	for i = 0, 35 do
		local a = math.rad(i * 10)
		local wall = solid(k, V(25, 60, 2), Vector3.zero)
		wall.CFrame = CFrame.Angles(0, a, 0) * CFrame.new(0, 28, 136)
		wall.Name = "Border"
	end
	-- 알 공장 건물: 두 겹
	local rng = Random.new(11)
	for i = 0, 43 do
		local a = math.rad(i * 360 / 44 + rng:NextNumber(-1.5, 1.5))
		local r = if i % 2 == 0 then 156 else 182
		put(root, `tower{i % 5 + 1}`, CFrame.new(math.sin(a) * r, 0, math.cos(a) * r) * CFrame.Angles(0, a + math.rad(rng:NextNumber(-12, 12)), 0), if i % 2 == 0 then rng:NextNumber(1.15, 1.5) else rng:NextNumber(1.6, 2.1))
	end
	for i = 0, 11 do
		local a = math.rad(i * 30 + 12)
		put(root, "belt", CFrame.new(math.sin(a) * 146, 17 + i % 3 * 6, math.cos(a) * 146) * CFrame.Angles(0, a, math.rad(i % 2 * 8 - 4)), 1.4)
	end
	-- 목장 사이의 나무와 상자
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		for j = -1, 1 do
			local cf = CFrame.Angles(0, a, 0) * CFrame.new(j * 9, 0, 116 + math.abs(j) * 8)
			put(root, if (i + j) % 2 == 0 then "tree" else "tree2", cf * CFrame.Angles(0, i + j, 0), 1.1 + (j + 1) * 0.15)
		end
		put(root, "crate", CFrame.Angles(0, a, 0) * CFrame.new(-4, 0, 102) * CFrame.Angles(0, i, 0), 1.2)
		-- 광장 둘레의 알 상자와 별 간판
		local rim = CFrame.Angles(0, math.rad(i * 60 + 11), 0)
		put(root, "crate", rim * CFrame.new(0, 0.2, 31) * CFrame.Angles(0, i * 1.3, 0), 1.1)
		put(root, "star_sign", CFrame.Angles(0, math.rad(i * 60 - 11), 0) * CFrame.new(0, 0.2, 31), 0.8)
	end
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = root
	for i = 1, Config.MaxPlots do
		WorldArt.plot(plots, i)
	end
	return k:finish()
end

return WorldArt
