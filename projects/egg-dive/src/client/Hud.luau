-- 기본 화면: 힘과 돈(왼쪽 아래), 꼬 사장의 무전(위 가운데), 메뉴(양옆), 큰 버튼(아래 가운데)
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Hud = { onMain = nil, onAuto = nil, onMenu = nil, onSkipTutorial = nil }
local screen = UI.screen("Hud", 10)
local toastScreen = UI.screen("Toast", 60)
local LEFT = Enum.TextXAlignment.Left
local ARROW_TURN = if Art.hasImages then -90 else 0 -- 화살표 그림이 오른쪽을 보게 하는 회전값

---------------------------------------------------------------- 왼쪽 아래: 힘과 돈
local STATS_HOME = UDim2.new(0, 18, 1, -16)
local stats = UI.autoScale(UI.group({ Name = "Stats", AnchorPoint = Vector2.new(0, 1), Position = STATS_HOME, Size = UDim2.fromOffset(330, 124), Parent = screen }))
local powerPill = UI.pill({ Position = UDim2.fromOffset(22, 4), Size = UDim2.fromOffset(212, 50), Parent = stats }, UI.Night, 0.8)
local powerText = UI.text({ Name = "Power", Text = "힘 1", TextSize = 28, TextXAlignment = LEFT, Size = UDim2.fromOffset(150, 36), Position = UDim2.fromOffset(56, 1), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = powerPill }, 3)
local _, xpFill = UI.bar({ Name = "Xp", Position = UDim2.fromOffset(52, 33), Size = UDim2.fromOffset(146, 13), ZIndex = 2, Parent = powerPill }, Color3.fromRGB(70, 48, 116), UI.Orange)
local powerIcon = UI.icon("i_arm", { Position = UDim2.fromOffset(-10, -10), Size = UDim2.fromOffset(76, 76), ZIndex = 4, Parent = stats }, "💪")
local cashPill = UI.pill({ Position = UDim2.fromOffset(22, 62), Size = UDim2.fromOffset(282, 56), Parent = stats }, UI.Night, 0.8)
local cashText = UI.text({ Name = "Cash", Text = "$0", TextColor3 = UI.Yellow, TextSize = 36, TextXAlignment = LEFT, Size = UDim2.fromOffset(130, 52), Position = UDim2.fromOffset(56, 1), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = cashPill }, 3.5)
local rateText = UI.text({ Name = "Rate", TextColor3 = Color3.fromRGB(157, 255, 138), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(100, 52), Position = UDim2.new(1, -116, 0, 1), ZIndex = 3, Parent = cashPill }, 2.5)
local cashIcon = UI.icon("i_coin", { Position = UDim2.fromOffset(-14, 48), Size = UDim2.fromOffset(84, 84), ZIndex = 4, Parent = stats }, "💰")

---------------------------------------------------------------- 메뉴 버튼: 왼쪽에 도감·보물·설정, 오른쪽에 펫
local badges = {}
local function menuButton(parent, item, y)
	local b = UI.button({ Name = item[1], Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(96, 96), Parent = parent }, item[5], item[4], function()
		if Hud.onMenu then
			Hud.onMenu(item[1])
		end
	end, 24, "m_" .. item[1])
	b.Label.Position = UDim2.fromScale(0, 0.32)
	local word = b:FindFirstChild("Word")
	if word then
		word.Position = UDim2.new(0.5, 0, 1, -24)
	end
	UI.icon(item[2], { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(78, 78), ZIndex = 2, Parent = b }, item[3])
	local badge = UI.pill({ Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(38, 34), Visible = false, ZIndex = 5, Parent = b }, UI.Red, 0.5)
	UI.text({ Name = "Count", Text = "N", TextSize = 20, ZIndex = 6, Parent = badge }, 2)
	badges[item[1]] = badge
end
local leftMenu = UI.autoScale(UI.group({ Name = "LeftMenu", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.44, 0), Size = UDim2.fromOffset(108, 324), Parent = screen }))
menuButton(leftMenu, { "index", "i_book", "📖", "도감", UI.Blue }, 0)
menuButton(leftMenu, { "treasure", "i_chest", "💎", "보물", UI.Purple }, 108)
menuButton(leftMenu, { "settings", "i_gear", "⚙️", "설정", UI.Gray }, 216)

---------------------------------------------------------------- 아래 가운데: 큰 버튼과 자동
local dock = UI.autoScale(UI.group({ Name = "Dock", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(420, 118), Parent = screen }))
local mainBox = UI.group({ Name = "Main", Position = UDim2.fromOffset(50, 0), Size = UDim2.fromOffset(320, 118), Parent = dock })
local mainButton, _ = UI.button({ Name = "Big", Size = UDim2.fromScale(1, 1), Parent = mainBox }, UI.Orange, "내리쳐!", function()
	if Hud.onMain then
		Hud.onMain()
	end
end, 44, "b_smash")
local mainIcon = UI.icon("i_tool1", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 34), Size = UDim2.fromOffset(142, 142), Rotation = -6, ZIndex = 5, Parent = mainButton }, "🔨")
local keyChip = UI.pill({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(38, 36), ZIndex = 6, Parent = mainButton }, UI.Night, 0.45)
UI.text({ Text = "E", TextSize = 19, ZIndex = 7, Parent = keyChip }, 0)
keyChip.Visible = UserInputService.KeyboardEnabled
local priceTag = UI.pill({ Name = "PriceTag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(260, 50), Visible = false, ZIndex = 7, Parent = mainButton }, UI.Night, 0.7)
local priceText = UI.text({ Name = "Price", TextColor3 = UI.Yellow, TextSize = 27, Weight = Enum.FontWeight.Heavy, ZIndex = 8, Parent = priceTag }, 3)
local autoButton = UI.button({ Name = "Auto", Position = UDim2.fromOffset(384, 14), Size = UDim2.fromOffset(98, 98), Visible = false, Parent = dock }, UI.Gray, "자동", function()
	if Hud.onAuto then
		Hud.onAuto()
	end
end, 22, "b_auto")
UI.icon("i_auto", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(64, 64), ZIndex = 2, Parent = autoButton }, "🔁")
local autoText = UI.text({ Name = "Price", TextSize = 21, TextColor3 = UI.Yellow, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 0, -28), Parent = autoButton }, 3)
autoButton.Label.Position = UDim2.fromScale(0, 0.3)
if autoButton:FindFirstChild("Word") then
	autoButton.Word.Position = UDim2.new(0.5, 0, 1, -26)
end

---------------------------------------------------------------- 오른쪽: 선물, 펫, 날씨
local right = UI.autoScale(UI.group({ Name = "Right", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.46, 0), Size = UDim2.fromOffset(120, 380), Parent = screen }))
local giftButton = UI.make("TextButton", { Name = "Gift", Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 130), Parent = right })
local giftIcon = UI.icon("i_gift", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(60, 50), Size = UDim2.fromOffset(112, 112), Parent = giftButton }, "🎁")
local giftPill = UI.pill({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(104, 44), ZIndex = 3, Parent = giftButton }, UI.Night, 0.6)
local giftLabel = UI.text({ Name = "Label", Text = "5:00", TextSize = 25, ZIndex = 4, Parent = giftPill }, 3)
giftButton.Activated:Connect(function()
	if Net.state.giftSeconds < Config.GiftSeconds then
		Hud.toast(`선물까지 {Format.clock(Config.GiftSeconds - Net.state.giftSeconds)} 남았어요`)
		return
	end
	local ok, reward = Net.call("gift")
	if ok then
		Sound.play("win")
		Hud.toast(`선물 상자에서 ${Format.short(reward)} 을 받았어요!`, UI.Green)
	end
end)
menuButton(right, { "bag", "i_paw", "🐾", "펫", UI.Pink }, 146)
local sky = UI.group({ Name = "Weather", Position = UDim2.fromOffset(0, 262), Size = UDim2.fromOffset(120, 100), Parent = right })
local skyIcon = UI.icon("i_egg_plain", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(60, 26), Size = UDim2.fromOffset(62, 62), Parent = sky }, "🌦️")
local skyName = UI.text({ Name = "Name", TextSize = 19, Size = UDim2.new(1, 60, 0, 24), Position = UDim2.fromOffset(-30, 54), Weight = Enum.FontWeight.Heavy, Parent = sky }, 3)
local skyTime = UI.text({ Name = "Time", TextSize = 22, TextColor3 = UI.Yellow, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 76), Weight = Enum.FontWeight.Heavy, Parent = sky }, 3)
local WEATHER_ICON = { "i_egg_plain", "i_coin", "u_star5" }
local shownWeather = nil
function Hud.weather(name, index, seconds, active)
	if shownWeather ~= name then
		shownWeather = name
		local z = skyIcon.ZIndex
		skyIcon:Destroy()
		skyIcon = UI.icon(WEATHER_ICON[index], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(60, 26), Size = UDim2.fromOffset(62, 62), ImageColor3 = if index == 3 then UI.Yellow else Color3.new(1, 1, 1), ZIndex = z, Parent = sky }, "🌦️")
		skyName.Text = name
		skyName.TextColor3 = if active then UI.Yellow else Color3.new(1, 1, 1)
	end
	skyTime.Text = Format.clock(seconds)
end

---------------------------------------------------------------- 화면 가장자리 화살표: 가야 할 곳이 화면 밖일 때
local arrow = UI.autoScale(UI.group({ Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(92, 92), Visible = false, ZIndex = 9, Parent = screen }))
UI.icon("u_arrow", { Name = "Icon", Size = UDim2.fromScale(1, 1), ImageColor3 = UI.Yellow, ZIndex = 9, Parent = arrow }, "➡️")
function Hud.point(target)
	local camera = workspace.CurrentCamera
	if not target then
		arrow.Visible = false
		return
	end
	local at, visible = camera:WorldToViewportPoint(target)
	local size = camera.ViewportSize
	if visible and at.X > size.X * 0.14 and at.X < size.X * 0.86 then
		arrow.Visible = false
		return
	end
	local rightSide = camera.CFrame:PointToObjectSpace(target).X > 0
	local bounce = math.abs(math.sin(os.clock() * 5)) * 0.012
	arrow.Visible = true
	arrow.Position = UDim2.fromScale(if rightSide then 0.845 + bounce else 0.155 - bounce, 0.52)
	arrow.Icon.Rotation = if rightSide then ARROW_TURN else ARROW_TURN + 180
end

---------------------------------------------------------------- 위 가운데: 꼬 사장의 무전 (할 일은 여기에서만 안내)
local goalBox = UI.autoScale(UI.group({ Name = "Goal", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 24, 0, 34), Size = UDim2.fromOffset(590, 96), Parent = screen }))
local goalPanel = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = goalBox }, UI.Cream, 0.8)
local goalTitle = UI.text({ Name = "Title", TextColor3 = UI.Ink, TextSize = 26, TextXAlignment = LEFT, Size = UDim2.fromOffset(500, 34), Position = UDim2.fromOffset(76, 12), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = goalPanel }, 0)
local goalSub = UI.text({ Name = "Sub", TextColor3 = Color3.fromRGB(120, 96, 140), TextSize = 18, TextXAlignment = LEFT, Size = UDim2.fromOffset(500, 22), Position = UDim2.fromOffset(76, 44), Weight = Enum.FontWeight.Bold, ZIndex = 3, Parent = goalPanel }, 0)
local goalBar, goalFill = UI.bar({ Position = UDim2.fromOffset(74, 67), Size = UDim2.new(1, -98, 0, 17), ZIndex = 3, Parent = goalPanel }, Color3.fromRGB(232, 220, 200), UI.Green)
local face = UI.group({ Name = "Boss", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(8, 50), Size = UDim2.fromOffset(124, 124), ZIndex = 5, Parent = goalBox })
local circle = UI.icon("u_circle", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(255, 190, 70), Parent = face }, "")
circle.ZIndex = 1
local bossIcon = UI.icon("i_boss", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(122, 122), ZIndex = 2, Parent = face }, "🐔")
UI.word("m_boss", "", 34, { Name = "Tab", Position = UDim2.fromOffset(66, -27), Rotation = -2, ZIndex = 6, Parent = goalBox })
local skipBox = UI.group({ Name = "SkipTutorial", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 1, 2), Size = UDim2.fromOffset(170, 44), Visible = false, Parent = goalBox })
UI.button({ Size = UDim2.fromScale(1, 1), Parent = skipBox }, UI.Gray, "안내 건너뛰기", function()
	if Hud.onSkipTutorial then
		Hud.onSkipTutorial()
	end
end, 19)

function Hud.goal(title, sub, progress, tutorial)
	if goalTitle.Text ~= title then
		goalTitle.Text = title
		UI.pop(goalPanel, 0.85, 0.3)
		-- 새 무전이 오면 사장이 들썩입니다.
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
end

---------------------------------------------------------------- 알림: 차례대로 쌓이고 겹치지 않음
local toastList = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.25, 0), Size = UDim2.fromOffset(900, 240), Parent = toastScreen }, {
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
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
	local f = UI.pill({ LayoutOrder = toastOrder, Size = UDim2.fromOffset(math.clamp(utf8.len(text) * 25 + 70, 240, 860), 60), Parent = toastList }, color or UI.Night, 0.85)
	UI.text({ Text = text, TextSize = 27, ZIndex = 3, Parent = f }, 3)
	UI.pop(f, 0.5, 0.3)
	task.delay(2.6, f.Destroy, f)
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

-- 창이 열려 있는 동안 겹치는 부분을 숨깁니다.
function Hud.compact(on)
	dock.Visible = not on
	leftMenu.Visible = not on
	goalBox.Visible = not on
	right.Visible = not on
	powerPill.Visible = not on
	powerIcon.Visible = not on
	stats.AnchorPoint = if on then Vector2.new(0.5, 0) else Vector2.new(0, 1)
	stats.Position = if on then UDim2.new(0.5, 0, 0, 8) else STATS_HOME
	cashPill.Position = UDim2.fromOffset(22, if on then 4 else 62)
	cashIcon.Position = UDim2.fromOffset(-14, if on then -10 else 48)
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
	smash = { "내리쳐!", "b_smash", 66, UI.Orange },
	train = { "망치 들기!", "b_lift", 50, UI.Coral },
	place = { "펫 놓기", "b_place", 62, UI.Green },
	anvil = { "모루 사기", "b_upgrade", 54, UI.Blue },
	slot = { "자리 넓히기", "b_expand", 48, UI.Green },
	wait = { nil, nil, 0, UI.Gray },
}
local shown = nil
-- text: 기다리는 시간처럼 바뀌는 글자, price: 버튼 위에 띄울 값, poor: 돈이 모자라면 회색
function Hud.main(mode, text, price, poor)
	local m = MODES[mode]
	UI.relabel(mainButton, text or m[1], m[2], m[3])
	local word = mainButton:FindFirstChild("Word")
	if word then
		word.Position = UDim2.new(0.61, 0, 0.5, -5)
	end
	mainButton.Label.Position = UDim2.fromScale(0.1, 0)
	mainButton.Label.TextSize = if mode == "wait" then 32 else 40
	priceTag.Visible = price ~= nil
	priceText.Text = price or ""
	local key = `{mode}{poor}`
	if shown ~= key then
		shown = key
		UI.paint(mainButton, if poor then UI.Gray else m[4])
	end
end

function Hud.auto(visible, owned, on, price, affordable)
	autoButton.Visible = visible
	autoText.Text = if owned then (if on then "켜짐" else "꺼짐") else price
	mainBox.Position = UDim2.fromOffset(if visible then 0 else 50, 0)
	autoButton.Position = UDim2.fromOffset(330, 14)
	UI.paint(autoButton, if owned then (if on then UI.Green else UI.Gray) else (if affordable then UI.Blue else UI.Gray))
end

-- 훈련할 때 버튼 위로 떠오르는 숫자
function Hud.float(text, color)
	local label = UI.text({ Text = text, TextColor3 = color, TextSize = 38, Size = UDim2.fromOffset(200, 44), Position = UDim2.new(0.5, math.random(-150, 150) - 100, 0, -120), Weight = Enum.FontWeight.Heavy, ZIndex = 8, Parent = mainBox }, 4)
	UI.tween(label, 0.7, { Position = label.Position - UDim2.fromOffset(0, 70), TextTransparency = 1 })
	UI.tween(label.UIStroke, 0.7, { Transparency = 1 })
	task.delay(0.72, label.Destroy, label)
	mainIcon.Rotation = -34
	UI.tween(mainIcon, 0.35, { Rotation = -6 }, Enum.EasingStyle.Back)
end

local shownPower, shownGift = nil, nil
function Hud.refresh(s)
	cashText.Text = `${Format.short(s.cash)}`
	rateText.Text = `+{Format.short(s.rate)}/초`
	powerText.Text = `힘 {Format.short(s.power)}`
	xpFill.Size = UDim2.fromScale(math.clamp(s.xp / s.xpNeed, 0.06, 1), 1)
	if shownPower and s.power > shownPower then
		UI.pop(powerText, 1.3, 0.3)
	end
	shownPower = s.power
	local left = Config.GiftSeconds - s.giftSeconds
	giftLabel.Text = if left <= 0 then "받기!" else Format.clock(left)
	if (left <= 0) ~= shownGift then
		shownGift = left <= 0
		UI.paint(giftPill, if shownGift then UI.Green else UI.Night)
	end
	if shownGift then -- 받을 수 있으면 흔들어 알립니다.
		giftIcon.Rotation = 12
		UI.tween(giftIcon, 0.8, { Rotation = 0 }, Enum.EasingStyle.Elastic)
	end
end

return Hud
