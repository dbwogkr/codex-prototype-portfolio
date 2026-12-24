-- 음악과 효과음. 모두 로블록스 공식 제휴사(APM Music, Pro Sound Effects)가 올린 무료 음원입니다.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sound = {}

-- 설정 창에서 고를 수 있는 배경음악. 바꾸려면 id 만 교체하면 됩니다.
Sound.Tracks = {
	{ name = "Rest for Life", mood = "퓨처 베이스 · 밝고 신남", id = 9045395415 },
	{ name = "Way To The Top", mood = "페스티벌 EDM · 질주감", id = 9046942679 },
	{ name = "Funky House", mood = "펑키 하우스 · 흥겨움", id = 1844560355 },
	{ name = "Run That Beat", mood = "퓨처 베이스 · 강한 비트", id = 9043057569 },
	{ name = "Blue Sky Swing", mood = "일렉트로 스윙 · 장난스러움", id = 9040342570 },
	{ name = "Latin Fun", mood = "빅비트 · 라틴 축제", id = 1841021211 },
}
local DIVE = { id = 1835707505, from = 24 } -- 낙하 전용: 드럼 앤 베이스
local DEEP = { id = 1846946119, from = 32 } -- 5층부터: 해피 하드코어

local FX = {
	click = { 9119717523, 0.5 },
	hit = { 9125672726, 1 },
	boom = { 9116477734, 1 },
	whoosh = { 9120718279, 0.7 },
	swish = { 9126046512, 0.6 },
	crack1 = { 9113959343, 1 },
	crack2 = { 9113959332, 1 },
	crack3 = { 9113959071, 1 },
	smash = { 9114858588, 0.8 },
	coin = { 9113849011, 0.5 },
	chime = { 9116394876, 0.8 },
	chimeBig = { 9116395424, 0.9 },
	fanfare = { 1836473422, 0.8 },
	win = { 1841324108, 0.7 },
	drum = { 1840444182, 0.7 },
	riser = { 1837834264, 0.6 },
	dice = { 9113705606, 0.6 },
	anvil1 = { 9113445305, 0.6 },
	anvil2 = { 9113447467, 0.6 },
	horn = { 9117240797, 0.6 },
	cheer = { 9120974378, 0.6 },
	rock = { 9118588165, 0.8 },
}

local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Volume = 1
group.Parent = SoundService
local muffle = Instance.new("EqualizerSoundEffect")
muffle.HighGain, muffle.MidGain, muffle.LowGain = 0, 0, 0
muffle.Parent = group
local fxGroup = Instance.new("SoundGroup")
fxGroup.Name = "Effects"
fxGroup.Volume = 1
fxGroup.Parent = SoundService

local function make(id, looped, parent)
	local s = Instance.new("Sound")
	s.SoundId = `rbxassetid://{id}`
	s.Looped = looped
	s.SoundGroup = parent
	s.Volume = 0
	s.Parent = parent
	return s
end

local lobby, lobbyIndex
local dive, deep = make(DIVE.id, true, group), make(DEEP.id, true, group)
local volume, fxVolume = 0.5, 0.8
local pool = {}
local mode = "lobby"

local function fade(sound, to, time)
	TweenService:Create(sound, TweenInfo.new(time, Enum.EasingStyle.Linear), { Volume = to }):Play()
end

function Sound.setTrack(index)
	local track = Sound.Tracks[index] or Sound.Tracks[1]
	if lobbyIndex == index and lobby then
		return
	end
	lobbyIndex = index
	local old = lobby
	lobby = make(track.id, true, group)
	lobby.Name = track.name
	lobby:Play()
	if mode == "lobby" then
		fade(lobby, volume, 0.6)
	end
	if old then
		fade(old, 0, 0.5)
		task.delay(0.6, old.Destroy, old)
	end
	-- 음원이 열리지 않으면 다음 곡으로 넘어갑니다.
	local mine = lobby
	task.delay(8, function()
		if lobby == mine and not mine.IsLoaded and index < #Sound.Tracks then
			Sound.setTrack(index + 1)
		end
	end)
end

function Sound.setVolume(music, fx)
	volume, fxVolume = music, fx
	if mode == "lobby" and lobby then
		lobby.Volume = volume
	end
end

-- 음악 장면 전환: lobby(마을) / tense(조준, 먹먹하게) / silent(정적) / dive(낙하)
function Sound.scene(name, layer)
	mode = name
	local eq = if name == "tense" then { HighGain = -26, MidGain = -9, LowGain = 3 } else { HighGain = 0, MidGain = 0, LowGain = 0 }
	TweenService:Create(muffle, TweenInfo.new(0.35), eq):Play()
	if lobby then
		fade(lobby, if name == "lobby" then volume elseif name == "tense" then volume * 0.9 else 0, if name == "lobby" then 0.8 else 0.12)
	end
	local active = nil
	if name == "dive" then
		active = if (layer or 1) >= 5 then deep else dive
		active.TimePosition = if active == deep then DEEP.from else DIVE.from
		active:Play()
		fade(active, volume * 1.15, 0.1)
	end
	for _, s in { dive, deep } do
		if s ~= active and s.Volume > 0 then
			fade(s, 0, 0.35)
			task.delay(0.4, function()
				if s.Volume < 0.01 then
					s:Stop()
				end
			end)
		end
	end
end

function Sound.play(name, pitch, scale)
	local def = FX[name]
	if not def or fxVolume <= 0 then
		return
	end
	local list = pool[name]
	if not list then
		list = { next = 1 }
		pool[name] = list
	end
	local s = list[list.next]
	if not s then
		s = make(def[1], false, fxGroup)
		s.Name = name
		list[list.next] = s
	end
	list.next = list.next % 4 + 1
	s.PlaybackSpeed = pitch or 1
	s.Volume = def[2] * fxVolume * (scale or 1)
	s.TimePosition = 0
	s:Play()
end

function Sound.preload()
	local list = { dive, deep }
	for name, def in FX do
		pool[name] = { make(def[1], false, fxGroup), next = 1 }
		pool[name][1].Name = name
		table.insert(list, pool[name][1])
	end
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, list)
	end)
end

return Sound
