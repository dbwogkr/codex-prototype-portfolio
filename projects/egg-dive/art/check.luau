-- 로블록스 서버에서 실행하는 검사: 모형 묶음의 이름, 크기, 방향이 우리가 만든 자료와 같은지 확인합니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local AssetService = game:GetService("AssetService")
local shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Ids, Data = require(shared.ArtIds), require(shared.ArtData)
local report = {}
for pack, id in Ids.models do
	local ok, model = pcall(InsertService.LoadAsset, InsertService, id)
	if not ok then
		report[pack] = { error = tostring(model) }
		continue
	end
	local found, sample, count = {}, {}, 0
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			count += 1
			for _, label in { d.Parent.Name, d.Name } do
				found[string.gsub(string.gsub(label, "_Node$", ""), "_mesh$", "")] = d
			end
			if #sample < 3 then
				table.insert(sample, d:GetFullName())
			end
		end
	end
	local missing, ratios = {}, {}
	for _, rec in Data[pack] do
		for _, p in rec do
			if type(p) == "table" then
				local part = found[p[1]]
				if part then
					table.insert(ratios, { p[1], part.Size.X / p[3], part.Size.Y / p[4], part.Size.Z / p[5] })
				else
					table.insert(missing, p[1])
				end
			end
		end
	end
	table.sort(ratios, function(a, b) return math.max(a[2], a[3], a[4]) / math.min(a[2], a[3], a[4]) > math.max(b[2], b[3], b[4]) / math.min(b[2], b[3], b[4]) end)
	report[pack] = { count = count, sample = sample, missing = missing, worst = { ratios[1], ratios[2] } }
	-- 방향: 도구 1번(망치)은 위쪽이 무겁고, 펫은 앞(-Z)에 얼굴이 있습니다. 꼭짓점의 치우침으로 확인합니다.
	local probe = found[if pack == "Pets" then "p7_5" elseif pack == "Props" then "tool6" elseif pack == "Eggs" then "egg_moss_sleep" else "boss_yell"]
	if probe then
		local good, mesh = pcall(AssetService.CreateEditableMeshAsync, AssetService, Content.fromUri(probe.MeshId))
		if good and mesh then
			local sum, n, size = Vector3.zero, 0, mesh:GetSize()
			for _, v in mesh:GetVertices() do
				sum += mesh:GetPosition(v)
				n += 1
			end
			report[pack].lean = tostring(sum / n / size)
		else
			report[pack].lean = tostring(mesh)
		end
	end
end
return report
