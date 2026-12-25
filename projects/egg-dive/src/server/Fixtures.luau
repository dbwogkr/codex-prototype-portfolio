-- 목장마다, 마을마다 필요한 시설: 발판, 확장 표지판, 보물 제단, 순위표. 기본 도형 마을과 새 마을이 함께 씁니다.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))

local Fixtures = {}
local V = Vector3.new
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local NEON = Enum.Material.Neon
local INK, CREAM, GOLD, DEEP, WHITE = C(29, 16, 48), C(255, 243, 207), C(255, 200, 70), C(91, 63, 176), C(255, 255, 255)

function Fixtures.label(part, face, name, props)
	local gui = part:FindFirstChild("Label")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Label"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = part
	end
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	t.Text = ""
	t.TextColor3 = WHITE
	t.TextWrapped = false
	for k, v in props do
		t[k] = v
	end
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 4
	s.Parent = t
	t.Parent = gui
	return t
end

-- 먹선 테두리가 있는 동그란 발판
local function pad(k, name, pos, color)
	k:cyl(V(8.8, 0.24, 8.8), V(pos.X, 0.36, pos.Z), INK, { shadow = false })
	k:cyl(V(8.1, 0.24, 8.1), V(pos.X, 0.42, pos.Z), WHITE, { shadow = false })
	local p = k:cyl(V(6.9, 0.26, 6.9), V(pos.X, 0.48, pos.Z), color, { mat = NEON, trans = 0.15, shadow = false })
	p.Name = name
	return p
end

function Fixtures.plot(k, accent)
	local D = Layout.Half.Z
	for name, pos in Layout.Markers do
		if name ~= "AnvilPad" and name ~= "SlotPad" then
			local m = k:block(V(1, 1, 1), pos, accent, { trans = 1, shadow = false })
			m.Name = name
		end
	end
	pad(k, "AnvilPad", Layout.Markers.AnvilPad, C(255, 206, 70))
	pad(k, "SlotPad", Layout.Markers.SlotPad, C(120, 230, 90))
	-- 확장 표지판
	local at = Layout.Markers.SlotPad
	local sx, sz = at.X + 5.6, at.Z + 4.2 -- 입구 오른쪽, 울타리 바로 앞
	k:block(V(0.7, 4, 0.7), V(sx, 2, sz), C(142, 94, 60), { collide = true })
	k:block(V(6.3, 3.5, 0.5), V(sx, 4.6, sz), INK, { shadow = false })
	local sign = k:block(V(5.9, 3.1, 0.7), V(sx, 4.6, sz), C(255, 226, 160))
	sign.Name = "SlotSign"
	Fixtures.label(sign, Enum.NormalId.Front, "Count", { Size = UDim2.fromScale(1, 0.5), TextColor3 = WHITE, TextSize = 52 })
	Fixtures.label(sign, Enum.NormalId.Front, "Price", { Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.46), TextColor3 = C(140, 255, 120), TextSize = 52 })
	-- 보물 제단: 목장 뒤 계단식 단 위의 받침대 7개
	k:block(V(52, 4.4, 9), V(0, 2.2, D + 6.5), DEEP, { collide = true })
	k:block(V(52.6, 0.7, 9.6), V(0, 4.5, D + 6.5), GOLD, { shadow = false })
	k:block(V(44, 13, 1.4), V(0, 10.5, D + 10.6), INK, { shadow = false })
	k:block(V(43, 12.2, 1.6), V(0, 10.5, D + 10.4), C(122, 88, 214))
	local title = k:block(V(26, 3.6, 1), V(0, 18.4, D + 10.2), INK, { shadow = false })
	title.Name = "TreasureSign"
	Fixtures.label(title, Enum.NormalId.Front, "Text", { TextColor3 = C(255, 226, 90), TextSize = 84 })
	for i = 1, #Config.Treasures do
		local x = (i - (#Config.Treasures + 1) / 2) * 6.7
		local high = 3.2 - math.abs(i - (#Config.Treasures + 1) / 2) * 0.55
		k:cyl(V(4.4, 0.6, 4.4), V(x, 5.1, D + 5.5), INK, { shadow = false })
		local stand = k:block(V(3.2, high, 3.2), V(x, 4.8 + high / 2, D + 5.5), CREAM)
		stand.Name = `Stand{i}`
		k:block(V(3.7, 0.5, 3.7), V(x, 4.9 + high, D + 5.5), GOLD, { shadow = false })
		Fixtures.label(stand, Enum.NormalId.Front, "Text", { Text = "?", TextColor3 = C(176, 160, 220), TextSize = 92 })
	end
end

-- 순위표 3개
function Fixtures.boards(k)
	for i, board in Config.Boards do
		local a = math.rad(180 + (i - 2) * 17)
		k.origin = CFrame.new(math.sin(a) * 84, 0, math.cos(a) * 84) * CFrame.Angles(0, a, 0)
		local color = ({ C(80, 200, 255), C(120, 230, 90), C(200, 130, 255) })[i]
		for s = -1, 1, 2 do
			k:block(V(1.6, 26, 1.6), V(s * 11.4, 13, 0.6), C(142, 94, 60), { collide = true })
		end
		k:block(V(23.4, 23.4, 1), V(0, 14, 0.4), INK, { collide = true })
		k:block(V(22, 3.6, 1.2), V(0, 23.4, 0.3), color)
		local head = k:block(V(22, 3.6, 0.1), V(0, 23.4, -0.36), INK, { trans = 1, shadow = false })
		head.Name = `BoardHead{i}`
		Fixtures.label(head, Enum.NormalId.Front, "Text", { Text = board.title, TextSize = 92 })
		local face = k:block(V(22, 18, 0.4), V(0, 12.4, -0.2), C(43, 26, 77), { shadow = false })
		face.Name = `Board{i}`
		local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
		local common = { TextSize = 58, LineHeight = 1.16, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -50, 1, -30), Position = UDim2.fromOffset(25, 14) }
		local names = Fixtures.label(face, Enum.NormalId.Front, "Names", common)
		names.TextXAlignment = left
		names.Text = "순위를 불러오는 중…"
		local scores = Fixtures.label(face, Enum.NormalId.Front, "Scores", common)
		scores.TextXAlignment = right
		scores.TextColor3 = C(255, 226, 90)
	end
	k.origin = CFrame.identity
end

return Fixtures
