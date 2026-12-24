-- 펫 35종과 알 8종을 한 장에 늘어놓아 모양을 확인합니다.
local E = require("./engine")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local shared = E.addFolder("src/shared", E.service("ReplicatedStorage"), "Shared")
local Pet = E.requireAs("client", shared.PetBuilder)
local Egg = E.requireAs("client", shared.EggBuilder)
local ws = E.service("Workspace")
local mode = process.args[1] or "pets"
local count = 0
if mode == "pets" then
	for l = 1, 7 do for r = 1, 5 do
		local m = Pet.build(l, r)
		m:PivotTo(rbx.CFrame.new((r - 3) * 9, -(l - 4) * 8.4, 0) * rbx.CFrame.Angles(0, math.rad(180 - 24), 0))
		m.Parent = ws count += #m:GetDescendants()
	end end
else
	for l = 0, 7 do local m = Egg.build(l) m:PivotTo(rbx.CFrame.new((l - 3.5) * 7.5, 10, 0) * rbx.CFrame.Angles(0, math.rad(180), 0)) m.Parent = ws
		if l > 0 then Egg.cracks(m, m:GetPivot(), rbx.Color3.fromRGB(255, 250, 200)) end end
	for i, pr in { { 1, 3 }, { 3, 4 }, { 5, 5 }, { 7, 5 } } do for v = 2, 5 do
		local m = Pet.build(pr[1], pr[2], { variant = v }) m:PivotTo(rbx.CFrame.new((v - 2) * 7.5 + (if i % 2 == 0 then 3.5 else -26), if i <= 2 then 0 else -9, 0) * rbx.CFrame.Angles(0, math.rad(156), 0)) m.Parent = ws end end
end
local cam = ws.CurrentCamera
cam.CFrame = rbx.CFrame.new(0, 2, 118) cam.FieldOfView = 30
if mode ~= "pets" then cam.CFrame = rbx.CFrame.new(0, 3, 62) cam.FieldOfView = 34 end
print("인스턴스 수", count, "오류", #E.errors)
E.snapshot(process.args[2], { noGui = true })
