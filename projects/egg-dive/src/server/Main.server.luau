--!strict
-- 서버 시작점. 보상·구매·확률은 모두 여기서 결정하고, 클라이언트는 결과를 보여 주기만 합니다.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Layout = require(Shared:WaitForChild("Layout"))
local Boards = require(script.Parent:WaitForChild("Boards"))
local Data = require(script.Parent:WaitForChild("Data"))
local World = require(script.Parent:WaitForChild("World"))

local net = Instance.new("Folder")
net.Name = "Net"
local call = Instance.new("RemoteFunction")
call.Name = "Call"
call.Parent = net
local push = Instance.new("RemoteEvent")
push.Name = "Push"
push.Parent = net

World.start()

type Session = {
	player: Player,
	profile: any,
	data: any,
	plot: Model,
	smash: { t0: number, period: number }?,
	readyAt: number,
	trainTokens: number,
	callTokens: number,
	tokenAt: number,
	offline: number,
	placed: { any },
	held: number?,
	rate: number,
	boosts: Formulas.Boosts,
	stats: { [string]: IntValue | StringValue },
}
local sessions: { [Player]: Session } = {}
local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

local function count(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function petIncome(pet: any): number
	return Formulas.petIncome(pet.l, pet.r, pet.v, pet.z)
end

---------------------------------------------------------------- 날씨
local weather = 0 -- 0 이면 맑음
local function weatherBonus(kind: string): number
	local w = Config.Weathers[weather]
	return if w and w.kind == kind then w.amount else 1
end
local function announceWeather(seconds: number)
	net:SetAttribute("Weather", weather)
	net:SetAttribute("WeatherAt", workspace:GetServerTimeNow() + seconds)
end

local function slotsOf(s: Session): number
	return s.data.slots + s.boosts.slots
end

-- 목장에 놓인 펫과 초당 수입을 다시 계산하고 마을에 보이게 합니다.
local function refresh(s: Session)
	local d = s.data
	s.boosts = Formulas.boosts(d.treasures, count(d.seen))
	table.sort(d.pets, function(a, b)
		local x, y = petIncome(a), petIncome(b)
		return if x == y then a.id < b.id else x > y
	end)
	local slots = slotsOf(s)
	local placed, total, show = {}, 0, {}
	for _, pet in d.pets do
		if pet.at then
			if #placed >= slots then
				pet.at = nil
				continue
			end
			table.insert(placed, pet)
			total += petIncome(pet)
			table.insert(show, { pet.l, pet.r, pet.v, pet.z, pet.at[1], pet.at[2] })
		end
	end
	s.placed = placed
	s.rate = total * (1 + s.boosts.cash)
	d.bestRate = math.max(d.bestRate, s.rate)
	s.plot:SetAttribute("Pets", HttpService:JSONEncode(show))
	s.plot:SetAttribute("Trail", d.trail)
	local found = ""
	for i in Config.Treasures do
		found ..= if d.treasures[tostring(i)] then "1" else "0"
	end
	s.plot:SetAttribute("Treasures", found)
	World.setAnvil(s.plot, d.anvil)
	World.setRate(s.plot, `초당 ${Format.short(s.rate)}`)
	World.setSlots(s.plot, `{slots} → {slots + 1}칸`, if d.slots >= Config.MaxSlots then "최대" else `${Format.short(Formulas.slotCost(d.slots))}`)
	World.setTreasure(s.plot, `{s.player.DisplayName}의 보물 {count(d.treasures)} / {#Config.Treasures}`);
	(s.stats.power :: IntValue).Value = d.power;
	(s.stats.best :: IntValue).Value = math.floor(d.bestDepth)
end

local function findPet(s: Session, id: any): any
	for _, pet in s.data.pets do
		if pet.id == id then
			return pet
		end
	end
	return nil
end

local function release(s: Session)
	s.held = nil
	s.plot:SetAttribute("Held", nil)
end

-- 빈자리에 놓고, 자리가 없으면 가장 약한 펫과 바꿉니다. 놓았으면 true
local function placeAuto(s: Session, pet: any, swap: boolean): boolean
	if #s.placed < slotsOf(s) then
		local used = {}
		for _, p in s.placed do
			used[`{p.at[1]},{p.at[2]}`] = true
		end
		for i = 1, 30 do
			local x, z = Layout.spot(i)
			if not used[`{x},{z}`] then
				pet.at = { x, z }
				return true
			end
		end
		pet.at = { 0, 0 }
		return true
	end
	local weak = s.placed[#s.placed]
	if swap and weak and petIncome(weak) < petIncome(pet) then
		pet.at, weak.at = weak.at, nil
		return true
	end
	return false
end

-- 출근 도장: 한국 시각 자정마다 하루에 한 번
local function today(): number
	return (os.time() + 9 * 3600) // 86400
end
local function stampInfo(s: Session): any
	local d = s.data
	local ready = today() > d.stampDay
	local rewards = {}
	for i, seconds in Config.StampSeconds do
		rewards[i] = math.max(Config.StampMinimum[i], math.floor(s.rate * seconds))
	end
	return { ready = ready, count = if ready and d.stampCount >= #rewards then 0 else d.stampCount, rewards = rewards }
end

local function snapshot(s: Session, withPets: boolean): any
	local d = s.data
	return {
		cash = d.cash, rate = s.rate, power = d.power, xp = d.xp, xpNeed = Formulas.xpForLevel(d.power),
		anvil = d.anvil, hammer = d.hammer, hammerOwned = d.hammerOwned, trail = d.trail, trailOwned = d.trailOwned,
		slots = d.slots, slotsTotal = d.slots + s.boosts.slots, seen = d.seen, treasures = d.treasures,
		bestDepth = d.bestDepth, bestLayer = d.bestLayer, smashes = d.smashes, tutorial = d.tutorial, introSeen = d.introSeen,
		auto = d.auto, giftSeconds = d.giftSeconds, settings = d.settings, boosts = s.boosts, petCount = #d.pets,
		pets = if withPets then d.pets else nil, plot = s.plot.Name, placedCount = #s.placed, held = s.held, stamp = stampInfo(s),
	}
end

local function sync(s: Session, withPets: boolean?)
	push:FireClient(s.player, "state", snapshot(s, withPets == true))
end

local function spend(s: Session, cost: number): boolean
	if s.data.cash < cost then
		return false
	end
	s.data.cash -= cost
	return true
end

local function addXp(s: Session, amount: number): number
	local d, ups = s.data, 0
	d.xp += amount
	while d.xp >= Formulas.xpForLevel(d.power) do
		d.xp -= Formulas.xpForLevel(d.power)
		d.power += 1
		ups += 1
	end
	if ups > 0 then
		(s.stats.power :: IntValue).Value = d.power
	end
	return ups
end

local function near(s: Session, marker: string, range: number): boolean
	local character = s.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target = s.plot:FindFirstChild(marker)
	if not (root and root:IsA("BasePart") and target and target:IsA("BasePart")) then
		return false
	end
	return (root.Position - target.Position).Magnitude <= range
end

-- 한 번 내리친 결과를 모두 정합니다. 연출은 이 결과를 그대로 재생합니다.
local function resolveSmash(s: Session, grade: number): any
	local d = s.data
	local first = d.smashes == 0
	d.smashes += 1
	s.readyAt = os.clock() + Config.SmashCooldown * (1 - s.boosts.cooldown)

	local depth = Formulas.depth(d.power, Config.Grades[grade].mult, s.boosts.depth)
	local layer = Formulas.layerAt(depth)
	local faces, product = Formulas.rollDice(Config.Hammers[d.hammer].dice, roll)
	local luck = product * (1 + s.boosts.luck) * weatherBonus("luck")
	local pr, pv, pz = Formulas.rollPet(layer, luck, weatherBonus("variant"), roll)
	local pet: any = { id = d.nextId, l = layer, r = pr, v = pv, z = pz }
	if first then -- 첫 펫은 튜토리얼에서 설명하기 좋도록 고정
		pet.r, pet.v, pet.z = 2, 1, 1
	end
	d.nextId += 1

	local key = Formulas.speciesKey(pet.l, pet.r)
	local isNew = not d.seen[key]
	d.seen[key] = true

	local treasure = nil
	for i = 1, layer do
		local id = tostring(i)
		if not first and not d.treasures[id] then
			d.tries[id] = (d.tries[id] or 0) + 1
			if roll() < Config.TreasureChance or d.tries[id] >= Config.TreasurePity then
				d.treasures[id] = true
				treasure = i
			end
			break
		end
	end

	local previousBest, previousLayer = d.bestDepth, d.bestLayer
	d.bestDepth = math.max(d.bestDepth, depth)
	d.bestLayer = math.max(d.bestLayer, layer)
	d.bestLuck = math.max(d.bestLuck, luck)
	table.insert(d.pets, pet)
	release(s)
	refresh(s)
	local income = petIncome(pet)
	return {
		grade = grade, depth = depth, layer = layer, faces = faces, luck = luck, pet = pet, income = income * (1 + s.boosts.cash),
		odds = Formulas.oddsOf(pet.l, pet.r, pet.v, pet.z), isNew = isNew, treasure = treasure, previousBest = previousBest,
		newLayer = layer > previousLayer and layer > 1, weather = weather,
		wait = s.readyAt - os.clock(), hammer = d.hammer, trail = d.trail,
	}
end

local function isIndex(v: any, max: number): boolean
	return type(v) == "number" and v == v and v % 1 == 0 and v >= 1 and v <= max
end

local TUTORIAL_LAST = 7
local handlers: { [string]: (s: Session, arg: any) -> (boolean, any) } = {}

function handlers.smashBegin(s)
	if os.clock() < s.readyAt - 0.25 then
		return false, "아직 준비 중이에요"
	end
	if #s.data.pets >= Config.BagLimit then
		return false, "가방이 꽉 찼어요. 펫을 팔아 주세요"
	end
	local period = if s.data.smashes == 0 then Config.TutorialGaugePeriod else Config.GaugePeriod
	s.smash = { t0 = os.clock(), period = period }
	return true, { period = period }
end

function handlers.smashHit(s, elapsed)
	local smash = s.smash
	s.smash = nil
	if not smash or type(elapsed) ~= "number" or elapsed ~= elapsed then
		return false, "다시 시도해 주세요"
	end
	-- 클라이언트가 보낸 시각이 서버가 잰 시각과 크게 다르면 인정하지 않습니다.
	if elapsed < 0 or math.abs((os.clock() - smash.t0) - elapsed) > 1.5 then
		return false, "연결이 불안정해요. 다시 시도해 주세요"
	end
	local result = resolveSmash(s, Formulas.gradeIndex(Formulas.gaugePos(elapsed, smash.period)))
	sync(s, true)
	return true, result
end

function handlers.smashAuto(s)
	if not s.data.auto then
		return false, "자동 내리치기를 먼저 구매해 주세요"
	end
	if os.clock() < s.readyAt - 0.25 then
		return false, "wait"
	end
	if #s.data.pets >= Config.BagLimit then
		return false, "가방이 꽉 찼어요. 펫을 팔아 주세요"
	end
	local result = resolveSmash(s, 3)
	result.placed = placeAuto(s, findPet(s, result.pet.id), true)
	refresh(s)
	s.readyAt += 1
	result.wait += 1
	sync(s, true)
	return true, result
end

function handlers.train(s)
	if not near(s, "Train", 18) then
		return false, "모루 옆으로 가 주세요"
	end
	if s.trainTokens < 1 then
		return false, "wait"
	end
	s.trainTokens -= 1
	local d = s.data
	local trail = if d.trail > 0 then Config.Trails[d.trail].mult else 1
	local gain = math.floor(Config.Anvils[d.anvil].xp * trail * (1 + s.boosts.xp))
	local ups = addXp(s, gain)
	return true, { gain = gain, ups = ups, power = d.power, xp = d.xp, xpNeed = Formulas.xpForLevel(d.power) }
end

local SHOPS = { hammer = { Config.Hammers, "hammerOwned", "hammer" }, trail = { Config.Trails, "trailOwned", "trail" } }

function handlers.buy(s, arg)
	local d = s.data
	if arg == "anvil" then
		local item = Config.Anvils[d.anvil + 1]
		if not item then
			return false, "가장 좋은 모루예요"
		elseif not spend(s, item.cost) then
			return false, "돈이 부족해요"
		end
		d.anvil += 1
	elseif arg == "slot" then
		if d.slots >= Config.MaxSlots then
			return false, "목장을 끝까지 넓혔어요"
		elseif not spend(s, Formulas.slotCost(d.slots)) then
			return false, "돈이 부족해요"
		end
		d.slots += 1
	elseif arg == "auto" then
		if d.auto then
			return false, "이미 가지고 있어요"
		elseif not spend(s, Config.AutoSmashCost) then
			return false, "돈이 부족해요"
		end
		d.auto = true
	elseif type(arg) == "string" and SHOPS[arg] then
		local list, owned, equipped = SHOPS[arg][1] :: any, SHOPS[arg][2] :: string, SHOPS[arg][3] :: string
		local item = list[d[owned] + 1]
		if not item then
			return false, "모두 모았어요"
		elseif not spend(s, item.cost) then
			return false, "돈이 부족해요"
		end
		d[owned] += 1
		d[equipped] = d[owned]
	else
		return false, "잘못된 요청이에요"
	end
	refresh(s)
	sync(s, true)
	return true, nil
end

function handlers.equip(s, arg)
	if type(arg) ~= "table" or type(arg.kind) ~= "string" or not SHOPS[arg.kind] then
		return false, "잘못된 요청이에요"
	end
	local shop = SHOPS[arg.kind]
	if not isIndex(arg.index, s.data[shop[2] :: string]) then
		return false, "아직 없는 물건이에요"
	end
	s.data[shop[3] :: string] = arg.index
	refresh(s)
	sync(s)
	return true, nil
end

-- 펫을 머리 위로 듭니다. 놓여 있던 펫도 다시 들 수 있습니다.
function handlers.hold(s, id)
	local pet = findPet(s, id)
	if not pet then
		return false, "펫을 찾지 못했어요"
	end
	pet.at = nil
	s.held = pet.id
	s.plot:SetAttribute("Held", HttpService:JSONEncode({ pet.l, pet.r, pet.v, pet.z }))
	refresh(s)
	sync(s, true)
	return true, nil
end

-- 가방에 도로 넣기
function handlers.stow(s)
	release(s)
	sync(s, true)
	return true, nil
end

-- 들고 있는 펫을 목장에 놓습니다. arg = { x, z } (목장 기준 위치)
function handlers.place(s, arg)
	local pet = findPet(s, s.held)
	if not pet then
		return false, "들고 있는 펫이 없어요"
	elseif type(arg) ~= "table" or type(arg.x) ~= "number" or type(arg.z) ~= "number" or arg.x ~= arg.x or arg.z ~= arg.z then
		return false, "잘못된 요청이에요"
	elseif not near(s, "Ranch", 60) then
		return false, "내 목장으로 가 주세요"
	end
	if #s.placed >= slotsOf(s) then
		if arg.swap ~= true then
			return false, "full"
		end
		s.placed[#s.placed].at = nil -- 가장 약한 펫을 가방으로
	end
	local x, z = Layout.clampSpot(arg.x, arg.z)
	pet.at = { math.floor(x * 10 + 0.5) / 10, math.floor(z * 10 + 0.5) / 10 }
	release(s)
	refresh(s)
	sync(s, true)
	return true, nil
end

-- 잘 버는 펫부터 목장을 채웁니다.
function handlers.best(s)
	release(s)
	for _, pet in s.data.pets do
		pet.at = nil
	end
	for i = 1, math.min(#s.data.pets, slotsOf(s)) do -- refresh 가 수입 순으로 정렬해 둔 목록입니다.
		local x, z = Layout.spot(i)
		s.data.pets[i].at = { x, z }
	end
	refresh(s)
	sync(s, true)
	return true, nil
end

-- 목장에 놓인 펫은 팔리지 않습니다. arg 가 숫자면 그 펫만, "rest" 면 가방에 남은 펫을 모두 팝니다.
function handlers.sell(s, arg)
	local d = s.data
	local busy = {}
	for _, pet in s.placed do
		busy[pet.id] = true
	end
	if s.held then
		busy[s.held] = true -- 들고 있는 펫도 팔리지 않습니다.
	end
	local keep, sold, earned = {}, 0, 0
	for _, pet in d.pets do
		if not busy[pet.id] and not pet.lock and (arg == "rest" or arg == pet.id) then
			sold += 1
			earned += Formulas.sellValue(petIncome(pet))
		else
			table.insert(keep, pet)
		end
	end
	if sold == 0 then
		return false, "팔 수 있는 펫이 없어요"
	end
	d.pets = keep
	d.cash += earned
	refresh(s)
	sync(s, true)
	return true, { sold = sold, earned = earned }
end

function handlers.lock(s, id)
	for _, pet in s.data.pets do
		if pet.id == id then
			pet.lock = if pet.lock then nil else true
			sync(s, true)
			return true, pet.lock == true
		end
	end
	return false, "펫을 찾지 못했어요"
end

function handlers.gift(s)
	local d = s.data
	if d.giftSeconds < Config.GiftSeconds then
		return false, "조금 더 기다려 주세요"
	end
	d.giftSeconds = 0
	local reward = math.max(60, math.floor(s.rate * Config.GiftIncomeSeconds))
	d.cash += reward
	sync(s)
	return true, reward
end

function handlers.stamp(s)
	local info = stampInfo(s)
	if not info.ready then
		return false, "오늘은 이미 받았어요"
	end
	local d = s.data
	local day = info.count + 1
	d.stampDay = today()
	d.stampCount = day
	d.cash += info.rewards[day]
	sync(s, true)
	return true, { day = day, cash = info.rewards[day] }
end

function handlers.offline(s)
	local reward = s.offline
	s.offline = 0
	s.data.cash += reward
	sync(s)
	return true, reward
end

function handlers.settings(s, arg)
	if type(arg) ~= "table" then
		return false, "잘못된 요청이에요"
	end
	local current = s.data.settings
	if isIndex(arg.music, 20) then
		current.music = arg.music
	end
	for _, key in { "musicVolume", "sfxVolume" } do
		if type(arg[key]) == "number" and arg[key] == arg[key] then
			current[key] = math.clamp(arg[key], 0, 1)
		end
	end
	if type(arg.fast) == "boolean" then
		current.fast = arg.fast
	end
	return true, nil
end

function handlers.introSeen(s)
	s.data.introSeen = true
	return true, nil
end

-- 튜토리얼 단계는 실제로 해낸 경우에만 넘어갑니다. "skip" 이면 남은 단계를 건너뜁니다.
local TUTORIAL_DONE: { [number]: (d: any) -> boolean } = {
	[1] = function(d) return d.smashes >= 1 end,
	[2] = function(d)
		for _, pet in d.pets do
			if pet.at then
				return true
			end
		end
		return false
	end,
	[3] = function(d) return d.power >= 3 end,
	[4] = function(d) return d.anvil >= 2 end,
	[5] = function(d) return d.smashes >= 2 end,
	[6] = function(d) return d.trailOwned >= 1 end,
	[7] = function() return true end,
}

function handlers.tutorial(s, arg)
	local d = s.data
	if d.tutorial > TUTORIAL_LAST then
		return false, "이미 끝났어요"
	end
	if arg == "skip" then
		d.tutorial = TUTORIAL_LAST + 1
	elseif arg == d.tutorial and TUTORIAL_DONE[d.tutorial](d) then
		d.tutorial += 1
		if d.tutorial == 4 then
			d.cash = math.max(d.cash, Config.Anvils[2].cost) -- 새 모루를 바로 살 수 있게
		elseif d.tutorial == 6 then
			d.cash += Config.TutorialReward -- 첫 꼬리빛 값
		end
	else
		return false, "아직이에요"
	end
	sync(s)
	return true, d.tutorial
end

call.OnServerInvoke = function(player: Player, name: any, arg: any): ...any
	local s = sessions[player]
	if not s then
		if name == "load" then
			return false, "loading"
		end
		return false, "불러오는 중이에요"
	end
	if name == "load" then
		return true, snapshot(s, true), { offline = s.offline, wait = math.max(0, s.readyAt - os.clock()) }
	end
	if s.callTokens < 1 then
		return false, "wait"
	end
	s.callTokens -= 1
	local handler = if type(name) == "string" then handlers[name] else nil
	if not handler then
		return false, "잘못된 요청이에요"
	end
	return handler(s, arg)
end

local function toSpawn(s: Session, character: Model)
	local spot = s.plot:FindFirstChild("Spawn")
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if spot and spot:IsA("BasePart") and root then
		task.wait()
		character:PivotTo(spot.CFrame)
	end
end

local function onJoin(player: Player)
	if sessions[player] then
		return
	end
	local profile = Data.load(player)
	if not profile then
		return
	end
	local d = profile.Data
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local power = Instance.new("IntValue")
	power.Name = "힘"
	power.Parent = leaderstats
	local best = Instance.new("IntValue")
	best.Name = "최고 깊이(m)"
	best.Parent = leaderstats
	leaderstats.Parent = player

	local s: Session = {
		player = player, profile = profile, data = d, plot = World.claim(player), smash = nil, readyAt = 0,
		trainTokens = 4, callTokens = 30, tokenAt = os.clock(), offline = 0, placed = {}, rate = 0,
		boosts = Formulas.boosts({}, 0), stats = { power = power, best = best },
	}
	if not d.arranged then -- 예전 기록: 잘 버는 펫을 자동으로 놓아 줍니다.
		d.arranged = true
		refresh(s)
		for i = 1, math.min(#d.pets, slotsOf(s)) do
			local x, z = Layout.spot(i)
			d.pets[i].at = { x, z }
		end
	end
	refresh(s)
	if d.lastSeen > 0 then
		local away = math.clamp(os.time() - d.lastSeen, 0, Config.OfflineMaxHours * 3600)
		if away >= 120 then
			s.offline = math.floor(away * s.rate * Config.OfflineRate)
		end
	end
	d.lastSeen = os.time()
	sessions[player] = s
	player.CharacterAdded:Connect(function(character)
		toSpawn(s, character)
	end)
	if player.Character then
		task.spawn(toSpawn, s, player.Character)
	end
end

Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	sessions[player] = nil
	if s then
		s.data.cash += s.offline
		s.data.lastSeen = os.time()
		World.release(s.plot)
		task.spawn(function()
			Boards.save(player.UserId, { s.data.bestDepth, s.data.bestRate, s.data.bestLuck })
			Boards.forget(player.UserId)
		end)
		s.profile:EndSession()
	end
end)

-- 매초 수입을 더하고, 요청 횟수 제한을 회복합니다.
task.spawn(function()
	while true do
		task.wait(1)
		for player, s in sessions do
			s.data.cash += s.rate * weatherBonus("cash")
			s.data.giftSeconds = math.min(s.data.giftSeconds + 1, Config.GiftSeconds)
			s.data.lastSeen = os.time()
			s.trainTokens = math.min(s.trainTokens + Config.TrainRate, Config.TrainRate + 2)
			s.callTokens = math.min(s.callTokens + 15, 30)
			push:FireClient(player, "cash", s.data.cash, s.rate, s.data.giftSeconds)
		end
	end
end)

-- 날씨: 맑음 → 특별한 날씨 → 맑음 … 을 되풀이합니다.
announceWeather(Config.WeatherGap)
task.spawn(function()
	local nextOne = rng:NextInteger(1, #Config.Weathers)
	while true do
		task.wait(Config.WeatherGap)
		weather = nextOne
		nextOne = nextOne % #Config.Weathers + 1
		announceWeather(Config.WeatherLength)
		task.wait(Config.WeatherLength)
		weather = 0
		announceWeather(Config.WeatherGap)
	end
end)

-- 순위표
task.spawn(function()
	task.wait(3)
	while true do
		for player, s in table.clone(sessions) do
			Boards.save(player.UserId, { s.data.bestDepth, s.data.bestRate, s.data.bestLuck })
		end
		Boards.refresh(World.map)
		task.wait(Config.BoardSeconds)
	end
end)

net.Parent = ReplicatedStorage
