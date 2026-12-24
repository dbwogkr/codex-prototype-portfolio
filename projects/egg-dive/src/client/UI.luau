-- 화면 부품 만들기: 글자, 버튼, 판
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Sound = require(script.Parent:WaitForChild("Sound"))

local UI = {}
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local FONT = "rbxasset://fonts/families/BuilderSans.json"

UI.Ink = Color3.fromRGB(52, 38, 64)
UI.Cream = Color3.fromRGB(255, 249, 236)
UI.Green = Color3.fromRGB(104, 214, 92)
UI.Orange = Color3.fromRGB(255, 176, 56)
UI.Pink = Color3.fromRGB(255, 112, 146)
UI.Blue = Color3.fromRGB(88, 176, 255)
UI.Purple = Color3.fromRGB(160, 120, 255)
UI.Gray = Color3.fromRGB(168, 164, 178)
UI.Yellow = Color3.fromRGB(255, 226, 110)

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

function UI.corner(r)
	return UI.make("UICorner", { CornerRadius = UDim.new(0, r) })
end

function UI.stroke(color, thickness, border)
	return UI.make("UIStroke", {
		Color = color, Thickness = thickness * math.clamp(currentScale(), 0.6, 1.4), LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
	})
end

function UI.gradient(top, bottom, rotation)
	return UI.make("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = rotation or 90 })
end

-- 투명한 묶음
function UI.group(props, children)
	props.BackgroundTransparency = 1
	return UI.make("Frame", props, children)
end

function UI.text(props, outline)
	local base = {
		BackgroundTransparency = 1, FontFace = Font.new(FONT, props.Weight or Enum.FontWeight.ExtraBold), TextColor3 = Color3.new(1, 1, 1),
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

function UI.panel(props, color, children)
	props.BackgroundColor3 = color or UI.Cream
	local f = UI.make("Frame", props, children)
	UI.corner(18).Parent = f
	UI.stroke(UI.Ink, 4, true).Parent = f
	return f
end

function UI.shade(c, amount)
	return if amount < 0 then c:Lerp(Color3.new(0, 0, 0), -amount) else c:Lerp(Color3.new(1, 1, 1), amount)
end

-- 두툼한 버튼. onClick 은 눌릴 때 한 번 실행됩니다.
function UI.button(props, color, text, onClick, textSize)
	props.Text = ""
	props.AutoButtonColor = false
	props.BackgroundColor3 = color
	local b = UI.make("TextButton", props)
	UI.corner(16).Parent = b
	UI.stroke(UI.Ink, 4, true).Parent = b
	local gloss = UI.make("Frame", { Name = "Gloss", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, Size = UDim2.new(1, -12, 0.42, 0), Position = UDim2.fromOffset(6, 5), Parent = b })
	UI.corner(12).Parent = gloss
	local label = UI.text({ Name = "Label", Text = text, TextSize = textSize or 26, ZIndex = 3, Parent = b })
	local press = UI.make("UIScale", { Name = "Press", Parent = b })
	b.Activated:Connect(function()
		Sound.play("click", 1.1)
		press.Scale = 0.9
		TweenService:Create(press, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		if onClick then
			onClick()
		end
	end)
	return b, label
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

-- 모형을 그림처럼 보여 주는 칸
function UI.view(model, props, angle, zoom)
	props.BackgroundTransparency = 1
	props.Ambient = Color3.fromRGB(190, 190, 205)
	props.LightColor = Color3.fromRGB(255, 250, 240)
	props.LightDirection = Vector3.new(-0.6, -1, 0.7)
	local v = UI.make("ViewportFrame", props)
	model.Parent = v
	local cf, size = model:GetBoundingBox()
	local cam = UI.make("Camera", { FieldOfView = 24, Parent = v })
	local reach = math.max(size.X, size.Y, size.Z * 0.8) * (zoom or 1)
	local dir = CFrame.Angles(0, math.rad(angle or 205), 0) * CFrame.Angles(math.rad(-9), 0, 0)
	cam.CFrame = CFrame.new(cf.Position) * dir * CFrame.new(0, 0, reach / 2 / math.tan(math.rad(12)) * 1.12)
	v.CurrentCamera = cam
	return v
end

return UI
