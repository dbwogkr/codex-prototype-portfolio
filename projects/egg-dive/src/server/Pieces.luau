-- 마을 부품: 올려 둔 3D 모형이 있으면 그것을, 없으면 같은 자리와 크기의 기본 도형을 놓습니다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Kit = require(Shared:WaitForChild("Kit"))

local V = Vector3.new
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local NEON = Enum.Material.Neon
local WOOD, DARK, CREAM, GOLD, WHITE, INK = C(217, 143, 69), C(138, 75, 44), C(255, 241, 214), C(255, 200, 58), C(255, 255, 255), C(29, 16, 48)
local CORAL, LILAC, RED, BLUE = C(255, 122, 89), C(157, 151, 216), C(255, 95, 116), C(74, 155, 255)

local function stall(k, color)
	k:block(V(11, 0.6, 6), V(0, 0.3, 0), DARK)
	k:block(V(10, 2.8, 1.6), V(0, 2, -1.6), CREAM)
	k:block(V(10.8, 0.5, 2.3), V(0, 3.4, -1.7), WOOD)
	k:block(V(10.4, 7.4, 0.6), V(0, 4.2, 2.3), DARK)
	k:pair(function(s)
		k:block(V(0.7, 7.6, 0.7), V(s * 5, 4.2, -2.4), CREAM)
	end)
	for i = 0, 6 do
		k:block(V(1.6, 0.4, 6.6), V(-4.8 + i * 1.6, 8.2, -0.6), if i % 2 == 0 then color else WHITE, { rot = V(-16, 0, 0) })
	end
	k:block(V(8.2, 2.3, 0.7), V(0, 10.4, -3), DARK)
end
local function tower(k, height, color)
	k:block(V(9, height, 8), V(0, height / 2, 0), color)
	k:block(V(10, 1.4, 9), V(0, height, 0), CREAM)
	k:ball(V(7, 8.5, 7), V(0, height + 4, 0), C(255, 233, 168))
	for y = 4, height - 4, 5 do
		k:block(V(6.4, 2, 0.3), V(0, y, -4), C(255, 242, 160), { mat = NEON, shadow = false })
	end
end
local function tree(k, leaf)
	k:cyl(V(1.2, 5, 1.2), V(0, 2.5, 0), DARK)
	k:ball(V(7.4, 6, 6), V(0, 7, 0), leaf)
	k:ball(V(4.6, 3.6, 4), V(1.8, 8.6, 0), leaf:Lerp(WHITE, 0.15))
end
local function carton(k)
	for row = 0, 2 do
		k:block(V(17.5, 2, 2.4), V(0, row * 2.5 + 1, row * 2 + 1), LILAC:Lerp(WHITE, row * 0.1))
		for i = 0, 6 do
			k:ball(V(1.9, 2.3, 1.9), V((i - 3) * 2.5, row * 2.5 + 2.8, row * 2 + 0.8), if (i + row) % 3 == 0 then C(255, 217, 176) else C(255, 243, 220), { shadow = false })
		end
	end
end

local BUILD = {
	fence = function(k)
		for i = 0, 4 do
			k:block(V(0.75, 2.8, 0.75), V(-i * 3.2, 1.4, 0), CREAM)
			k:ball(V(1, 1.2, 1), V(-i * 3.2, 3.3, 0), GOLD)
		end
		for _, y in { 0.9, 1.95 } do
			k:block(V(12.8, 0.5, 0.32), V(-6.4, y, 0), WHITE)
		end
	end,
	arch = function(k)
		k:pair(function(s)
			k:cyl(V(1.5, 14, 1.5), V(s * 6.6, 7, 0), WOOD)
			k:ball(V(1.9, 2.4, 1.9), V(s * 6.6, 15.2, 0), GOLD)
		end)
		k:block(V(12.4, 4.2, 0.9), V(0, 12.2, 0), DARK)
	end,
	forge = function(k)
		k:block(V(7, 5.4, 4.4), V(0, 2.7, 1), C(196, 80, 66))
		k:block(V(3.6, 2.8, 0.4), V(0, 1.8, -1.3), INK)
		k:ball(V(2.6, 2.2, 0.6), V(0, 1.5, -1.4), C(255, 150, 50), { mat = NEON })
		k:block(V(7.6, 0.8, 5), V(0, 5.6, 1), CREAM)
		k:block(V(2.8, 3.2, 2.8), V(0, 7.4, 1.4), C(176, 70, 58))
	end,
	stump = function(k)
		k:cyl(V(3, 1.7, 3), V(0, 0.85, 0), DARK)
	end,
	anvil_top = function(k)
		k:block(V(1.7, 1.1, 1.4), V(0, 0.5, 0), WHITE).Name = "anvil_top"
		k:block(V(4, 1, 1.9), V(0.2, 1.45, 0), WHITE).Name = "anvil_top"
	end,
	stall_red = function(k) stall(k, RED) end,
	stall_blue = function(k) stall(k, BLUE) end,
	carton1 = carton,
	carton2 = carton,
	tower1 = function(k) tower(k, 26, CORAL) end,
	tower2 = function(k) tower(k, 18, C(125, 107, 255)) end,
	tower3 = function(k) tower(k, 34, C(255, 178, 62)) end,
	tower4 = function(k) tower(k, 22, C(255, 111, 145)) end,
	tower5 = function(k) tower(k, 29, C(53, 184, 214)) end,
	tree = function(k) tree(k, C(72, 184, 120)) end,
	tree2 = function(k) tree(k, C(255, 154, 192)) end,
	crate = function(k) k:block(V(3, 2, 2.5), V(0, 1, 0), DARK) k:ball(V(1.3, 1.6, 1.3), V(-0.7, 2.2, 0), CREAM) k:ball(V(1.3, 1.6, 1.3), V(0.7, 2.2, 0), C(201, 240, 255)) end,
	belt = function(k) k:block(V(28, 1, 2.4), V(0, 0.5, 0), INK) for i = -4, 4 do k:ball(V(1.6, 2, 1.6), V(i * 3, 2, 0), CREAM) end end,
	star_sign = function(k) k:ball(V(3, 3, 1), V(0, 2.4, 0), GOLD, { mat = NEON }) end,
	boss_yell = function(k)
		k:ball(V(5.4, 5.6, 5), V(0, 2.8, 0), WHITE)
		k:ball(V(1.3, 1.1, 1.8), V(0, 4, -2.4), GOLD)
		k:pair(function(s)
			k:ball(V(1, 1.2, 0.6), V(s * 0.9, 4.7, -1.9), INK)
		end)
		for i = -1, 1 do
			k:ball(V(1, 1.6, 0.9), V(i * 0.8, 6.1, 0), RED)
		end
	end,
	mailbox = function(k) k:block(V(1.1, 4.8, 1.1), V(0, 2.4, 0), RED) k:ball(V(5, 5.2, 5), V(0, 7, 0), BLUE) k:block(V(2.4, 0.5, 0.5), V(0, 7, -2.4), INK) end,
	office = function(k)
		k:block(V(15, 9.2, 10), V(0, 4.6, 0), CREAM)
		for i = 0, 3 do
			k:block(V(17 - i * 3.4, 1.6, 12 - i * 2.6), V(0, 9.6 + i * 1.5, 0), if i % 2 == 0 then RED else WHITE)
		end
		k:block(V(3.8, 6, 0.4), V(3.6, 3, -5), DARK)
		k:block(V(5, 3.4, 0.4), V(-3.4, 4.7, -5), C(255, 242, 160), { mat = NEON })
		k:ball(V(3.8, 4.8, 3.8), V(0, 17, 0), GOLD)
	end,
	stampboard = function(k)
		k:block(V(12.4, 16.8, 3.4), V(0, 8.4, 0), CORAL)
		for r = 0, 4 do
			for c = -2, 2 do
				k:ball(V(1.5, 1.8, 0.7), V(c * 2.05, 13.8 - r * 2.55, -1.8), CREAM, { shadow = false })
			end
		end
		for i = 0, 2 do
			k:block(V(13.6 - i * 3.4, 1.3, 4.6 - i), V(0, 17.5 + i * 1.2, 0), if i % 2 == 0 then WHITE else RED)
		end
	end,
	minegate = function(k)
		local gray = C(122, 127, 158)
		k:block(V(12, 17, 7), V(-13, 8.5, 2.5), gray)
		k:block(V(12, 15.5, 7), V(13, 7.8, 2.5), gray)
		k:block(V(16, 21, 7), V(0, 10.5, 2.5), gray:Lerp(WHITE, 0.12))
		k:block(V(10.4, 11.2, 1.2), V(0, 5.6, -1), INK)
		k:pair(function(s)
			k:block(V(1.7, 12, 1.7), V(s * 6, 6, -1.6), WOOD)
			k:block(V(0.4, 0.35, 14), V(s * 1.7, 0.35, -8), C(195, 200, 220))
		end)
		k:block(V(15, 1.9, 2), V(0, 12.4, -1.6), WOOD)
	end,
	giftbox = function(k) k:block(V(6, 5.4, 6), V(0, 2.7, 0), C(111, 214, 255)) k:block(V(6.8, 1.5, 6.8), V(0, 5.9, 0), C(143, 228, 255)) k:block(V(1.5, 6.8, 7), V(0, 3.3, 0), GOLD) k:block(V(7, 6.8, 1.5), V(0, 3.3, 0), GOLD) end,
	tv = function(k) k:block(V(7, 4.4, 0.9), V(0, 3.6, 0), INK) k:block(V(6.3, 3.7, 0.2), V(0, 3.6, -0.42), C(111, 214, 255)) k:block(V(3.6, 1.4, 0.6), V(0, 0.9, 0), DARK) end,
	signpost = function(k) k:pair(function(s) k:block(V(1, 2.8, 1), V(s * 2.6, 1.4, 0.2), DARK) end) k:block(V(8.4, 4, 0.9), V(0, 4.4, 0), C(255, 217, 138)) end,
	infoboard = function(k) k:pair(function(s) k:block(V(0.6, 2.8, 0.6), V(s * 1.9, 1.4, 0.3), WOOD) end) k:block(V(6.2, 4.6, 0.6), V(0, 4.4, 0), C(43, 26, 77)) k:block(V(5.8, 1.3, 0.5), V(0, 6.2, -0.2), C(255, 176, 58)) end,
}

local Pieces = {}

function Pieces.put(parent, name, cf, scale)
	local model = Art.model(name, { origin = cf, scale = scale, parent = parent })
	if model then
		return model
	end
	local k = Kit.new(name, parent, cf, scale)
	BUILD[name](k)
	return k:finish()
end

return Pieces
