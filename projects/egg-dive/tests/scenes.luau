-- 컷신 점검: 망치 7종, 새 층 돌파, 전설 부화, 거대한 펫, 보물을 강제로 일으켜 재생합니다.
-- 사용: lune run tests/scenes.luau <저장 폴더 또는 -> <난수> lib <장면 번호>
local process = require("@lune/process")
local E = require("./play")
local P = E.play
local shared = E.service("ReplicatedStorage").Shared
local C = E.requireAs("server", shared.Config)
local which = process.args[4]
P.run(1.5)
for _ = 1, 400 do if not P.cutting() then break end for _, d in P.gui.Cinematic:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, "건너뛰기", 1, true) then E.fire(d.Parent, "Activated") end end P.run(0.1) end
P.run(0.5)
local d = E.profile.Data
d.tutorial, d.smashes, d.cash = 8, 5, 1e15
local SCENES = {
	h1 = { hammer = 1, power = 30, marks = { 0.9, 1.25, 1.42, 1.6, 1.8 } },
	h2 = { hammer = 2, power = 90, layer = 1, marks = { 0.9, 1.4, 1.8, 2.05, 2.2 } },
	h3 = { hammer = 3, power = 250, layer = 2, marks = { 0.7, 1.1, 1.4, 1.6, 1.75 } },
	h4 = { hammer = 4, power = 700, layer = 3, marks = { 0.7, 1.1, 1.5, 1.8, 1.95 } },
	h5 = { hammer = 5, power = 2000, layer = 4, marks = { 0.35, 0.8, 1.4, 2.2, 2.45, 2.75, 2.9 } },
	h6 = { hammer = 6, power = 5500, layer = 5, marks = { 0.9, 1.4, 1.9, 2.15, 2.35 } },
	h7 = { hammer = 7, power = 6000, layer = 6, marks = { 1.0, 1.5, 1.9, 2.2, 2.5, 3.6, 4.4, 5.3, 12, 12.6, 13.2 } },
	new4 = { hammer = 1, power = 300, layer = 3, marks = { 3.4, 4.0, 4.5, 5.0, 5.6, 6.2, 7.2, 8.0 } },
	deep7 = { hammer = 7, power = 6000, layer = 7, fast = true, marks = { 4.2, 5.0, 6.0, 7.0, 7.6 } },
	legend = { hammer = 1, power = 6000, layer = 7, rarity = 5, marks = { 11, 13, 14.5, 15.6, 16.6, 17.6, 18.2, 19, 21, 23, 24, 25.5, 28, 32, 33.5 } },
	giant = { hammer = 1, power = 30, layer = 7, size = 5, variant = 4, rarity = 3, marks = { 9.6, 10.2, 11, 11.6, 12.3, 13, 13.8, 14.6, 15.4, 16.2, 17 } },
	treasure = { hammer = 1, power = 30, layer = 7, treasure = true, marks = { 13.6, 14.6, 15.2, 15.8, 16.4 } },
}
local s = assert(SCENES[which], "장면 이름이 필요합니다")
d.hammer, d.hammerOwned, d.power, d.xp, d.bestLayer = s.hammer, math.max(2, s.hammer), s.power, 0, s.layer or 1
d.bestDepth = if s.layer then C.Layers[s.layer].depth * 1.05 + 20 else 40
d.trail, d.trailOwned = 4, 4
d.settings.fast = s.fast == true
C.TreasureChance = if s.treasure then 1 else 0
local F = E.requireAs("server", shared.Formulas) -- 원하는 등급이 나오게 고정
F.rollTier = function(tiers) return if tiers == C.Rarities then s.rarity or 1 elseif tiers == C.Variants then s.variant or 1 else s.size or 1 end
-- 화면 상태를 서버와 맞춥니다.
E.spawnAs("client", E.requireAs("client", P.client.Net).load)
P.run(0.5)
local length = P.smash(0.95, s.marks, which)
P.run(0.5)
P.check(which)
if process.args[1] ~= "-" then require("@lune/fs").writeFile(process.args[1] .. "/list_" .. which .. ".txt", table.concat(P.shots, "\n")) end
print(string.format("%-9s 길이 %.1f초  깊이 %.0f  펫 층%d 희귀%d 변형%d 크기%d  보물 %s", which, length, d.bestDepth, d.pets[#d.pets].l, d.pets[#d.pets].r, d.pets[#d.pets].v, d.pets[#d.pets].z, tostring(next(d.treasures))))
