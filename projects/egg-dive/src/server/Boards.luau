-- 전체 순위표. 회원 번호와 점수(정수)만 로블록스 저장소에 두고, 상위 10명을 마을 순위표에 보여 줍니다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))

local Boards = {}
local stores, names = {}, {}
local written = {} -- 바뀐 점수만 저장하기 위한 기억

for i, board in Config.Boards do
	local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Config.BoardStore .. board.key)
	if ok then
		stores[i] = store
	else
		warn("순위표 저장소를 열지 못했습니다:", store)
	end
end

local function nameOf(id)
	if not names[id] then
		local player = Players:GetPlayerByUserId(id)
		if player then
			names[id] = player.Name
		else
			local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
			if not ok then
				return "알 수 없음"
			end
			names[id] = name
		end
	end
	return names[id]
end

function Boards.show(i, value)
	return if Config.Boards[i].unit == "m" then `{Format.comma(value)} m` elseif Config.Boards[i].unit == "$" then `${Format.short(value)}/초` else `×{Format.short(value)}`
end

-- scores: { 깊이, 초당 돈, 행운 }
function Boards.save(userId, scores)
	for i, value in scores do
		local key = `{userId}:{i}`
		local whole = math.floor(math.clamp(value, 0, 9e15))
		if stores[i] and whole > (written[key] or 0) then
			local ok = pcall(stores[i].UpdateAsync, stores[i], tostring(userId), function(old)
				return if old and old >= whole then nil else whole
			end)
			if ok then
				written[key] = whole
			end
		end
	end
end

function Boards.forget(userId)
	for i in Config.Boards do
		written[`{userId}:{i}`] = nil
	end
end

function Boards.refresh(map)
	for i in Config.Boards do
		local face = map:FindFirstChild(`Board{i}`)
		if not face then
			continue
		end
		local ok, page = pcall(function()
			return stores[i]:GetSortedAsync(false, 10):GetCurrentPage()
		end)
		local left, right = {}, {}
		if ok then
			for place, row in page do
				table.insert(left, `{place}. {nameOf(tonumber(row.key))}`)
				table.insert(right, Boards.show(i, row.value))
			end
		end
		face.Label.Names.Text = if not ok then "게시한 뒤 순위가 나타나요" elseif #left == 0 then "아직 아무도 없어요" else table.concat(left, "\n")
		face.Label.Scores.Text = table.concat(right, "\n")
	end
end

return Boards
