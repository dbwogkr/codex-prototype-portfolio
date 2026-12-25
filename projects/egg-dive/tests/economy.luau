-- 성장 속도 시뮬레이션: 평범한 실력의 플레이어가 쉬지 않고 진행할 때 각 층에 언제 도달하는지 봅니다.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local function load(name, env)
	env.Color3 = roblox.Color3
	return luau.load(fs.readFile(`src/shared/{name}.luau`), { debugName = name, environment = env })()
end
local Config = load("Config", {})
local Formulas = load("Formulas", { script = { Parent = { Config = Config } }, require = function(x) return x end })
local seeds = 6
local reach = {}
local final = {}
local rare, hammers = {}, {}
for seed = 1, seeds do
	local r = Random and Random.new(seed)
	math.randomseed(seed * 77)
	local rng = math.random
	local t, cash, power, xp, best = 0, 0, 1, 0, 0
	local anvil, trail, hammer, slots = 1, 0, 1, Config.BaseSlots
	local pets, seen, nseen, treasures, tries = {}, {}, 0, {}, {}
	local smashes = 0
	local function rate(b)
		table.sort(pets, function(a, c) return a > c end)
		local s = 0
		for i = 1, math.min(#pets, slots + b.slots) do s += pets[i] end
		while #pets > 40 do table.remove(pets) end
		return s * (1 + b.cash)
	end
	while t < 12 * 3600 do
		local b = Formulas.boosts(treasures, nseen)
		-- 한 번 내리치기: 연출 포함 약 14초
		local g = rng()
		local grade = if g < 0.05 then 1 elseif g < 0.25 then 2 elseif g < 0.65 then 3 elseif g < 0.95 then 4 else 5
		local depth = Formulas.depth(power, Config.Grades[grade].mult, b.depth)
		local layer = Formulas.layerAt(depth)
		local _, product = Formulas.rollDice(Config.Hammers[hammer].dice, rng)
		-- 날씨: 다섯 번에 한 번꼴로 셋 중 하나가 켜져 있음
		local w = if rng() < Config.WeatherLength / (Config.WeatherLength + Config.WeatherGap) then Config.Weathers[math.floor(rng() * 3) + 1].kind else ""
		local luck = product * (1 + b.luck) * (if w == "luck" then 2 else 1)
		local ra, va, si = Formulas.rollPet(layer, luck, if w == "variant" then 3 else 1, rng)
		if ra > 1 then rare[layer] = rare[layer] or { 0, 0, 0, 0, 0 } end
		if rare[layer] then rare[layer][ra] += 1 end hammers[layer] = hammers[layer] or {} table.insert(hammers[layer], hammer)
		table.insert(pets, Formulas.petIncome(layer, ra, va, si))
		local key = Formulas.speciesKey(layer, ra)
		if not seen[key] then seen[key] = true; nseen += 1 end
		for i = 1, layer do
			if not treasures[tostring(i)] then
				tries[i] = (tries[i] or 0) + 1
				if rng() < Config.TreasureChance or tries[i] >= Config.TreasurePity then treasures[tostring(i)] = true end
				break
			end
		end
		smashes += 1
		t += 14
		local income = rate(b)
		income *= 1 + Config.WeatherLength / (Config.WeatherLength + Config.WeatherGap) / 3
		cash += income * 14
		-- 훈련 20초
		local gain = Config.Anvils[anvil].xp * (if trail > 0 then Config.Trails[trail].mult else 1) * (1 + b.xp)
		xp += gain * 20 * 2.5
		t += 20
		cash += income * 20
		while xp >= Formulas.xpForLevel(power) do xp -= Formulas.xpForLevel(power); power += 1 end
		-- 살 수 있는 가장 싼 것부터 구매
		for _ = 1, 6 do
			local c = {}
			if Config.Anvils[anvil + 1] then table.insert(c, { Config.Anvils[anvil + 1].cost, function() anvil += 1 end }) end
			if Config.Trails[trail + 1] then table.insert(c, { Config.Trails[trail + 1].cost, function() trail += 1 end }) end
			if Config.Hammers[hammer + 1] then table.insert(c, { Config.Hammers[hammer + 1].cost, function() hammer += 1 end }) end
			if slots < Config.MaxSlots then table.insert(c, { Formulas.slotCost(slots), function() slots += 1 end }) end
			table.sort(c, function(a, d) return a[1] < d[1] end)
			if c[1] and cash >= c[1][1] then cash -= c[1][1]; c[1][2]() else break end
		end
		for i = best + 1, layer do reach[i] = reach[i] or {}; table.insert(reach[i], t / 60) end
		best = math.max(best, layer)
		for _, mark in { 10, 30, 60, 180, 360, 720 } do
			if t / 60 >= mark and (t - 34) / 60 < mark and seed == 1 then
				print(string.format("%4d분 | 힘 %-6d 층 %d | 모루 %d 트레일 %d 망치 %d 자리 %d | 초당 $%.3g | 도감 %d | 보물 %d", mark, power, best, anvil, trail, hammer, slots, income, nseen, (function() local n = 0 for _ in treasures do n += 1 end return n end)()))
			end
		end
	end
	final[seed] = { power, best, anvil, trail, hammer, nseen }
end
if process.env.DETAIL then for l, c in rare do local n = 0 for _, x in c do n += x end table.sort(hammers[l]) print(`층 {l}: 판 {n}  고급 1/{math.floor(n / math.max(1, c[2]) * 10) / 10} 희귀 1/{math.floor(n / math.max(1, c[3]) * 10) / 10} 영웅 1/{math.floor(n / math.max(1, c[4]))} 전설 1/{math.floor(n / math.max(1, c[5]))}  망치 중앙 {hammers[l][math.ceil(#hammers[l] / 2)]}`) end end
for i, list in reach do
	table.sort(list)
	print(string.format("층 %d (%s): 중앙값 %.0f분 (%.0f~%.0f), %d/%d회 도달", i, Config.Layers[i].name, list[math.ceil(#list / 2)], list[1], list[#list], #list, seeds))
end
