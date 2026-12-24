-- 컷신 도구: 카메라, 흔들림, 검은 띠, 번쩍임, 건너뛰기
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UI = require(script.Parent:WaitForChild("UI"))
local Net = require(script.Parent:WaitForChild("Net"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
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
		UI.tween(top, 0.3, { Size = UDim2.new(1, 0, 0.09, 0) })
		UI.tween(bottom, 0.3, { Size = UDim2.new(1, 0, 0.09, 0) })
	end
	if o.skip ~= false then
		cut:allowSkip()
	end
	return cut
end

function Cut:allowSkip()
	if self.skipButton then
		return
	end
	local holder = UI.autoScale(UI.group({ Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(150, 46), ZIndex = 30, Parent = screen }))
	UI.button({ Size = UDim2.fromScale(1, 1), Parent = holder }, UI.Ink, "건너뛰기 ▶▶", function()
		self.skipped = true
	end, 20)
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
				p.Size = Vector3.new(r * 0.28, 0.35 * (1 - t) + 0.05, 1.1 * (1 - t) + 0.05)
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
