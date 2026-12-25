--!strict
-- 플레이어 저장 데이터. 저장·중복 접속 방지는 ProfileStore 가 맡습니다.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ProfileStore = require(script.Parent:WaitForChild("ProfileStore"))

local Data = {}

-- 항목을 추가하면 기존 플레이어에게도 자동으로 채워집니다(Reconcile). 이름을 바꾸거나 지우면 기존 기록을 잃습니다.
Data.Template = {
	cash = 0,
	power = 1,
	xp = 0,
	anvil = 1,
	hammer = 1,
	hammerOwned = 1,
	trail = 0,
	trailOwned = 0,
	slots = Config.BaseSlots,
	pets = {} :: { any }, -- 목장에 놓인 펫은 at = { x, z } 를 가집니다.
	nextId = 1,
	seen = {} :: { [string]: boolean },
	treasures = {} :: { [string]: boolean },
	tries = {} :: { [string]: number },
	bestDepth = 0,
	bestLayer = 0,
	bestLuck = 0,
	bestRate = 0,
	arranged = false, -- 펫 자리를 직접 정하는 방식으로 옮겼는지
	smashes = 0,
	tutorial = 1,
	introSeen = false,
	auto = false,
	giftSeconds = 0,
	stampDay = 0, -- 마지막으로 출근 도장을 받은 날 (한국 날짜, 1970년부터의 일수)
	stampCount = 0,
	lastSeen = 0,
	settings = { music = 1, musicVolume = 0.5, sfxVolume = 0.8, fast = false },
}

local store = ProfileStore.New(Config.DataStoreName, Data.Template)

function Data.load(player: Player): any
	local profile = store:StartSessionAsync(`u_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		player:Kick("저장된 기록을 불러오지 못했습니다. 잠시 후 다시 접속해 주세요.")
		return nil
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		player:Kick("다른 곳에서 접속하여 연결을 종료했습니다.")
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end
	return profile
end

return Data
