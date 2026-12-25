-- 날씨: 남은 시간 표시와, 내 화면 주변에만 내리는 알·황금·별똥별
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Kit = require(Shared:WaitForChild("Kit"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Weather = {}
local V = Vector3.new
local net = ReplicatedStorage:WaitForChild("Net")
local tint = UI.make("ColorCorrectionEffect", { Name = "WeatherTint", Parent = Lighting })
local kit, drops, current = nil, {}, 0
local EGGS = { Color3.fromRGB(255, 243, 220), Color3.fromRGB(200, 238, 255), Color3.fromRGB(255, 205, 220), Color3.fromRGB(255, 236, 170) }

local function clear()
	if kit then
		kit.model:Destroy()
		kit = nil
	end
	drops = {}
	UI.tween(tint, 1, { TintColor = Color3.new(1, 1, 1), Brightness = 0 })
end

local function begin(index)
	local w = Config.Weathers[index]
	kit = Kit.new("Weather", Workspace)
	for i = 1, 90 do
		local p = if index == 1 then kit:ball(V(1.3, 1.7, 1.3), V(0, -50, 0), EGGS[i % 4 + 1], { shadow = false })
			elseif index == 2 then kit:cyl(V(1.5, 0.3, 1.5), V(0, -50, 0), w.color, { mat = Enum.Material.Neon, shadow = false })
			else kit:block(V(0.4, 7, 0.4), V(0, -50, 0), w.color:Lerp(Color3.new(1, 1, 1), 0.4), { mat = Enum.Material.Neon, trans = 0.2, shadow = false })
		drops[i] = { p = p, x = (math.random() - 0.5) * 80, z = (math.random() - 0.5) * 80, o = math.random() * 40, s = 14 + math.random() * 14 }
	end
	UI.tween(tint, 1, { TintColor = Color3.new(1, 1, 1):Lerp(w.color, 0.16), Brightness = if index == 3 then -0.07 else 0 })
	if not Cinematic.active then
		Hud.shout(`w_{index}`, `{w.name}!!`)
		Hud.toast(`1분 동안 {w.desc}!`, UI.Purple)
		Sound.play("horn")
	end
end

function Weather.start()
	RunService.PreRender:Connect(function()
		local index = net:GetAttribute("Weather") or 0
		if index ~= current then
			current = index
			clear()
			if index > 0 then
				begin(index)
			end
		end
		if not kit then
			return
		end
		if Cinematic.active then
			kit.model.Parent = nil
			return
		end
		kit.model.Parent = Workspace
		local eye = Workspace.CurrentCamera.CFrame.Position
		local t = os.clock()
		for i, d in drops do
			local y = 34 - (t * d.s + d.o) % 40
			local slide = if current == 1 then 0 else (34 - y) * 0.45
			-- 카메라를 따라다니되, 칸 단위로 움직여 빗줄기가 끌려다니지 않게 합니다.
			local x = (d.x - eye.X + 40) % 80 - 40 + eye.X
			local z = (d.z - eye.Z + 40) % 80 - 40 + eye.Z
			d.p.CFrame = CFrame.new(x + slide, y, z) * (if current == 3 then CFrame.Angles(0, 0, math.rad(24)) else CFrame.Angles(t * 2 + i, i, t * 1.4))
		end
	end)
	task.spawn(function()
		while true do
			local left = (net:GetAttribute("WeatherAt") or 0) - Workspace:GetServerTimeNow()
			local index = net:GetAttribute("Weather") or 0
			if index > 0 then
				Hud.weather(Config.Weathers[index].name, index, left, true)
			else
				Hud.weather("다음 날씨", 1, left, false)
			end
			task.wait(0.5)
		end
	end)
end

return Weather
