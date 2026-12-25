-- 화면 부품: 광택 버튼, 판, 그림 글자, 아이콘. 그림을 올리기 전에는 단색 모양으로 보입니다.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Config = require(Shared:WaitForChild("Config"))
local Sound = require(script.Parent:WaitForChild("Sound"))

local UI = {}
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local FONT = "rbxasset://fonts/families/BuilderSans.json"

UI.Ink = Color3.fromRGB(29, 16, 48)
UI.Cream = Color3.fromRGB(255, 250, 240)
UI.Green = Color3.fromRGB(95, 217, 58)
UI.Orange = Color3.fromRGB(255, 176, 40)
UI.Pink = Color3.fromRGB(255, 111, 160)
UI.Blue = Color3.fromRGB(63, 155, 255)
UI.Purple = Color3.fromRGB(168, 107, 255)
UI.Night = Color3.fromRGB(43, 26, 77)
UI.Deep = Color3.fromRGB(91, 63, 176)
UI.Gray = Color3.fromRGB(150, 158, 188)
UI.Yellow = Color3.fromRGB(255, 226, 90)
UI.Red = Color3.fromRGB(255, 59, 78)
UI.Coral = Color3.fromRGB(255, 95, 116)
local WHITE = Color3.new(1, 1, 1)

function UI.make(class, props, children)
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end

function UI.screen(name, order)
	return UI.make("ScreenGui", {
		Name = name, DisplayOrder = order, IgnoreGuiInset = true, ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui,
	})
end

-- 화면 크기에 맞춰 묶음 단위로 확대·축소합니다. (휴대폰부터 큰 모니터까지)
local scales = {}
local camera = Workspace.CurrentCamera
local function currentScale()
	local v = camera.ViewportSize
	return math.clamp(math.min(v.X / 1280, v.Y / 720), 0.5, 1.7)
end
function UI.autoScale(frame)
	local s = UI.make("UIScale", { Scale = currentScale(), Parent = frame })
	scales[s] = true
	s.Destroying:Connect(function()
		scales[s] = nil
	end)
	return frame
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	for s in scales do
		s.Scale = currentScale()
	end
end)
-- 안을 비우고 다시 쓸 묶음
function UI.reset(frame)
	frame:ClearAllChildren()
	return UI.autoScale(frame)
end

function UI.corner(r)
	return UI.make("UICorner", { CornerRadius = UDim.new(0, r) })
end

function UI.stroke(color, thickness, border)
	return UI.make("UIStroke", {
		Color = color, Thickness = thickness * math.clamp(currentScale(), 0.6, 1.4), LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
	})
end

function UI.group(props, children)
	props.BackgroundTransparency = 1
	return UI.make("Frame", props, children)
end

function UI.text(props, outline)
	local base = {
		BackgroundTransparency = 1, FontFace = Font.new(FONT, props.Weight or Enum.FontWeight.ExtraBold), TextColor3 = WHITE,
		TextSize = 24, Text = "", Size = UDim2.fromScale(1, 1),
	}
	for k, v in props do
		if k ~= "Weight" then
			base[k] = v
		end
	end
	local label = UI.make("TextLabel", base)
	if outline ~= 0 then
		UI.stroke(UI.Ink, outline or 2.5).Parent = label
	end
	return label
end

---------------------------------------------------------------- 그림
-- 아이콘. 그림이 없으면 fallback(이모지)을 보여 줍니다.
function UI.icon(name, props, fallback)
	local sprite = Art.sprite(name)
	if not sprite then
		props.Text = fallback or ""
		props.TextSize = math.min(props.Size.X.Offset, props.Size.Y.Offset, 130) * 0.7
		props.ImageColor3 = nil
		props.ImageTransparency = nil
		return UI.text(props, 0)
	end
	props.BackgroundTransparency = 1
	props.ScaleType = Enum.ScaleType.Fit
	for k, v in sprite do
		props[k] = v
	end
	return UI.make("ImageLabel", props)
end

-- 그림 글자: 높이를 맞추고 너비는 비율대로. at 은 { Position, AnchorPoint, ZIndex ... }
function UI.word(name, text, height, props, maxWidth)
	local sprite, w, h = Art.sprite(name)
	if not sprite then
		props.Size = UDim2.fromOffset(maxWidth or 600, height)
		props.Text = text
		props.TextSize = math.min(100, height * 0.72)
		props.Weight = Enum.FontWeight.Heavy
		return UI.text(props, 4)
	end
	local width = height * w / h
	if maxWidth and width > maxWidth then
		height, width = height * maxWidth / width, maxWidth
	end
	props.BackgroundTransparency = 1
	props.Size = UDim2.fromOffset(width, height)
	for k, v in sprite do
		props[k] = v
	end
	return UI.make("ImageLabel", props)
end

-- 9칸으로 늘어나는 판. kind = btn / panel / pill
local SLICE = { btn = { Rect.new(46, 46, 74, 74), 14 }, panel = { Rect.new(42, 42, 78, 78), 14 }, pill = { Rect.new(34, 28, 62, 36), 12 }, bar = { Rect.new(14, 14, 50, 18), 7 }, gloss = { Rect.new(46, 34, 74, 40), 0 } }
local function skin(frame, kind, color, scale)
	local sprite = Art.sprite("u_" .. kind)
	if sprite then
		sprite.BackgroundTransparency = 1
		sprite.Name = "Skin"
		sprite.Size = UDim2.fromScale(1, 1)
		sprite.ScaleType = Enum.ScaleType.Slice
		sprite.SliceCenter = SLICE[kind][1]
		sprite.SliceScale = (scale or 0.7) * currentScale()
		sprite.ImageColor3 = color
		sprite.ZIndex = 0
		sprite.Parent = frame
		frame.BackgroundTransparency = 1
		return UI.make("ImageLabel", sprite)
	end
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = color
	UI.corner(SLICE[kind][2]).Parent = frame
	if kind ~= "bar" and kind ~= "gloss" then
		UI.stroke(UI.Ink, 4, true).Parent = frame
	end
	return nil
end

-- 판이나 버튼의 색 바꾸기
function UI.paint(frame, color)
	local s = frame:FindFirstChild("Skin")
	if s then
		s.ImageColor3 = color
	else
		frame.BackgroundColor3 = color
	end
end

function UI.panel(props, color, scale)
	local f = UI.make("Frame", props)
	skin(f, "panel", color or UI.Cream, scale)
	return f
end

function UI.pill(props, color, scale)
	local f = UI.make("Frame", props)
	skin(f, "pill", color, scale)
	return f
end

function UI.shade(c, amount)
	return if amount < 0 then c:Lerp(Color3.new(0, 0, 0), -amount) else c:Lerp(WHITE, amount)
end

-- 만화 점무늬와 햇살 무늬
function UI.dots(parent, transparency, size)
	local image = Art.single("dots")
	if image then
		return UI.make("ImageLabel", { Name = "Dots", BackgroundTransparency = 1, Image = image, ImageTransparency = transparency or 0.86, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(size or 18, size or 18), Size = UDim2.fromScale(1, 1), Parent = parent })
	end
	return nil
end

function UI.burst(parent, color, transparency)
	local image = Art.single("burst")
	if image then
		return UI.make("ImageLabel", { Name = "Burst", BackgroundTransparency = 1, Image = image, ImageColor3 = color, ImageTransparency = transparency or 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(1.6, 1.6), SizeConstraint = Enum.SizeConstraint.RelativeYY, Parent = parent })
	end
	return nil
end

-- 채워지는 막대
function UI.bar(props, back, front)
	local f = UI.make("Frame", props)
	skin(f, "pill", back, 0.42)
	local inner = UI.group({ Name = "Inner", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Parent = f })
	local fill = UI.make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), Parent = inner })
	skin(fill, "bar", front, 0.4)
	return f, fill
end

-- 두툼한 광택 버튼. word = 그림 글자 이름, icon = 왼쪽(또는 위) 아이콘
function UI.button(props, color, text, onClick, textSize, word)
	props.Text = ""
	props.AutoButtonColor = false
	local b = UI.make("TextButton", props)
	-- 낮은 버튼은 모서리도 작게
	local round = if props.Size.Y.Offset > 0 then math.min(0.6, props.Size.Y.Offset / 100) else 0.6
	skin(b, "btn", color, round)
	local gloss = Art.sprite("u_gloss")
	if gloss then
		skin(UI.make("Frame", { Name = "Shine", Size = UDim2.fromScale(1, 1), Parent = b }), "gloss", WHITE, round)
	else
		local g = UI.make("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, Size = UDim2.new(1, -12, 0.42, 0), Position = UDim2.fromOffset(6, 5), Parent = b })
		UI.corner(10).Parent = g
	end
	local label = UI.text({ Name = "Label", Text = text, TextSize = textSize or 26, ZIndex = 3, Size = UDim2.new(1, 0, 1, -6), Parent = b })
	if word and Art.sprite(word) then
		label.TextTransparency = 1
		label.UIStroke.Transparency = 1
		UI.word(word, text, (textSize or 26) * 1.2, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), ZIndex = 3, Parent = b }, props.Size.X.Offset > 0 and props.Size.X.Offset * 0.86 or nil)
	end
	local press = UI.make("UIScale", { Name = "Press", Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(press, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(press, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		Sound.play("click", 1.1)
		press.Scale = 0.86
		TweenService:Create(press, TweenInfo.new(0.4, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		if onClick then
			onClick()
		end
	end)
	return b, label
end

-- 버튼 글자 바꾸기 (그림 글자가 있으면 그림도 바꿈)
function UI.relabel(b, text, word, height)
	local label = b.Label
	if label.Text == text then
		return
	end
	label.Text = text
	local old = b:FindFirstChild("Word")
	if old then
		old:Destroy()
	end
	local use = word ~= nil and Art.sprite(word) ~= nil
	label.TextTransparency = if use then 1 else 0
	label.UIStroke.Transparency = if use then 1 else 0
	if use then
		UI.word(word, text, height, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), ZIndex = 3, Parent = b })
	end
end

function UI.tween(o, time, goals, style, dir)
	local t = TweenService:Create(o, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goals)
	t:Play()
	return t
end

-- 통통 튀며 나타나기
function UI.pop(frame, from, time)
	local s = frame:FindFirstChild("Pop") or UI.make("UIScale", { Name = "Pop", Parent = frame })
	s.Scale = from or 0.3
	UI.tween(s, time or 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
end

local PIPS = {
	[1] = { { 0.5, 0.5 } }, [2] = { { 0.27, 0.27 }, { 0.73, 0.73 } }, [3] = { { 0.25, 0.25 }, { 0.5, 0.5 }, { 0.75, 0.75 } },
	[4] = { { 0.27, 0.27 }, { 0.73, 0.27 }, { 0.27, 0.73 }, { 0.73, 0.73 } },
	[5] = { { 0.25, 0.25 }, { 0.75, 0.25 }, { 0.5, 0.5 }, { 0.25, 0.75 }, { 0.75, 0.75 } },
	[6] = { { 0.27, 0.22 }, { 0.73, 0.22 }, { 0.27, 0.5 }, { 0.73, 0.5 }, { 0.27, 0.78 }, { 0.73, 0.78 } },
}
-- 주사위 한 면. kind = white / gold / rainbow
function UI.die(props, kind)
	return UI.panel(props, Config.Dice[kind or "white"].color, props.Size.X.Offset / 150)
end
function UI.pips(face, n)
	for _, c in face:GetChildren() do
		if c.Name == "Pip" then
			c:Destroy()
		end
	end
	for _, p in PIPS[n] do
		local pip = UI.make("Frame", { Name = "Pip", BackgroundColor3 = if n == 1 then UI.Red else UI.Ink, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2] * 0.94), Size = UDim2.fromScale(0.18, 0.17), ZIndex = 3, Parent = face })
		UI.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = pip })
	end
end

-- 변형 펫 아이콘의 색
UI.VariantTint = { WHITE, Color3.fromRGB(255, 216, 96), Color3.fromRGB(160, 226, 255), WHITE, Color3.fromRGB(150, 96, 235) }
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 130, 150)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 226, 120)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 245, 160)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(130, 200, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 150, 255)),
})
function UI.petIcon(l, r, v, props, silhouette)
	props.ImageColor3 = if silhouette then Color3.new(0, 0, 0) else UI.VariantTint[v or 1]
	local image = UI.icon(`i_p{l}_{r}`, props, if silhouette then "❔" else "🐾")
	if v == 4 and not silhouette and image:IsA("ImageLabel") then
		UI.make("UIGradient", { Color = RAINBOW, Rotation = 45, Parent = image })
	end
	return image
end

return UI
