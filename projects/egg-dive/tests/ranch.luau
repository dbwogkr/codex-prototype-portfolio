-- 한 층의 펫 5종을 목장에 놓고 찍습니다. 사용: lune run tests/ranch.luau <저장 폴더> 5 lib <층>
local process = require("@lune/process")
local E = require("./play")
local rbx = require("@lune/roblox")
local P, V = E.play, rbx.Vector3.new
local layer = tonumber(process.args[4]) or 1
P.run(2)
for _, d in P.gui.Cinematic:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, "건너뛰기", 1, true) then E.fire(d.Parent, "Activated") end end
P.run(1.5)
local d = E.profile.Data
d.tutorial, d.smashes, d.cash, d.slots, d.bestLayer = 8, 5, 5e6, 8, 7
for r = 1, 5 do
	d.pets[r] = { id = r, l = layer, r = r, v = 1, z = 1, at = { x = (3 - r) * 5, z = if r % 2 == 0 then 5 else 1 } }
	for l = 1, 7 do d.seen[`{l}_{r}`] = true end
end
d.nextId = 20
E.spawnAs("client", function() E.requireAs("client", P.client.Net).call("best") end)
P.run(1)
local plot = E.requireAs("client", P.client.Smash).plot()
local at = plot.Ranch.Position
P.goto_(V(at.X + 60, 3, at.Z - 60)) P.run(0.3)
E.service("Workspace").CurrentCamera.CFrame = rbx.CFrame.lookAt(at + V(-3, 8.5, -7), at + V(-1, 1.8, 13))
E.service("Workspace").CurrentCamera.FieldOfView = 62
P.shot(`ranch{layer}`, { noGui = true, free = true })
E.fire(P.gui.Hud:FindFirstChild("bag", true), "Activated") P.run(0.6) P.shot(`bag{layer}`)
P.check("목장") print(`목장 {layer}층 펫 {P.state().placedCount}마리`)
