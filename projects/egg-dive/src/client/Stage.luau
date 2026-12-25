-- 내리치기 무대: 목장 안에서 입구를 등지고 선 플레이어, 알, 도구, 구멍. 카메라는 목장 안쪽에서 마당을 바라봅니다.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Props = require(script.Parent:WaitForChild("Props"))
local Sound = require(script.Parent:WaitForChild("Sound"))

local Lighting = game:GetService("Lighting")
local Ranch = require(script.Parent:WaitForChild("Ranch"))

local Stage = {}
Stage.__index = Stage
local V = Vector3.new
local BEHIND, NEAR, SIDE = 10, 4.4, 0.8 -- 플레이어는 알 뒤쪽 입구 앞에 섰다가(BEHIND) 내려칠 때 알 앞까지(NEAR) 뛰어듭니다. SIDE: 화면에서 살짝 왼쪽
local focus = Instance.new("DepthOfFieldEffect") -- 배경 흐림
focus.Name = "CutFocus"
focus.Enabled = false
focus.Parent = Lighting

function Stage.new(cut, plot)
	local self = setmetatable({ cut = cut, A = (plot:WaitForChild("Altar")).CFrame, joints = {}, plot = plot, hidden = {}, x = SIDE, y = 0, z = BEHIND }, Stage)
	self:hide("Back")
	Ranch.hide(plot, true)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		self.character, self.root, self.home = character, root, root.CFrame
		self.height = math.clamp(humanoid.HipHeight + root.Size.Y / 2, 2, 6)
		root.Anchored = true
		character:PivotTo(self.A * CFrame.new(SIDE, self.height, BEHIND))
		for _, d in character:GetDescendants() do
			if d:IsA("Motor6D") and string.find(d.Name, "Shoulder") then
				local r15 = not string.find(d.Name, " ")
				table.insert(self.joints, { joint = d, base = d.C0, r15 = r15, side = if string.find(d.Name, "Right") then 1 else -1 })
			end
		end
	end
	return self
end

-- 카메라를 가리는 것(보물 담, 입구 간판)을 장면 동안 치워 둡니다.
function Stage:hide(name)
	local model = self.plot:FindFirstChild(name)
	if model then
		table.insert(self.hidden, model)
		model.Parent = nil
	end
end

function Stage:blur(distance, amount)
	focus.Enabled = distance ~= nil
	if distance then
		focus.FocusDistance = distance
		focus.InFocusRadius = 9
		focus.FarIntensity = amount or 0.55
		focus.NearIntensity = 0
	end
end

-- 원작과 같은 구도들. 망원 렌즈로 멀리서 잡아 뒤쪽 마을이 크게 보입니다.
local SHOTS = {
	aim = { V(0, 4.9, -16.7), V(0, 3.2, 12), 35 }, -- 조준: 알은 화면 아래 가운데, 입구와 마을이 뒤에
	hit = { V(0, 5.2, -16.7), V(0, -0.2, 12), 36 }, -- 충돌: 바닥을 내려다봄
	egg = { V(0, 4.9, -16.4), V(0, 2.3, 12), 35 }, -- 알에 금이 갈 때: 화면 가득
}
function Stage:shot(name, seconds)
	local s = SHOTS[name]
	if seconds then
		self.cut:pan(seconds, self:at(s[1].X, s[1].Y, s[1].Z), self:at(s[2].X, s[2].Y, s[2].Z), s[3], Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	else
		self.cut:look(self:at(s[1].X, s[1].Y, s[1].Z), self:at(s[2].X, s[2].Y, s[2].Z), s[3])
	end
end

-- 부화한 펫을 비스듬히 위에서 보는 구도. size 는 펫의 크기
function Stage:reveal(size, seconds)
	-- 아주 큰 펫은 목장 안에서 더 물러날 수 없으니 화각을 넓힙니다.
	local want = math.max(9, size * 2.9)
	local d = math.min(want, 25)
	local fov = math.min(100, math.deg(math.atan(math.tan(math.rad(25)) * want / d)) * 2)
	local turn = math.rad(22)
	local from = self:at(math.sin(turn) * d, 2.2 + d * 0.27, -math.cos(turn) * d)
	local to = self:at(0, 1.1 + size * 0.36, 0)
	-- 펫이 화면 가운데보다 조금 아래에 오도록 시선을 위로 올립니다.
	to += V(0, d * 0.055, 0)
	if seconds then
		self.cut:pan(seconds, from, to, fov)
	else
		self.cut:look(from, to, fov)
	end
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

-- 플레이어 위치: y 높이, near 0 = 입구 앞, 1 = 알 바로 뒤
function Stage:move(y, near)
	self.x, self.y, self.z = SIDE * (1 - near), y, BEHIND + (NEAR - BEHIND) * near
	if self.character then
		self.character:PivotTo(self.A * CFrame.new(self.x, self.height + y, self.z))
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

-- 조준할 때: 도구의 머리가 화면 왼쪽 위로 가게 비스듬히 들고 있습니다. flat: 프라이팬처럼 넓은 면을 화면 쪽으로
function Stage:hold(tool, sway, flat)
	tool:PivotTo(self.A * CFrame.new(-0.2, 2.9, self.z - 1.2) * CFrame.Angles(math.rad(4), 0, math.rad(-41 + (sway or 0))) * CFrame.Angles(0, math.rad(if flat then 0 else 90), 0))
	self:arms(70)
end

-- 손에 든 도구: 각도 0 = 위로 세움, 음수 = 앞으로 내려침
function Stage:grip(tool, degrees)
	tool:PivotTo(self.A * CFrame.new(self.x, self.y + 3.8, self.z - 0.9) * CFrame.Angles(math.rad(degrees), 0, 0))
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
	k:cyl(V(4.6, 0.1, 4.6), V(0, 0.1, 0), Color3.fromRGB(24, 16, 22), { shadow = false })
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
	self:shot("hit")
	cut:flash(Color3.new(1, 1, 1), 0.02, 0.14, 0.4)
	cut.fov -= 4
	cut:wait(0.07) -- 멈칫
	cut.fov += 4
	cut:shake(1.2 + power * 0.35, 0.7)
	local big = power >= 5
	cut:sfx(if big then "x_boom" else "x_bang", if big then "콰과광!!" else "쾅!!", { x = 0.24, y = 0.3, h = if big then 190 else 170, rot = -9, time = 0.5 })
	cut:lines(0.35)
	self:crater(color)
	local at = self:at(0, 0.6, 0)
	cut:ring(at, color, 8 + power * 2, 0.55)
	cut:ring(at + V(0, 0.4, 0), Color3.new(1, 1, 1), 5 + power * 1.4, 0.4)
	cut:burst(at, { count = 18 + power * 3, colors = { Color3.fromRGB(150, 112, 78), Color3.fromRGB(126, 206, 96), color }, size = 0.8, speed = 18 + power * 2, up = 30 + power * 2 })
	if self.eggModel then
		local egg = self.eggModel
		cut:anim(0.12, function(t)
			egg:PivotTo(self.A * CFrame.new(0, -7 * t, 0))
		end)
		egg:Destroy()
		self.eggModel = nil
	end
	cut:wait(if power >= 5 then 0.5 else 0.2)
end

function Stage:restore()
	self:blur(nil)
	for _, model in self.hidden do
		if self.plot.Parent then
			model.Parent = self.plot
		end
	end
	self.hidden = {}
	Ranch.hide(self.plot, false)
	for _, j in self.joints do
		if j.joint.Parent then
			j.joint.C0 = j.base
		end
	end
	if self.root and self.root.Parent then
		self.character:PivotTo(self.A * CFrame.new(SIDE, self.height + 0.2, BEHIND))
		self.root.Anchored = false
	end
end

return Stage
