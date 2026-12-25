-- 내리치기 도구 7종과 연출용 소품 모형
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Kit = require(Shared:WaitForChild("Kit"))

local Props = {}
local V = Vector3.new
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local NEON = Enum.Material.Neon
local WHITE, INK = C(255, 255, 255), C(40, 34, 48)

-- 손잡이 끝이 기준점이고 위(+Y)로 뻗는 도구
Props.Tools = {
	[1] = function(k) -- 나무 망치
		k:cyl(V(0.42, 4.6, 0.42), V(0, 1.8, 0), C(214, 164, 104))
		k:cyl(V(0.56, 1.1, 0.56), V(0, -0.1, 0), C(235, 90, 90))
		k:cyl(V(2.5, 3.4, 2.5), V(0, 4.4, 0), C(224, 140, 52), { rot = V(90, 0, 0) })
		k:cyl(V(2.75, 0.5, 2.75), V(0, 4.4, 0.95), C(91, 99, 138), { rot = V(90, 0, 0) })
		k:cyl(V(2.75, 0.5, 2.75), V(0, 4.4, -0.95), C(91, 99, 138), { rot = V(90, 0, 0) })
		k:ball(V(0.8, 0.7, 0.8), V(0, -0.6, 0), C(255, 192, 39))
	end,
	[2] = function(k) -- 프라이팬
		k:cyl(V(0.5, 3.4, 0.5), V(0, 0.9, 0), C(210, 70, 70))
		k:cyl(V(0.35, 0.8, 0.35), V(0, 2.9, 0), C(170, 176, 190))
		k:cyl(V(4.2, 0.55, 4.2), V(0, 5, 0), C(62, 62, 74), { rot = V(90, 0, 0) })
		k:cyl(V(3.7, 0.3, 3.7), V(0, 5, -0.2), C(96, 98, 114), { rot = V(90, 0, 0) })
		k:ball(V(2.2, 2, 0.3), V(0.1, 5, -0.4), WHITE)
		k:ball(V(0.95, 0.95, 0.5), V(0.2, 5.05, -0.52), C(255, 195, 50))
	end,
	[3] = function(k) -- 볼링공
		k:ball(V(6, 6, 6), V(0, 3, 0), C(31, 90, 230), { refl = 0.08 })
		for _, p in { V(-0.6, 4.7, -2.35), V(0.6, 4.7, -2.35), V(0, 3.5, -2.95) } do
			k:ball(V(0.75, 0.75, 0.75), p, INK)
		end
		k:ball(V(1.5, 0.9, 0.5), V(-1.3, 5, 2), C(150, 145, 255), { rot = V(-30, 0, 20) })
	end,
	[4] = function(k) -- 피아노
		k:block(V(8.4, 3, 4), V(0, 3.2, 0.6), C(40, 34, 48))
		k:block(V(8.8, 0.4, 4.4), V(0, 4.8, 0.6), C(66, 56, 78))
		k:block(V(8.2, 4, 0.5), V(0, 6.6, 2.2), C(52, 44, 62), { rot = V(-22, 0, 0) })
		k:block(V(7.8, 0.4, 1.9), V(0, 3.4, -2.1), WHITE)
		for i = 0, 9 do
			if i % 5 ~= 2 then
				k:block(V(0.36, 0.3, 1.1), V(-3.4 + i * 0.76, 3.7, -1.75), INK)
			end
			k:block(V(0.05, 0.42, 1.92), V(-3 + i * 0.76, 3.41, -2.1), C(170, 165, 180))
		end
		k:pair(function(s)
			k:cyl(V(0.6, 1.8, 0.6), V(s * 3.6, 0.9, -0.8), C(255, 205, 90))
		end)
		k:cyl(V(0.6, 1.8, 0.6), V(0, 0.9, 2), C(255, 205, 90))
		k:block(V(3, 2, 0.2), V(0, 6, 0.8), C(255, 250, 235), { rot = V(-20, 0, 0) })
	end,
	[5] = function(k) -- 로켓 주먹 (주먹이 아래를 향함)
		k:block(V(3.4, 3, 3.4), V(0, 1.6, 0), C(235, 60, 70))
		for i = -1, 1 do
			k:block(V(1, 1.2, 1.5), V(i * 1.1, 0.35, -1.3), C(250, 90, 95))
		end
		k:block(V(1.3, 1.1, 2), V(2, 1.5, -0.5), C(250, 90, 95), { rot = V(0, 0, 18) })
		k:cyl(V(3.7, 0.9, 3.7), V(0, 3.4, 0), C(255, 215, 90))
		k:cyl(V(3, 2.8, 3), V(0, 5.2, 0), C(235, 240, 250))
		k:cyl(V(3.3, 0.5, 3.3), V(0, 6.6, 0), C(110, 116, 140))
		k:pair(function(s)
			k:wedge(V(0.3, 2, 1.6), V(s * 1.9, 5.6, 0), C(235, 60, 70), { rot = V(0, s * -90, 0) })
		end)
		k:ball(V(2.3, 3.6, 2.3), V(0, 8.2, 0), C(255, 170, 50), { mat = NEON, tag = "Flame", shadow = false })
		k:ball(V(1.3, 2.4, 1.3), V(0, 7.8, 0), C(255, 245, 170), { mat = NEON, tag = "Flame", shadow = false })
	end,
	[6] = function(k) -- 고래 (배가 아래)
		local c = C(84, 150, 226)
		k:ball(V(11, 8, 15), V(0, 4.4, 0), c)
		k:ball(V(9.6, 4.6, 13), V(0, 2.6, -0.4), C(236, 246, 255))
		k:pair(function(s)
			k:ball(V(0.5, 1.1, 0.9), V(s * 4.6, 4.8, -4.2), INK)
			k:ball(V(0.24, 0.4, 0.36), V(s * 4.82, 5.1, -4.4), WHITE)
			k:ball(V(0.4, 0.6, 1.2), V(s * 4.75, 3.7, -4.2), C(255, 160, 175))
			k:ball(V(5, 0.9, 3), V(s * 6.4, 2.8, 0), c, { rot = V(0, s * -25, s * -18) })
			k:ball(V(4.6, 0.8, 2.8), V(s * 2.3, 6.8, 9.6), c, { rot = V(0, s * 32, s * 12) })
		end)
		k:ball(V(3.4, 3.4, 6), V(0, 5.4, 7), c, { rot = V(20, 0, 0) })
		for i = 0, 4 do
			k:block(V(7.6 - i * 0.5, 0.14, 0.2), V(0, 0.75 + i * 0.32, -3.4 - i * 0.6), C(190, 214, 236))
		end
	end,
	[7] = function(k) -- 거인의 손가락 (손끝이 아래)
		local skin, skin2 = C(255, 214, 176), C(240, 188, 148)
		k:ball(V(7, 9, 7), V(0, 4, 0), skin)
		k:cyl(V(6.8, 16, 6.8), V(0, 12, 0), skin)
		k:ball(V(7.6, 5, 7.6), V(0, 18, 0), skin)
		k:cyl(V(7.4, 18, 7.4), V(0, 27, 0), skin)
		k:ball(V(4.6, 6.4, 1.2), V(0, 4.6, -3.2), C(255, 236, 226))
		for i = 0, 2 do
			k:block(V(5, 0.25, 0.3), V(0, 16.6 + i * 1.2, -3.55), skin2)
		end
		k:block(V(30, 16, 14), V(6, 42, 2), skin)
		for i = 0, 2 do
			k:ball(V(8, 12, 9), V(8 + i * 8, 33 + i, 0), skin2)
		end
		k:cyl(V(26, 14, 16), V(8, 56, 2), C(110, 150, 255))
		k:cyl(V(28, 3, 18), V(8, 49, 2), WHITE)
	end,
}

function Props.tool(index, scale)
	if Art.ready() then
		return Art.model(`tool{index}`, { scale = scale })
	end
	local k = Kit.new("Tool", nil, nil, scale)
	Props.Tools[index](k)
	return k:finish()
end

-- 볼링 핀, 보물 상자, 음표
function Props.pin(k, pos)
	k:ball(V(1.3, 2, 1.3), pos + V(0, 1, 0), WHITE)
	k:ball(V(0.85, 1.7, 0.85), pos + V(0, 2.3, 0), WHITE)
	k:cyl(V(0.72, 0.22, 0.72), pos + V(0, 2.25, 0), C(235, 60, 70))
end

function Props.chest(k)
	local wood, gold = C(168, 104, 62), C(255, 208, 84)
	k:block(V(5, 2.6, 3.4), V(0, 1.3, 0), wood)
	k:block(V(4.4, 0.3, 2.8), V(0, 2.55, 0), C(255, 240, 170), { mat = NEON })
	k:pair(function(s)
		k:block(V(0.5, 2.8, 3.6), V(s * 2.1, 1.35, 0), gold)
	end)
	k:block(V(1.1, 1.2, 0.4), V(0, 2, -1.8), gold)
end

function Props.lid(k)
	local wood, gold = C(168, 104, 62), C(255, 208, 84)
	-- 뒤쪽 경첩이 기준점
	k:block(V(5, 1, 3.4), V(0, 0.5, -1.7), wood)
	k:block(V(5, 0.6, 2.4), V(0, 1.2, -1.7), wood)
	k:pair(function(s)
		k:block(V(0.55, 1.2, 3.6), V(s * 2.1, 0.55, -1.7), gold)
	end)
end

-- 보물 7종
Props.Treasures = {
	[1] = function(k)
		k:cyl(V(3.4, 0.7, 3.4), V(0, 0, 0), C(255, 208, 84), { rot = V(90, 0, 0) })
		k:cyl(V(2.8, 0.8, 2.8), V(0, 0, 0), C(150, 205, 110), { rot = V(90, 0, 0) })
		k:wedge(V(0.3, 1.2, 0.5), V(0, 0.5, -0.5), C(235, 70, 80), { rot = V(0, 90, 0) })
		k:wedge(V(0.3, 1.2, 0.5), V(0, -0.5, -0.5), WHITE, { rot = V(180, 90, 0) })
	end,
	[2] = function(k)
		k:cyl(V(0.9, 1.6, 0.9), V(0, -0.9, 0), C(255, 244, 226))
		k:ball(V(3.2, 2.2, 3.2), V(0, 0.5, 0), C(235, 95, 130))
		k:ball(V(1.3, 1.3, 1.3), V(0, -0.4, 0), C(120, 255, 230), { mat = NEON })
		k:ball(V(0.7, 0.4, 0.7), V(0.6, 1.3, -0.8), WHITE, { rot = V(-30, 0, -20) })
	end,
	[3] = function(k)
		k:block(V(2.4, 2.4, 2.4), V(0, 0, 0), C(130, 205, 255), { rot = V(20, 35, 0), trans = 0.1, refl = 0.2 })
		for i = -1, 1 do
			k:ball(V(0.5, 0.5, 0.5), CFrame.Angles(math.rad(20), math.rad(35), 0) * V(i * 0.65, i * 0.65, -1.2), WHITE, { mat = NEON })
		end
	end,
	[4] = function(k)
		k:cyl(V(2.6, 0.4, 2.6), V(0, 1.7, 0), C(255, 208, 84))
		k:cyl(V(2.6, 0.4, 2.6), V(0, -1.7, 0), C(255, 208, 84))
		k:ball(V(2, 1.9, 2), V(0, 0.8, 0), C(180, 245, 255), { trans = 0.35 })
		k:ball(V(2, 1.9, 2), V(0, -0.8, 0), C(180, 245, 255), { trans = 0.35 })
		k:ball(V(1.3, 0.9, 1.3), V(0, -1.05, 0), WHITE, { mat = NEON })
	end,
	[5] = function(k)
		k:pair(function(s)
			k:ball(V(1.9, 1.9, 1.5), V(s * 0.7, 0.5, 0), C(255, 90, 50), { mat = NEON })
			k:ball(V(1.5, 2.6, 1.3), V(s * 0.42, -0.55, 0), C(255, 90, 50), { mat = NEON, rot = V(0, 0, s * -36) })
		end)
		k:ball(V(0.9, 0.9, 0.7), V(0, 0.2, -0.6), C(255, 220, 110), { mat = NEON })
	end,
	[6] = function(k)
		k:cyl(V(0.6, 3, 0.6), V(0, -0.6, 0), C(255, 208, 84))
		for i = 0, 7 do
			local a = math.rad(i * 45)
			k:ball(V(0.75, 0.75, 0.6), V(math.cos(a) * 0.95, 1.7 + math.sin(a) * 0.95, 0), C(255, 208, 84))
		end
		k:ball(V(0.8, 0.8, 0.8), V(0, 1.7, 0), C(80, 230, 210), { mat = NEON })
		k:block(V(1.1, 0.4, 0.4), V(0.7, -1.7, 0), C(255, 208, 84))
		k:block(V(0.8, 0.4, 0.4), V(0.6, -1, 0), C(255, 208, 84))
	end,
	[7] = function(k)
		k:ball(V(1.8, 2.4, 1.8), V(0, -0.2, 0), C(120, 80, 210))
		for i = 0, 4 do
			local a = math.rad(i * 72 + 90)
			k:ball(V(0.6, 1.4, 0.6), V(math.cos(a) * 1.1, 1.2 + math.sin(a) * 1.1, 0), C(255, 240, 160), { mat = NEON, rot = V(0, 0, i * 72) })
		end
		k:ball(V(1.1, 1.1, 0.9), V(0, 1.2, 0), C(255, 240, 160), { mat = NEON })
	end,
}

function Props.treasure(index)
	if Art.ready() then
		return Art.model(`treasure{index}`, { scale = 3 / Art.extent(`treasure{index}`) })
	end
	local k = Kit.new("Treasure")
	Props.Treasures[index](k)
	return k:finish()
end

return Props
