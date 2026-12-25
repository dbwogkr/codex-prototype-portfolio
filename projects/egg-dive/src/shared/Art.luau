-- 직접 만든 그림과 3D 모형을 꺼내 쓰는 곳.
-- 모형은 서버가 시작할 때 한 번 불러와 ReplicatedStorage.ArtModels 에 두고, 모두가 복제해서 씁니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(script.Parent:WaitForChild("ArtData"))
local Ids = require(script.Parent:WaitForChild("ArtIds"))
local Sprites = require(script.Parent:WaitForChild("ArtSprites"))

local Art = { Ids = Ids }
local BODY, GLOW, INK = 1, 2, 3
local INK_COLOR = Color3.fromRGB(20, 11, 34)

local index = {}
for _, models in Data do
	for name, rec in models do
		index[name] = rec
	end
end

local function asset(id)
	return `rbxassetid://{id}`
end

---------------------------------------------------------------- 그림
Art.hasImages = Ids.sheets[1] ~= 0

-- ImageLabel 에 넣을 속성들. 없는 이름이면 nil
function Art.sprite(name)
	local s = Sprites[name]
	if not s or not Art.hasImages then
		return nil
	end
	return { Image = asset(Ids.sheets[s[1]]), ImageRectOffset = Vector2.new(s[2], s[3]), ImageRectSize = Vector2.new(s[4], s[5]) }, s[4], s[5]
end

function Art.single(name)
	return if Ids.single[name] ~= 0 then asset(Ids.single[name]) else nil
end

function Art.comic(i)
	return asset(Ids.comic[i])
end

-- 클라이언트 전용: 그림을 미리 내려받아 만화 컷이 빈칸으로 나오지 않게 합니다.
function Art.preload(seconds)
	if not Art.hasImages then
		return
	end
	local list = {}
	for _, group in { Ids.comic, Ids.sheets, Ids.single, Ids.palette } do
		for _, id in group do
			table.insert(list, asset(id))
		end
	end
	local finished = false
	task.spawn(function()
		pcall(game:GetService("ContentProvider").PreloadAsync, game:GetService("ContentProvider"), list)
		finished = true
	end)
	local limit = os.clock() + seconds
	while not finished and os.clock() < limit do
		task.wait(0.1)
	end
end

---------------------------------------------------------------- 모형
local store = nil
local function templates()
	if store == nil then
		local folder = ReplicatedStorage:FindFirstChild("ArtModels")
		if folder and folder:GetAttribute("Ready") then
			store = folder
		end
	end
	return store
end

function Art.ready()
	return templates() ~= nil
end

-- 서버 전용: 올려 둔 모형 묶음을 불러옵니다. 하나라도 실패하면 기본 도형을 씁니다.
function Art.load()
	local folder = Instance.new("Folder")
	folder.Name = "ArtModels"
	folder:SetAttribute("Done", false)
	folder.Parent = ReplicatedStorage
	local ok = Ids.palette[1] ~= 0
	local InsertService = game:GetService("InsertService")
	for pack, id in Ids.models do
		if not ok or id == 0 then
			ok = false
			break
		end
		local loaded, model = nil, nil
		for attempt = 1, 3 do
			loaded, model = pcall(InsertService.LoadAsset, InsertService, id)
			if loaded then
				break
			end
			task.wait(attempt)
		end
		if not loaded then
			warn(`모형 묶음 {pack} 을(를) 불러오지 못해 기본 도형을 씁니다:`, model)
			ok = false
			break
		end
		local found = {}
		for _, d in model:GetDescendants() do
			if d:IsA("MeshPart") then
				-- 가져오기 과정에서 이름에 꼬리표가 붙거나 상위 묶음에 이름이 남을 수 있어 둘 다 살핍니다.
				for _, label in { d.Parent.Name, d.Name } do
					found[string.gsub(string.gsub(label, "_Node$", ""), "_mesh$", "")] = d
				end
			end
		end
		for _, rec in Data[pack] do
			for _, p in rec do
				if type(p) == "table" then
					local part = found[p[1]]
					if part then
						part.Anchored = true
						part.CanCollide = false
						part.CanTouch = false
						part.CanQuery = false
						part.Parent = folder
					else
						warn(`모형 {p[1]} 이(가) 묶음에 없습니다`)
						ok = false
					end
				end
			end
		end
		model:Destroy()
	end
	folder:SetAttribute("Ready", ok)
	folder:SetAttribute("Done", true)
	return ok
end

-- 클라이언트 전용: 서버가 모형을 다 불러올 때까지 기다립니다.
function Art.wait(seconds)
	local folder = ReplicatedStorage:WaitForChild("ArtModels", seconds)
	local limit = os.clock() + seconds
	while folder and not folder:GetAttribute("Done") and os.clock() < limit do
		task.wait(0.1)
	end
	if not folder or not folder:GetAttribute("Ready") then
		return false
	end
	-- 조각이 모두 전달되었는지 확인
	local want = 0
	for _, rec in index do
		for _, p in rec do
			if type(p) == "table" then
				want += 1
			end
		end
	end
	while #folder:GetChildren() < want and os.clock() < limit do
		task.wait(0.1)
	end
	return Art.ready()
end

function Art.height(name)
	return index[name].h
end

-- 화면에 꽉 차게 잡을 때 쓰는 크기: 키와 너비 중 큰 쪽
function Art.extent(name)
	local h, w = 0, 0
	for _, p in index[name] do
		if type(p) == "table" then
			h = math.max(h, p[7] + p[4] / 2)
			w = math.max(w, math.abs(p[6]) * 2 + p[3])
		end
	end
	return math.max(h, w * 0.7), h
end

-- 실제 너비와 높이
function Art.box(name)
	local _, h = Art.extent(name)
	local w = 0
	for _, p in index[name] do
		if type(p) == "table" then
			w = math.max(w, p[3])
		end
	end
	return w, h
end

function Art.has(name)
	return index[name] ~= nil
end

local GLOW_VARIANT = {
	[2] = Color3.fromRGB(255, 214, 90), [3] = Color3.fromRGB(190, 240, 255), [4] = Color3.fromRGB(255, 150, 220), [5] = Color3.fromRGB(190, 80, 255),
}

-- o.scale 배율, o.origin 기준 위치, o.variant 변형 번호, o.silhouette 검은 그림자, o.tint 단색으로 칠하기
function Art.model(name, o)
	local rec, folder = index[name], templates()
	if not rec or not folder then
		return nil
	end
	o = o or {}
	local scale, origin, variant = o.scale or 1, o.origin or CFrame.identity, o.variant or 1
	local model = Instance.new("Model")
	model.Name = name
	for _, p in rec do
		if type(p) ~= "table" or (o.silhouette and p[2] == INK) then
			continue
		end
		local part = folder[p[1]]:Clone()
		part.Size = Vector3.new(p[3], p[4], p[5]) * scale
		part.CFrame = origin * CFrame.new(Vector3.new(p[6], p[7], p[8]) * scale)
		part.Material = Enum.Material.SmoothPlastic
		if o.silhouette then
			part.TextureID = ""
			part.Color = Color3.new(0, 0, 0)
		elseif p[2] == BODY then
			part.TextureID = if o.tint then "" else asset(Ids.palette[variant])
			part.Color = o.tint or Color3.new(1, 1, 1)
		elseif p[2] == GLOW then
			part.TextureID = ""
			part.Material = Enum.Material.Neon
			part.Color = GLOW_VARIANT[variant] or Color3.fromRGB(p[9], p[10], p[11])
			part.CastShadow = false
		else
			part.TextureID = ""
			part.Color = INK_COLOR
			part.CastShadow = false
		end
		part.Parent = model
	end
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.CFrame = origin
	root.Parent = model
	model.PrimaryPart = root
	if o.parent then
		model.Parent = o.parent
	end
	return model
end

return Art
