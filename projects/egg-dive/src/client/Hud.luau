-- 기본 화면: 돈과 힘(왼쪽 위), 꼬 사장의 무전(위 가운데), 버튼 줄(아래), 선물과 자동(오른쪽)
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Hud = { onMain = nil, onSide = nil, onAuto = nil, onMenu = nil, onSkipTutorial = nil }
local screen = UI.screen("Hud", 10)
local toastScreen = UI.screen("Toast", 60)
local LEFT = Enum.TextXAlignment.Left

---------------------------------------------------------------- 왼쪽 위: 돈과 힘
local stats = UI.autoScale(UI.group({ Name = "Stats", Position = UDim2.new(0, 22, 0, 62), Size = UDim2.fromOffset(330, 130), Parent = screen }))
local cashPill = UI.pill({ Position = UDim2.fromOffset(22, 4), Size = UDim2.fromOffset(262, 56), Parent = stats }, UI.Night, 0.8)
local cashText = UI.text({ Name = "Cash", Text = "$0", TextColor3 = UI.Yellow, TextSize = 36, TextXAlignment = LEFT, Size = UDim2.fromOffset(130, 52), Position = UDim2.fromOffset(56, 1), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = cashPill }, 3.5)
local rateText = UI.text({ Name = "Rate", TextColor3 = Color3.fromRGB(157, 255, 138), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(90, 52), Position = UDim2.new(1, -106, 0, 1), ZIndex = 3, Parent = cashPill }, 2.5)
UI.icon("i_coin", { Position = UDim2.fromOffset(-14, -10), Size = UDim2.fromOffset(84, 84), ZIndex = 4, Parent = stats }, "💰")
local powerPill = UI.pill({ Position = UDim2.fromOffset(22, 72), Size = UDim2.fromOffset(212, 50), Parent = stats }, UI.Night, 0.8)
local powerText = UI.text({ Name = "Power", Text = "힘 1", TextSize = 28, TextXAlignment = LEFT, Size = UDim2.fromOffset(150, 36), Position = UDim2.fromOffset(56, 1), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = powerPill }, 3)
local _, xpFill = UI.bar({ Name = "Xp", Position = UDim2.fromOffset(52, 33), Size = UDim2.fromOffset(146, 13), ZIndex = 2, Parent = powerPill }, Color3.fromRGB(70, 48, 116), UI.Orange)
local powerIcon = UI.icon("i_arm", { Position = UDim2.fromOffset(-10, 58), Size = UDim2.fromOffset(76, 76), ZIndex = 4, Parent = stats }, "💪")

---------------------------------------------------------------- 아래: 버튼 줄
local dock = UI.autoScale(UI.group({ Name = "Menu", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(720, 104), Parent = screen }))
local badges = {}
for _, item in { { "index", "i_book", "📖", "도감", UI.Blue, 0 }, { "bag", "i_paw", "🐾", "펫", UI.Pink, 104 }, { "treasure", "i_chest", "💎", "보물", UI.Purple, 520 }, { "settings", "i_gear", "⚙️", "설정", UI.Gray, 624 } } do
	local b = UI.button({ Name = item[1], Position = UDim2.fromOffset(item[6], 8), Size = UDim2.fromOffset(96, 96), Parent = dock }, item[5], item[4], function()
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
local mainBox = UI.group({ Name = "Main", Position = UDim2.fromOffset(212, -14), Size = UDim2.fromOffset(296, 118), Parent = dock })
local mainButton, _ = UI.button({ Name = "Big", Size = UDim2.fromScale(1, 1), Parent = mainBox }, UI.Orange, "내리쳐!", function()
	if Hud.onMain then
		Hud.onMain()
	end
end, 44, "b_smash")
local mainIcon = UI.icon("i_tool1", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 34), Size = UDim2.fromOffset(142, 142), Rotation = -6, ZIndex = 5, Parent = mainButton }, "🔨")
local keyChip = UI.pill({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(38, 36), ZIndex = 6, Parent = mainButton }, UI.Night, 0.45)
UI.text({ Text = "E", TextSize = 19, ZIndex = 7, Parent = keyChip }, 0)
keyChip.Visible = UserInputService.KeyboardEnabled

-- 모루 강화: 훈련장에 있을 때만 큰 버튼 위에 나타남
local sideBox = UI.group({ Name = "Side", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(360, -26), Size = UDim2.fromOffset(330, 78), Visible = false, Parent = dock })
local sideButton = UI.button({ Name = "Side", Size = UDim2.fromScale(1, 1), Parent = sideBox }, UI.Blue, "모루 강화", function()
	if Hud.onSide then
		Hud.onSide()
	end
end, 26, "b_anvil")
local sideWord = sideButton:FindFirstChild("Word")
if sideWord then
	sideWord.Position = UDim2.new(0.42, 0, 0.5, -4)
end
sideButton.Label.Size = UDim2.new(0.84, 0, 1, -6)
UI.icon("i_anvil", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(18, 30), Size = UDim2.fromOffset(84, 84), ZIndex = 5, Parent = sideButton }, "⚒️")
local sidePrice = UI.text({ Name = "Price", TextColor3 = UI.Yellow, TextSize = 30, Size = UDim2.fromOffset(110, 70), Position = UDim2.new(1, -114, 0, 0), Weight = Enum.FontWeight.Heavy, ZIndex = 4, Parent = sideButton }, 3)

---------------------------------------------------------------- 오른쪽: 선물, 자동
local right = UI.autoScale(UI.group({ Name = "Right", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.48, 0), Size = UDim2.fromOffset(120, 270), Parent = screen }))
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
local autoButton = UI.button({ Name = "Auto", Position = UDim2.fromOffset(12, 160), Size = UDim2.fromOffset(98, 102), Visible = false, Parent = right }, UI.Gray, "자동", function()
	if Hud.onAuto then
		Hud.onAuto()
	end
end, 22, "b_auto")
UI.icon("i_auto", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(64, 64), ZIndex = 2, Parent = autoButton }, "🔁")
local autoText = UI.text({ Name = "Price", TextSize = 21, TextColor3 = UI.Yellow, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, 2), Parent = autoButton }, 3)
autoButton.Label.Position = UDim2.fromScale(0, 0.3)
if autoButton:FindFirstChild("Word") then
	autoButton.Word.Position = UDim2.new(0.5, 0, 1, -26)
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
	goalBox.Visible = not on
	right.Visible = not on
	powerPill.Visible = not on
	powerIcon.Visible = not on
	stats.Position = if on then UDim2.new(0.5, -150, 0, 8) else UDim2.new(0, 22, 0, 62)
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

-- mode: "smash" / "train" / "wait"(대기 시간)
local mode = nil
function Hud.main(newMode, text)
	if newMode == "wait" then
		UI.relabel(mainButton, text)
	elseif newMode == "train" then
		UI.relabel(mainButton, "망치 들기!", "b_lift", 50)
	else
		UI.relabel(mainButton, "내리쳐!", "b_smash", 66)
	end
	local word = mainButton:FindFirstChild("Word")
	if word then
		word.Position = UDim2.new(0.61, 0, 0.5, -5)
	end
	mainButton.Label.Position = UDim2.fromScale(0.1, 0)
	if mode ~= newMode then
		mode = newMode
		UI.paint(mainButton, if newMode == "wait" then UI.Gray elseif newMode == "train" then UI.Coral else UI.Orange)
	end
end

function Hud.side(price, affordable)
	sideBox.Visible = price ~= nil
	if price then
		sidePrice.Text = price
		UI.paint(sideButton, if affordable then UI.Blue else UI.Gray)
	end
end

function Hud.auto(visible, owned, on, price, affordable)
	autoButton.Visible = visible
	autoText.Text = if owned then (if on then "켜짐" else "꺼짐") else price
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
