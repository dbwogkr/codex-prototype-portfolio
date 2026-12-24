-- 땅속 세계: 7개 층의 단면. 플레이어마다 자기 화면에만 만들어집니다.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Art = require(Shared:WaitForChild("Art"))
local Kit = require(Shared:WaitForChild("Kit"))

local Shaft = {}
local V = Vector3.new
local NEON = Enum.Material.Neon
Shaft.Height = 76 -- 층 하나의 높이
Shaft.Top = V(4000, 1200, 0)

local WHITE = Color3.new(1, 1, 1)
local function rnd(rng, a, b)
	return rng:NextNumber(a, b)
end

-- 층마다 다른 장식. (k, 층 정보, 난수) y 는 층 윗면 기준 아래로 음수
local DECOR = {
	[1] = function(k, l, rng) -- 뿌리와 이끼, 묻힌 도토리
		for _ = 1, 9 do
			local x, y = rnd(rng, -26, 26), -rnd(rng, 4, 70)
			k:block(V(1.5, rnd(rng, 12, 24), 1.5), V(x, y, 9), Color3.fromRGB(150, 106, 68), { rot = V(0, 0, rnd(rng, -55, 55)) })
		end
		for _ = 1, 12 do
			k:ball(V(rnd(rng, 6, 12), rnd(rng, 3, 5), 5), V(rnd(rng, -30, 30), -rnd(rng, 2, 70), 9.5), l.accent)
		end
		for i, x in { -17, 19 } do
			local y = -24 - i * 14
			k:ball(V(8, 10, 7), V(x, y, 5), Color3.fromRGB(196, 132, 74))
			k:ball(V(9.4, 5, 8.4), V(x, y + 4.2, 5), Color3.fromRGB(128, 84, 54))
			k:cyl(V(1, 2.4, 1), V(x, y + 7.4, 5), Color3.fromRGB(128, 84, 54))
		end
	end,
	[2] = function(k, l, rng) -- 빛나는 거대 버섯
		for i = 1, 8 do
			local s = if i % 2 == 0 then 1 else -1
			local x, y, h = s * rnd(rng, 13, 25), -8 - i * 7.8, rnd(rng, 7, 12)
			local c = ({ l.accent, l.glow, Color3.fromRGB(170, 120, 255) })[i % 3 + 1]
			k:cyl(V(2.2, h, 2.2), V(x, y, 5), Color3.fromRGB(245, 232, 255))
			k:ball(V(11, 6, 10), V(x, y + h / 2, 5), c, { mat = if i % 3 == 1 then NEON else nil })
			for j = -1, 1 do
				k:ball(V(1.9, 1.4, 1), V(x + j * 2.9, y + h / 2 + 1.4 - math.abs(j) * 0.9, 0.6), WHITE)
			end
			k:block(V(15, 2.4, 9), V(x + s * 3, y - h / 2 - 1, 6), l.wall:Lerp(WHITE, 0.12))
		end
		for _ = 1, 16 do
			k:ball(V(0.9, 0.9, 0.9), V(rnd(rng, -20, 20), -rnd(rng, 3, 72), rnd(rng, 1, 7)), l.glow, { mat = NEON, shadow = false })
		end
	end,
	[3] = function(k, l, rng) -- 수정 기둥
		for i = 1, 14 do
			local s = if i % 2 == 0 then 1 else -1
			local c = ({ l.accent, l.glow, Color3.fromRGB(255, 150, 220) })[i % 3 + 1]
			k:crystal(rnd(rng, 11, 21), rnd(rng, 2.4, 4.4), V(s * rnd(rng, 21, 29), -4 - i * 5, rnd(rng, 2, 8)), c, { rot = V(0, rnd(rng, 0, 60), s * rnd(rng, 38, 78)), mat = if i % 2 == 0 then NEON else nil, trans = if i % 2 == 0 then 0.1 else 0.15 })
		end
		for _ = 1, 14 do
			k:crystal(rnd(rng, 2, 4), 1.1, V(rnd(rng, -18, 18), -rnd(rng, 4, 72), 9.5), l.glow, { rot = V(-60, rnd(rng, 0, 90), rnd(rng, -40, 40)), mat = NEON })
		end
	end,
	[4] = function(k, l, rng) -- 물, 산호, 물고기 그림자
		k:block(V(74, 70, 2), V(0, -39, 7), Color3.fromRGB(40, 150, 190), { trans = 0.45, shadow = false })
		k:block(V(74, 1, 12), V(0, -4, 3), Color3.fromRGB(190, 250, 255), { mat = NEON, trans = 0.2, shadow = false })
		for i = 1, 9 do
			local s = if i % 2 == 0 then 1 else -1
			local x, y = s * rnd(rng, 17, 27), -14 - i * 6.2
			local c = ({ Color3.fromRGB(255, 130, 130), Color3.fromRGB(255, 200, 110), Color3.fromRGB(255, 140, 210) })[i % 3 + 1]
			for j = -1, 1 do
				k:ball(V(1.9, 9 - math.abs(j) * 2, 1.9), V(x + j * 2, y + 3, 3), c, { rot = V(0, 0, j * -24) })
			end
			k:ball(V(13, 4, 8), V(x + s * 2, y - 1.6, 5), Color3.fromRGB(56, 120, 140))
		end
		for i = 1, 6 do
			local x, y = rnd(rng, -20, 20), -12 - i * 9
			k:ball(V(5, 3, 1.4), V(x, y, 5.5), if i % 2 == 0 then Color3.fromRGB(255, 190, 80) else Color3.fromRGB(150, 220, 255))
			k:wedge(V(0.8, 2.4, 2), V(x + 3, y, 5.5), Color3.fromRGB(255, 160, 70), { rot = V(0, 90, 0) })
			k:ball(V(0.6, 0.6, 0.4), V(x - 1.6, y + 0.4, 4.7), Color3.fromRGB(30, 30, 40))
		end
		for _ = 1, 22 do
			local d = rnd(rng, 0.6, 2.2)
			k:ball(V(d, d, d), V(rnd(rng, -22, 22), -rnd(rng, 6, 72), rnd(rng, 0, 5)), l.glow, { trans = 0.4, shadow = false })
		end
	end,
	[5] = function(k, l, rng) -- 용암 폭포와 검은 바위
		for i, x in { -24, -8, 11, 26 } do
			k:block(V(3 + i % 2 * 2.4, 78, 1), V(x, -38, 9.6), l.accent, { mat = NEON, shadow = false })
			k:block(V(1.2, 78, 1), V(x + 0.6, -38, 9.2), l.glow, { mat = NEON, shadow = false })
		end
		for i = 1, 12 do
			local s = if i % 2 == 0 then 1 else -1
			k:block(V(rnd(rng, 9, 16), rnd(rng, 4, 8), rnd(rng, 8, 12)), V(s * rnd(rng, 19, 27), -3 - i * 5.8, 4), Color3.fromRGB(46, 30, 36), { rot = V(rnd(rng, -14, 14), rnd(rng, -20, 20), rnd(rng, -16, 16)) })
			k:ball(V(7, 1.6, 5), V(s * rnd(rng, 18, 23), -0.4 - i * 5.8, 1), l.accent, { mat = NEON, shadow = false })
		end
		for _ = 1, 14 do
			k:block(V(0.7, 0.7, 0.7), V(rnd(rng, -18, 18), -rnd(rng, 3, 72), rnd(rng, 0, 6)), l.glow, { mat = NEON, rot = V(45, 45, 0), shadow = false })
		end
	end,
	[6] = function(k, l) -- 기둥, 벽화, 거대 석상 얼굴
		for _, x in { -25, 25 } do
			for i = 0, 5 do
				k:cyl(V(6, 9.6, 6), V(x, -8 - i * 12, 4), Color3.fromRGB(214, 178, 112))
				k:cyl(V(7.6, 2.2, 7.6), V(x, -14 - i * 12, 4), if i % 2 == 0 then l.accent else Color3.fromRGB(46, 130, 150))
			end
		end
		for i = 0, 4 do
			for j = -1, 1 do
				k:block(V(5.6, 5.6, 0.8), V(j * 11, -9 - i * 14, 10), if (i + j) % 2 == 0 then Color3.fromRGB(190, 146, 82) else Color3.fromRGB(56, 126, 140), { rot = V(0, 0, 45) })
				k:ball(V(2, 2, 1), V(j * 11, -9 - i * 14, 9.4), if (i + j) % 2 == 0 then l.glow else l.accent, { mat = NEON })
			end
		end
		for s = -1, 1, 2 do
			k:block(V(9, 11, 6), V(s * 15, -46, 6), Color3.fromRGB(176, 140, 88))
			k:block(V(10.4, 2.6, 7), V(s * 15, -40, 6), l.accent)
			for e = -1, 1, 2 do
				k:block(V(2, 1.1, 0.6), V(s * 15 + e * 2.2, -45, 2.8), l.glow, { mat = NEON })
			end
			k:block(V(1.6, 3.4, 1.4), V(s * 15, -47.6, 2.8), Color3.fromRGB(196, 158, 100))
			k:block(V(4, 0.7, 0.5), V(s * 15, -50.4, 2.9), Color3.fromRGB(90, 66, 40))
		end
	end,
	[7] = function(k, l, rng) -- 별, 행성, 성운
		for i = 1, 60 do
			local d = rnd(rng, 0.25, 1)
			k:ball(V(d, d, d), V(rnd(rng, -36, 36), -rnd(rng, 1, 75), rnd(rng, 7, 11)), if i % 4 == 0 then l.accent elseif i % 3 == 0 then Color3.fromRGB(130, 210, 255) else WHITE, { mat = NEON, shadow = false })
		end
		for _, p in { { -19, -20, 12, Color3.fromRGB(255, 150, 120) }, { 20, -36, 15, Color3.fromRGB(110, 170, 255) }, { -16, -58, 9, Color3.fromRGB(150, 235, 180) } } do
			k:ball(V(p[3], p[3], p[3]), V(p[1], p[2], 6), p[4])
			k:cyl(V(p[3] * 1.75, 0.4, p[3] * 1.75), V(p[1], p[2], 6), p[4]:Lerp(WHITE, 0.55), { rot = V(24, 0, 16), trans = 0.25, shadow = false })
		end
		k:ball(V(30, 12, 12), V(0, -76, 2), l.glow, { mat = NEON, shadow = false })
		k:ball(V(46, 20, 12), V(0, -78, 6), l.accent, { mat = NEON, trans = 0.45, shadow = false })
	end,
}

-- 직접 만든 모형을 쓸 때의 배치: { 이름, x, 층 윗면에서 내려온 깊이, z, 배율, 기울기 }
local SCENERY = {
	[1] = { { "l1_acorn", -20, 27, 3, 1.5, 12 }, { "l1_fossil", 19, 40, 4, 1.5, -8 }, { "l1_root", -14, 45, 6, 1.5, 0 }, { "l1_root", 20, 18, 6, 1.4, 180 }, { "l1_acorn", 21, 68, 4, 1.05, -16 }, { "l1_root", -22, 68, 6, 1.3, 14 }, { "l1_acorn", 6, 60, 8, 0.7, 24 } },
	[2] = { { "l2_tall", -20, 33, 3, 1.35, 0 }, { "l2_cluster", 20, 25, 3, 1.5, 0 }, { "l2_tall", 21, 66, 4, 1.6, 4 }, { "l2_cluster", -21, 62, 3, 1.4, 0 }, { "l2_lamp", 9, 20, 5, 1.3, 0 }, { "l2_lamp", -9, 52, 6, 1.4, 0 }, { "l2_lamp", 11, 58, 7, 1, 0 } },
	[3] = { { "l3_cluster", -23, 30, 3, 1.7, -36 }, { "l3_cart", 20, 27, 2, 1.4, 0 }, { "l3_geode", 18, 58, 5, 1.5, 0 }, { "l3_cluster", 24, 74, 3, 1.4, 20 }, { "l3_geode", -18, 57, 5, 1.3, 10 }, { "l3_cluster", -23, 76, 3, 1.3, -14 }, { "l3_cluster", 4, 40, 9, 0.8, 0 } },
	[4] = { { "l4_coral", -21, 27, 3, 1.7, 0 }, { "l4_wheel", 20, 34, 5, 1.6, 0 }, { "l4_fish", -8, 40, 2, 1.1, 0 }, { "l4_fish", 13, 48, 1, 1.3, 180 }, { "l4_coral", 21, 70, 3, 1.8, 0 }, { "l4_fish", -14, 60, 4, 0.8, 0 }, { "l4_coral", -22, 74, 3, 1.3, 0 }, { "l4_fish", 7, 18, 5, 0.7, 180 } },
	[5] = { { "l5_fall", -14, 26, 8, 1.4, 0 }, { "l5_fall", 25, 26, 8, 1.4, 0 }, { "l5_fall", -14, 51, 8, 1.4, 0 }, { "l5_fall", 25, 51, 8, 1.4, 0 }, { "l5_fall", -14, 76, 8, 1.4, 0 }, { "l5_fall", 25, 76, 8, 1.4, 0 }, { "l5_rock", -22, 34, 1, 1.7, 0 }, { "l5_grill", 16, 40, 1, 1.5, 0 }, { "l5_rock", 18, 72, 1, 1.6, 0 }, { "l5_rock", -21, 71, 1, 1.2, 0 } },
	[6] = { { "l6_column", -14, 27, 7, 1.4, 0 }, { "l6_column", 14, 27, 7, 1.4, 0 }, { "l6_column", -14, 52, 7, 1.4, 0 }, { "l6_column", 14, 52, 7, 1.4, 0 }, { "l6_column", -14, 77, 7, 1.4, 0 }, { "l6_column", 14, 77, 7, 1.4, 0 }, { "l6_head", -24, 38, 2, 1.7, 0 }, { "l6_head", 24, 64, 2, 1.7, 0 }, { "l6_torch", 23, 34, 2, 1.7, 0 }, { "l6_torch", -23, 66, 2, 1.7, 0 } },
	[7] = { { "l7_planet1", -20, 28, 5, 1.7, 0 }, { "l7_planet2", 20, 52, 5, 2, 0 }, { "l7_astro", 17, 24, 2, 1.5, 0 }, { "l7_stars", -8, 40, 8, 1.6, 0 }, { "l7_stars", 9, 70, 8, 1.8, 0 }, { "l7_astro", -19, 62, 3, 1.4, 30 }, { "l7_stars", -22, 74, 7, 1.4, 0 }, { "l7_stars", 5, 18, 9, 1.2, 0 } },
}

local function dress(k, i, l) -- 새 모형으로 꾸미기
	for _, s in SCENERY[i] do
		Art.model(s[1], { scale = s[5], origin = k.origin * CFrame.new(s[2], -s[3], s[4]) * CFrame.Angles(0, if s[6] == 180 then math.pi else 0, if s[6] == 180 then 0 else math.rad(s[6])), parent = k.model })
	end
	if i > 1 then
		for s = -1, 1, 2 do
			Art.model(`ledge{i}`, { scale = 1.1, origin = k.origin * CFrame.new(s * 24.2, 0, 2), parent = k.model })
		end
	end
	-- 뒷벽의 만화 점무늬
	local wall = k:block(V(120, Shaft.Height, 0.2), V(0, -Shaft.Height / 2, 10.9), l.wall, { shadow = false })
	local t = Instance.new("Texture")
	t.Texture = Art.single("dots")
	t.Face = Enum.NormalId.Front
	t.StudsPerTileU, t.StudsPerTileV = 5, 5
	t.Transparency = 0.82
	t.Parent = wall
end

function Shaft.position(progress)
	-- progress: 1.0 = 1층 윗면, 2.5 = 2층 한가운데
	return Shaft.Top - V(0, (progress - 1) * Shaft.Height, 0)
end

function Shaft.build()
	if Shaft.model then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Shaft"
	Shaft.model = model
	local H = Shaft.Height
	for i, l in Config.Layers do
		local k = Kit.new(l.name, model, CFrame.new(Shaft.position(i)))
		local rng = Random.new(i * 31)
		k:block(V(240, H, 2), V(0, -H / 2, 12), l.wall, { shadow = false })
		for s = -1, 1, 2 do
			k:block(V(40, H, 110), V(s * 84, -H / 2, -34), l.wall:Lerp(Color3.new(0, 0, 0), 0.25), { shadow = false })
		end
		-- 카메라 뒤쪽 벽: 내려다볼 때 빈 하늘이 보이지 않게
		k:block(V(200, H, 2), V(0, -H / 2, -86), l.wall:Lerp(Color3.new(0, 0, 0), 0.35), { shadow = false })
		for j = 0, 17 do -- 울퉁불퉁한 벽
			local s = if j % 2 == 0 then 1 else -1
			local shade = rnd(rng, -0.14, 0.12)
			local color = if shade < 0 then l.wall:Lerp(Color3.new(0, 0, 0), -shade * 2) else l.wall:Lerp(WHITE, shade)
			k:block(V(rnd(rng, 16, 24), rnd(rng, 8, 14), rnd(rng, 14, 20)), V(s * rnd(rng, 36, 41), -4 - j * 4.1, 3), color, { rot = V(0, rnd(rng, -10, 10), rnd(rng, -7, 7)) })
			if j % 2 == 0 and i ~= 7 then
				k:block(V(rnd(rng, 5, 11), rnd(rng, 3, 7), 2), V(rnd(rng, -24, 24), -2 - j * 4.1, 11), color)
			end
		end
		if Art.ready() then
			dress(k, i, l)
		else
			DECOR[i](k, l, rng)
		end
		-- 층 사이 바닥: 가운데만 뚫린 턱
		if i > 1 and not Art.ready() then
			for s = -1, 1, 2 do
				k:block(V(34, 3.4, 18), V(s * 24.5, 0, 4), l.wall:Lerp(l.accent, 0.45))
				k:block(V(34, 0.9, 18.4), V(s * 24.5, 1.9, 4), l.accent, { mat = if i >= 5 then NEON else nil })
				k:block(V(5, 2.4, 9), V(s * 8.4, -0.4, 3), l.wall:Lerp(l.accent, 0.3), { rot = V(0, 0, s * 13) })
			end
		end
		k:finish()
		if i % 2 == 0 then
			task.wait()
		end
	end
	local base = Kit.new("Bottom", model, CFrame.new(Shaft.position(#Config.Layers + 1)))
	base:block(V(240, 4, 220), V(0, -10, -30), Color3.fromRGB(40, 26, 80), { shadow = false })
	base:finish()
	-- 땅 위쪽 하늘 조각
	local top = Kit.new("Top", model, CFrame.new(Shaft.Top))
	for s = -1, 1, 2 do
		top:block(V(110, 3, 22), V(s * 62, 0.6, 4), Color3.fromRGB(126, 206, 96))
	end
	top:block(V(300, 90, 2), V(0, 46, 14), Color3.fromRGB(150, 215, 255), { shadow = false })
	top:finish()
end

function Shaft.show(on)
	Shaft.build()
	Shaft.model.Parent = if on then Workspace else nil
end

function Shaft.progressOf(depth)
	return Formulas.layerProgress(depth)
end

return Shaft
