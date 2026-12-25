--!strict
-- 서버와 클라이언트가 함께 쓰는 계산식. 부수 효과가 없습니다.
local Config = require(script.Parent.Config)

local Formulas = {}

export type Boosts = { cash: number, xp: number, luck: number, cooldown: number, depth: number, slots: number }

-- 게이지 위치: 0(바닥)에서 1(꼭대기)까지 일정한 속도로 왕복합니다.
function Formulas.gaugePos(elapsed: number, period: number): number
	local phase = (elapsed % period) / period
	return if phase < 0.5 then phase * 2 else 2 - phase * 2
end

function Formulas.gradeIndex(pos: number): number
	local best = 1
	for i, grade in Config.Grades do
		if pos >= grade.from then
			best = i
		end
	end
	return best
end

function Formulas.xpForLevel(level: number): number
	return math.floor(18 * level ^ 1.38 + 12)
end

function Formulas.depth(power: number, gradeMult: number, depthBoost: number): number
	return math.min(4 * power * gradeMult * (1 + depthBoost), Config.BottomDepth)
end

function Formulas.layerAt(depth: number): number
	local best = 1
	for i, layer in Config.Layers do
		if depth >= layer.depth then
			best = i
		end
	end
	return best
end

-- 알의 위치 표시용: 층 번호 + 층 안에서의 진행도(0~1)
function Formulas.layerProgress(depth: number): number
	local i = Formulas.layerAt(depth)
	local from = Config.Layers[i].depth
	local to = if Config.Layers[i + 1] then Config.Layers[i + 1].depth else Config.BottomDepth
	return i + math.clamp((depth - from) / (to - from), 0, 0.999)
end

function Formulas.boosts(treasures: { [string]: boolean }, discovered: number): Boosts
	local b = { cash = 0, xp = 0, luck = 0, cooldown = 0, depth = 0, slots = 0 }
	for i, t in Config.Treasures do
		if treasures[tostring(i)] then
			if t.kind == "all" then
				b.cash += t.amount
				b.xp += t.amount
				b.luck += t.amount
			else
				(b :: any)[t.kind] += t.amount
			end
		end
	end
	b.cash += discovered * Config.IndexBonus
	return b
end

function Formulas.petIncome(layer: number, rarity: number, variant: number, size: number): number
	return Config.LayerIncome[layer] * Config.Rarities[rarity].income * Config.Variants[variant].income * Config.Sizes[size].income
end

-- 화면에 "N분의 1"로 보여 줄, 행운 1배일 때의 확률
function Formulas.oddsOf(layer: number, rarity: number, variant: number, size: number): number
	local deep = Config.LayerOdds[layer]
	return 1 / (Config.Rarities[rarity].chance * Config.Variants[variant].chance * Config.Sizes[size].chance)
		* (if rarity > 1 then deep else 1) * (if variant > 1 then deep ^ 0.5 else 1) * (if size > 1 then deep ^ 0.5 else 1)
end

-- 펫 한 마리를 뽑습니다. variantBoost 는 날씨 효과입니다.
function Formulas.rollPet(layer: number, luck: number, variantBoost: number, rng: () -> number): (number, number, number)
	local real = luck / Config.LayerOdds[layer]
	return Formulas.rollTier(Config.Rarities, real, 1, rng), Formulas.rollTier(Config.Variants, real * variantBoost ^ 2, 0.5, rng), Formulas.rollTier(Config.Sizes, real, 0.5, rng)
end

-- 가장 희귀한 것부터 차례로 뽑습니다. power < 1 이면 행운의 영향이 약해집니다.
function Formulas.rollTier(tiers: { any }, luck: number, power: number, rng: () -> number): number
	local scaled = luck ^ power
	for i = #tiers, 2, -1 do
		if rng() < math.min(tiers[i].chance * scaled, 0.6) then
			return i
		end
	end
	return 1
end

-- 주사위를 모두 굴려 눈을 곱합니다.
function Formulas.rollDice(dice: { string }, rng: () -> number): ({ number }, number)
	local faces, total = {}, 1
	for i, kind in dice do
		local list = (Config.Dice :: any)[kind].faces
		faces[i] = list[math.clamp(math.floor(rng() * #list) + 1, 1, #list)]
		total *= faces[i]
	end
	return faces, total
end

function Formulas.diceAverage(dice: { string }): number
	local total = 1
	for _, kind in dice do
		local list, sum = (Config.Dice :: any)[kind].faces, 0
		for _, n in list do
			sum += n
		end
		total *= sum / #list
	end
	return total
end

function Formulas.luckText(dice: { string }): string
	local average = Formulas.diceAverage(dice)
	return if average < 1000 then string.format("%.1f", average) else string.format("%.1fK", average / 1000)
end

function Formulas.slotCost(owned: number): number
	return math.floor(100 * 5.5 ^ (owned - Config.BaseSlots))
end

function Formulas.sellValue(income: number): number
	return math.max(1, math.floor(income * Config.SellSeconds))
end

function Formulas.speciesKey(layer: number, rarity: number): string
	return `{layer}-{rarity}`
end

return Formulas
