-- 기본 화면: 돈, 힘, 큰 버튼, 목표, 알림. 안내는 화면 위 한 곳에서만 보여 줍니다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Hud = { mode = "smash", onMain = nil, onSide = nil, onMenu = nil, onSkipTutorial = nil }
local screen = UI.screen("Hud", 10)
local toastScreen = UI.screen("Toast", 60)

-- 왼쪽 메뉴
local menu = UI.autoScale(UI.group({ Name = "Menu", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.47, 0), Size = UDim2.fromOffset(84, 372), Parent = screen }, {
	UI.make("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
}))
local badges = {}
for i, item in { { "index", "📖", "도감", UI.Blue }, { "bag", "🐾", "펫", UI.Pink }, { "treasure", "💎", "보물", UI.Purple }, { "settings", "⚙️", "설정", UI.Gray } } do
	local b = UI.button({ Name = item[1], LayoutOrder = i, Size = UDim2.fromOffset(84, 84), Parent = menu }, item[4], item[3], function()
		if Hud.onMenu then
			Hud.onMenu(item[1])
		end
	end, 20)
	b.Label.Position = UDim2.fromScale(0, 0.3)
	UI.text({ Name = "Icon", Text = item[2], TextSize = 38, Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, 6), ZIndex = 3, Parent = b }, 0)
	local badge = UI.panel({ Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(34, 28), Visible = false, ZIndex = 5, Parent = b }, Color3.fromRGB(245, 70, 80))
	badge.UICorner.CornerRadius = UDim.new(0, 14)
	UI.text({ Name = "Count", Text = "N", TextSize = 18, ZIndex = 6, Parent = badge }, 1.5)
	badges[item[1]] = badge
end

-- 왼쪽 아래: 돈과 힘
local stats = UI.autoScale(UI.group({ Name = "Stats", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -16), Size = UDim2.fromOffset(360, 112), Parent = screen }))
local cashText = UI.text({ Name = "Cash", Text = "$0", TextColor3 = Color3.fromRGB(150, 255, 130), TextSize = 46, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(360, 52), Weight = Enum.FontWeight.Heavy, Parent = stats }, 4)
local powerText = UI.text({ Name = "Power", Text = "힘 1", TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(340, 30), Position = UDim2.fromOffset(2, 54), Parent = stats }, 3)
local xpBack = UI.panel({ Name = "Xp", Position = UDim2.fromOffset(4, 90), Size = UDim2.fromOffset(240, 14), Parent = stats }, UI.Ink)
xpBack.UICorner.CornerRadius = UDim.new(0, 7)
xpBack.UIStroke.Thickness = 3
local xpFill = UI.make("Frame", { Name = "Fill", BackgroundColor3 = UI.Orange, Size = UDim2.fromScale(0, 1), Parent = xpBack })
UI.corner(7).Parent = xpFill

-- 아래 가운데: 큰 버튼과 보조 버튼
local mainBox = UI.autoScale(UI.group({ Name = "Main", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(340, 92), Parent = screen }))
local mainButton, mainLabel = UI.button({ Name = "Big", Size = UDim2.fromScale(1, 1), Parent = mainBox }, UI.Orange, "내리치기!", function()
	if Hud.onMain then
		Hud.onMain()
	end
end, 42)
local keyChip = UI.panel({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(36, 36), ZIndex = 4, Parent = mainButton }, UI.Ink)
keyChip.UICorner.CornerRadius = UDim.new(0, 9)
UI.text({ Text = "E", TextSize = 22, ZIndex = 5, Parent = keyChip }, 0)
keyChip.Visible = game:GetService("UserInputService").KeyboardEnabled
local sideBox = UI.autoScale(UI.group({ Name = "Side", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 0, 1, -32), Size = UDim2.fromOffset(380, 80), Parent = screen }))
local sideButton, sideLabel = UI.button({ Name = "Side", Position = UDim2.fromOffset(188, 0), Size = UDim2.fromOffset(190, 80), Parent = sideBox }, UI.Blue, "자동", function()
	if Hud.onSide then
		Hud.onSide()
	end
end, 24)
sideLabel.TextWrapped = true

-- 오른쪽: 선물
local giftBox = UI.autoScale(UI.group({ Name = "Gift", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.55, 0), Size = UDim2.fromOffset(104, 110), Parent = screen }))
local giftButton, giftLabel = UI.button({ Size = UDim2.fromScale(1, 1), Parent = giftBox }, UI.Pink, "5:00", function()
	if Net.state.giftSeconds < Config.GiftSeconds then
		Hud.toast(`선물까지 {Format.clock(Config.GiftSeconds - Net.state.giftSeconds)} 남았어요`)
		return
	end
	local ok, reward = Net.call("gift")
	if ok then
		Sound.play("win")
		Hud.toast(`선물 상자에서 ${Format.short(reward)} 을 받았어요!`, UI.Green)
	end
end, 24)
giftLabel.Position = UDim2.fromScale(0, 0.33)
UI.text({ Text = "🎁", TextSize = 50, Size = UDim2.new(1, 0, 0, 66), Position = UDim2.fromOffset(0, 6), ZIndex = 3, Parent = giftButton }, 0)

-- 위 가운데: 지금 할 일 (한 번에 하나만)
local goalBox = UI.autoScale(UI.group({ Name = "Goal", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(620, 92), Parent = screen }))
local goalPanel = UI.panel({ Size = UDim2.fromScale(1, 1), Parent = goalBox }, UI.Cream)
local goalTitle = UI.text({ Name = "Title", TextColor3 = UI.Ink, TextSize = 27, Size = UDim2.new(1, -30, 0, 36), Position = UDim2.fromOffset(15, 9), Parent = goalPanel }, 0)
local goalSub = UI.text({ Name = "Sub", TextColor3 = Color3.fromRGB(122, 104, 132), TextSize = 19, Size = UDim2.new(1, -30, 0, 24), Position = UDim2.fromOffset(15, 42), Weight = Enum.FontWeight.Bold, Parent = goalPanel }, 0)
local goalBar = UI.make("Frame", { BackgroundColor3 = Color3.fromRGB(226, 214, 200), Size = UDim2.new(1, -40, 0, 10), Position = UDim2.fromOffset(20, 73), Parent = goalPanel })
UI.corner(5).Parent = goalBar
local goalFill = UI.make("Frame", { BackgroundColor3 = UI.Green, Size = UDim2.fromScale(0, 1), Parent = goalBar })
UI.corner(5).Parent = goalFill
local skipBox = UI.autoScale(UI.group({ Name = "SkipTutorial", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(200, 156), Visible = false, Parent = screen }))
UI.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(150, 36), Parent = skipBox }, UI.Gray, "안내 건너뛰기", function()
	if Hud.onSkipTutorial then
		Hud.onSkipTutorial()
	end
end, 18)

function Hud.goal(title, sub, progress, tutorial)
	if goalTitle.Text ~= title then
		goalTitle.Text = title
		UI.pop(goalPanel, 0.85, 0.3)
	end
	goalSub.Text = sub or ""
	goalBar.Visible = progress ~= nil
	if progress then
		UI.tween(goalFill, 0.25, { Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1) })
	end
	skipBox.Visible = tutorial == true
end

-- 알림: 아래로 차례대로 쌓이고 겹치지 않습니다.
local toastList = UI.autoScale(UI.group({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.fromOffset(900, 220), Parent = toastScreen }, {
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
	local f = UI.panel({ LayoutOrder = toastOrder, Size = UDim2.fromOffset(math.clamp(utf8.len(text) * 25 + 60, 240, 860), 54), Parent = toastList }, color or UI.Ink)
	UI.text({ Text = text, TextSize = 27, Parent = f }, 2.5)
	UI.pop(f, 0.5, 0.3)
	task.delay(2.6, f.Destroy, f)
end

-- 창이 열려 있는 동안 겹치는 부분을 숨깁니다.
function Hud.compact(on)
	mainBox.Visible = not on
	sideBox.Visible = not on
	goalBox.Visible = not on
	skipBox.Position = UDim2.new(0.5, 0, 0, if on then -300 else 0)
end

Hud.screen = screen
function Hud.clearToasts()
	for _, c in toastList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
end

function Hud.show(on)
	screen.Enabled = on
end

function Hud.badge(name, value)
	badges[name].Visible = value ~= nil
	if value then
		badges[name].Count.Text = tostring(value)
	end
end

function Hud.main(text, color, dim)
	mainLabel.Text = text
	mainButton.BackgroundColor3 = if dim then UI.Gray else color
end

function Hud.side(text, color)
	sideButton.Visible = text ~= nil
	if text then
		sideLabel.Text = text
		sideButton.BackgroundColor3 = color
	end
end

-- 훈련할 때 버튼 위로 떠오르는 숫자
function Hud.float(text, color)
	local label = UI.text({ Text = text, TextColor3 = color, TextSize = 34, Size = UDim2.fromOffset(200, 40), Position = UDim2.new(0.5, math.random(-150, 150) - 100, 0, -46), Parent = mainBox }, 3)
	UI.tween(label, 0.7, { Position = label.Position - UDim2.fromOffset(0, 60), TextTransparency = 1 })
	UI.tween(label.UIStroke, 0.7, { Transparency = 1 })
	task.delay(0.72, label.Destroy, label)
end

local shownPower = nil
function Hud.refresh(s)
	cashText.Text = `${Format.short(s.cash)}`
	powerText.Text = `💪 힘 {Format.comma(s.power)}     💰 초당 ${Format.short(s.rate)}`
	xpFill.Size = UDim2.fromScale(math.clamp(s.xp / s.xpNeed, 0, 1), 1)
	if shownPower and s.power > shownPower then
		UI.pop(powerText, 1.25, 0.3)
	end
	shownPower = s.power
	local left = Config.GiftSeconds - s.giftSeconds
	giftLabel.Text = if left <= 0 then "받기!" else Format.clock(left)
	giftButton.BackgroundColor3 = if left <= 0 then UI.Green else UI.Pink
end

return Hud
