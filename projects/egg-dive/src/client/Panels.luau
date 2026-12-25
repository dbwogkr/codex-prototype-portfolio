-- 창: 망치 공방, 꼬리빛 가게, 도감, 펫 가방, 보물, 설정
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Hatch = require(script.Parent:WaitForChild("Hatch"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Panels = { current = nil, onReplay = nil }
local screen = UI.screen("Panels", 20)
local box = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromOffset(1060, 560), Visible = false, Parent = screen }))
local BROWN = Color3.fromRGB(120, 96, 140)
local PALE = Color3.fromRGB(214, 200, 255)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local body, frame
local selected = nil
local watching = nil -- 가게에서 다음에 살 물건: 돈이 모이면 버튼 색을 바꿉니다.

-- 창 하나를 엽니다: 보라색 점무늬 판, 비스듬한 제목 띠, 큰 아이콘
local function open(title, word, icon, sub, color)
	if frame then
		frame:Destroy()
	end
	frame = UI.group({ Size = UDim2.fromScale(1, 1), Active = true, Parent = box })
	local back = UI.panel({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26), Active = true, Parent = frame }, UI.Deep, 0.95)
	local inside = UI.group({ Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 1, -30), ClipsDescendants = true, Parent = back })
	UI.dots(inside, 0.86, 22)
	local ribbon = UI.icon("u_ribbon", { Position = UDim2.fromOffset(6, -10), Size = UDim2.fromOffset(470, 108), ImageColor3 = color, Parent = frame }, "")
	if ribbon:IsA("ImageLabel") then
		ribbon.ScaleType = Enum.ScaleType.Stretch
	end
	UI.icon(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 34), Size = UDim2.fromOffset(136, 136), Rotation = -8, ZIndex = 3, Parent = frame }, "")
	UI.word(word, title, 74, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(122, 42), Rotation = -2, ZIndex = 3, Parent = frame }, 330)
	UI.text({ Text = sub, TextSize = 21, TextColor3 = UI.Yellow, TextXAlignment = RIGHT, Size = UDim2.fromOffset(480, 40), Position = UDim2.new(1, -570, 0, 46), ZIndex = 3, Parent = frame }, 3)
	UI.button({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -22, 0, 44), Size = UDim2.fromOffset(70, 72), ZIndex = 4, Parent = frame }, UI.Red, "✕", function()
		Panels.close()
	end, 34)
	body = UI.group({ Position = UDim2.fromOffset(24, 106), Size = UDim2.new(1, -48, 1, -138), ZIndex = 2, Parent = frame })
	box.Visible = true
	Hud.compact(true)
	return body
end

local function scroller(props, horizontal)
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = 12
	props.ScrollBarImageColor3 = UI.Yellow
	props.ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	props.AutomaticCanvasSize = if horizontal then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
	props.CanvasSize = UDim2.new()
	return UI.make("ScrollingFrame", props, {
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 18) }),
	})
end

-- 햇살 무늬 카드
local function card(props, a, b, dim)
	local c = UI.panel(props, a, 0.85)
	local inner = UI.make("Frame", { Name = "Sun", BackgroundColor3 = a, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -20), ClipsDescendants = true, BorderSizePixel = 0, Parent = c }, { UI.corner(13) })
	UI.burst(inner, b, 0)
	UI.dots(inner, 0.9, 16)
	UI.icon("u_glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(1.2, 0.8), ImageTransparency = 0.35, Parent = inner }, "")
	if dim then
		UI.make("Frame", { BackgroundColor3 = UI.Ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = inner })
	end
	return c
end

local function act(name, arg, success)
	local ok, value = Net.call(name, arg)
	if ok then
		Sound.play("coin")
		if success then
			Hud.toast(if type(success) == "function" then success(value) else success, UI.Green)
		end
	elseif value ~= "wait" then
		Sound.play("swish", 0.6)
		Hud.toast(value, UI.Red)
	end
	return ok
end

---------------------------------------------------------------- 가게
local SHOP = {
	hammer = { title = "망치 공방", word = "t_hammer", icon = "i_tool1", sub = "주사위 눈을 모두 곱한 만큼 행운 UP!", color = UI.Coral, list = Config.Hammers, owned = "hammerOwned", equipped = "hammer", art = "i_tool", name = "n_tool" },
	trail = { title = "꼬리빛 가게", word = "t_trail", icon = "i_trail5", sub = "모루 훈련 경험치를 곱해 줘요!", color = UI.Blue, list = Config.Trails, owned = "trailOwned", equipped = "trail", art = "i_trail", name = "n_trail" },
}
local SUNS = {
	{ Color3.fromRGB(63, 174, 46), Color3.fromRGB(123, 224, 74) }, { Color3.fromRGB(47, 134, 232), Color3.fromRGB(95, 208, 255) }, { Color3.fromRGB(122, 63, 224), Color3.fromRGB(197, 139, 255) }, { Color3.fromRGB(255, 122, 46), Color3.fromRGB(255, 196, 74) },
	{ Color3.fromRGB(224, 44, 84), Color3.fromRGB(255, 122, 140) }, { Color3.fromRGB(20, 150, 170), Color3.fromRGB(96, 232, 214) }, { Color3.fromRGB(210, 150, 20), Color3.fromRGB(255, 236, 120) },
}

local function shop(kind)
	local def, s = SHOP[kind], Net.state
	local root = open(def.title, def.word, def.icon, def.sub, def.color)
	local list = scroller({ Size = UDim2.fromScale(1, 1), Parent = root }, true)
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local owned = s[def.owned]
	local upcoming = def.list[owned + 1]
	watching = if upcoming then { cost = upcoming.cost, can = s.cash >= upcoming.cost } else nil
	for i, item in def.list do
		local have, nextUp = i <= owned, i == owned + 1
		local c = card({ LayoutOrder = i, Size = UDim2.fromOffset(234, 384), Parent = list }, SUNS[i][1], SUNS[i][2], not have and not nextUp)
		UI.word(def.name .. i, item.name, 50, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), ZIndex = 3, Parent = c }, 214)
		local icon = UI.icon(def.art .. i, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, if kind == "hammer" then 136 else 152), Size = if kind == "hammer" then UDim2.fromOffset(178, 178) else UDim2.fromOffset(204, 204), ZIndex = 3, Parent = c }, if kind == "hammer" then "🔨" else "🌠")
		if not have and not nextUp and icon:IsA("ImageLabel") then
			icon.ImageColor3 = Color3.fromRGB(150, 140, 170)
		end
		if kind == "hammer" then
			local n = #item.dice
			local size = math.min(42, 210 / n - 4)
			for d, kind in item.dice do
				local die = UI.die({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (d - (n + 1) / 2) * (size + 4), 0, 232), Size = UDim2.fromOffset(size, size + 2), ZIndex = 4, Parent = c }, kind)
				local list = Config.Dice[kind].faces
				UI.pips(die, list[(d * 5) % #list + 1])
			end
			local p = UI.pill({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 275), Size = UDim2.fromOffset(186, 40), ZIndex = 4, Parent = c }, UI.Night, 0.6)
			UI.text({ Text = `행운 약 ×{Formulas.luckText(item.dice)}`, TextColor3 = Color3.fromRGB(150, 255, 130), TextSize = 23, Weight = Enum.FontWeight.Heavy, ZIndex = 5, Parent = p }, 3)
		else
			local p = UI.pill({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 266), Size = UDim2.fromOffset(180, 46), ZIndex = 4, Parent = c }, UI.Night, 0.65)
			UI.text({ Text = `경험치 ×{item.mult}`, TextColor3 = UI.Yellow, TextSize = 27, Weight = Enum.FontWeight.Heavy, ZIndex = 5, Parent = p }, 3)
		end
		local text, color, click, word = nil, nil, nil, nil
		if s[def.equipped] == i then
			text, color, word = "사용 중", UI.Gray, "b_using"
		elseif have then
			text, color, word = "사용하기", UI.Blue, "b_use"
			click = function()
				act("equip", { kind = kind, index = i })
			end
		elseif nextUp then
			text, color = `${Format.short(item.cost)}`, if s.cash >= item.cost then UI.Green else Color3.fromRGB(236, 92, 104)
			click = function()
				if act("buy", kind, `{Format.josa(item.name, "을", "를")} 손에 넣었어요!`) then
					Sound.play("win")
				end
			end
		else
			text, color = `${Format.short(item.cost)}`, UI.Gray
		end
		local buy = UI.button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(196, 62), ZIndex = 5, Parent = c }, color, text, click, 34, word)
		if not have and not nextUp then
			UI.icon("i_lock", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(10, 28), Size = UDim2.fromOffset(52, 52), ZIndex = 6, Parent = buy }, "🔒")
		elseif nextUp and s.cash >= item.cost then -- 지금 살 수 있는 물건은 버튼이 두근거립니다.
			TweenService:Create(buy.Press, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.08 }):Play()
		end
	end
	local start = Vector2.new(math.max(0, (owned - 1) * 252), 0)
	task.defer(function() -- 카드가 배치된 다음에 스크롤을 옮깁니다.
		if list.Parent then
			list.CanvasPosition = start
		end
	end)
end

---------------------------------------------------------------- 도감
local function index()
	local s = Net.state
	local found = 0
	for _ in s.seen do
		found += 1
	end
	local root = open("알 도감", "t_index", "i_book", `{found} / 35 발견 · 1종마다 돈 +{Config.IndexBonus * 100}%  (지금 +{math.floor(found * Config.IndexBonus * 100 + 0.5)}%)`, UI.Blue)
	local list = scroller({ Size = UDim2.fromScale(1, 1), Parent = root })
	UI.make("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for l, layer in Config.Layers do
		local row = UI.panel({ LayoutOrder = l, Size = UDim2.new(1, -16, 0, 232), Parent = list }, layer.wall, 0.8)
		UI.icon(`i_egg_{({ "moss", "shroom", "crystal", "lake", "lava", "ruin", "star" })[l]}`, { Position = UDim2.fromOffset(8, 2), Size = UDim2.fromOffset(52, 52), ZIndex = 3, Parent = row }, "🥚")
		UI.word(`n_layer{l}`, layer.name, 42, { Position = UDim2.fromOffset(62, 8), ZIndex = 3, Parent = row }, 260)
		UI.text({ Text = if s.bestLayer >= l then "" else `{Format.comma(layer.depth)} m 부터`, TextColor3 = UI.Yellow, TextSize = 21, TextXAlignment = RIGHT, Size = UDim2.fromOffset(300, 34), Position = UDim2.new(1, -322, 0, 12), ZIndex = 3, Parent = row }, 3)
		for r = 1, 5 do
			local seen = s.seen[Formulas.speciesKey(l, r)] == true
			local rarity = Config.Rarities[r]
			local color = if seen then UI.shade(rarity.color, if r == 1 then -0.25 else -0.12) else Color3.fromRGB(96, 84, 128)
			local cell = card({ Position = UDim2.fromOffset(16 + (r - 1) * 190, 54), Size = UDim2.fromOffset(180, 164), ZIndex = 2, Parent = row }, color, UI.shade(color, 0.3))
			UI.petIcon(l, r, 1, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(112, 112), ZIndex = 3, Parent = cell }, not seen)
			if seen then
				UI.word(`n_p{l}_{r}`, Config.Pets[l][r], 34, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), ZIndex = 4, Parent = cell }, 164)
			else
				UI.text({ Text = "???", TextSize = 26, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 104), Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = cell }, 3)
			end
			UI.text({ Text = `{rarity.name} · {if r == 1 then "흔함" else `{Format.comma(1 / rarity.chance)}분의 1`}`, TextColor3 = UI.shade(rarity.color, 0.35), TextSize = 16, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 135), ZIndex = 4, Parent = cell }, 2.5)
		end
	end
end

---------------------------------------------------------------- 펫 가방
local BAG_SHOWN = 90
local function bag()
	local s = Net.state
	local pets = s.pets or {}
	local root = open("내 펫", "t_bag", "i_paw", `가방 {#pets} / {Config.BagLimit}  ·  목장 {s.placedCount} / {s.slotsTotal}칸`, UI.Pink)
	local list = scroller({ Size = UDim2.new(1, 0, 1, -92), Parent = root })
	UI.make("UIGridLayout", { CellSize = UDim2.fromOffset(130, 144), CellPadding = UDim2.fromOffset(11, 11), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local chosen = nil
	for i, pet in pets do
		if pet.id == selected then
			chosen = { pet = pet, placed = pet.at ~= nil }
		end
		if i > BAG_SHOWN then
			continue
		end
		local income = Formulas.petIncome(pet.l, pet.r, pet.v, pet.z) * (1 + s.boosts.cash)
		local cell = UI.make("TextButton", { Name = "Pet", LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = list })
		local color = UI.shade(Config.Rarities[pet.r].color, if pet.r == 1 then -0.3 else -0.15)
		local c = card({ Size = UDim2.fromScale(1, 1), Parent = cell }, if pet.id == selected then UI.Yellow else color, UI.shade(color, 0.32))
		UI.petIcon(pet.l, pet.r, pet.v, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(if pet.z >= 3 then 122 else 104, if pet.z >= 3 then 122 else 104), ZIndex = 3, Parent = c })
		UI.text({ Text = `{Format.short(income)}/초`, TextColor3 = Color3.fromRGB(170, 255, 140), TextSize = 21, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 104), Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = c }, 3)
		if pet.at then
			UI.icon("u_star5", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(32, 32), ImageColor3 = UI.Yellow, ZIndex = 5, Parent = c }, "⭐")
		end
		if pet.lock then
			UI.icon("i_lock", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(34, 34), ZIndex = 5, Parent = c }, "🔒")
		end
		cell.Activated:Connect(function()
			Sound.play("click", 1.2)
			selected = pet.id
			Panels.redraw()
		end)
	end
	local foot = UI.panel({ Position = UDim2.new(0, 0, 1, -84), Size = UDim2.new(1, 0, 0, 88), Parent = root }, UI.Cream, 0.7)
	if chosen then
		local pet = chosen.pet
		UI.text({ RichText = true, Text = Hatch.richName(pet), TextSize = 28, TextXAlignment = LEFT, Size = UDim2.fromOffset(390, 36), Position = UDim2.fromOffset(24, 8), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = foot }, 3.5)
		UI.text({ Text = `{Config.Rarities[pet.r].name} · {Hatch.odds(Formulas.oddsOf(pet.l, pet.r, pet.v, pet.z))} · {if chosen.placed then "목장에서 일하는 중" else "가방에 있음"}`, TextColor3 = BROWN, TextSize = 17, TextXAlignment = LEFT, Size = UDim2.fromOffset(400, 26), Position = UDim2.fromOffset(24, 44), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = foot }, 0)
		UI.button({ Position = UDim2.new(1, -472, 0, 8), Size = UDim2.fromOffset(120, 64), ZIndex = 3, Parent = foot }, UI.Orange, if pet.lock then "잠금 해제" else "잠그기", function()
			act("lock", pet.id)
		end, 21)
		UI.button({ Position = UDim2.new(1, -594, 0, 8), Size = UDim2.fromOffset(116, 64), ZIndex = 3, Parent = foot }, UI.Blue, "들기", function()
			if act("hold", pet.id) then
				Panels.close()
				Hud.toast("목장에서 '펫 놓기'를 누르세요", UI.Green)
			end
		end, 26)
		local value = Formulas.sellValue(Formulas.petIncome(pet.l, pet.r, pet.v, pet.z))
		local can = not chosen.placed and not pet.lock
		UI.button({ Position = UDim2.new(1, -346, 0, 8), Size = UDim2.fromOffset(154, 64), ZIndex = 3, Parent = foot }, if can then UI.Coral else UI.Gray, `판매 ${Format.short(value)}`, function()
			if chosen.placed then
				Hud.toast("목장에 있는 펫은 팔 수 없어요")
			elseif act("sell", pet.id) then
				selected = nil
			end
		end, 24)
	else
		UI.text({ Text = "별이 붙은 펫이 목장에서 일하고 있어요.\n펫을 누르면 들거나 팔 수 있어요.", TextColor3 = BROWN, TextSize = 18, TextXAlignment = LEFT, Size = UDim2.fromOffset(370, 60), Position = UDim2.fromOffset(24, 10), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = foot }, 0)
		UI.button({ Position = UDim2.new(1, -614, 0, 8), Size = UDim2.fromOffset(228, 64), ZIndex = 3, Parent = foot }, UI.Blue, "잘 버는 펫 놓기", function()
			act("best", nil, "잘 버는 펫부터 목장에 놓았어요")
		end, 23)
		UI.button({ Position = UDim2.new(1, -378, 0, 8), Size = UDim2.fromOffset(184, 64), ZIndex = 3, Parent = foot }, UI.Coral, "남는 펫 팔기", function()
			act("sell", "rest", function(v)
				return `{v.sold}마리를 ${Format.short(v.earned)} 에 팔았어요`
			end)
		end, 23)
	end
	local full = s.slots >= Config.MaxSlots
	local cost = Formulas.slotCost(s.slots)
	UI.button({ Position = UDim2.new(1, -186, 0, 8), Size = UDim2.fromOffset(172, 64), ZIndex = 3, Parent = foot }, if full then UI.Gray elseif s.cash >= cost then UI.Green else Color3.fromRGB(236, 92, 104), if full then "자리 최대" else `자리+1 ${Format.short(cost)}`, function()
		act("buy", "slot", "목장이 한 칸 넓어졌어요")
	end, 23)
end

---------------------------------------------------------------- 보물
local function treasure()
	local s = Net.state
	local n = 0
	for _ in s.treasures do
		n += 1
	end
	local root = open("보물 창고", "t_treasure", "i_chest", `{n} / 7 발견 · 한 번 찾으면 효과가 영원해요`, UI.Purple)
	UI.make("UIGridLayout", { CellSize = UDim2.fromOffset(236, 200), CellPadding = UDim2.fromOffset(14, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = root })
	for i, t in Config.Treasures do
		local have = s.treasures[tostring(i)] == true
		local c = card({ LayoutOrder = i, Parent = root }, if have then SUNS[7][1] else Color3.fromRGB(84, 72, 118), if have then SUNS[7][2] else Color3.fromRGB(116, 102, 156))
		UI.icon(`i_treasure{i}`, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(130, 130), ImageColor3 = if have then Color3.new(1, 1, 1) else Color3.fromRGB(24, 14, 44), ZIndex = 3, Parent = c }, "💎")
		if have then
			UI.word(`n_treasure{i}`, t.name, 40, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), ZIndex = 4, Parent = c }, 220)
		else
			UI.text({ Text = `{i}층의 보물`, TextSize = 25, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 120), Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = c }, 3)
		end
		UI.text({ Text = if have then t.desc else `{Config.Layers[i].name}에서 25번에 1번꼴`, TextColor3 = if have then UI.Yellow else PALE, TextSize = 18, Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 157), ZIndex = 4, Parent = c }, 2.5)
	end
end

---------------------------------------------------------------- 설정
local function settings()
	local s = Net.state
	local conf = s.settings
	local root = open("설정", "t_settings", "i_gear", "음악은 바로 들으면서 고를 수 있어요", UI.Gray)
	local function save()
		Sound.setVolume(conf.musicVolume, conf.sfxVolume)
		task.spawn(Net.call, "settings", conf)
		Panels.redraw()
	end
	local function row(i, title, value, left, right, sub, amount)
		local r = UI.panel({ Position = UDim2.fromOffset(6, (i - 1) * 84), Size = UDim2.new(1, -12, 0, 80), Parent = root }, UI.Cream, 0.7)
		UI.text({ Text = title, TextColor3 = UI.Ink, TextSize = 28, TextXAlignment = LEFT, Size = UDim2.fromOffset(280, 68), Position = UDim2.fromOffset(30, 0), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = r }, 0)
		UI.button({ Position = UDim2.fromOffset(384, 7), Size = UDim2.fromOffset(66, 58), ZIndex = 3, Parent = r }, UI.Purple, "◀", left, 26)
		if amount then
			local _, fill = UI.bar({ Position = UDim2.fromOffset(470, 22), Size = UDim2.fromOffset(350, 28), ZIndex = 3, Parent = r }, Color3.fromRGB(214, 200, 230), UI.Green)
			fill.Size = UDim2.fromScale(math.max(0.04, amount), 1)
		end
		UI.text({ Text = value, TextColor3 = if amount then Color3.new(1, 1, 1) else UI.Ink, TextSize = 25, Size = UDim2.fromOffset(350, if sub then 38 else 68), Position = UDim2.fromOffset(470, if sub then 5 else 2), Weight = Enum.FontWeight.Heavy, ZIndex = 5, Parent = r }, if amount then 3 else 0)
		if sub then
			UI.text({ Text = sub, TextColor3 = BROWN, TextSize = 18, Size = UDim2.fromOffset(350, 24), Position = UDim2.fromOffset(470, 39), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = r }, 0)
		end
		UI.button({ Position = UDim2.fromOffset(840, 7), Size = UDim2.fromOffset(66, 58), ZIndex = 3, Parent = r }, UI.Purple, "▶", right, 26)
	end
	local count = #Sound.Tracks
	local function track(step)
		conf.music = (conf.music - 1 + step) % count + 1
		Sound.setTrack(conf.music)
		save()
	end
	local function volume(key, step)
		conf[key] = math.clamp(math.floor((conf[key] + step) * 10 + 0.5) / 10, 0, 1)
		save()
		Sound.play("coin")
	end
	local function toggle()
		conf.fast = not conf.fast
		save()
	end
	local t = Sound.Tracks[conf.music] or Sound.Tracks[1]
	row(1, "🎵 배경음악", `{conf.music}. {t.name}`, function() track(-1) end, function() track(1) end, t.mood)
	row(2, "🔊 음악 크기", `{math.floor(conf.musicVolume * 100 + 0.5)}%`, function() volume("musicVolume", -0.1) end, function() volume("musicVolume", 0.1) end, nil, conf.musicVolume)
	row(3, "💥 효과음 크기", `{math.floor(conf.sfxVolume * 100 + 0.5)}%`, function() volume("sfxVolume", -0.1) end, function() volume("sfxVolume", 0.1) end, nil, conf.sfxVolume)
	row(4, "🎬 컷신 속도", if conf.fast then "빠르게 (약 2배)" else "보통", toggle, toggle)
	UI.button({ Position = UDim2.fromOffset(6, 344), Size = UDim2.fromOffset(330, 70), Parent = root }, UI.Blue, "📖 오프닝 다시 보기", function()
		Panels.close()
		if Panels.onReplay then
			Panels.onReplay()
		end
	end, 26)
end

local DRAW = {
	hammer = function() shop("hammer") end, trail = function() shop("trail") end,
	index = index, bag = bag, treasure = treasure, settings = settings,
}

function Panels.redraw()
	if Panels.current then
		local scroll = nil
		local old = body and body:FindFirstChildOfClass("ScrollingFrame")
		if old then
			scroll = old.CanvasPosition
		end
		DRAW[Panels.current]()
		local new = body:FindFirstChildOfClass("ScrollingFrame")
		if new and scroll then
			task.defer(function()
				task.wait()
				if new.Parent then
					new.CanvasPosition = scroll
				end
			end)
		end
	end
end

Net.onSync = Panels.redraw
Net.onChange(function(s)
	if watching and SHOP[Panels.current or ""] and (s.cash >= watching.cost) ~= watching.can then
		Panels.redraw()
	end
end)

function Panels.open(name)
	if Panels.current == name then
		return
	end
	Panels.current = name
	selected = nil
	DRAW[name]()
	UI.pop(frame, 0.7, 0.3)
	Sound.play("swish", 1.3, 0.6)
end

function Panels.close()
	Panels.current = nil
	box.Visible = false
	Hud.compact(false)
	if frame then
		frame:Destroy()
		frame, body = nil, nil
	end
end

function Panels.toggle(name)
	if Panels.current == name then
		Panels.close()
	else
		Panels.open(name)
	end
end

-- 꼬 사장이 말하는 큰 안내 창 (자리 비운 동안의 수입, 튜토리얼 마무리)
local popupScreen = UI.screen("Popup", 30)
function Panels.popup(title, lines, button, onClose, word, buttonWord)
	Hud.clearToasts()
	local holder = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(760, 190 + #lines * 62), Parent = popupScreen }))
	local g = UI.group({ Size = UDim2.fromScale(1, 1), Parent = holder })
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Active = true, Parent = g }, UI.Cream, 0.95)
	UI.icon("i_boss", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 62), Size = UDim2.fromOffset(196, 196), Rotation = -8, ZIndex = 4, Parent = p }, "🐔")
	UI.word(word or "", title, 78, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 30, 0, 8), ZIndex = 3, Parent = p }, 560)
	for i, line in lines do
		UI.text({ Text = line, TextColor3 = UI.Ink, TextSize = 25, TextWrapped = true, Size = UDim2.new(1, -90, 0, 56), Position = UDim2.fromOffset(45, 88 + (i - 1) * 60), ZIndex = 3, Parent = p }, 0)
	end
	UI.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(280, 72), ZIndex = 3, Parent = p }, UI.Green, button, function()
		holder:Destroy()
		if onClose then
			onClose()
		end
	end, 36, buttonWord)
	UI.pop(g, 0.6, 0.35)
	return holder
end

-- 목장이 꽉 찼을 때: 자리 넓히기 / 약한 펫과 바꾸기 / 가방에 넣기
function Panels.full(place)
	if popupScreen:FindFirstChild("Full") then
		return
	end
	local s = Net.state
	local cost = Formulas.slotCost(s.slots)
	local max = s.slots >= Config.MaxSlots
	local holder = UI.autoScale(UI.group({ Name = "Full", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.97, 0), Size = UDim2.fromOffset(720, 262), Parent = popupScreen }))
	local g = UI.group({ Size = UDim2.fromScale(1, 1), Parent = holder })
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Active = true, Parent = g }, UI.Cream, 0.9)
	UI.icon("i_boss_shock", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20, 46), Size = UDim2.fromOffset(150, 150), Rotation = -8, ZIndex = 4, Parent = p }, "🐔")
	UI.word("t_full", "목장이 꽉 찼다!", 66, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 20, 0, 8), ZIndex = 3, Parent = p }, 520)
	UI.text({ Text = `목장에 펫이 {s.placedCount} / {s.slotsTotal}마리 있어요`, TextColor3 = BROWN, TextSize = 21, Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(20, 78), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = p }, 0)
	local function close()
		holder:Destroy()
	end
	UI.button({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(58, 60), ZIndex = 5, Parent = p }, UI.Red, "✕", close, 28)
	UI.button({ Name = "Expand", Position = UDim2.fromOffset(24, 116), Size = UDim2.fromOffset(326, 72), ZIndex = 3, Parent = p }, if max or s.cash < cost then UI.Gray else UI.Green, if max then "자리 최대" else `자리 +1  ${Format.short(cost)}`, function()
		if act("buy", "slot") then
			close()
			place(false)
		end
	end, 31)
	UI.button({ Name = "Swap", Position = UDim2.fromOffset(364, 116), Size = UDim2.fromOffset(332, 72), ZIndex = 3, Parent = p }, UI.Orange, "약한 펫과 바꾸기", function()
		close()
		place(true)
	end, 27, "b_swap")
	UI.button({ Name = "Keep", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(240, 48), ZIndex = 3, Parent = p }, UI.Gray, "가방에 넣기", function()
		close()
		act("stow")
	end, 20, "b_keep")
	UI.pop(g, 0.5, 0.3)
end

return Panels
