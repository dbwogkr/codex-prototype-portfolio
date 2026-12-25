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

-- 층마다 같은 구도: 왼쪽에 화면을 꽉 채우는 큰 물건, 오른쪽 아래와 오른쪽 위에 작은 물건 하나씩
local SCENERY = {
	{ "l1_acorn", "l1_fossil", "l1_root" }, { "l2_tall", "l2_cluster", "l2_lamp" }, { "l3_cluster", "l3_geode", "l3_cart" }, { "l4_coral", "l4_wheel", "l4_fish" },
	{ "l5_rock", "l5_grill", "l5_fall" }, { "l6_head", "l6_torch", "l6_column" }, { "l7_planet1", "l7_astro", "l7_planet2" },
}
-- 화면에서의 자리: { x(왼쪽이 +), 알에서의 높이, z, 최대 너비, 최대 높이 }
local PLACES = { { 13.5, -14, 6, 21, 29 }, { -8.6, -15.5, 5, 11, 13 }, { -17.5, 1.5, 8, 14, 17 } }
Shaft.Focus = 0.46 -- 층 안에서 알이 머무는 높이

local function dress(k, i, l) -- 새 모형으로 꾸미기
	local middle = -Shaft.Height * Shaft.Focus
	for n, place in PLACES do
		local name = SCENERY[i][n]
		local w, h = Art.box(name)
		local scale = math.min(place[5] / h, place[4] / w)
		Art.model(name, { scale = scale, origin = k.origin * CFrame.new(place[1], middle + place[2], place[3]) * CFrame.Angles(0, math.rad(if n == 1 then -14 else 10), 0), parent = k.model })
	end
	-- 벽에 박힌 작은 돌멩이
	local rng = Random.new(i * 7)
	for _ = 1, 16 do
		local size = rnd(rng, 1, 2.6)
		k:ball(V(size * 1.3, size, size), V(rnd(rng, -26, 26), middle + rnd(rng, -18, 18), 10), l.wall:Lerp(WHITE, rnd(rng, 0.2, 0.5)), { shadow = false })
	end
	-- 층 천장: 위쪽 가장자리에 살짝 보임
	for s = -1, 1, 2 do
		Art.model(if i > 1 then `ledge{i}` else "ledge1", { scale = 1.1, origin = k.origin * CFrame.new(s * 22, middle + 19, 6), parent = k.model })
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
