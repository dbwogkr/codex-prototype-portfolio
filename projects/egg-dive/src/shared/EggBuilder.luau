--!strict
-- 층마다 다른 알 7종 + 처음 내리치는 새하얀 알(0번)
local Art = require(script.Parent.Art)
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)

local EggBuilder = {}
local V = Vector3.new
local NEON = Enum.Material.Neon

EggBuilder.Height = 5.2
local KINDS = { [0] = "plain", "moss", "shroom", "crystal", "lake", "lava", "ruin", "star" }

-- 높이 y 에서의 알 반지름 (아래쪽이 통통한 두 타원체를 겹친 모양)
function EggBuilder.radiusAt(y: number): number
	if Art.ready() then -- 조각을 쌓은 알
		local t = math.clamp(y / 5.4, 0.02, 0.98)
		return 2.05 * math.sin(math.pi * t ^ 0.82) ^ 0.72 + 0.24
	end
	local low = 1 - ((y - 2.15) / 2.15) ^ 2
	local high = 1 - ((y - 2.7) / 2.5) ^ 2
	return math.max(if low > 0 then 2.1 * math.sqrt(low) else 0, if high > 0 then 1.88 * math.sqrt(high) else 0)
end

function EggBuilder.surface(angle: number, y: number, lift: number?): Vector3
	local r = EggBuilder.radiusAt(y) + (lift or 0)
	return V(math.cos(angle) * r, y, math.sin(angle) * r)
end

local DECOR: { [number]: (k: any, l: any) -> () } = {
	[1] = function(k, l) -- 이끼 + 클로버
		for i = 0, 8 do
			local a, y = i * 2.4, 0.9 + (i % 5) * 0.8
			k:ball(V(1.3, 0.9, 1.3), EggBuilder.surface(a, y, -0.32), l.eggB)
		end
		k:ball(V(2.6, 1.3, 2.6), V(0, 4.75, 0), l.eggB)
		for i = 0, 2 do
			local a = math.rad(i * 120)
			k:ball(V(0.85, 0.28, 0.85), V(math.cos(a) * 0.45, 5.75, math.sin(a) * 0.45), Color3.fromRGB(120, 220, 90))
		end
		k:cyl(V(0.16, 0.6, 0.16), V(0, 5.45, 0), Color3.fromRGB(90, 160, 70))
	end,
	[2] = function(k, l) -- 버섯 갓
		k:ball(V(4.7, 2.5, 4.7), V(0, 4.2, 0), l.eggA)
		k:ball(V(3.9, 0.7, 3.9), V(0, 3.55, 0), l.eggC)
		for i = 0, 6 do
			local a = i * 0.9
			k:ball(V(0.95, 0.5, 0.95), V(math.cos(a) * 1.55, 4.85, math.sin(a) * 1.55), l.eggB, { rot = V(math.sin(a) * 38, 0, -math.cos(a) * 38) })
		end
		k:ball(V(1.1, 0.45, 1.1), V(0, 5.4, 0), l.eggB)
	end,
	[3] = function(k, l) -- 수정 가시
		for i = 0, 9 do
			local a, y = i * 2.4, 0.9 + (i % 4) * 1.05
			local p = EggBuilder.surface(a, y, -0.25)
			k:crystal(1.25, 0.55, p, if i % 2 == 0 then l.eggB else l.eggC, { rot = V(0, -math.deg(a), -72 + y * 9), mat = NEON })
		end
		k:crystal(1.5, 0.8, V(0, 4.8, 0), l.eggC, { mat = NEON })
	end,
	[4] = function(k, l) -- 물방울 + 진주
		k:ball(V(4.9, 5.9, 4.9), V(0, 2.65, 0), l.eggB, { trans = 0.72, shadow = false })
		for i = 0, 9 do
			local a, y = i * 2.4, 0.8 + (i % 5) * 0.85
			local s = 0.5 + (i % 3) * 0.24
			k:ball(V(s, s, s), EggBuilder.surface(a, y, 0.08), if i % 3 == 0 then l.eggC else l.eggB)
		end
	end,
	[5] = function(k, l) -- 갈라진 암석
		for i = 0, 16 do
			local a, y = i * 2.4, 0.6 + (i % 7) * 0.65
			local p = EggBuilder.surface(a, y, 0.02)
			k:block(V(0.24, 1.15, 0.24), p, if i % 3 == 0 then l.eggC else l.eggB, { rot = V(math.sin(a) * 15, -math.deg(a), (i % 2) * 70 - 35), mat = NEON })
		end
	end,
	[6] = function(k, l) -- 금띠 + 보석
		for _, y in { 1.2, 2.5, 3.8 } do
			local r = EggBuilder.radiusAt(y) * 2 + 0.22
			k:cyl(V(r, 0.38, r), V(0, y, 0), if y == 2.5 then l.eggB else l.eggC)
		end
		for i = 0, 7 do
			local a = math.rad(i * 45)
			k:ball(V(0.6, 0.6, 0.6), EggBuilder.surface(a, 2.5, 0.12), Color3.fromRGB(80, 235, 215), { mat = NEON })
			k:block(V(0.45, 0.45, 0.45), EggBuilder.surface(a + 0.39, 3.15, -0.05), l.eggB, { rot = V(45, -math.deg(a), 45) })
		end
	end,
	[7] = function(k, l) -- 별과 고리
		for i = 0, 17 do
			local a, y = i * 2.4, 0.5 + (i % 8) * 0.58
			local s = 0.2 + (i % 3) * 0.13
			k:ball(V(s, s, s), EggBuilder.surface(a, y, 0.02), if i % 2 == 0 then l.eggC else l.eggB, { mat = NEON })
		end
		for i = 0, 23 do
			local a = math.rad(i * 15)
			k:block(V(0.75, 0.14, 0.42), V(math.cos(a) * 3.1, 2.5 + math.cos(a) * 0.9, math.sin(a) * 3.1), if i % 2 == 0 then l.eggC else l.eggB, { rot = V(0, 90 - i * 15, 0), mat = NEON, tag = "ring", shadow = false })
		end
	end,
}

-- face: "sleep"(자는 얼굴) 또는 "shock"(놀란 얼굴)
function EggBuilder.build(layer: number, scale: number?, face: string?): Model
	if Art.ready() then
		return Art.model(`egg_{KINDS[layer]}_{face or "sleep"}`, { scale = scale }) :: Model
	end
	local k = Kit.new("Egg", nil, nil, scale)
	local l = Config.Layers[layer]
	local base = if layer == 0 then Color3.fromRGB(250, 246, 236) elseif layer == 2 then l.eggB else l.eggA
	k:ball(V(4.2, 4.3, 4.2), V(0, 2.15, 0), base)
	k:ball(V(3.76, 5, 3.76), V(0, 2.7, 0), base)
	if layer == 0 then
		for i = 0, 8 do
			k:ball(V(0.6, 0.6, 0.6), EggBuilder.surface(i * 2.4, 0.9 + (i % 5) * 0.8, -0.2), Color3.fromRGB(236, 214, 186))
		end
	else
		DECOR[layer](k, l)
	end
	return k:finish()
end

-- 금 가는 선: 정면(-Z)을 중심으로 위에서 아래로 이어지는 빛나는 조각들. 순서대로 보여 주면 금이 퍼집니다.
function EggBuilder.cracks(parent: Instance, origin: CFrame, color: Color3): { BasePart }
	local k = Kit.new("Cracks", parent, origin)
	local out = {}
	local lines = { { -1.57, 4.7, 9 }, { -1.1, 3.6, 6 }, { -2.05, 3.2, 6 }, { -0.5, 2.8, 5 }, { -2.7, 2.6, 5 } }
	for n, line in lines do
		local a, y = line[1], line[2]
		local prev = EggBuilder.surface(a, y, 0.1)
		for i = 1, line[3] do
			a += (if (i + n) % 2 == 0 then 0.2 else -0.17)
			y -= 0.42
			local nextPos = EggBuilder.surface(a, math.max(y, 0.2), 0.1)
			local seg = k:block(V(0.17, 0.17, (nextPos - prev).Magnitude + 0.1), Vector3.zero, color, { mat = NEON, shadow = false })
			seg.CFrame = origin * CFrame.lookAt((prev + nextPos) / 2, nextPos)
			table.insert(out, seg)
			prev = nextPos
		end
	end
	return out
end

return EggBuilder
