-- 기본 화면. 부품의 자리와 크기는 참고 영상에서 잰 비율을 따릅니다.
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Hud = { onMain = nil, onAuto = nil, onMenu = nil, onSkipTutorial = nil, onHotbar = nil, onOffer = nil }
local screen = UI.screen("Hud", 10)
local toastScreen = UI.screen("Toast", 60)
local LEFT = Enum.TextXAlignment.Left
local ARROW_TURN = if Art.hasImages then -90 else 0 -- 화살표 그림이 오른쪽을 보게 하는 회전값

-- 자리는 화면 비율(%)로, 크기는 1280×720 기준 단위로 적습니다.
local function at(x, y)
	return UDim2.fromScale(x / 100, y / 100)
end
local MID = Vector2.new(0.5, 0.5)
local HEAVY = Enum.FontWeight.Heavy
local WHITE = Color3.new(1, 1, 1)

---------------------------------------------------------------- 왼쪽 아래: 힘과 돈
local stats = UI.autoScale(UI.group({ Name = "Stats", AnchorPoint = Vector2.new(0, 1), Position = at(1.2, 96.5), Size = UDim2.fromOffset(330, 104), Parent = screen }))
UI.icon("i_arm", { Position = UDim2.fromOffset(-6, -6), Size = UDim2.fromOffset(60, 60), Parent = stats }, "💪")
local powerText = UI.text({ Name = "Power", Text = "1", TextSize = 40, TextColor3 = UI.Orange, TextXAlignment = LEFT, Size = UDim2.fromOffset(200, 50), Position = UDim2.fromOffset(52, 0), Weight = HEAVY, Parent = stats }, 4.5)
local _, xpFill = UI.bar({ Name = "Xp", Position = UDim2.fromOffset(54, 42), Size = UDim2.fromOffset(120, 12), ZIndex = 2, Parent = stats }, Color3.fromRGB(70, 48, 116), UI.Orange)
UI.icon("i_coin", { Position = UDim2.fromOffset(-8, 48), Size = UDim2.fromOffset(62, 62), Parent = stats }, "💰")
local cashText = UI.text({ Name = "Cash", Text = "$0", TextColor3 = Color3.fromRGB(125, 240, 90), TextSize = 42, TextXAlignment = LEFT, Size = UDim2.fromOffset(260, 50), Position = UDim2.fromOffset(52, 54), Weight = HEAVY, Parent = stats }, 4.5)
local rateText = UI.text({ Name = "Rate", TextColor3 = UI.Yellow, TextSize = 25, TextXAlignment = LEFT, Size = UDim2.fromOffset(200, 40), Position = UDim2.fromOffset(110, 60), Weight = HEAVY, Parent = stats }, 3.5)

---------------------------------------------------------------- 왼쪽: 네모 버튼 네 개를 빈틈없이
local badges = {}
local leftMenu = UI.autoScale(UI.group({ Name = "LeftMenu", AnchorPoint = Vector2.new(0, 0.5), Position = at(0.3, 50.2), Size = UDim2.fromOffset(100, 404), Parent = screen }))
local function badgeOn(parent, name, position)
	local badge = UI.panel({ Name = "Badge", AnchorPoint = MID, Position = position, Size = UDim2.fromOffset(36, 36), Visible = false, ZIndex = 5, Parent = parent }, UI.Red, 0.4)
	UI.text({ Name = "Count", Text = "N", TextSize = 21, Weight = HEAVY, ZIndex = 6, Parent = badge }, 2.5)
	badges[name] = badge
end
for i, item in { { "shop", "i_stall_red", "🏪", "상점", UI.Coral }, { "index", "i_book", "📖", "도감", UI.Blue }, { "home", "i_arch", "🏠", "목장", UI.Orange }, { "treasure", "i_chest", "💎", "보물", UI.Purple } } do
	local b = UI.button({ Name = item[1], Position = UDim2.fromOffset(0, (i - 1) * 101), Size = UDim2.fromOffset(100, 100), Parent = leftMenu }, item[5], item[4], function()
		if Hud.onMenu then
			Hud.onMenu(item[1])
		end
	end, 24, "m_" .. item[1])
	b.Label.Position = UDim2.fromScale(0, 0.32)
	local word = b:FindFirstChild("Word")
	if word then
		word.Position = UDim2.new(0.5, 0, 1, -23)
	end
	UI.icon(item[2], { Name = "Icon", AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(76, 76), ZIndex = 2, Parent = b }, item[3])
	badgeOn(b, item[1], UDim2.new(1, -12, 0, 12))
end
local treasureCount = UI.pill({ AnchorPoint = MID, Position = UDim2.fromOffset(40, 308), Size = UDim2.fromOffset(70, 28), ZIndex = 6, Parent = leftMenu }, UI.Night, 0.4)
local treasureText = UI.text({ Name = "Found", Text = "0/7", TextSize = 18, Weight = HEAVY, ZIndex = 7, Parent = treasureCount }, 2.5)

---------------------------------------------------------------- 오른쪽 위: 설정
local corner = UI.autoScale(UI.group({ Name = "Corner", AnchorPoint = Vector2.new(1, 0), Position = at(99.6, 1.2), Size = UDim2.fromOffset(40, 40), Parent = screen }))
local gear = UI.make("TextButton", { Name = "settings", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = corner })
UI.icon("i_gear", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 46), Parent = gear }, "⚙️")
gear.Activated:Connect(function()
	Sound.play("click", 1.1)
	if Hud.onMenu then
		Hud.onMenu("settings")
	end
end)

---------------------------------------------------------------- 아래 가운데: 큰 버튼 (너비 27.5%, 높이 15%) 과 자동
local dock = UI.autoScale(UI.group({ Name = "Dock", AnchorPoint = MID, Position = at(49.8, 81), Size = UDim2.fromOffset(352, 111), Parent = screen }))
local mainBox = UI.group({ Name = "Main", Size = UDim2.fromScale(1, 1), Parent = dock })
local mainButton, _ = UI.button({ Name = "Big", Size = UDim2.fromOffset(352, 111), Parent = mainBox }, UI.Orange, "내리쳐!", function()
	if Hud.onMain then
		Hud.onMain()
	end
end, 44, "b_smash")
local mainIcon = UI.icon("i_egg_moss_shock", { Name = "Icon", AnchorPoint = MID, Position = UDim2.fromOffset(44, 50), Size = UDim2.fromOffset(122, 122), Rotation = -8, ZIndex = 5, Parent = mainButton }, "🥚")
local keyChip = UI.panel({ AnchorPoint = MID, Position = UDim2.new(1, -34, 0.5, -3), Size = UDim2.fromOffset(44, 44), ZIndex = 6, Parent = mainButton }, Color3.fromRGB(92, 70, 60), 0.4)
UI.text({ Text = "E", TextSize = 23, Weight = HEAVY, ZIndex = 7, Parent = keyChip }, 0)
keyChip.Visible = UserInputService.KeyboardEnabled
local priceTag = UI.pill({ Name = "PriceTag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(280, 48), Visible = false, ZIndex = 7, Parent = mainButton }, UI.Night, 0.7)
local priceText = UI.text({ Name = "Price", TextColor3 = UI.Yellow, TextSize = 27, Weight = HEAVY, ZIndex = 8, Parent = priceTag }, 3)
local autoBox = UI.autoScale(UI.group({ Name = "AutoBox", AnchorPoint = MID, Position = at(68.9, 81.3), Size = UDim2.fromOffset(100, 100), Visible = false, Parent = screen }))
local autoButton = UI.button({ Name = "Auto", Size = UDim2.fromOffset(100, 100), Parent = autoBox }, UI.Red, "자동", function()
	if Hud.onAuto then
		Hud.onAuto()
	end
end, 22, "b_auto")
UI.icon("i_auto", { Name = "Icon", AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(62, 62), ZIndex = 2, Parent = autoButton }, "🔁")
local autoText = UI.text({ Name = "Price", TextSize = 20, TextColor3 = UI.Yellow, Size = UDim2.new(1, 40, 0, 26), Position = UDim2.new(0, -20, 0, -26), Weight = HEAVY, Parent = autoButton }, 3)
autoButton.Label.Position = UDim2.fromScale(0, 0.3)
if autoButton:FindFirstChild("Word") then
	autoButton.Word.Position = UDim2.new(0.5, 0, 1, -24)
end

---------------------------------------------------------------- 맨 아래: 아직 놓지 않은 펫 칸
local hotbar = UI.autoScale(UI.group({ Name = "Hotbar", AnchorPoint = Vector2.new(0.5, 1), Position = at(50, 100), Size = UDim2.fromOffset(400, 56), Parent = screen }))
local hotKey = nil
function Hud.pets(s)
	local list = {}
	for _, pet in s.pets or {} do
		if not pet.at and #list < 5 then
			table.insert(list, pet)
		end
	end
	local key = tostring(s.held)
	for _, pet in list do
		key ..= `,{pet.id}`
	end
	if key == hotKey then
		return
	end
	hotKey = key
	UI.reset(hotbar)
	for i, pet in list do
		local held = pet.id == s.held
		local cell = UI.make("TextButton", { Name = `Slot{i}`, Text = "", AutoButtonColor = false, BackgroundColor3 = if held then UI.Yellow else Color3.fromRGB(60, 60, 60), BackgroundTransparency = if held then 0.25 else 0.45, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (i - (#list + 1) / 2) * 64, 0, 0), Size = UDim2.fromOffset(60, 56), Parent = hotbar }, { UI.corner(8) })
		UI.petIcon(pet.l, pet.r, pet.v, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(50, 50), Parent = cell })
		UI.text({ Text = tostring(i), TextSize = 16, Size = UDim2.fromOffset(16, 18), Position = UDim2.fromOffset(4, 2), Weight = HEAVY, ZIndex = 3, Parent = cell }, 2)
		cell.Activated:Connect(function()
			Sound.play("click", 1.2)
			if Hud.onHotbar then
				Hud.onHotbar(pet.id, held)
			end
		end)
	end
end

---------------------------------------------------------------- 오른쪽: 선물, 펫, 날씨
local giftBox = UI.autoScale(UI.group({ Name = "GiftBox", AnchorPoint = MID, Position = at(95.1, 32.6), Size = UDim2.fromOffset(110, 110), Parent = screen }))
local giftButton = UI.make("TextButton", { Name = "Gift", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = giftBox })
local giftIcon = UI.icon("i_gift", { AnchorPoint = MID, Position = UDim2.fromOffset(55, 40), Size = UDim2.fromOffset(98, 98), Parent = giftButton }, "🎁")
local giftPill = UI.pill({ AnchorPoint = MID, Position = UDim2.fromOffset(55, 92), Size = UDim2.fromOffset(92, 36), ZIndex = 3, Parent = giftButton }, UI.Green, 0.5)
local giftLabel = UI.text({ Name = "Label", Text = "5:00", TextSize = 23, Weight = HEAVY, ZIndex = 4, Parent = giftPill }, 3)
giftButton.Activated:Connect(function()
	Hud.gift()
end)
function Hud.gift()
	if Net.state.giftSeconds < Config.GiftSeconds then
		Hud.toast(`선물까지 {Format.clock(Config.GiftSeconds - Net.state.giftSeconds)} 남았어요`)
		return
	end
	local ok, reward = Net.call("gift")
	if ok then
		Sound.play("win")
		Hud.toast(`선물 상자에서 ${Format.short(reward)} 을 받았어요!`, UI.Green)
	end
end
local petBox = UI.autoScale(UI.group({ Name = "PetBox", AnchorPoint = MID, Position = at(94.8, 50), Size = UDim2.fromOffset(118, 118), Parent = screen }))
local petButton = UI.make("TextButton", { Name = "bag", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = petBox })
local circle = UI.icon("u_circle", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(110, 226, 205), Parent = petButton }, "")
if not Art.hasImages then
	circle.BackgroundTransparency = 0
	circle.BackgroundColor3 = Color3.fromRGB(110, 226, 205)
	UI.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = circle })
end
UI.icon("i_paw", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(84, 84), ZIndex = 2, Parent = petButton }, "🐾")
UI.word("m_bag", "펫", 34, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 0), ZIndex = 2, Parent = petButton }, 90)
badgeOn(petButton, "bag", UDim2.new(1, -14, 0, 14))
petButton.Activated:Connect(function()
	Sound.play("click", 1.1)
	if Hud.onMenu then
		Hud.onMenu("bag")
	end
end)
local sky = UI.autoScale(UI.group({ Name = "Weather", AnchorPoint = Vector2.new(1, 0.5), Position = at(98.6, 78.6), Size = UDim2.fromOffset(150, 126), Parent = screen }))
local skyIcon = UI.icon("i_egg_plain", { AnchorPoint = MID, Position = UDim2.fromOffset(108, 30), Size = UDim2.fromOffset(62, 62), Parent = sky }, "🌦️")
local skyName = UI.text({ Name = "Name", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -4, 0, 26), Position = UDim2.fromOffset(0, 66), Weight = HEAVY, Parent = sky }, 3)
local skyTime = UI.text({ Name = "Time", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -4, 0, 28), Position = UDim2.fromOffset(0, 92), Weight = HEAVY, Parent = sky }, 3)
local WEATHER_ICON = { "i_egg_plain", "i_coin", "u_star5" }
local shownWeather = nil
function Hud.weather(name, index, seconds, active)
	if shownWeather ~= name then
		shownWeather = name
		skyIcon:Destroy()
		skyIcon = UI.icon(WEATHER_ICON[index], { AnchorPoint = MID, Position = UDim2.fromOffset(108, 30), Size = UDim2.fromOffset(62, 62), ImageColor3 = if index == 3 then UI.Yellow else WHITE, Parent = sky }, "🌦️")
		skyName.Text = name
		skyName.TextColor3 = if active then UI.Yellow else Color3.fromRGB(190, 225, 255)
	end
	skyTime.Text = Format.clock(seconds)
end

---------------------------------------------------------------- 가야 할 곳이 화면 밖일 때: 좌우 화살표
local arrow = UI.autoScale(UI.group({ Name = "Arrow", AnchorPoint = MID, Size = UDim2.fromOffset(66, 66), Visible = false, ZIndex = 9, Parent = screen }))
UI.icon("u_arrow", { Name = "Icon", Size = UDim2.fromScale(1, 1), ImageColor3 = WHITE, ZIndex = 9, Parent = arrow }, "➡️")
function Hud.point(target)
	local camera = workspace.CurrentCamera
	if not target then
		arrow.Visible = false
		return
	end
	local spot, visible = camera:WorldToViewportPoint(target)
	local size = camera.ViewportSize
	if visible and spot.X > size.X * 0.14 and spot.X < size.X * 0.86 then
		arrow.Visible = false
		return
	end
	local rightSide = camera.CFrame:PointToObjectSpace(target).X > 0
	local bounce = math.abs(math.sin(os.clock() * 5)) * 0.012
	arrow.Visible = true
	arrow.Position = UDim2.fromScale(if rightSide then 0.822 + bounce else 0.172 - bounce, 0.475)
	arrow.Icon.Rotation = if rightSide then ARROW_TURN else ARROW_TURN + 180
end

---------------------------------------------------------------- 위 가운데: 안내 띠 (꼬 사장의 말, 또는 지금 살 수 있는 모루)
local goalBox = UI.autoScale(UI.group({ Name = "Goal", AnchorPoint = MID, Position = at(50, 9.6), Size = UDim2.fromOffset(384, 68), Parent = screen }))
local goalPanel = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = goalBox }, UI.Cream, 0.65)
local goalTitle = UI.text({ Name = "Title", TextColor3 = UI.Ink, TextSize = 21, TextXAlignment = LEFT, Size = UDim2.fromOffset(290, 26), Position = UDim2.fromOffset(88, 7), Weight = HEAVY, ZIndex = 3, Parent = goalPanel }, 0)
local goalSub = UI.text({ Name = "Sub", TextColor3 = Color3.fromRGB(120, 96, 140), TextSize = 14, TextXAlignment = LEFT, Size = UDim2.fromOffset(290, 18), Position = UDim2.fromOffset(88, 32), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = goalPanel }, 0)
local goalBar, goalFill = UI.bar({ Position = UDim2.fromOffset(88, 50), Size = UDim2.new(1, -104, 0, 10), ZIndex = 3, Parent = goalPanel }, Color3.fromRGB(232, 220, 200), UI.Green)
local face = UI.panel({ Name = "Boss", AnchorPoint = MID, Position = UDim2.fromOffset(38, 34), Size = UDim2.fromOffset(88, 88), Rotation = -3, ZIndex = 4, Parent = goalBox }, Color3.fromRGB(255, 200, 90), 0.6)
local bossIcon = UI.icon("i_boss", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(86, 86), ZIndex = 5, Parent = face }, "🐔")
local offerIcon = UI.icon("i_anvil", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(74, 74), Visible = false, ZIndex = 5, Parent = face }, "⚒️")
local offerButton = UI.button({ Name = "Offer", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, -3), Size = UDim2.fromOffset(96, 50), Visible = false, ZIndex = 5, Parent = goalPanel }, UI.Green, "", function()
	if Hud.onOffer then
		Hud.onOffer()
	end
end, 21)
-- 안내 건너뛰기 (첫 출근 동안만)
local skipBox = UI.group({ Name = "SkipTutorial", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 4), Size = UDim2.fromOffset(130, 34), Visible = false, Parent = goalBox })
UI.button({ Size = UDim2.fromOffset(130, 34), Parent = skipBox }, UI.Gray, "안내 건너뛰기", function()
	if Hud.onSkipTutorial then
		Hud.onSkipTutorial()
	end
end, 15)
-- 그 아래 굵은 한 줄: 지금 할 일
local taskBox = UI.autoScale(UI.group({ Name = "Task", AnchorPoint = MID, Position = at(50, 28), Size = UDim2.fromOffset(700, 48), Parent = screen }))
local taskText = UI.text({ Name = "Task", TextSize = 36, Weight = HEAVY, Parent = taskBox }, 5)
-- 띠와 지시 사이의 작은 한 줄: 자리를 비워도 버는 돈
local awayBox = UI.autoScale(UI.group({ Name = "Away", AnchorPoint = MID, Position = at(50, 20.3), Size = UDim2.fromOffset(600, 30), Visible = false, Parent = screen }))
local awayText = UI.text({ RichText = true, TextSize = 24, Weight = HEAVY, Parent = awayBox }, 3.5)
-- 화면 가운데 아래: 들고 있는 펫 안내
local holdBox = UI.autoScale(UI.group({ Name = "HoldHint", AnchorPoint = MID, Position = at(50, 62), Size = UDim2.fromOffset(700, 46), Visible = false, Parent = screen }))
UI.text({ Text = "펫을 내려놓으세요!", TextSize = 34, Weight = HEAVY, Parent = holdBox }, 5)

function Hud.offer(item)
	offerIcon.Visible = item ~= nil
	offerButton.Visible = item ~= nil
	bossIcon.Visible = item == nil
	if item then
		UI.paint(goalPanel, Color3.fromRGB(96, 178, 255))
		goalTitle.Text = item.name
		goalTitle.TextColor3 = WHITE
		goalSub.Text = `들 때마다 경험치 +{Format.short(item.xp)}`
		goalSub.TextColor3 = WHITE
		goalBar.Visible = false
		offerButton.Label.Text = `${Format.short(item.cost)} 구매`
	end
end

function Hud.goal(title, sub, progress, tutorial, short)
	Hud.offer(nil)
	UI.paint(goalPanel, UI.Cream)
	goalTitle.TextColor3 = UI.Ink
	goalSub.TextColor3 = Color3.fromRGB(120, 96, 140)
	if goalTitle.Text ~= title then
		goalTitle.Text = title
		UI.pop(goalPanel, 0.85, 0.3)
		-- 새 말이 오면 사장이 들썩입니다.
		bossIcon.Rotation = -14
		UI.tween(bossIcon, 0.7, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		Sound.play("swish", 1.6, 0.3)
	end
	goalSub.Text = sub or ""
	goalBar.Visible = progress ~= nil
	if progress then
		UI.tween(goalFill, 0.25, { Size = UDim2.fromScale(math.clamp(progress, 0.03, 1), 1) })
	end
	skipBox.Visible = tutorial == true
	Hud.task(short)
end
function Hud.task(text)
	if taskText.Text ~= (text or "") then
		taskText.Text = text or ""
		if text then
			UI.pop(taskText, 1.25, 0.25)
		end
	end
end

---------------------------------------------------------------- 알림: 차례대로 쌓이고 겹치지 않음
local toastList = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 1), Position = at(50, 58), Size = UDim2.fromOffset(900, 240), Parent = toastScreen }, {
	UI.make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
}))
local toastOrder = 0
function Hud.toast(text, color)
	if not text then
		return
	end
	local live = {}
	for _, c in toastList:GetChildren() do
		if c:IsA("Frame") then
			table.insert(live, c)
		end
	end
	if #live >= 3 then
		table.sort(live, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		live[1]:Destroy()
	end
	toastOrder += 1
	local f = UI.pill({ LayoutOrder = toastOrder, Size = UDim2.fromOffset(math.clamp(utf8.len(text) * 21 + 60, 200, 860), 50), Parent = toastList }, color or UI.Night, 0.7)
	UI.text({ Text = text, TextSize = 23, Weight = HEAVY, ZIndex = 3, Parent = f }, 3)
	UI.pop(f, 0.5, 0.3)
	task.delay(2.6, f.Destroy, f)
end

-- 귀한 펫을 얻었을 때 위쪽에 내려오는 큰 띠 (너비 41%, 높이 13%)
function Hud.lucky(name, odds, color)
	local holder = UI.autoScale(UI.group({ Name = "Lucky", AnchorPoint = MID, Position = at(48.7, -14), Size = UDim2.fromOffset(531, 96), Parent = toastScreen }))
	local p = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = holder }, UI.Orange, 0.8)
	local tag = UI.panel({ AnchorPoint = MID, Position = UDim2.new(1, -60, 0, -4), Size = UDim2.fromOffset(250, 54), Rotation = 4, Parent = holder }, UI.Night, 0.6)
	tag.ZIndex = 2
	UI.text({ Text = "행운!", TextSize = 28, TextColor3 = Color3.fromRGB(120, 255, 90), Weight = HEAVY, ZIndex = 3, Parent = tag }, 3)
	UI.icon("i_clover", { AnchorPoint = MID, Position = UDim2.fromOffset(4, 46), Size = UDim2.fromOffset(134, 134), Rotation = -10, ZIndex = 4, Parent = holder }, "🍀")
	UI.text({ Text = "부화 성공", TextSize = 17, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(20, 6), Weight = HEAVY, ZIndex = 3, Parent = p }, 2.5)
	UI.text({ RichText = true, Text = name, TextSize = 29, TextColor3 = color, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(20, 24), Weight = HEAVY, ZIndex = 3, Parent = p }, 3.5)
	local chip = UI.pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 20, 0, 60), Size = UDim2.fromOffset(200, 28), ZIndex = 2, Parent = p }, UI.Night, 0.4)
	UI.text({ Text = odds, TextSize = 17, Weight = HEAVY, ZIndex = 3, Parent = chip }, 2)
	UI.tween(holder, 0.45, { Position = at(48.7, 15) }, Enum.EasingStyle.Back)
	task.delay(4.5, function()
		UI.tween(holder, 0.3, { Position = at(48.7, -14) })
		task.wait(0.35)
		holder:Destroy()
	end)
end

-- 화면 가운데에 크게 찍히는 만화 글자
function Hud.shout(word, text)
	local holder = UI.autoScale(UI.group({ Name = "Shout", Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(2, 2), Parent = toastScreen }))
	local label = UI.word(word, text, 190, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 7, Parent = holder }, 900)
	UI.pop(label, 2.4, 0.26)
	UI.tween(label, 0.6, { Rotation = -5 }, Enum.EasingStyle.Elastic)
	task.delay(1.5, function()
		UI.tween(label.Pop, 0.16, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.18)
		holder:Destroy()
	end)
end

function Hud.clearToasts()
	for _, c in toastList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
end

Hud.screen = screen
function Hud.show(on)
	screen.Enabled = on
end

function Hud.badge(name, value)
	badges[name].Visible = value ~= nil
	if value then
		badges[name].Count.Text = tostring(value)
	end
end

-- 큰 버튼의 쓰임: { 글자, 그림 글자, 글자 높이, 색 }
local MODES = {
	smash = { "내리쳐!", "b_smash", 52, UI.Orange },
	train = { "망치 들기!", "b_lift", 48, UI.Coral },
	place = { "펫 놓기", "b_place", 50, UI.Green },
	anvil = { "모루 사기", "b_upgrade", 48, UI.Blue },
	slot = { "자리 넓히기", "b_expand", 42, UI.Green },
	wait = { nil, nil, 0, UI.Night },
}
local shown = nil
-- 버튼 자리에 작은 창(목장이 꽉 찼을 때)이 뜨는 동안 버튼과 안내 글을 비켜 둡니다.
local blocked = false
function Hud.block(on)
	blocked = on
	dock.Visible = not on
	if on then
		autoBox.Visible, holdBox.Visible = false, false
	end
end
mainButton.Label.RichText = true
-- text: 기다리는 시간처럼 바뀌는 글자, price: 버튼 위에 띄울 값, poor: 돈이 모자라면 회색
function Hud.main(mode, text, price, poor)
	local m = MODES[mode]
	UI.relabel(mainButton, text or m[1], m[2], m[3])
	local word = mainButton:FindFirstChild("Word")
	if word then
		word.Position = UDim2.new(0.53, 0, 0.5, -5)
	end
	mainButton.Label.Position = UDim2.fromScale(0.03, 0)
	mainButton.Label.TextSize = if mode == "wait" then 32 else 40
	mainIcon.Visible = mode ~= "place" and mode ~= "wait"
	keyChip.Visible = mode ~= "wait" and UserInputService.KeyboardEnabled
	holdBox.Visible = mode == "place" and not blocked
	taskBox.Visible = mode ~= "place"
	priceTag.Visible = price ~= nil
	priceText.Text = price or ""
	local key = `{mode}{poor}`
	if shown ~= key then
		shown = key
		UI.paint(mainButton, if poor then UI.Gray else m[4])
	end
end

function Hud.auto(visible, owned, on, price, affordable)
	autoBox.Visible = visible and not blocked
	autoText.Text = if owned then (if on then "켜짐" else "꺼짐") else price
	UI.paint(autoButton, if owned and on then UI.Green elseif owned or affordable then UI.Red else UI.Gray)
end

-- 훈련할 때 버튼 위로 떠오르는 숫자
function Hud.float(text, color)
	local label = UI.text({ Text = text, TextColor3 = color, TextSize = 38, Size = UDim2.fromOffset(200, 44), Position = UDim2.new(0.5, math.random(-120, 120) - 100, 0, -110), Weight = Enum.FontWeight.Heavy, ZIndex = 8, Parent = mainBox }, 4)
	UI.tween(label, 0.7, { Position = label.Position - UDim2.fromOffset(0, 70), TextTransparency = 1 })
	UI.tween(label.UIStroke, 0.7, { Transparency = 1 })
	task.delay(0.72, label.Destroy, label)
	mainIcon.Rotation = -34
	UI.tween(mainIcon, 0.35, { Rotation = -8 }, Enum.EasingStyle.Back)
end

local shownPower, shownGift = nil, nil
function Hud.refresh(s)
	cashText.Text = `${Format.short(s.cash)}`
	rateText.Text = `+${Format.short(s.rate)}/초`
	rateText.Position = UDim2.fromOffset(60 + #cashText.Text * 25, 60)
	powerText.Text = Format.short(s.power)
	local found = 0
	for _ in s.treasures do
		found += 1
	end
	treasureText.Text = `{found}/{#Config.Treasures}`
	awayBox.Visible = s.rate > 0 and s.tutorial > 7
	awayText.Text = `자리를 비워도 하룻밤에 <font color="#7DF05A">${Format.short(s.rate * Config.OfflineRate * Config.OfflineMaxHours * 3600)}</font> 벌어요!`
	Hud.pets(s)
	xpFill.Size = UDim2.fromScale(math.clamp(s.xp / s.xpNeed, 0.06, 1), 1)
	if shownPower and s.power > shownPower then
		UI.pop(powerText, 1.3, 0.3)
	end
	shownPower = s.power
	local left = Config.GiftSeconds - s.giftSeconds
	giftLabel.Text = if left <= 0 then "받기!" else Format.clock(left)
	if (left <= 0) ~= shownGift then
		shownGift = left <= 0
		UI.paint(giftPill, if shownGift then UI.Orange else UI.Green)
	end
	if shownGift then -- 받을 수 있으면 흔들어 알립니다.
		giftIcon.Rotation = 12
		UI.tween(giftIcon, 0.8, { Rotation = 0 }, Enum.EasingStyle.Elastic)
	end
end

return Hud
