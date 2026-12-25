-- 펫 들기와 놓기. 누가 어떤 펫을 들고 있는지는 서버가 알려 주고, 모두의 화면에서 머리 위에 그립니다.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Cinematic = require(script.Parent:WaitForChild("Cinematic"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))

local Carry = { onFull = nil }
local plots = {} -- 목장 → 들고 있는 모형
local ownPlot = nil

local function arms(character, up)
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and string.find(d.Name, "Shoulder") then
			local base = d:GetAttribute("CarryBase")
			if up and not base then
				d:SetAttribute("CarryBase", d.C0)
				d.C0 *= if string.find(d.Name, " ") then CFrame.Angles(0, 0, math.rad(if string.find(d.Name, "Right") then 165 else -165)) else CFrame.Angles(math.rad(165), 0, 0)
			elseif base and not up then
				d.C0 = base
				d:SetAttribute("CarryBase", nil)
			end
		end
	end
end

local function drop(entry)
	if entry.model then
		entry.model:Destroy()
		entry.model = nil
	end
	if entry.character and entry.character.Parent then
		arms(entry.character, false)
	end
	entry.character = nil
end

local function watch(plot)
	local entry = { plot = plot, model = nil, character = nil }
	table.insert(plots, entry)
	local function rebuild()
		drop(entry)
		local json = plot:GetAttribute("Held")
		if type(json) == "string" then
			local pet = HttpService:JSONDecode(json)
			-- 큰 펫도 화면을 다 가리지 않게 들고 있는 동안은 크기를 제한합니다.
			local scale = math.min(({ 1, 1.35, 1.8, 2.6, 4 })[pet[4]], 1.8) * 0.8
			entry.model = PetBuilder.build(pet[1], pet[2], { variant = pet[3], scale = scale })
			entry.model.Name = "Held"
			entry.model.Parent = Workspace
		end
	end
	plot:GetAttributeChangedSignal("Held"):Connect(rebuild)
	rebuild()
end

function Carry.start(folder, plot)
	ownPlot = plot
	for _, p in folder:GetChildren() do
		watch(p)
	end
	folder.ChildAdded:Connect(function(p)
		task.defer(watch, p)
	end)
	RunService.PreRender:Connect(function()
		for _, entry in plots do
			if entry.model then
				local owner = Players:GetPlayerByUserId(entry.plot:GetAttribute("OwnerId") or 0)
				local character = owner and owner.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local hidden = not root or (entry.plot == ownPlot and Cinematic.active ~= nil)
				if hidden then
					entry.model.Parent = nil
					if entry.character then
						arms(entry.character, false)
						entry.character = nil
					end
				else
					entry.model.Parent = Workspace
					if entry.character ~= character then
						entry.character = character
						arms(character, true)
					end
					entry.model:PivotTo(root.CFrame * CFrame.new(0, 3.1 + math.sin(os.clock() * 6) * 0.12, 0) * CFrame.Angles(0, 0, math.sin(os.clock() * 6) * 0.05))
				end
			end
		end
	end)
end

function Carry.holding()
	return Net.state.held ~= nil
end

-- 내 목장과의 거리: 앞마당까지 가까운 것으로 봅니다.
function Carry.near()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - ownPlot.Ranch.Position).Magnitude < 50
end

function Carry.take(id)
	return Net.call("hold", id)
end

-- 들고 있는 펫을 지금 서 있는 자리(울타리 밖이면 가장 가까운 안쪽)에 놓습니다.
function Carry.place(swap)
	local root = Players.LocalPlayer.Character.HumanoidRootPart
	local p = ownPlot.Ranch.CFrame:PointToObjectSpace(root.Position + root.CFrame.LookVector * 4)
	local ok, problem = Net.call("place", { x = p.X, z = p.Z, swap = swap })
	if ok then
		Sound.play("win", 1.2)
		Sound.play("coin")
	elseif problem == "full" and Carry.onFull then
		Carry.onFull()
		return false
	end
	return ok, problem
end

return Carry
