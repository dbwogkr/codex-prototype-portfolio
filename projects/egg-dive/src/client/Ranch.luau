-- 목장의 펫: 서버가 알려 준 목록을 각자의 화면에서 그리고 움직입니다.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Hatch = require(script.Parent:WaitForChild("Hatch"))
local Props = require(script.Parent:WaitForChild("Props"))
local UI = require(script.Parent:WaitForChild("UI"))

local Ranch = { plots = {} }
local V = Vector3.new
local folder = Instance.new("Folder")
folder.Name = "RanchPets"
folder.Parent = Workspace

local function tagFor(pet, model, height)
	if pet[2] < 4 and pet[3] < 2 and pet[4] < 3 then
		return
	end
	local gui = UI.make("BillboardGui", { Name = "Tag", Size = UDim2.fromOffset(260, 40), StudsOffsetWorldSpace = V(0, height + 1.6, 0), MaxDistance = 90, LightInfluence = 0, Adornee = model.PrimaryPart, Parent = model })
	UI.text({ RichText = true, TextSize = 22, Text = Hatch.richName({ l = pet[1], r = pet[2], v = pet[3], z = pet[4] }), TextColor3 = Config.Rarities[pet[2]].color, Parent = gui }, 3)
end

local function rebuild(entry)
	local json = entry.plot:GetAttribute("Pets")
	local list = if type(json) == "string" and json ~= "" then HttpService:JSONDecode(json) else {}
	local old = entry.pets
	local pets = {}
	for i, pet in list do
		local key = table.concat(pet, "-")
		-- 그대로인 펫은 다시 만들지 않습니다.
		local reuse = nil
		for j, p in old do
			if p.key == key then
				reuse = table.remove(old, j)
				break
			end
		end
		if not reuse then
			local scale = Config.Sizes[pet[4]].scale * 0.85
			local model = PetBuilder.build(pet[1], pet[2], { variant = pet[3], scale = scale })
			tagFor(pet, model, model:GetExtentsSize().Y)
			model.Parent = if entry.hidden then nil else folder
			reuse = { key = key, pet = pet, model = model, scale = scale, pos = nil, angle = math.random() * 6, phase = math.random() * 6, rest = math.random() * 2 }
		end
		reuse.home = V(pet[5], 0, pet[6])
		reuse.pos = reuse.pos or reuse.home
		reuse.target = reuse.target or reuse.home
		pets[i] = reuse
	end
	for _, p in old do
		p.model:Destroy()
	end
	entry.pets = pets
end

-- 보물 제단: 찾은 보물만 받침대 위에 올립니다.
local function showTreasures(entry)
	local found = entry.plot:GetAttribute("Treasures") or ""
	for i in Config.Treasures do
		local have = string.sub(found, i, i) == "1"
		if have and not entry.treasures[i] then
			local model = Props.treasure(i)
			model.Parent = folder
			entry.treasures[i] = model
		elseif not have and entry.treasures[i] then
			entry.treasures[i]:Destroy()
			entry.treasures[i] = nil
		end
		local stand = entry.back:WaitForChild(`Stand{i}`)
		stand.Label.Text.Text = if have then "" else "?"
		if entry.treasures[i] then
			entry.treasures[i]:PivotTo(stand.CFrame * CFrame.new(0, stand.Size.Y / 2 + 0.6, 0))
		end
	end
end

local function watch(plot)
	if Ranch.plots[plot] then
		return
	end
	local entry = { plot = plot, pets = {}, treasures = {}, hidden = false, back = plot:WaitForChild("Back"), base = plot:WaitForChild("Ranch").CFrame, tick = math.random(0, 3) }
	Ranch.plots[plot] = entry
	plot:GetAttributeChangedSignal("Pets"):Connect(function()
		rebuild(entry)
	end)
	rebuild(entry)
	plot:GetAttributeChangedSignal("Treasures"):Connect(function()
		showTreasures(entry)
	end)
	showTreasures(entry)
end

local function move(entry, dt)
	local t = os.clock()
	for _, p in entry.pets do
		if p.rest > 0 then
			p.rest -= dt
			if p.rest <= 0 then
				p.target = p.home + V(math.random(-4, 4), 0, math.random(-3, 3))
			end
		else
			local delta = p.target - p.pos
			local distance = delta.Magnitude
			if distance < 0.4 then
				p.rest = 0.8 + math.random() * 3
			else
				p.pos += delta.Unit * math.min(distance, dt * 4.5)
				local want = math.atan2(-delta.X, -delta.Z)
				local turn = (want - p.angle + math.pi) % (2 * math.pi) - math.pi
				p.angle += turn * math.min(1, dt * 7)
			end
		end
		local moving = p.rest <= 0
		local hop = if moving then math.abs(math.sin(t * 7 + p.phase)) * 0.9 else math.abs(math.sin(t * 2.2 + p.phase)) * 0.12
		p.model:PivotTo(entry.base * CFrame.new(p.pos + V(0, hop * p.scale, 0)) * CFrame.Angles(0, p.angle, if moving then math.sin(t * 7 + p.phase) * 0.07 else 0))
	end
end

-- 플레이어 뒤에 꼬리빛을 붙입니다.
local function trailFor(plot)
	local owner = Players:GetPlayerByUserId(plot:GetAttribute("OwnerId") or 0)
	local root = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local index = plot:GetAttribute("Trail") or 0
	local current = root:FindFirstChild("EggTrail")
	if index == 0 then
		if current then
			current:Destroy()
		end
		return
	end
	if not current then
		local a = UI.make("Attachment", { Name = "TrailTop", Position = V(0, 0.9, 0.4), Parent = root })
		local b = UI.make("Attachment", { Name = "TrailBottom", Position = V(0, -1.6, 0.4), Parent = root })
		current = UI.make("Trail", { Name = "EggTrail", Attachment0 = a, Attachment1 = b, Lifetime = 0.7, LightEmission = 0.6, FaceCamera = true, Transparency = NumberSequence.new(0.15, 1), Parent = root })
	end
	current.Color = ColorSequence.new(Config.Trails[index].a, Config.Trails[index].b)
end

-- 펫 머리 위로 떠오르는 "+$"
local function coinPop(entry)
	local p = entry.pets[math.random(1, math.max(1, #entry.pets))]
	if not p then
		return
	end
	local value = Formulas.petIncome(p.pet[1], p.pet[2], p.pet[3], p.pet[4])
	local gui = UI.make("BillboardGui", { Size = UDim2.fromOffset(160, 40), StudsOffsetWorldSpace = V(0, 4.6 * p.scale, 0), MaxDistance = 80, LightInfluence = 0, Adornee = p.model.PrimaryPart, Parent = p.model })
	local text = UI.text({ Text = `+${Format.short(value)}`, TextColor3 = UI.Green, TextSize = 26, Parent = gui }, 3)
	UI.tween(gui, 1, { StudsOffsetWorldSpace = V(0, 4.6 * p.scale + 3, 0) })
	UI.tween(text, 1, { TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	UI.tween(text.UIStroke, 1, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(1.05, gui.Destroy, gui)
end

function Ranch.start(plots, ownPlot)
	for _, plot in plots:GetChildren() do
		watch(plot)
	end
	plots.ChildAdded:Connect(function(plot)
		task.defer(watch, plot)
	end)
	RunService.PreRender:Connect(function(dt)
		local eye = Workspace.CurrentCamera.CFrame.Position
		for _, entry in Ranch.plots do
			if #entry.pets > 0 then
				local far = (entry.base.Position - eye).Magnitude
				entry.tick += 1
				if far < 90 then
					move(entry, dt)
				elseif far < 320 and entry.tick % 3 == 0 then
					move(entry, dt * 3)
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for plot in Ranch.plots do
				trailFor(plot)
			end
			local mine = Ranch.plots[ownPlot]
			if mine and #mine.pets > 0 then
				coinPop(mine)
			end
		end
	end)
end

-- 내리치는 장면 동안 그 목장의 펫을 잠시 숨깁니다. (카메라와 알 사이를 지나다니지 않게)
function Ranch.hide(plot, on)
	local entry = Ranch.plots[plot]
	if entry then
		entry.hidden = on
		for _, p in entry.pets do
			p.model.Parent = if on then nil else folder
		end
	end
end

-- 목장에 놓인 특정 펫 찾기
function Ranch.find(plot, layer, rarity)
	for _, p in (Ranch.plots[plot] or { pets = {} }).pets do
		if p.pet[1] == layer and p.pet[2] == rarity then
			return p
		end
	end
	return nil
end

function Ranch.firstPet(plot)
	local entry = Ranch.plots[plot]
	return entry and entry.pets[1], entry and entry.base
end

return Ranch
