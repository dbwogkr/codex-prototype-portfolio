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

-- 화면에 "N분의 1"로 보여 줄 기본 확률
function Formulas.oddsOf(rarity: number, variant: number, size: number): number
	return 1 / (Config.Rarities[rarity].chance * Config.Variants[variant].chance * Config.Sizes[size].chance)
end

-- 가장 희귀한 것부터 차례로 뽑습니다. power < 1 이면 행운의 영향이 약해집니다.
function Formulas.rollTier(tiers: { any }, luck: number, power: number, rng: () -> number): number
	local scaled = math.max(luck, 1) ^ power
	for i = #tiers, 2, -1 do
		if rng() < math.min(tiers[i].chance * scaled, 0.6) then
			return i
		end
	end
	return 1
end

function Formulas.rollDice(count: number, rng: () -> number): ({ number }, number)
	local faces, sum = {}, 0
	for i = 1, count do
		faces[i] = math.clamp(math.floor(rng() * 6) + 1, 1, 6)
		sum += faces[i]
	end
	return faces, sum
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
