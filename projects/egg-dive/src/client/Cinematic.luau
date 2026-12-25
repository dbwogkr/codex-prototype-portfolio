-- 컷신 도구: 카메라, 흔들림, 검은 띠, 번쩍임, 건너뛰기
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UI = require(script.Parent:WaitForChild("UI"))
local Net = require(script.Parent:WaitForChild("Net"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Kit = require(Shared:WaitForChild("Kit"))

local DAY = Lighting.ClockTime
local Cinematic = { active = nil, hide = {} } -- hide: 컷신 동안 숨길 화면들
local Cut = {}
Cut.__index = Cut

local screen = UI.screen("Cinematic", 50)
local top = UI.make("Frame", { Name = "Top", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), Parent = screen })
local bottom = UI.make("Frame", { Name = "Bottom", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), Parent = screen })
local flash = UI.make("Frame", { Name = "Flash", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = screen })
local captionBox = UI.autoScale(UI.group({ Name = "Caption", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(1000, 60), ZIndex = 21, Parent = screen }))
local caption = UI.text({ TextSize = 32, TextTransparency = 1, Parent = captionBox })
caption.UIStroke.Transparency = 1

-- 만화 효과: 그림 글자, 속도선, 꼬 사장의 무전
local effects = UI.screen("Effects", 48)
local lines = UI.make("ImageLabel", { Name = "Lines", BackgroundTransparency = 1, Image = Art.single("speed") or "", ImageTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = effects })
local letters = UI.group({ Name = "Letters", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = effects })
local radio = UI.autoScale(UI.group({ Name = "Radio", Position = UDim2.new(0, 26, 0.13, 0), Size = UDim2.fromOffset(480, 110), ZIndex = 3, Parent = effects }))

local tint = UI.make("ColorCorrectionEffect", { Name = "CutTint", Parent = Lighting })
local blur = UI.make("BlurEffect", { Name = "CutBlur", Size = 0, Parent = Lighting })

function Cinematic.begin(options)
	assert(not Cinematic.active, "컷신이 이미 진행 중입니다")
	local o = options or {}
	local camera = Workspace.CurrentCamera
	local folder = Instance.new("Folder")
	folder.Name = "Cut"
	folder.Parent = Workspace
	local cut = setmetatable({
		folder = folder, skipped = false, done = false, speed = if o.speed then o.speed elseif Net.state and Net.state.settings.fast then 1.9 else 1,
		cf = camera.CFrame, fov = 70, shakeAmount = 0, shakeEnd = 0, threads = {}, clock = DAY, conns = {},
	}, Cut)
	Cinematic.active = cut
	letters:ClearAllChildren()
	for _, gui in Cinematic.hide do
		gui.Enabled = false
	end
	for _, item in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat } do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, item, false)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("CutCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local cf = cut.cf
		local left = cut.shakeEnd - os.clock()
		if left > 0 then
			local a = cut.shakeAmount * math.min(1, left / 0.35)
			local t = os.clock() * 34
			cf *= CFrame.new(math.noise(t, 1) * a, math.noise(t, 2) * a, 0) * CFrame.Angles(math.noise(t, 3) * a * 0.03, math.noise(t, 4) * a * 0.03, math.noise(t, 5) * a * 0.05)
		end
		camera.CFrame = cf
		camera.FieldOfView = cut.fov
	end)
	if o.bars ~= false then
		UI.tween(top, 0.3, { Size = UDim2.new(1, 0, 0.1, 0) })
		UI.tween(bottom, 0.3, { Size = UDim2.new(1, 0, 0.1, 0) })
	end
	if o.skip ~= false then
		cut:allowSkip()
	end
	return cut
end

-- 위아래 검은 띠를 걷거나 다시 칩니다.
function Cut:bars(on)
	local size = UDim2.new(1, 0, if on then 0.1 else 0, 0)
	UI.tween(top, 0.2, { Size = size })
	UI.tween(bottom, 0.2, { Size = size })
end

function Cut:allowSkip()
	if self.skipButton then
		return
	end
	local holder = UI.autoScale(UI.group({ Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(150, 46), ZIndex = 30, Parent = screen }))
	UI.button({ Size = UDim2.fromScale(1, 1), Parent = holder }, UI.Deep, "건너뛰기 ▶▶", function()
		self.skipped = true
	end, 20)
	self.skipButton = holder
end

-- 내리치기 장면에서 나가기: 알은 계속 떨어지고, 마을을 돌아다니며 기다립니다.
function Cut:allowExit()
	local holder = UI.autoScale(UI.group({ Name = "Exit", Position = UDim2.fromScale(0.007, 0.062), Size = UDim2.fromOffset(84, 38), ZIndex = 30, Parent = screen }))
	UI.button({ Size = UDim2.fromScale(1, 1), Parent = holder }, UI.Red, "나가기", function()
		self.skipped = true
		self.exited = true
	end, 19, "b_exit")
	self.skipButton = holder
end

function Cut:finish()
	if self.done then
		return
	end
	self.done = true
	for _, co in self.threads do
		if coroutine.status(co) == "suspended" then
			task.cancel(co)
		end
	end
	RunService:UnbindFromRenderStep("CutCamera")
	letters:ClearAllChildren()
	UI.reset(radio)
	lines.ImageTransparency = 1
	self.folder:Destroy()
	if self.skipButton then
		self.skipButton:Destroy()
	end
	for _, c in self.conns do
		c:Disconnect()
	end
	UI.tween(top, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
	UI.tween(bottom, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
	self:say(nil)
	UI.tween(tint, 0.4, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	UI.tween(blur, 0.2, { Size = 0 })
	if self.clockTween then
		self.clockTween:Cancel()
	end
	Lighting.ClockTime = self.clock
	for _, item in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat } do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, item, true)
	end
	local camera = Workspace.CurrentCamera
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
	for _, gui in Cinematic.hide do
		gui.Enabled = true
	end
	Cinematic.active = nil
end

-- 연출용 소품을 만드는 도구. 컷신이 끝나면 함께 사라집니다.
function Cut:kit(name, origin)
	return Kit.new(name, self.folder, origin)
end

function Cut:wait(seconds)
	local stop = os.clock() + seconds / self.speed
	while os.clock() < stop and not self.skipped do
		task.wait()
	end
end

-- fn(0~1)을 매 프레임 부르며 시간이 끝날 때까지 기다립니다. 건너뛰면 바로 fn(1)로 끝냅니다.
function Cut:anim(seconds, fn, style, dir)
	local start, length = os.clock(), seconds / self.speed
	while not self.skipped do
		local a = (os.clock() - start) / length
		if a >= 1 then
			break
		end
		fn(TweenService:GetValue(a, style or Enum.EasingStyle.Linear, dir or Enum.EasingDirection.Out))
		RunService.PreRender:Wait()
	end
	fn(1)
end

-- 동시에 진행하는 동작
function Cut:also(fn)
	local co = task.spawn(fn)
	table.insert(self.threads, co)
	return co
end

function Cut:look(from, at, fov)
	self.cf = CFrame.lookAt(from, at)
	self.fov = fov or self.fov
	self.camToken = nil
end

function Cut:pan(seconds, from, at, fov, style, dir)
	local a, b, f0, f1 = self.cf, CFrame.lookAt(from, at), self.fov, fov or self.fov
	local token = {}
	self.camToken = token
	self:also(function()
		self:anim(seconds, function(t)
			if self.camToken == token then
				self.cf = a:Lerp(b, t)
				self.fov = f0 + (f1 - f0) * t
			end
		end, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.InOut)
	end)
end

function Cut:shake(amount, seconds)
	self.shakeAmount = amount
	self.shakeEnd = os.clock() + seconds
end

-- strength 1 = 화면을 완전히 덮음, 0.4 = 살짝 물듦
function Cut:flash(color, hold, fade, strength)
	flash.BackgroundColor3 = color or Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1 - (strength or 1)
	task.delay((hold or 0) / self.speed, function()
		UI.tween(flash, (fade or 0.35) / self.speed, { BackgroundTransparency = 1 })
	end)
end

function Cut:fadeOut(seconds, color)
	flash.BackgroundColor3 = color or Color3.new(0, 0, 0)
	self:anim(seconds, function(t)
		flash.BackgroundTransparency = 1 - t
	end)
end

function Cut:fadeIn(seconds)
	UI.tween(flash, seconds / self.speed, { BackgroundTransparency = 1 })
end

function Cut:say(text, color)
	if text then
		caption.Text = text
		caption.TextColor3 = color or Color3.new(1, 1, 1)
		UI.tween(caption, 0.2, { TextTransparency = 0 })
		UI.tween(caption.UIStroke, 0.2, { Transparency = 0 })
	else
		UI.tween(caption, 0.2, { TextTransparency = 1 })
		UI.tween(caption.UIStroke, 0.2, { Transparency = 1 })
	end
end

-- 만화 의성어를 화면에 쾅 찍습니다. o = { x, y(0~1), h 높이, rot 기울기, time 보이는 시간 }
function Cut:sfx(word, text, o)
	if self.skipped then
		return
	end
	local holder = UI.autoScale(UI.group({ Name = "Sfx", Position = UDim2.fromScale(o.x or 0.5, o.y or 0.4), Size = UDim2.fromOffset(2, 2), Parent = letters }))
	local label = UI.word(word, text, o.h or 170, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = (o.rot or -6) + 9, Parent = holder }, 900)
	UI.pop(label, 2.3, 0.24)
	UI.tween(label, 0.5, { Rotation = o.rot or -6 }, Enum.EasingStyle.Elastic)
	task.delay((o.time or 0.9) / self.speed, function()
		if holder.Parent then
			UI.tween(label.Pop, 0.14, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.15)
			holder:Destroy()
		end
	end)
end

function Cut:clearSfx()
	letters:ClearAllChildren()
end

-- 화면 가장자리의 속도선
function Cut:lines(seconds)
	if not Art.hasImages then
		return
	end
	self:also(function()
		local stop = os.clock() + seconds / self.speed
		while os.clock() < stop and not self.skipped do
			lines.ImageTransparency = 0.5
			lines.Rotation = if lines.Rotation == 0 then 180 else 0
			task.wait(0.05)
		end
		lines.ImageTransparency = 1
	end)
end

-- 꼬 사장의 무전. mood = "" / "_sleep" / "_shock"
function Cut:boss(text, mood)
	UI.reset(radio)
	if not text or self.skipped then
		return
	end
	local g = UI.group({ Size = UDim2.fromScale(1, 1), Parent = radio })
	local width = math.clamp(utf8.len(text) * 23 + 110, 260, 410)
	local p = UI.panel({ Position = UDim2.fromOffset(46, 14), Size = UDim2.fromOffset(width, 84), Parent = g }, UI.Cream, 0.75)
	UI.text({ Text = text, TextColor3 = UI.Ink, TextSize = 22, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -86, 1, -18), Position = UDim2.fromOffset(70, 5), Weight = Enum.FontWeight.Heavy, ZIndex = 3, Parent = p }, 0)
	local circle = UI.icon("u_circle", { Size = UDim2.fromOffset(108, 108), ImageColor3 = Color3.fromRGB(255, 190, 70), ZIndex = 4, Parent = g }, "")
	local face = UI.icon("i_boss" .. (mood or ""), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(108, 108), Rotation = -16, ZIndex = 5, Parent = circle }, "🐔")
	UI.tween(face, 0.8, { Rotation = 0 }, Enum.EasingStyle.Elastic)
	UI.pop(g, 0.4, 0.3)
	Sound.play("swish", 1.6, 0.6)
end

-- 피사체 뒤를 가득 채우는 만화 햇살 벽. 카메라를 항상 마주 보며 천천히 돕니다.
function Cut:sunburst(at, distance, size, a, b)
	local image = Art.single("burst")
	if not image then
		return nil
	end
	local wall = Instance.new("Part")
	wall.Name = "Sunburst"
	wall.Anchored, wall.CanCollide, wall.CanQuery, wall.CanTouch, wall.CastShadow = true, false, false, false, false
	wall.Transparency = 1
	wall.Size = Vector3.new(size, size, 0.1)
	local gui = UI.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(800, 800), LightInfluence = 0, Parent = wall })
	UI.make("Frame", { BackgroundColor3 = a, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	local rays = UI.make("ImageLabel", { BackgroundTransparency = 1, Image = image, ImageColor3 = b, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.45, 1.45), ZIndex = 2, Parent = gui })
	UI.dots(gui, 0.88, 13).ZIndex = 3
	local glow = UI.icon("u_glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 4, Parent = gui }, "")
	local function face()
		local eye = self.cf.Position
		local away = (at - eye).Unit
		wall.CFrame = CFrame.lookAt(at + away * distance, eye)
	end
	face()
	wall.Parent = self.folder
	self:also(function()
		while wall.Parent do
			face()
			rays.Rotation = os.clock() * 14 % 360
			glow.ImageTransparency = 0.12 + math.sin(os.clock() * 5) * 0.08
			task.wait()
		end
	end)
	return wall
end

-- 피사체 뒤에서 퍼지는 빛살. set(투명도) 로 세기를 바꿉니다.
function Cut:rays(at, distance, size, color)
	local image = Art.single("burst")
	if not image then
		return nil
	end
	local part = Instance.new("Part")
	part.Name = "Rays"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(size, size, 0.1)
	local gui = UI.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(700, 700), LightInfluence = 0, Parent = part })
	local rays = UI.make("ImageLabel", { BackgroundTransparency = 1, Image = image, ImageColor3 = color, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = gui })
	local halo = UI.icon("u_glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1, ZIndex = 2, Parent = gui }, "")
	local function face()
		local eye = self.cf.Position
		part.CFrame = CFrame.lookAt(at + (at - eye).Unit * distance, eye)
	end
	face()
	part.Parent = self.folder
	self:also(function()
		while part.Parent do
			face()
			rays.Rotation = os.clock() * 16 % 360
			task.wait()
		end
	end)
	return { part = part, set = function(value)
		UI.tween(rays, 0.2, { ImageTransparency = value })
		UI.tween(halo, 0.2, { ImageTransparency = math.max(0, value - 0.25) })
	end }
end

function Cut:mood(seconds, props, clock)
	UI.tween(tint, seconds / self.speed, props)
	if clock then
		self.clockTween = UI.tween(Lighting, seconds / self.speed, { ClockTime = clock })
	end
end

function Cut:blur(size, seconds)
	UI.tween(blur, seconds or 0.2, { Size = size })
end

-- 사방으로 튀는 조각들
function Cut:burst(at, options)
	local o = options
	local k = self:kit("Burst")
	local bits = {}
	for i = 1, o.count do
		local s = (o.size or 1) * (0.5 + math.random() * 0.9)
		local color = o.colors[(i - 1) % #o.colors + 1]
		local part = if o.round then k:ball(Vector3.one * s, at, color, { mat = o.mat, shadow = false }) else k:block(Vector3.new(s, s * 0.8, s), at, color, { mat = o.mat, shadow = false })
		local a = math.random() * math.pi * 2
		local out = (o.speed or 20) * (0.4 + math.random() * 0.8)
		bits[i] = { part = part, v = Vector3.new(math.cos(a) * out, (o.up or 26) * (0.5 + math.random() * 0.8), math.sin(a) * out), spin = Vector3.new(math.random(), math.random(), math.random()) * 9, size = part.Size }
	end
	self:also(function()
		local life = o.life or 1.1
		self:anim(life, function(t)
			local time = t * life
			for _, b in bits do
				local p = at + b.v * time + Vector3.new(0, -(o.gravity or 55) * time * time / 2, 0)
				b.part.CFrame = CFrame.new(p) * CFrame.Angles(b.spin.X * time, b.spin.Y * time, b.spin.Z * time)
				b.part.Size = b.size * math.max(0.05, 1 - t * t)
			end
		end)
		k.model:Destroy()
	end)
end

-- 바닥에 퍼지는 고리
function Cut:ring(at, color, radius, seconds)
	local k = self:kit("Ring")
	local parts = {}
	for i = 1, 24 do
		parts[i] = k:block(Vector3.one, Vector3.zero, color, { mat = Enum.Material.Neon, shadow = false })
	end
	self:also(function()
		self:anim(seconds or 0.5, function(t)
			local r = 1 + radius * t
			for i, p in parts do
				local a = i / 24 * math.pi * 2
				p.Size = Vector3.new(r * 0.28, 0.3 * (1 - t) + 0.05, 0.55 * (1 - t) + 0.05)
				p.CFrame = CFrame.new(at) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, r)
				p.Transparency = t * t
			end
		end, Enum.EasingStyle.Quad)
		k.model:Destroy()
	end)
end

-- 하늘에서 떨어지는 색종이
function Cut:confetti(at, count, spread)
	local k = self:kit("Confetti")
	local bits = {}
	for i = 1, count do
		local p = k:block(Vector3.new(0.5, 0.08, 0.32), at, Color3.fromHSV(math.random(), 0.65, 1), { shadow = false })
		bits[i] = { p = p, x = (math.random() - 0.5) * spread, z = (math.random() - 0.5) * spread, y = 9 + math.random() * 9, s = 3 + math.random() * 5, d = 5 + math.random() * 4 }
	end
	self:also(function()
		local start = os.clock()
		while not self.done do
			local t = os.clock() - start
			for _, b in bits do
				b.p.CFrame = CFrame.new(at + Vector3.new(b.x + math.sin(t * 2 + b.s) * 1.2, b.y - t * b.d, b.z)) * CFrame.Angles(t * b.s, t * 2, t * b.s * 0.6)
			end
			if t > 5 then
				break
			end
			task.wait()
		end
		k.model:Destroy()
	end)
end

return Cinematic
