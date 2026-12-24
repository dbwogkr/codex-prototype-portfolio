--!strict
local Art = require(script.Parent.Art)
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local Specs = require(script.Parent.PetSpecs)

local PetBuilder = {}

local function luminance(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end

local RECOLOR: { [number]: (part: BasePart, index: number, height: number) -> () } = {
	[2] = function(part) -- 황금
		part.Color = Color3.fromRGB(150, 88, 12):Lerp(Color3.fromRGB(255, 232, 130), luminance(part.Color) ^ 0.8)
		part.Reflectance = 0.14
	end,
	[3] = function(part) -- 유리
		part.Color = Color3.fromRGB(70, 150, 215):Lerp(Color3.fromRGB(232, 252, 255), luminance(part.Color))
		part.Transparency = math.max(part.Transparency, 0.2)
		part.Reflectance = 0.22
	end,
	[4] = function(part, _, height) -- 무지개
		local l = luminance(part.Color)
		part.Color = Color3.fromHSV((height * 0.16 + part.Position.X * 0.03) % 1, 0.45 + 0.3 * (1 - l), 1)
		part:SetAttribute("Hue", (height * 0.16) % 1)
	end,
	[5] = function(part, index) -- 그림자
		if part.Material == Enum.Material.Neon or index % 6 == 0 then
			part.Color = Color3.fromRGB(185, 75, 255)
			part.Material = Enum.Material.Neon
		else
			part.Color = Color3.fromRGB(14, 9, 26):Lerp(Color3.fromRGB(86, 48, 140), luminance(part.Color))
		end
	end,
}

export type Look = { variant: number?, scale: number?, silhouette: boolean? }

function PetBuilder.build(layer: number, rarity: number, look: Look?): Model
	local opts: Look = look or {}
	if Art.ready() then
		return Art.model(`p{layer}_{rarity}`, opts) :: Model
	end
	local kit = Kit.new(Config.Pets[layer][rarity], nil, nil, opts.scale)
	Specs[`{layer}-{rarity}`](kit)
	local recolor = RECOLOR[opts.variant or 1]
	for i, part in kit.parts do
		if opts.silhouette then
			part.Color = Color3.new(0, 0, 0)
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0
			part.Reflectance = 0
		elseif recolor and not part:GetAttribute("Keep") then
			recolor(part, i, part.Position.Y / kit.scale)
		end
	end
	return kit:finish()
end

-- 모형의 키. 연출에서 화면에 꽉 차게 맞출 때 씁니다.
function PetBuilder.height(layer: number, rarity: number): number
	return if Art.ready() then Art.height(`p{layer}_{rarity}`) else 4.6
end

function PetBuilder.extent(layer: number, rarity: number): number
	return if Art.ready() then Art.extent(`p{layer}_{rarity}`) else 5
end

function PetBuilder.fullName(layer: number, rarity: number, variant: number, size: number): string
	local words = {}
	for _, w in { Config.Sizes[size].name, Config.Variants[variant].name, Config.Pets[layer][rarity] } do
		if w ~= "" then
			table.insert(words, w)
		end
	end
	return table.concat(words, " ")
end

return PetBuilder
