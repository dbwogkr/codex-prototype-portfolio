-- 창: 망치 공방, 꼬리빛 가게, 도감, 펫 가방, 보물, 설정
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EggBuilder = require(Shared:WaitForChild("EggBuilder"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Hatch = require(script.Parent:WaitForChild("Hatch"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Net = require(script.Parent:WaitForChild("Net"))
local Props = require(script.Parent:WaitForChild("Props"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Panels = { current = nil, onReplay = nil }
local screen = UI.screen("Panels", 20)
local box = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(940, 540), Visible = false, Parent = screen }))
local BROWN = Color3.fromRGB(122, 104, 132)
local body, frame
local selected = nil
local watching = nil -- 가게에서 다음에 살 물건: 돈이 모이면 버튼 색을 바꿉니다.

local function open(title, sub, color)
	if frame then
		frame:Destroy()
	end
	frame = UI.panel({ Size = UDim2.fromScale(1, 1), Active = true, Parent = box }, UI.Cream)
	local head = UI.panel({ Size = UDim2.new(1, 0, 0, 76), Parent = frame }, color)
	UI.text({ Text = title, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(420, 76), Position = UDim2.fromOffset(26, 0), Weight = Enum.FontWeight.Heavy, Parent = head }, 4)
	UI.text({ Text = sub, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(500, 76), Position = UDim2.new(1, -590, 0, 0), Parent = head }, 2.5)
	UI.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(52, 52), Parent = head }, Color3.fromRGB(245, 80, 90), "✕", function()
		Panels.close()
	end, 28)
	body = UI.group({ Position = UDim2.fromOffset(18, 92), Size = UDim2.new(1, -36, 1, -108), Parent = frame })
	box.Visible = true
	Hud.compact(true)
	return body
end

local function scroller(props, horizontal)
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = 10
	props.ScrollBarImageColor3 = UI.Purple
	props.ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	props.AutomaticCanvasSize = if horizontal then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
	props.CanvasSize = UDim2.new()
	return UI.make("ScrollingFrame", props, {
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14) }),
	})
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
		Hud.toast(value, Color3.fromRGB(235, 90, 100))
	end
	return ok
end

---------------------------------------------------------------- 가게
local SHOP = {
	hammer = { title = "망치 공방", sub = "주사위 눈의 합만큼 행운이 커져요", color = Color3.fromRGB(255, 122, 122), list = Config.Hammers, owned = "hammerOwned", equipped = "hammer" },
	trail = { title = "꼬리빛 가게", sub = "모루 훈련 경험치를 곱해 줘요", color = Color3.fromRGB(120, 170, 255), list = Config.Trails, owned = "trailOwned", equipped = "trail" },
}

local function trailPreview(index)
	local t = Config.Trails[index]
	local egg = EggBuilder.build(0)
	for _, p in egg:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			p.Color = p.Color:Lerp(t.a, 0.55)
		end
	end
	for i = 1, 7 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * (4.2 - i * 0.5)
		p.Color = t.a:Lerp(t.b, i / 7)
		p.Material = Enum.Material.Neon
		p.Transparency = 0.1 + i * 0.09
		p.CFrame = CFrame.new(-i * 0.55, 3 + i * 1.15, 1 + i * 0.2)
		p.Anchored = true
		p.Parent = egg
	end
	return egg
end

local function shop(kind)
	local def, s = SHOP[kind], Net.state
	local root = open(def.title, def.sub, def.color)
	local list = scroller({ Size = UDim2.fromScale(1, 1), Parent = root }, true)
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local owned = s[def.owned]
	local upcoming = def.list[owned + 1]
	watching = if upcoming then { cost = upcoming.cost, can = s.cash >= upcoming.cost } else nil
	for i, item in def.list do
		local have, nextUp = i <= owned, i == owned + 1
		local card = UI.panel({ LayoutOrder = i, Size = UDim2.fromOffset(236, 392), Parent = list }, if have then Color3.fromRGB(236, 255, 226) elseif nextUp then Color3.new(1, 1, 1) else Color3.fromRGB(226, 220, 228))
		UI.text({ Text = item.name, TextColor3 = UI.Ink, TextSize = 28, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 10), Parent = card }, 0)
		UI.view(if kind == "hammer" then Props.tool(i) else trailPreview(i), { Size = UDim2.fromOffset(200, 170), Position = UDim2.fromOffset(18, 50), Parent = card }, 208, if kind == "hammer" and i == 7 then 0.62 else 1)
		local power = UI.panel({ Position = UDim2.fromOffset(18, 228), Size = UDim2.fromOffset(200, 42), Parent = card }, UI.Ink)
		UI.text({ Text = if kind == "hammer" then `🎲 주사위 {item.dice}개` else `경험치 ×{item.mult}`, TextColor3 = UI.Yellow, TextSize = 24, Parent = power }, 0)
		UI.text({ Text = if kind == "hammer" then item.desc else "떨어지는 알과 내 뒤에 남아요", TextColor3 = BROWN, TextSize = 17, TextWrapped = true, Size = UDim2.new(1, -24, 0, 44), Position = UDim2.fromOffset(12, 274), Weight = Enum.FontWeight.Bold, Parent = card }, 0)
		local text, color, click
		if s[def.equipped] == i then
			text, color = "사용 중", UI.Gray
		elseif have then
			text, color = "사용하기", UI.Blue
			click = function()
				act("equip", { kind = kind, index = i })
			end
		elseif nextUp then
			text, color = `${Format.short(item.cost)}`, if s.cash >= item.cost then UI.Green else Color3.fromRGB(235, 110, 110)
			click = function()
				if act("buy", kind, `{Format.josa(item.name, "을", "를")} 손에 넣었어요!`) then
					Sound.play("win")
				end
			end
		else
			text, color = `🔒 ${Format.short(item.cost)}`, UI.Gray
		end
		local buy = UI.button({ Name = "Buy", Position = UDim2.fromOffset(18, 324), Size = UDim2.fromOffset(200, 54), Parent = card }, color, text, click, 26)
		if nextUp and s.cash >= item.cost then -- 지금 살 수 있는 물건은 테두리가 반짝입니다.
			local glow = buy.UIStroke
			glow.Color = UI.Yellow
			TweenService:Create(glow, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 8 }):Play()
		end
	end
	local start = Vector2.new(math.max(0, (owned - 1) * 252), 0)
	task.defer(function() -- 카드가 배치된 다음에 스크롤을 옮깁니다.
		list.CanvasPosition = start
	end)
end

---------------------------------------------------------------- 도감
local function index()
	local s = Net.state
	local found = 0
	for _ in s.seen do
		found += 1
	end
	local root = open("도감", `{found} / 35 발견  ·  1종마다 돈 +{Config.IndexBonus * 100}% (지금 +{math.floor(found * Config.IndexBonus * 100 + 0.5)}%)`, UI.Blue)
	local list = scroller({ Size = UDim2.fromScale(1, 1), Parent = root })
	UI.make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for l, layer in Config.Layers do
		local open_ = s.bestLayer >= l
		local row = UI.panel({ LayoutOrder = l, Size = UDim2.new(1, -14, 0, 206), Parent = list }, layer.wall:Lerp(layer.accent, 0.25))
		UI.text({ Text = `{l}층  {layer.name}`, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(500, 34), Position = UDim2.fromOffset(16, 4), Parent = row }, 3)
		UI.text({ Text = if open_ then layer.egg else `{Format.comma(layer.depth)} m 부터`, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(300, 34), Position = UDim2.new(1, -316, 0, 4), Parent = row }, 2.5)
		for r = 1, 5 do
			local seen = s.seen[Formulas.speciesKey(l, r)] == true
			local rarity = Config.Rarities[r]
			local cell = UI.panel({ Position = UDim2.fromOffset(14 + (r - 1) * 171, 40), Size = UDim2.fromOffset(160, 154), Parent = row }, if seen then Color3.new(1, 1, 1) else Color3.fromRGB(120, 112, 130))
			cell.UIStroke.Color = if seen then UI.shade(rarity.color, -0.25) else UI.Ink
			UI.view(PetBuilder.build(l, r, { silhouette = not seen }), { Size = UDim2.fromOffset(150, 96), Position = UDim2.fromOffset(5, 4), Parent = cell }, 200)
			UI.text({ Text = if seen then Config.Pets[l][r] else "???", TextSize = 20, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 98), Parent = cell }, 2.5)
			UI.text({ Text = `{rarity.name} · {if r == 1 then "기본" else `{Format.comma(1 / rarity.chance)}분의 1`}`, TextColor3 = rarity.color, TextSize = 16, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 124), Parent = cell }, 2)
		end
	end
end

---------------------------------------------------------------- 펫 가방
local BAG_SHOWN = 60
local function bag()
	local s = Net.state
	local pets = s.pets or {}
	local root = open("내 펫", `가방 {#pets} / {Config.BagLimit}  ·  목장 자리 {math.min(#pets, s.slotsTotal)} / {s.slotsTotal}`, UI.Pink)
	local list = scroller({ Size = UDim2.new(1, 0, 1, -86), Parent = root })
	UI.make("UIGridLayout", { CellSize = UDim2.fromOffset(134, 142), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local chosen = nil
	for i, pet in pets do
		if pet.id == selected then
			chosen = { pet = pet, placed = i <= s.slotsTotal }
		end
		if i > BAG_SHOWN then
			continue
		end
		local income = Formulas.petIncome(pet.l, pet.r, pet.v, pet.z) * (1 + s.boosts.cash)
		local cell = UI.make("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = if pet.id == selected then Color3.fromRGB(255, 240, 180) else Color3.new(1, 1, 1), Parent = list })
		UI.corner(14).Parent = cell
		UI.stroke(UI.shade(Config.Rarities[pet.r].color, -0.2), 4, true).Parent = cell
		UI.view(PetBuilder.build(pet.l, pet.r, { variant = pet.v }), { Size = UDim2.fromOffset(120, 88), Position = UDim2.fromOffset(7, 6), Parent = cell }, 205)
		UI.text({ Text = `${Format.short(income)}/초`, TextColor3 = UI.Green, TextSize = 20, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 94), Parent = cell }, 2.5)
		UI.text({ Text = (if pet.lock then "🔒 " else "") .. (if i <= s.slotsTotal then "목장" else "가방"), TextColor3 = BROWN, TextSize = 15, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 119), Weight = Enum.FontWeight.Bold, Parent = cell }, 0)
		cell.Activated:Connect(function()
			Sound.play("click", 1.2)
			selected = pet.id
			Panels.redraw()
		end)
	end
	local foot = UI.group({ Position = UDim2.new(0, 0, 1, -72), Size = UDim2.new(1, 0, 0, 72), Parent = root })
	if chosen then
		local pet = chosen.pet
		UI.text({ RichText = true, Text = Hatch.richName(pet), TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(400, 36), Position = UDim2.fromOffset(8, 2), Parent = foot }, 3)
		UI.text({ Text = `{Config.Rarities[pet.r].name} · {Hatch.odds(Formulas.oddsOf(pet.r, pet.v, pet.z))}`, TextColor3 = BROWN, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(400, 28), Position = UDim2.fromOffset(8, 38), Weight = Enum.FontWeight.Bold, Parent = foot }, 0)
		UI.button({ Position = UDim2.new(1, -470, 0, 8), Size = UDim2.fromOffset(130, 56), Parent = foot }, UI.Yellow, if pet.lock then "잠금 해제" else "잠그기", function()
			act("lock", pet.id)
		end, 22)
		local value = Formulas.sellValue(Formulas.petIncome(pet.l, pet.r, pet.v, pet.z))
		local can = not chosen.placed and not pet.lock
		UI.button({ Position = UDim2.new(1, -326, 0, 8), Size = UDim2.fromOffset(150, 56), Parent = foot }, if can then UI.Orange else UI.Gray, `판매 ${Format.short(value)}`, function()
			if chosen.placed then
				Hud.toast("목장에 있는 펫은 팔 수 없어요")
			elseif act("sell", pet.id) then
				selected = nil
			end
		end, 22)
	else
		UI.text({ Text = "잘 버는 펫이 자동으로 목장에 놓여요.\n펫을 누르면 자세히 볼 수 있어요.", TextColor3 = BROWN, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(440, 60), Position = UDim2.fromOffset(8, 6), Weight = Enum.FontWeight.Bold, Parent = foot }, 0)
		UI.button({ Position = UDim2.new(1, -420, 0, 8), Size = UDim2.fromOffset(244, 56), Parent = foot }, UI.Orange, "남는 펫 모두 팔기", function()
			act("sell", "rest", function(v)
				return `{v.sold}마리를 ${Format.short(v.earned)} 에 팔았어요`
			end)
		end, 22)
	end
	local full = s.slots >= Config.MaxSlots
	local cost = Formulas.slotCost(s.slots)
	UI.button({ Position = UDim2.new(1, -164, 0, 8), Size = UDim2.fromOffset(160, 56), Parent = foot }, if full then UI.Gray elseif s.cash >= cost then UI.Green else Color3.fromRGB(235, 110, 110), if full then "자리 최대" else `자리+1 ${Format.short(cost)}`, function()
		act("buy", "slot", "목장이 한 칸 넓어졌어요")
	end, 21)
end

---------------------------------------------------------------- 보물
local function treasure()
	local s = Net.state
	local n = 0
	for _ in s.treasures do
		n += 1
	end
	local root = open("보물", `{n} / 7 발견  ·  한 번 찾으면 효과가 영원히 유지돼요`, UI.Purple)
	UI.make("UIGridLayout", { CellSize = UDim2.fromOffset(212, 200), CellPadding = UDim2.fromOffset(16, 16), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = root })
	for i, t in Config.Treasures do
		local have = s.treasures[tostring(i)] == true
		local card = UI.panel({ LayoutOrder = i, Parent = root }, if have then Color3.fromRGB(255, 244, 206) else Color3.fromRGB(206, 198, 214))
		if have then
			UI.view(Props.treasure(i), { Size = UDim2.fromOffset(140, 104), Position = UDim2.fromOffset(36, 6), Parent = card }, 200)
		else
			UI.text({ Text = "?", TextSize = 78, Size = UDim2.new(1, 0, 0, 108), Position = UDim2.fromOffset(0, 4), Weight = Enum.FontWeight.Heavy, Parent = card }, 4)
		end
		UI.text({ Text = if have then t.name else `{i}층의 보물`, TextSize = 24, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 112), Parent = card }, 3)
		UI.text({ Text = if have then t.desc else `{Config.Layers[i].name}까지 내려가면\n25번에 1번꼴로 나와요`, TextColor3 = if have then Color3.fromRGB(60, 150, 70) else BROWN, TextSize = 17, Size = UDim2.new(1, -8, 0, 44), Position = UDim2.fromOffset(4, 148), Weight = Enum.FontWeight.Bold, Parent = card }, 0)
	end
end

---------------------------------------------------------------- 설정
local function settings()
	local s = Net.state
	local conf = s.settings
	local root = open("설정", "음악은 바로 들으면서 고를 수 있어요", UI.Gray)
	local function save()
		Sound.setVolume(conf.musicVolume, conf.sfxVolume)
		task.spawn(Net.call, "settings", conf)
		Panels.redraw()
	end
	local function row(i, title, value, left, right, sub)
		local r = UI.panel({ Position = UDim2.fromOffset(6, (i - 1) * 84 + 4), Size = UDim2.new(1, -12, 0, 72), Parent = root }, Color3.new(1, 1, 1))
		UI.text({ Text = title, TextColor3 = UI.Ink, TextSize = 25, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(260, 72), Position = UDim2.fromOffset(22, 0), Parent = r }, 0)
		UI.button({ Position = UDim2.fromOffset(330, 11), Size = UDim2.fromOffset(56, 50), Parent = r }, UI.Purple, "◀", left, 24)
		UI.text({ Text = value, TextColor3 = UI.Ink, TextSize = 25, Size = UDim2.fromOffset(410, if sub then 40 else 72), Position = UDim2.fromOffset(392, if sub then 6 else 0), Parent = r }, 0)
		if sub then
			UI.text({ Text = sub, TextColor3 = BROWN, TextSize = 17, Size = UDim2.fromOffset(410, 24), Position = UDim2.fromOffset(392, 42), Weight = Enum.FontWeight.Bold, Parent = r }, 0)
		end
		UI.button({ Position = UDim2.fromOffset(808, 11), Size = UDim2.fromOffset(56, 50), Parent = r }, UI.Purple, "▶", right, 24)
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
	row(1, "배경음악", `{conf.music}. {t.name}`, function() track(-1) end, function() track(1) end, t.mood)
	row(2, "음악 크기", `{math.floor(conf.musicVolume * 100 + 0.5)}%`, function() volume("musicVolume", -0.1) end, function() volume("musicVolume", 0.1) end)
	row(3, "효과음 크기", `{math.floor(conf.sfxVolume * 100 + 0.5)}%`, function() volume("sfxVolume", -0.1) end, function() volume("sfxVolume", 0.1) end)
	row(4, "컷신 속도", if conf.fast then "빠르게 (약 2배)" else "보통", toggle, toggle)
	UI.button({ Position = UDim2.fromOffset(6, 352), Size = UDim2.fromOffset(280, 62), Parent = root }, UI.Blue, "🎬 오프닝 다시 보기", function()
		Panels.close()
		if Panels.onReplay then
			Panels.onReplay()
		end
	end, 23)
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

-- 큰 안내 창 (자리 비운 동안의 수입, 튜토리얼 마무리)
local popupScreen = UI.screen("Popup", 30)
function Panels.popup(title, lines, button, onClose)
	Hud.clearToasts()
	local holder = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 170 + #lines * 62), Parent = popupScreen }))
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Active = true, Parent = holder }, UI.Cream)
	UI.text({ Text = title, TextColor3 = UI.Yellow, TextSize = 40, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 12), Weight = Enum.FontWeight.Heavy, Parent = p }, 4)
	for i, line in lines do
		UI.text({ Text = line, TextColor3 = UI.Ink, TextSize = 25, TextWrapped = true, Size = UDim2.new(1, -60, 0, 56), Position = UDim2.fromOffset(30, 80 + (i - 1) * 62), Parent = p }, 0)
	end
	UI.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(260, 62), Parent = p }, UI.Green, button, function()
		holder:Destroy()
		if onClose then
			onClose()
		end
	end, 30)
	UI.pop(p, 0.6, 0.35)
	return holder
end

return Panels
