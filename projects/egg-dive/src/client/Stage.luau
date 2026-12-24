-- 내리치기 무대: 목장 안 원판 위의 플레이어, 알, 도구, 구멍
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Props = require(script.Parent:WaitForChild("Props"))
local Sound = require(script.Parent:WaitForChild("Sound"))

local Stage = {}
Stage.__index = Stage
local V = Vector3.new

function Stage.new(cut, plot)
	local self = setmetatable({ cut = cut, A = (plot:WaitForChild("Altar")).CFrame, joints = {} }, Stage)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		self.character, self.root, self.home = character, root, root.CFrame
		self.height = math.clamp(humanoid.HipHeight + root.Size.Y / 2, 2, 6)
		root.Anchored = true
		character:PivotTo(self.A * CFrame.new(0, self.height, 4.6))
		for _, d in character:GetDescendants() do
			if d:IsA("Motor6D") and string.find(d.Name, "Shoulder") then
				local r15 = not string.find(d.Name, " ")
				table.insert(self.joints, { joint = d, base = d.C0, r15 = r15, side = if string.find(d.Name, "Right") then 1 else -1 })
			end
		end
	end
	return self
end

function Stage:at(x, y, z)
	return (self.A * CFrame.new(x, y, z)).Position
end

function Stage:arms(degrees)
	local a = math.rad(degrees)
	for _, j in self.joints do
		j.joint.C0 = j.base * (if j.r15 then CFrame.Angles(a, 0, 0) else CFrame.Angles(0, 0, a * j.side))
	end
end

function Stage:lift(y)
	if self.character then
		self.character:PivotTo(self.A * CFrame.new(0, self.height + y, 4.6))
	end
end

function Stage:egg(layer, scale, face)
	if self.eggModel then
		self.eggModel:Destroy()
	end
	local egg = EggBuilder.build(layer, scale or 0.8, face)
	egg:PivotTo(self.A)
	egg.Parent = self.cut.folder
	self.eggModel = egg
	return egg
end

function Stage:tool(index, scale)
	local tool = Props.tool(index, scale)
	tool.Parent = self.cut.folder
	return tool
end

-- 손에 든 도구: 각도 0 = 위로 세움, 음수 = 앞으로 내려침
function Stage:grip(tool, degrees, lift)
	tool:PivotTo(self.A * CFrame.new(0, 3.6 + (lift or 0), 3.5) * CFrame.Angles(math.rad(degrees), 0, 0))
	self:arms(math.clamp(150 + degrees * 0.75, 30, 175))
end

-- 하늘에서 떨어지는 것의 그림자
function Stage:shadow(radius)
	local k = self.cut:kit("Shadow", self.A)
	local disc = k:cyl(V(1, 0.06, 1), V(0, 0.08, 0), Color3.new(0, 0, 0), { trans = 0.5, shadow = false })
	return function(t)
		disc.Size = V(0.06, radius * 2 * t + 0.1, radius * 2 * t + 0.1)
		disc.Transparency = 0.85 - 0.5 * t
	end
end

function Stage:crater(color)
	local k = self.cut:kit("Crater", self.A)
	k:cyl(V(5.4, 0.1, 5.4), V(0, 0.1, 0), Color3.fromRGB(24, 16, 22), { shadow = false })
	for i = 0, 13 do
		local a = math.rad(i * 360 / 14)
		k:block(V(1.3, 0.7, 0.9), V(math.cos(a) * 2.8, 0.1, math.sin(a) * 2.8), Color3.fromRGB(150, 112, 78), { rot = V(math.random(-25, 25), -math.deg(a), math.random(10, 40)) })
		if i % 2 == 0 then
			k:block(V(4 + i % 3 * 1.6, 0.08, 0.28), V(math.cos(a) * 5.4, 0.12, math.sin(a) * 5.4), color, { rot = V(0, -math.deg(a) + 8, 0), mat = Enum.Material.Neon, shadow = false })
		end
	end
end

-- 충돌 순간: 멈칫 → 폭발 → 알이 땅속으로
function Stage:impact(power, color)
	local cut = self.cut
	Sound.play("hit", 1 - power * 0.05)
	Sound.play("boom", 1.1 - power * 0.05)
	cut:flash(Color3.new(1, 1, 1), 0.02, 0.28, 0.85)
	cut.fov -= 9
	cut:wait(0.07) -- 멈칫
	cut.fov += 9
	cut:shake(1.2 + power * 0.35, 0.7)
	local big = power >= 5
	cut:sfx(if big then "x_boom" else "x_bang", if big then "콰과광!!" else "쾅!!", { x = 0.5, y = 0.33, h = if big then 290 else 250, rot = -7, time = 0.5 })
	cut:lines(0.35)
	self:crater(color)
	local at = self:at(0, 0.6, 0)
	cut:ring(at, color, 14 + power * 3, 0.55)
	cut:ring(at + V(0, 0.4, 0), Color3.new(1, 1, 1), 9 + power * 2, 0.4)
	cut:burst(at, { count = 18 + power * 3, colors = { Color3.fromRGB(150, 112, 78), Color3.fromRGB(126, 206, 96), color }, size = 1.3, speed = 22 + power * 2, up = 30 + power * 2 })
	if self.eggModel then
		local egg = self.eggModel
		cut:anim(0.12, function(t)
			egg:PivotTo(self.A * CFrame.new(0, -7 * t, 0))
		end)
		egg:Destroy()
		self.eggModel = nil
	end
	cut:wait(0.3)
end

function Stage:restore()
	for _, j in self.joints do
		if j.joint.Parent then
			j.joint.C0 = j.base
		end
	end
	if self.root and self.root.Parent then
		self.character:PivotTo(self.A * CFrame.new(0, self.height + 0.2, 4.6))
		self.root.Anchored = false
	end
end

return Stage
