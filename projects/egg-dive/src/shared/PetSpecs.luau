--!strict
-- 펫 35종의 모양. 정면은 -Z, 바닥은 y=0. 기본 키는 약 4스터드.
local V = Vector3.new
local function C(r: number, g: number, b: number)
	return Color3.fromRGB(r, g, b)
end
local WHITE, PINK, INK = C(255, 255, 255), C(255, 150, 165), C(40, 34, 48)
local NEON = Enum.Material.Neon

-- 네 발 동물 기본형
local function quad(k: any, o: any)
	local body, head, belly = o.body, o.head or o.body, o.belly or WHITE
	k:ball(V(2.2, 1.9, 2.9), V(0, 1.45, 0.55), body)
	k:ball(V(1.7, 1.2, 2.1), V(0, 1.05, 0.35), belly)
	k:pair(function(s)
		k:ball(V(0.85, 1.15, 0.9), V(s * 0.68, 0.55, -0.35), o.paw or body)
		k:ball(V(0.95, 1.15, 1), V(s * 0.7, 0.55, 1.4), o.paw or body)
	end)
	k:ball(V(2.7, 2.35, 2.35), V(0, 3, -0.85), head)
	if o.muzzle ~= false then
		k:ball(V(1.2, 0.8, 0.7), V(0, 2.55, -1.85), belly)
		k:ball(V(0.38, 0.28, 0.25), V(0, 2.76, -2.2), o.nose or INK, { keep = true })
	end
	k:eyes(V(0, 3.12, -1.86), 0.72, o.eye or 0.62, { blush = o.blush or PINK, angry = o.angry, color = o.eyeColor })
end

local function bird(k: any, o: any)
	k:ball(V(2.7, 2.9, 2.6), V(0, 1.95, 0), o.body)
	k:ball(V(1.9, 1.9, 0.9), V(0, 1.5, -0.98), o.belly or WHITE)
	k:eyes(V(0, 2.45, -1.08), 0.68, o.eye or 0.62, { blush = o.blush or PINK, angry = o.angry, color = o.eyeColor })
	k:ball(V(0.6, 0.42, 0.75), V(0, 2.1, -1.4), o.beak or C(255, 175, 60), { keep = true })
	k:pair(function(s)
		k:ball(V(0.5, 1.7, 1.7), V(s * 1.38, 1.9, 0.15), o.wing or o.body, { rot = V(0, 0, s * 14), tag = if s > 0 then "wingR" else "wingL" })
		k:ball(V(0.55, 0.3, 0.8), V(s * 0.55, 0.3, -0.2), o.beak or C(255, 175, 60))
	end)
	k:ball(V(0.9, 0.5, 1.4), V(0, 1.7, 1.5), o.wing or o.body, { rot = V(28, 0, 0), tag = "tail" })
end

local function dragon(k: any, o: any)
	quad(k, { body = o.body, belly = o.belly, eye = 0.66, blush = o.blush, nose = o.horn, eyeColor = o.eyeColor })
	k:pair(function(s)
		k:ball(V(0.42, 1.35, 0.42), V(s * 0.75, 4.35, -0.5), o.horn, { rot = V(18, 0, s * -20), mat = o.hornMat })
		k:wedge(V(0.18, 1.9, 2), V(s * 1.7, 3, 0.9), o.wing, { rot = V(-12, s * 35, s * -38), tag = if s > 0 then "wingR" else "wingL", mat = o.wingMat })
		k:ball(V(0.35, 0.35, 2.1), V(s * 1.65, 3.7, 0.5), o.horn, { rot = V(20, s * 35, 0) })
	end)
	k:ball(V(0.9, 0.9, 2), V(0, 1.4, 2.4), o.body, { rot = V(18, 0, 0), tag = "tail" })
	k:ball(V(0.6, 0.6, 1.5), V(0, 2, 3.5), o.body, { rot = V(42, 0, 0), tag = "tail" })
	k:crystal(0.9, 0.55, V(0, 2.5, 4), o.horn, { rot = V(35, 0, 0), mat = o.hornMat })
	for i = 0, 3 do
		k:wedge(V(0.3, 0.6, 0.6), V(0, 3.95 - i * 0.62, 0.3 + i * 0.62), o.horn, { rot = V(-20, 0, 0), mat = o.hornMat })
	end
end

local Specs: { [string]: (k: any) -> () } = {}

---------------------------------------------------------------- 1층 이끼 동산
Specs["1-1"] = function(k) -- 멍새
	bird(k, { body = C(77, 164, 255), belly = C(255, 238, 214), wing = C(44, 116, 230) })
	k:ball(V(0.25, 0.9, 0.25), V(0, 3.6, 0), C(90, 140, 60))
	k:pair(function(s)
		k:ball(V(0.9, 0.22, 0.55), V(s * 0.42, 4.02, 0), C(120, 200, 80), { rot = V(0, 0, s * 25) })
	end)
end
Specs["1-2"] = function(k) -- 무당벌레
	k:ball(V(3.4, 2.5, 3.6), V(0, 1.55, 0.4), C(230, 60, 60))
	k:block(V(0.12, 2.2, 3.1), V(0, 1.85, 0.6), INK)
	for _, p in { V(0.95, 2.35, 0), V(1.15, 1.9, 1.3), V(0.6, 2.55, 1.05) } do
		k:pair(function(s)
			k:ball(V(0.7, 0.5, 0.7), V(s * p.X, p.Y, p.Z), INK)
		end)
	end
	k:ball(V(2.1, 1.8, 1.5), V(0, 1.6, -1.3), C(58, 48, 62))
	k:eyes(V(0, 1.8, -1.92), 0.52, 0.62, { blush = PINK, color = WHITE })
	k:pair(function(s)
		k:ball(V(0.3, 0.38, 0.22), V(s * 0.52, 1.8, -2.14), INK, { keep = true })
		k:block(V(0.13, 0.9, 0.13), V(s * 0.45, 2.75, -1.5), INK, { rot = V(20, 0, s * -22) })
		k:ball(V(0.34, 0.34, 0.34), V(s * 0.62, 3.2, -1.68), C(230, 60, 60))
		for i = -1, 1 do
			k:ball(V(0.7, 0.35, 0.4), V(s * 1.45, 0.35, 0.4 + i * 1.05), INK)
		end
	end)
end
Specs["1-3"] = function(k) -- 클로버 토끼
	quad(k, { body = C(246, 238, 244), belly = WHITE, nose = PINK })
	k:pair(function(s)
		k:ball(V(0.75, 2.3, 0.45), V(s * 0.62, 5, -0.55), C(250, 240, 222), { rot = V(8, 0, s * -10), tag = if s > 0 then "earR" else "earL" })
		k:ball(V(0.42, 1.6, 0.25), V(s * 0.62, 4.98, -0.75), PINK, { rot = V(8, 0, s * -10) })
	end)
	k:ball(V(0.95, 0.95, 0.95), V(0, 1.7, 2.1), WHITE, { tag = "tail" })
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		k:ball(V(0.62, 0.22, 0.62), V(0.95 + math.cos(a) * 0.32, 4.2, -0.9 + math.sin(a) * 0.32), C(80, 185, 80), { rot = V(0, 0, -22) })
	end
end
Specs["1-4"] = function(k) -- 이끼 거북
	k:ball(V(3.7, 2.7, 4), V(0, 1.75, 0.5), C(105, 150, 72))
	k:ball(V(3.95, 0.8, 4.25), V(0, 1.15, 0.5), C(214, 186, 128))
	for i = 0, 5 do
		local a = math.rad(i * 60)
		k:ball(V(1.1, 0.5, 1.1), V(math.cos(a) * 1.05, 2.72, 0.5 + math.sin(a) * 1.1), C(140, 195, 88), { rot = V(math.sin(a) * 28, 0, -math.cos(a) * 28) })
	end
	k:cyl(V(0.28, 0.8, 0.28), V(0.1, 3.4, 0.6), C(250, 240, 220))
	k:ball(V(1.15, 0.7, 1.15), V(0.1, 3.85, 0.6), C(235, 95, 85))
	k:ball(V(1.95, 1.75, 1.8), V(0, 1.9, -2.05), C(176, 212, 128))
	k:eyes(V(0, 2.08, -2.82), 0.52, 0.55, { blush = PINK })
	k:pair(function(s)
		k:ball(V(1.1, 0.85, 1.2), V(s * 1.45, 0.45, -0.9), C(176, 212, 128))
		k:ball(V(1.1, 0.85, 1.2), V(s * 1.45, 0.45, 1.9), C(176, 212, 128))
	end)
end
Specs["1-5"] = function(k) -- 숲의 사슴
	quad(k, { body = C(188, 128, 78), belly = C(255, 240, 214), nose = C(70, 45, 40) })
	k:pair(function(s)
		k:ball(V(1.25, 0.55, 0.4), V(s * 1.5, 3.7, -0.7), C(188, 128, 78), { rot = V(0, 0, s * 22), tag = if s > 0 then "earR" else "earL" })
		k:block(V(0.25, 1.7, 0.25), V(s * 0.78, 4.8, -0.6), C(214, 190, 120), { rot = V(0, 0, s * -20) })
		k:block(V(0.22, 1, 0.22), V(s * 1.42, 5.2, -0.6), C(214, 190, 120), { rot = V(0, 0, s * -62) })
		k:block(V(0.2, 0.8, 0.2), V(s * 0.72, 5.7, -0.6), C(214, 190, 120), { rot = V(0, 0, s * 18) })
		k:ball(V(0.6, 0.6, 0.6), V(s * 1.85, 5.45, -0.6), C(170, 255, 130), { mat = NEON, shadow = false })
		k:ball(V(0.5, 0.5, 0.5), V(s * 0.6, 6.12, -0.6), C(170, 255, 130), { mat = NEON, shadow = false })
	end)
	for i, p in { V(0.6, 2.32, 0.3), V(-0.5, 2.36, 0.9), V(0.25, 2.3, 1.5), V(-0.75, 2.15, 0.1) } do
		k:ball(V(0.36, 0.2, 0.36), p, if i % 2 == 0 then WHITE else C(255, 245, 220))
	end
	k:ball(V(0.6, 0.7, 0.6), V(0, 2.05, 2), WHITE, { tag = "tail" })
end

---------------------------------------------------------------- 2층 버섯 동굴
Specs["2-1"] = function(k) -- 버섯돌이
	k:ball(V(2.3, 2.7, 2.2), V(0, 1.4, 0), C(255, 244, 226))
	k:ball(V(4.2, 2.3, 4.2), V(0, 3.1, 0), C(235, 80, 105))
	k:ball(V(3.4, 0.7, 3.4), V(0, 2.45, 0), C(255, 225, 215))
	for _, p in { V(0, 4.15, -0.5), V(1.35, 3.6, -0.7), V(-1.3, 3.7, -0.4), V(0.7, 3.9, 1.1), V(-0.8, 3.95, 1) } do
		k:ball(V(0.95, 0.5, 0.95), p, WHITE, { rot = V(p.Z * 25, 0, -p.X * 25) })
	end
	k:eyes(V(0, 1.6, -1.02), 0.5, 0.6, { blush = PINK })
	k:pair(function(s)
		k:ball(V(0.85, 0.5, 1), V(s * 0.6, 0.25, -0.25), C(214, 160, 130))
		k:ball(V(0.5, 0.75, 0.5), V(s * 1.22, 1.3, -0.1), C(255, 244, 226), { rot = V(0, 0, s * 35), tag = if s > 0 then "wingR" else "wingL" })
	end)
end
Specs["2-2"] = function(k) -- 반딧불이
	k:ball(V(1.9, 1.8, 2.2), V(0, 2.3, 0), C(66, 56, 92))
	k:ball(V(1.9, 1.9, 2.1), V(0, 2.1, 1.5), C(225, 255, 110), { mat = NEON })
	k:ball(V(2.2, 2, 1.9), V(0, 2.7, -1.25), C(86, 74, 120))
	k:eyes(V(0, 2.85, -2.08), 0.58, 0.64, { blush = PINK })
	k:pair(function(s)
		k:ball(V(0.2, 2.1, 1.3), V(s * 1.1, 3.5, 0.3), C(200, 240, 255), { trans = 0.35, rot = V(-15, 0, s * -42), tag = if s > 0 then "wingR" else "wingL" })
		k:block(V(0.12, 0.9, 0.12), V(s * 0.4, 3.95, -1.4), INK, { rot = V(18, 0, s * -20) })
		k:ball(V(0.35, 0.35, 0.35), V(s * 0.56, 4.4, -1.55), C(225, 255, 110), { mat = NEON })
		k:ball(V(0.3, 0.7, 0.3), V(s * 0.55, 1.2, -0.2), INK)
	end)
end
Specs["2-3"] = function(k) -- 꼬마 박쥐
	k:ball(V(2.7, 2.6, 2.4), V(0, 2.4, 0), C(112, 84, 160))
	k:ball(V(1.7, 1.5, 0.7), V(0, 1.9, -0.95), C(196, 170, 230))
	k:eyes(V(0, 2.75, -1.08), 0.62, 0.68, { blush = PINK })
	k:pair(function(s)
		k:wedge(V(0.5, 1.2, 0.8), V(s * 0.85, 3.95, 0), C(112, 84, 160), { rot = V(0, 90, s * 8) })
		k:wedge(V(0.18, 1.7, 1.7), V(s * 2, 2.8, 0.2), C(76, 54, 120), { rot = V(0, s * -90, 0), tag = if s > 0 then "wingR" else "wingL" })
		k:wedge(V(0.18, 1.3, 1.1), V(s * 3.25, 2.95, 0.2), C(76, 54, 120), { rot = V(0, s * -90, 0), tag = if s > 0 then "wingR" else "wingL" })
		k:wedge(V(0.18, 0.32, 0.18), V(s * 0.25, 2, -1.3), WHITE, { rot = V(180, 0, 0), keep = true })
		k:ball(V(0.55, 0.45, 0.7), V(s * 0.5, 0.95, -0.1), C(76, 54, 120))
	end)
end
Specs["2-4"] = function(k) -- 점박이 개구리
	local g = C(70, 205, 175)
	k:ball(V(3.4, 2.3, 3.1), V(0, 1.45, 0.1), g)
	k:ball(V(2.6, 1.5, 1.6), V(0, 1.05, -0.9), C(235, 255, 225))
	k:pair(function(s)
		k:ball(V(1.15, 1.15, 1.1), V(s * 0.92, 2.7, -0.5), g)
		k:ball(V(0.9, 0.9, 0.5), V(s * 0.92, 2.75, -0.98), WHITE, { keep = true })
		k:ball(V(0.55, 0.62, 0.3), V(s * 0.9, 2.75, -1.2), INK, { keep = true })
		k:ball(V(0.18, 0.2, 0.12), V(s * 0.9 + 0.1, 2.9, -1.34), WHITE, { keep = true })
		k:ball(V(1.3, 1.1, 1.8), V(s * 1.55, 0.7, 0.7), C(50, 175, 150))
		k:ball(V(0.95, 0.35, 1.15), V(s * 1.05, 0.18, -1.2), C(255, 160, 80))
		k:ball(V(0.6, 0.32, 0.25), V(s * 1.15, 1.65, -1.32), PINK)
	end)
	k:block(V(1.2, 0.1, 0.1), V(0, 1.5, -1.52), INK, { keep = true })
	for _, p in { V(0.5, 2.5, 0.5), V(-0.7, 2.45, 0.7), V(0.05, 2.35, 1.2), V(1.15, 2.05, 0.9), V(-1.25, 1.95, 0.2) } do
		k:ball(V(0.6, 0.35, 0.6), p, C(255, 95, 150), { mat = NEON })
	end
end
Specs["2-5"] = function(k) -- 달빛 나방
	k:ball(V(1.7, 2.5, 1.7), V(0, 2.4, 0), C(238, 232, 255))
	k:ball(V(2.3, 0.95, 2.1), V(0, 3.2, 0), WHITE)
	k:ball(V(2.2, 1.95, 1.9), V(0, 4, -0.2), C(238, 232, 255))
	k:eyes(V(0, 4.05, -1.06), 0.54, 0.72, { blush = C(190, 160, 255), color = C(70, 50, 140) })
	k:pair(function(s)
		local tag = if s > 0 then "wingR" else "wingL"
		k:ball(V(3.4, 2.7, 0.25), V(s * 2.2, 3.9, 0.7), C(170, 160, 255), { rot = V(0, s * -18, s * 22), tag = tag })
		k:ball(V(2.3, 2, 0.24), V(s * 1.7, 2, 0.7), C(140, 225, 245), { rot = V(0, s * -18, s * -26), tag = tag })
		k:ball(V(1.2, 1.2, 0.36), V(s * 2.5, 4.1, 0.62), C(255, 245, 170), { mat = NEON, rot = V(0, s * -18, 0), tag = tag })
		k:ball(V(0.7, 0.7, 0.36), V(s * 1.85, 1.95, 0.6), C(255, 245, 170), { mat = NEON, rot = V(0, s * -18, 0), tag = tag })
		k:ball(V(0.2, 1.3, 0.55), V(s * 0.65, 5.35, -0.3), C(255, 245, 170), { rot = V(10, 0, s * -28) })
	end)
	k:ball(V(0.7, 0.7, 0.2), V(0, 4.72, -0.95), C(255, 245, 170), { mat = NEON })
end

---------------------------------------------------------------- 3층 수정 광산
Specs["3-1"] = function(k) -- 조약돌
	k:block(V(2.9, 2.6, 2.6), V(0, 1.75, 0), C(132, 142, 166), { rot = V(4, 0, -4) })
	k:block(V(2.2, 0.9, 2), V(0.15, 3.25, 0.1), C(112, 122, 148), { rot = V(0, 14, 5) })
	k:eyes(V(0, 2.1, -1.4), 0.62, 0.62, { blush = PINK })
	k:pair(function(s)
		k:block(V(0.9, 1.1, 0.9), V(s * 1.95, 1.3, -0.1), C(112, 122, 148), { rot = V(0, 10, s * 14), tag = if s > 0 then "wingR" else "wingL" })
		k:block(V(0.95, 0.6, 1.1), V(s * 0.75, 0.3, -0.1), C(100, 110, 134))
	end)
	k:crystal(1.4, 0.55, V(0.55, 3.5, 0.2), C(120, 210, 255), { rot = V(0, 20, -16), mat = NEON })
	k:crystal(0.9, 0.42, V(-0.3, 3.55, 0.3), C(190, 150, 255), { rot = V(0, 0, 14), mat = NEON })
end
Specs["3-2"] = function(k) -- 수정 게
	local c = C(92, 150, 235)
	k:ball(V(3.7, 2, 2.7), V(0, 1.5, 0), c)
	k:ball(V(3, 1.1, 1.6), V(0, 1.05, -0.75), C(214, 236, 255))
	k:pair(function(s)
		k:block(V(0.18, 0.8, 0.18), V(s * 0.6, 2.7, -0.7), c)
		k:ball(V(0.75, 0.75, 0.75), V(s * 0.6, 3.15, -0.75), WHITE, { keep = true })
		k:ball(V(0.42, 0.5, 0.25), V(s * 0.6, 3.15, -1.07), INK, { keep = true })
		k:ball(V(0.55, 0.32, 0.22), V(s * 0.95, 1.7, -1.2), PINK)
		k:ball(V(0.6, 0.6, 1.2), V(s * 2.05, 1.5, -0.9), c, { rot = V(0, s * -30, 0) })
		k:ball(V(1.3, 1.2, 1.5), V(s * 2.35, 1.9, -1.85), C(120, 200, 255), { tag = if s > 0 then "wingR" else "wingL" })
		k:wedge(V(0.5, 0.7, 0.9), V(s * 2.1, 2.1, -2.7), C(120, 200, 255), { rot = V(0, 180, 0), tag = if s > 0 then "wingR" else "wingL" })
		k:wedge(V(0.4, 0.45, 0.8), V(s * 2.65, 1.65, -2.65), C(120, 200, 255), { rot = V(0, 180, 180), tag = if s > 0 then "wingR" else "wingL" })
		for i = -1, 1 do
			k:block(V(1.1, 0.3, 0.3), V(s * 1.9, 0.55, 0.35 + i * 0.6), c, { rot = V(0, 0, s * -35) })
		end
	end)
	k:crystal(1.5, 0.6, V(0, 2.2, 0.4), C(200, 160, 255), { mat = NEON })
	k:pair(function(s)
		k:crystal(1.05, 0.45, V(s * 0.8, 2.1, 0.5), C(150, 225, 255), { rot = V(0, 0, s * -24), mat = NEON })
	end)
end
Specs["3-3"] = function(k) -- 보석 도마뱀
	local c = C(64, 190, 150)
	quad(k, { body = c, belly = C(220, 255, 220), muzzle = false, eye = 0.68 })
	k:ball(V(1.7, 0.75, 0.9), V(0, 2.45, -1.75), C(220, 255, 220))
	k:ball(V(1, 1, 2), V(0, 1.2, 2.5), c, { rot = V(8, 0, 0), tag = "tail" })
	k:ball(V(0.65, 0.65, 1.7), V(0, 1.15, 3.8), c, { rot = V(-10, 0, 0), tag = "tail" })
	for i, col in { C(255, 95, 120), C(255, 205, 80), C(110, 220, 255), C(200, 140, 255) } do
		k:crystal(0.85, 0.46, V(0, 3.9 - (i - 1) * 0.55, 0.05 + (i - 1) * 0.72), col, { rot = V(20, 45, 0), mat = NEON })
	end
end
Specs["3-4"] = function(k) -- 프리즘 여우
	quad(k, { body = C(232, 214, 255), belly = WHITE, nose = C(110, 80, 160), eyeColor = C(90, 50, 160) })
	k:pair(function(s)
		k:wedge(V(0.55, 1.5, 0.95), V(s * 0.88, 4.45, -0.65), C(232, 214, 255), { rot = V(0, 90, s * 10), tag = if s > 0 then "earR" else "earL" })
		k:wedge(V(0.2, 0.95, 0.55), V(s * 0.88, 4.35, -0.95), C(200, 130, 255), { rot = V(0, 90, s * 10) })
	end)
	for i, col in { C(255, 130, 160), C(255, 215, 110), C(120, 240, 190), C(130, 190, 255), C(205, 140, 255) } do
		local a = math.rad(-60 + (i - 1) * 30)
		k:ball(V(0.8, 0.8, 2.6), V(math.sin(a) * 1.35, 2 + math.cos(a) * 1.05, 2.5), col, { rot = V(38, math.deg(a) * 0.75, 0), tag = "tail" })
	end
	k:crystal(0.7, 0.36, V(0, 3.95, -1.6), C(150, 240, 255), { mat = NEON, rot = V(-20, 45, 0) })
end
Specs["3-5"] = function(k) -- 수정 용
	dragon(k, { body = C(98, 128, 235), belly = C(215, 235, 255), horn = C(150, 240, 255), hornMat = NEON, wing = C(190, 150, 255), eyeColor = C(60, 30, 130) })
	k:pair(function(s)
		k:crystal(1.1, 0.45, V(s * 0.95, 2.1, 1.2), C(200, 160, 255), { rot = V(10, 0, s * -35), mat = NEON })
	end)
end

---------------------------------------------------------------- 4층 지하 호수
Specs["4-1"] = function(k) -- 물젤리
	k:ball(V(3.5, 3.2, 3.5), V(0, 1.55, 0), C(90, 205, 255), { trans = 0.25 })
	k:ball(V(2.2, 1.9, 2.2), V(0, 1.4, 0.2), C(190, 245, 255), { trans = 0.2 })
	k:eyes(V(0, 1.75, -1.62), 0.66, 0.68, { blush = PINK })
	k:ball(V(0.75, 0.9, 0.35), V(-0.85, 2.55, -1.1), WHITE, { rot = V(30, 0, 30), trans = 0.1 })
	k:ball(V(0.8, 1.1, 0.8), V(0, 3.45, 0), C(90, 205, 255), { trans = 0.2 })
	k:ball(V(0.4, 0.4, 0.4), V(1.7, 3.2, 0.3), C(190, 245, 255), { trans = 0.2 })
end
Specs["4-2"] = function(k) -- 복어
	k:ball(V(3.5, 3.3, 3.4), V(0, 2.1, 0), C(255, 200, 85))
	k:ball(V(2.9, 2.1, 2.9), V(0, 1.45, -0.15), C(255, 250, 235))
	k:eyes(V(0, 2.55, -1.5), 0.85, 0.72, { blush = PINK })
	k:ball(V(0.65, 0.5, 0.4), V(0, 2, -1.72), C(255, 150, 130), { keep = true })
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k:wedge(V(0.24, 0.6, 0.24), V(math.cos(a) * 1.45, 3.35, math.sin(a) * 1.35 + 0.2), C(230, 140, 50), { rot = V(math.sin(a) * 40, 0, -math.cos(a) * 40) })
	end
	k:pair(function(s)
		k:ball(V(0.3, 1.1, 1.2), V(s * 1.8, 2, 0.3), C(255, 160, 70), { rot = V(0, 0, s * 25), tag = if s > 0 then "wingR" else "wingL" })
	end)
	k:ball(V(0.3, 1.5, 1.3), V(0, 2.2, 2), C(255, 160, 70), { tag = "tail" })
end
Specs["4-3"] = function(k) -- 등불 해파리
	k:ball(V(3.4, 2.7, 3.4), V(0, 3.4, 0), C(255, 165, 215), { trans = 0.18 })
	k:ball(V(1.7, 1.5, 1.7), V(0, 3.4, 0.2), C(255, 240, 170), { mat = NEON })
	k:ball(V(3.6, 0.7, 3.6), V(0, 2.5, 0), C(255, 210, 235))
	k:eyes(V(0, 3.1, -1.65), 0.62, 0.62, { blush = PINK })
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		k:ball(V(0.42, 2.1, 0.42), V(math.cos(a) * 1.05, 1.25, math.sin(a) * 1.05), if i % 2 == 0 then C(255, 165, 215) else C(200, 170, 255), { rot = V(math.sin(a) * -10, 0, math.cos(a) * 10), tag = "tail" })
	end
end
Specs["4-4"] = function(k) -- 조개 수달
	quad(k, { body = C(150, 106, 78), head = C(166, 120, 90), belly = C(250, 226, 196), nose = INK })
	k:pair(function(s)
		k:ball(V(0.6, 0.6, 0.4), V(s * 1.15, 3.85, -0.7), C(150, 106, 78))
		k:block(V(0.7, 0.06, 0.06), V(s * 0.95, 2.5, -2), INK, { rot = V(0, 0, s * 8), keep = true })
	end)
	k:ball(V(1.1, 0.6, 2.3), V(0, 1.1, 2.6), C(130, 90, 66), { tag = "tail" })
	k:ball(V(1.7, 0.7, 1.5), V(0, 4.4, -0.7), C(255, 190, 205))
	for i = -2, 2 do
		k:ball(V(0.22, 0.76, 1.4), V(i * 0.33, 4.42, -0.72), C(255, 230, 235), { rot = V(0, i * 8, 0) })
	end
	k:ball(V(0.6, 0.6, 0.6), V(0, 4.55, -1.45), WHITE, { mat = NEON })
end
Specs["4-5"] = function(k) -- 호수의 용왕
	dragon(k, { body = C(40, 160, 190), belly = C(255, 240, 200), horn = C(255, 210, 90), wing = C(120, 235, 225), eyeColor = C(20, 60, 110) })
	k:pair(function(s)
		k:ball(V(0.16, 0.16, 1.9), V(s * 0.85, 2.35, -2.7), C(255, 210, 90), { rot = V(0, s * -35, 0) })
	end)
	k:cyl(V(1.5, 0.45, 1.5), V(0, 4.35, -0.75), C(255, 200, 60))
	for i = 0, 4 do
		local a = math.rad(i * 72 - 90)
		k:block(V(0.28, 0.6, 0.28), V(math.cos(a) * 0.6, 4.8, -0.75 + math.sin(a) * 0.6), C(255, 200, 60))
		k:ball(V(0.26, 0.26, 0.26), V(math.cos(a) * 0.6, 5.18, -0.75 + math.sin(a) * 0.6), C(255, 90, 120), { mat = NEON })
	end
end

---------------------------------------------------------------- 5층 용암 협곡
Specs["5-1"] = function(k) -- 불씨
	k:ball(V(2.7, 2.7, 2.6), V(0, 1.6, 0), C(255, 120, 40), { mat = NEON })
	k:ball(V(1.9, 1.8, 0.8), V(0, 1.4, -1), C(255, 225, 110), { mat = NEON })
	k:ball(V(1.7, 2.6, 1.7), V(0, 3, 0.1), C(255, 120, 40), { mat = NEON })
	k:ball(V(0.9, 1.7, 0.9), V(0.25, 4.3, 0.15), C(255, 180, 60), { mat = NEON, rot = V(0, 0, -14), tag = "tail" })
	k:eyes(V(0, 1.85, -1.24), 0.56, 0.62, { blush = C(255, 80, 60) })
	k:pair(function(s)
		k:ball(V(0.7, 1.3, 0.7), V(s * 1.2, 2.3, 0.1), C(255, 150, 50), { mat = NEON, rot = V(0, 0, s * -22), tag = if s > 0 then "wingR" else "wingL" })
	end)
end
Specs["5-2"] = function(k) -- 숯 까마귀
	bird(k, { body = C(56, 48, 56), belly = C(96, 74, 74), wing = C(38, 32, 40), beak = C(255, 130, 50), eyeColor = C(255, 190, 70) })
	k:pair(function(s)
		k:ball(V(0.12, 0.9, 0.9), V(s * 1.62, 1.8, 0.2), C(255, 110, 40), { mat = NEON, tag = if s > 0 then "wingR" else "wingL" })
	end)
	for i = -1, 1 do
		k:ball(V(0.3, 1, 0.35), V(i * 0.32, 3.7, 0.1), if i == 0 then C(255, 130, 50) else C(56, 48, 56), { rot = V(12, 0, i * -24), mat = if i == 0 then NEON else nil })
	end
end
Specs["5-3"] = function(k) -- 용암 도롱뇽
	local c = C(74, 46, 50)
	quad(k, { body = c, belly = C(255, 150, 60), muzzle = false, eye = 0.66, eyeColor = C(255, 220, 90), blush = C(255, 90, 50) })
	k:ball(V(1.7, 0.7, 0.9), V(0, 2.42, -1.75), C(255, 150, 60))
	k:pair(function(s)
		for i = -1, 1 do
			k:ball(V(1.1, 0.32, 0.32), V(s * 1.6, 3.2 + i * 0.5, -0.5), C(255, 110, 40), { mat = NEON, rot = V(0, 0, s * i * 24), tag = if s > 0 then "earR" else "earL" })
		end
	end)
	for _, p in { V(0.5, 2.3, 0.4), V(-0.55, 2.28, 1), V(0.3, 2.2, 1.6), V(-0.7, 4, -0.7), V(0.6, 4.1, -0.5) } do
		k:ball(V(0.55, 0.25, 0.55), p, C(255, 130, 45), { mat = NEON })
	end
	k:ball(V(0.95, 0.95, 2.4), V(0, 1.25, 2.7), c, { tag = "tail" })
	k:ball(V(0.6, 0.6, 1), V(0, 1.5, 3.9), C(255, 130, 45), { mat = NEON, tag = "tail" })
end
Specs["5-4"] = function(k) -- 화산 곰
	quad(k, { body = C(98, 66, 60), belly = C(222, 170, 136), nose = INK, blush = C(255, 120, 80) })
	k:pair(function(s)
		k:ball(V(0.95, 0.95, 0.55), V(s * 1.05, 4, -0.7), C(98, 66, 60), { tag = if s > 0 then "earR" else "earL" })
		k:ball(V(0.5, 0.5, 0.3), V(s * 1.05, 4, -0.95), C(255, 130, 60), { mat = NEON })
	end)
	k:cyl(V(2, 0.9, 2), V(0, 2.7, 0.9), C(70, 46, 44))
	k:cyl(V(1.45, 0.8, 1.45), V(0, 3.4, 0.9), C(84, 56, 52))
	k:ball(V(1.15, 0.6, 1.15), V(0, 3.85, 0.9), C(255, 140, 40), { mat = NEON })
	k:pair(function(s)
		k:ball(V(0.35, 1.5, 0.35), V(s * 0.75, 3.1, 0.75), C(255, 120, 40), { mat = NEON, rot = V(0, 0, s * 24) })
	end)
	k:ball(V(0.8, 0.8, 0.8), V(0, 1.8, 2.1), C(98, 66, 60), { tag = "tail" })
end
Specs["5-5"] = function(k) -- 불사조
	bird(k, { body = C(240, 80, 50), belly = C(255, 215, 110), wing = C(255, 150, 50), beak = C(255, 225, 110), eyeColor = C(90, 20, 40) })
	k:pair(function(s)
		local tag = if s > 0 then "wingR" else "wingL"
		for i = 0, 3 do
			k:ball(V(0.35, 2.7 - i * 0.35, 0.8), V(s * (1.9 + i * 0.5), 2.9 - i * 0.28, 0.35), if i % 2 == 0 then C(255, 120, 40) else C(255, 205, 80), { rot = V(0, 0, s * (-38 - i * 13)), mat = if i % 2 == 0 then nil else NEON, tag = tag })
		end
	end)
	for i = -1, 1 do
		k:ball(V(0.4, 1.7, 0.4), V(i * 0.42, 4.1, 0.1), if i == 0 then C(255, 225, 110) else C(255, 140, 50), { mat = NEON, rot = V(14, 0, i * -26) })
		k:ball(V(0.6, 0.35, 3.2), V(i * 0.75, 1.3, 2.4), if i == 0 then C(255, 225, 110) else C(255, 120, 40), { mat = if i == 0 then NEON else nil, rot = V(16, i * 16, 0), tag = "tail" })
	end
end

---------------------------------------------------------------- 6층 고대 유적
Specs["6-1"] = function(k) -- 항아리 요정
	k:ball(V(3.1, 2.9, 3.1), V(0, 1.5, 0), C(206, 122, 76))
	k:cyl(V(1.9, 0.6, 1.9), V(0, 3, 0), C(182, 100, 62))
	k:cyl(V(2.3, 0.35, 2.3), V(0, 3.35, 0), C(222, 146, 92))
	k:ball(V(1.7, 1.4, 1.7), V(0, 3.85, 0), C(80, 225, 205))
	k:ball(V(0.6, 1, 0.6), V(0.2, 4.75, 0), C(80, 225, 205), { rot = V(0, 0, -18), tag = "tail" })
	k:eyes(V(0, 3.98, -0.8), 0.42, 0.5, { blush = PINK })
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k:block(V(0.55, 0.55, 0.14), V(math.sin(a) * 1.5, 1.65, math.cos(a) * 1.5), if i % 2 == 0 then C(255, 225, 150) else C(60, 140, 150), { rot = V(0, i * 45, 45) })
	end
	k:pair(function(s)
		k:ball(V(0.4, 1.3, 0.5), V(s * 1.6, 2.2, 0), C(182, 100, 62), { rot = V(0, 0, s * 16) })
	end)
end
Specs["6-2"] = function(k) -- 황금 풍뎅이
	k:ball(V(3.4, 2.4, 3.7), V(0, 1.5, 0.4), C(245, 195, 60), { refl = 0.12 })
	k:block(V(0.14, 2.1, 3), V(0, 1.75, 0.6), C(150, 100, 30))
	k:ball(V(2.6, 1.7, 1.5), V(0, 1.6, -1.2), C(50, 150, 160))
	k:eyes(V(0, 1.75, -1.85), 0.56, 0.6, { blush = PINK })
	k:block(V(0.4, 1.4, 0.4), V(0, 2.6, -1.8), C(245, 195, 60), { rot = V(28, 0, 0) })
	k:pair(function(s)
		k:block(V(0.25, 0.75, 0.25), V(s * 0.25, 3.35, -2.15), C(245, 195, 60), { rot = V(28, 0, s * -40) })
		for i = -1, 1 do
			k:block(V(1, 0.32, 0.34), V(s * 1.7, 0.45, 0.4 + i * 1), C(150, 100, 30), { rot = V(0, 0, s * -30) })
		end
		k:ball(V(0.7, 0.3, 0.7), V(s * 0.8, 2.6, 0.4), C(80, 230, 210), { mat = NEON, rot = V(0, 0, s * -25) })
	end)
end
Specs["6-3"] = function(k) -- 붕대 고양이
	quad(k, { body = C(238, 226, 200), belly = C(250, 244, 226), nose = PINK, eyeColor = C(40, 140, 130) })
	k:pair(function(s)
		k:wedge(V(0.5, 1.1, 0.95), V(s * 0.85, 4.3, -0.65), C(238, 226, 200), { rot = V(0, 90, s * 8), tag = if s > 0 then "earR" else "earL" })
	end)
	for i, y in { 3.75, 3.4, 2.35 } do
		k:ball(V(2.76 - math.abs(y - 3.05) * 0.95, 0.24, 2.42 - math.abs(y - 3.05) * 0.8), V(0, y, -0.85), C(206, 188, 150), { rot = V(0, 0, if i % 2 == 0 then 7 else -6) })
	end
	for i = 0, 2 do
		k:ball(V(2.26, 1.96, 0.28), V(0, 1.45, -0.1 + i * 0.75), C(206, 188, 150), { rot = V(8, 0, 0) })
	end
	k:ball(V(0.42, 2, 0.42), V(0, 2.6, 2), C(238, 226, 200), { rot = V(-18, 0, 0), tag = "tail" })
	k:block(V(0.5, 1.4, 0.1), V(0.35, 3.3, 2.4), C(206, 188, 150), { rot = V(-30, 0, 20), tag = "tail" })
end
Specs["6-4"] = function(k) -- 석상 파수꾼
	local s1, s2 = C(176, 160, 128), C(146, 130, 102)
	k:block(V(2.8, 2.2, 2), V(0, 1.95, 0), s1)
	k:block(V(2.4, 1.9, 2), V(0, 4, -0.1), s2)
	k:block(V(2.8, 0.5, 2.3), V(0, 5.05, -0.1), C(235, 190, 80))
	k:block(V(0.7, 0.8, 0.5), V(0, 5.6, -0.4), C(80, 230, 210), { mat = NEON })
	k:eyes(V(0, 4.1, -1.15), 0.55, 0.6, { color = C(60, 220, 200), angry = true })
	k:block(V(1.1, 0.16, 0.15), V(0, 3.42, -1.15), INK, { keep = true })
	k:block(V(1.1, 1.1, 0.2), V(0, 2, -1.05), C(80, 230, 210), { mat = NEON, rot = V(0, 0, 45) })
	k:pair(function(s)
		k:block(V(1, 2.3, 1.2), V(s * 2, 1.9, -0.1), s2, { rot = V(0, 0, s * 8), tag = if s > 0 then "wingR" else "wingL" })
		k:block(V(1.3, 0.6, 1.4), V(s * 2, 3, -0.1), C(235, 190, 80))
		k:block(V(1.1, 0.95, 1.4), V(s * 0.75, 0.48, -0.1), s2)
	end)
end
Specs["6-5"] = function(k) -- 스핑크스
	quad(k, { body = C(240, 200, 120), belly = C(255, 236, 190), nose = C(150, 90, 50), eyeColor = C(30, 110, 130) })
	for i = 0, 5 do
		k:pair(function(s)
			k:block(V(0.55, 0.42, 1.9 - i * 0.1), V(s * (1.32 + i * 0.05), 4 - i * 0.42, -0.6), if i % 2 == 0 then C(45, 120, 170) else C(255, 205, 70), { rot = V(0, 0, s * 6) })
		end)
	end
	k:block(V(2.7, 0.5, 2.2), V(0, 4.25, -0.7), C(255, 205, 70))
	k:ball(V(0.5, 0.9, 0.4), V(0, 4.75, -1.65), C(80, 230, 210), { mat = NEON })
	k:block(V(0.45, 1, 0.4), V(0, 1.75, -2), C(45, 120, 170))
	k:pair(function(s)
		for i = 0, 2 do
			k:ball(V(0.3, 2.3 - i * 0.3, 0.85), V(s * (1.55 + i * 0.45), 2.9 - i * 0.2, 0.9 + i * 0.3), if i == 1 then C(45, 150, 170) else C(255, 205, 70), { rot = V(-25, 0, s * (-32 - i * 14)), tag = if s > 0 then "wingR" else "wingL" })
		end
	end)
	k:ball(V(0.4, 0.4, 2.2), V(0, 2.1, 2.6), C(240, 200, 120), { rot = V(35, 0, 0), tag = "tail" })
	k:ball(V(0.8, 0.8, 0.8), V(0, 2.9, 3.4), C(255, 205, 70), { tag = "tail" })
end

---------------------------------------------------------------- 7층 별의 핵
Specs["7-1"] = function(k) -- 별똥이
	local y = C(255, 225, 95)
	k:ball(V(2.5, 2.5, 1.9), V(0, 2.2, 0), y, { mat = NEON })
	for i = 0, 4 do
		local a = math.rad(i * 72 + 90)
		k:ball(V(1.25, 2.1, 1.1), V(math.cos(a) * 1.25, 2.2 + math.sin(a) * 1.25, 0), y, { mat = NEON, rot = V(0, 0, i * 72) })
	end
	k:eyes(V(0, 2.35, -0.98), 0.5, 0.62, { blush = C(255, 140, 110) })
	for i, c in { C(255, 170, 90), C(255, 120, 170), C(170, 120, 255) } do
		k:ball(V(1.5 - i * 0.3, 1.5 - i * 0.3, 1.3), V(0, 2.5 + i * 0.35, 0.8 + i * 0.75), c, { mat = NEON, trans = 0.15 * i, tag = "tail" })
	end
end
Specs["7-2"] = function(k) -- 문어 외계인
	local c = C(130, 230, 150)
	k:ball(V(3.5, 3.3, 3.2), V(0, 3, 0), c)
	k:eyes(V(0, 2.95, -1.5), 0.78, 0.86, { blush = C(90, 200, 190), color = C(50, 20, 90) })
	k:ball(V(0.62, 0.7, 0.35), V(0, 3.95, -1.25), C(50, 20, 90), { keep = true })
	k:ball(V(0.2, 0.22, 0.15), V(0.1, 4.1, -1.45), WHITE, { keep = true })
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22)
		k:ball(V(0.7, 1.6, 0.7), V(math.cos(a) * 1.15, 1, math.sin(a) * 1.05), c, { rot = V(math.sin(a) * -24, 0, math.cos(a) * 24), tag = "tail" })
		k:ball(V(0.65, 0.4, 0.65), V(math.cos(a) * 1.6, 0.25, math.sin(a) * 1.5), C(190, 120, 255))
	end
	k:pair(function(s)
		k:block(V(0.14, 1.1, 0.14), V(s * 0.65, 4.95, 0), c, { rot = V(0, 0, s * -20) })
		k:ball(V(0.5, 0.5, 0.5), V(s * 0.84, 5.55, 0), C(255, 130, 230), { mat = NEON })
	end)
end
Specs["7-3"] = function(k) -- 위성 로봇
	local w = C(232, 238, 248)
	k:block(V(2.5, 2, 2), V(0, 1.8, 0), w)
	k:block(V(2.9, 2.1, 2.3), V(0, 3.9, -0.1), w)
	k:block(V(2.4, 1.5, 0.2), V(0, 3.95, -1.25), C(30, 34, 66), { keep = true })
	k:pair(function(s)
		k:ball(V(0.5, 0.66, 0.16), V(s * 0.55, 4, -1.38), C(110, 240, 255), { mat = NEON, keep = true })
		k:block(V(2.4, 1.3, 0.15), V(s * 2.8, 2.1, 0.2), C(60, 90, 200), { tag = if s > 0 then "wingR" else "wingL" })
		k:block(V(2.4, 0.1, 0.2), V(s * 2.8, 2.1, 0.18), C(180, 210, 255), { tag = if s > 0 then "wingR" else "wingL" })
		k:block(V(0.1, 1.3, 0.2), V(s * 2.8, 2.1, 0.18), C(180, 210, 255), { tag = if s > 0 then "wingR" else "wingL" })
		k:cyl(V(0.85, 0.75, 0.85), V(s * 0.7, 0.45, 0), C(120, 130, 160))
	end)
	k:block(V(0.7, 0.1, 0.12), V(0, 3.45, -1.38), C(110, 240, 255), { mat = NEON, keep = true })
	k:cyl(V(0.18, 1, 0.18), V(0, 5.4, 0), C(120, 130, 160))
	k:ball(V(1.7, 0.5, 1.7), V(0, 5.95, 0), w, { rot = V(-25, 0, 0) })
	k:ball(V(0.45, 0.45, 0.45), V(0, 6.2, -0.15), C(255, 90, 110), { mat = NEON })
	k:ball(V(0.7, 0.7, 0.3), V(0, 1.9, -0.98), C(255, 200, 80), { mat = NEON })
end
Specs["7-4"] = function(k) -- 은하 고래
	local c = C(58, 48, 140)
	k:ball(V(3.7, 3.2, 5), V(0, 2.4, 0.3), c)
	k:ball(V(3.1, 1.7, 4.2), V(0, 1.55, 0), C(200, 190, 255))
	k:pair(function(s)
		k:eyes(V(s * 1.2, 2.35, -1.68), 0, 0.62, { blush = PINK })
		k:ball(V(1.9, 0.4, 1.1), V(s * 2.1, 1.5, 0.3), c, { rot = V(0, s * -24, s * -22), tag = if s > 0 then "wingR" else "wingL" })
		k:ball(V(1.7, 0.35, 1), V(s * 0.8, 3.4, 4), c, { rot = V(0, s * 35, s * 14), tag = "tail" })
	end)
	k:ball(V(1.1, 1.2, 2), V(0, 2.8, 2.9), c, { rot = V(28, 0, 0), tag = "tail" })
	for i = 0, 11 do
		local a = i * 2.4
		local r = 0.4 + (i % 4) * 0.42
		local x, z = math.cos(a) * r, math.sin(a) * r * 1.4 + 0.3
		k:ball(V(0.26, 0.2, 0.26), V(x, 2.4 + 1.58 * math.sqrt(math.max(0, 1 - (x / 1.85) ^ 2 - ((z - 0.3) / 2.5) ^ 2)), z), if i % 3 == 0 then C(255, 150, 230) else C(255, 245, 180), { mat = NEON })
	end
	k:cyl(V(0.3, 0.8, 0.3), V(0, 4.3, -0.3), C(140, 200, 255), { mat = NEON, trans = 0.2 })
	k:ball(V(1.2, 0.5, 1.2), V(0, 4.8, -0.3), C(140, 200, 255), { mat = NEON, trans = 0.2 })
end
Specs["7-5"] = function(k) -- 별의 용: 꼬 사장을 닮은 볏, 깃털 날개, 병아리 솜털
	local NAVY, CREAM, SKY, GOLD = C(41, 49, 158), C(255, 236, 203), C(79, 220, 255), C(255, 192, 39)
	quad(k, { body = NAVY, belly = CREAM, muzzle = false, eyeColor = C(20, 150, 160), angry = true })
	k:ball(V(0.7, 0.45, 0.9), V(0, 2.72, -2.05), GOLD, { rot = V(-12, 0, 0), keep = true })
	k:ball(V(2, 1.7, 1.1), V(0, 1.75, -0.75), CREAM)
	k:ball(V(1.05, 1.25, 1), V(0, 4.55, -0.8), GOLD)
	k:ball(V(0.5, 0.5, 0.3), V(0, 4.55, -1.35), C(255, 246, 200), { mat = NEON })
	k:pair(function(s)
		k:ball(V(0.85, 1, 0.85), V(s * 0.72, 4.3, -0.75), GOLD, { rot = V(0, 0, s * -24) })
		for i = 0, 3 do
			k:ball(V(0.75, 1.9 - i * 0.18, 0.28), V(s * (1.75 + i * 0.42), 4.5 - i * 0.62, 0.85), SKY, { rot = V(0, 0, s * (-18 - i * 24)), tag = if s > 0 then "wingR" else "wingL" })
			k:ball(V(0.6, 1.3 - i * 0.12, 0.3), V(s * (1.45 + i * 0.26), 3.8 - i * 0.45, 0.7), CREAM, { rot = V(0, 0, s * (-18 - i * 24)), tag = if s > 0 then "wingR" else "wingL" })
		end
		k:ball(V(0.22, 0.22, 0.22), V(s * 1.1, 1.75, 0.3), C(255, 245, 200), { mat = NEON })
		k:ball(V(0.16, 0.16, 0.16), V(s * 1.08, 1.2, 0.9), C(255, 245, 200), { mat = NEON })
	end)
	k:ball(V(0.9, 0.9, 2), V(0, 1.4, 2.4), NAVY, { rot = V(18, 0, 0), tag = "tail" })
	k:ball(V(0.6, 0.6, 1.5), V(0, 2, 3.5), NAVY, { rot = V(42, 0, 0), tag = "tail" })
	k:ball(V(0.8, 0.7, 1.4), V(0, 2.85, 4.1), SKY, { rot = V(62, 0, 0), tag = "tail" })
end

return Specs
