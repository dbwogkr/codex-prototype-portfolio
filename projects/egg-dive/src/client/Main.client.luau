-- 클라이언트 시작점
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local here = script.Parent
local Net = require(here:WaitForChild("Net"))
local UI = require(here:WaitForChild("UI"))
local Sound = require(here:WaitForChild("Sound"))
local Hud = require(here:WaitForChild("Hud"))
local Panels = require(here:WaitForChild("Panels"))
local Shaft = require(here:WaitForChild("Shaft"))
local Smash = require(here:WaitForChild("Smash"))
local Ranch = require(here:WaitForChild("Ranch"))
local Tutorial = require(here:WaitForChild("Tutorial"))
local Intro = require(here:WaitForChild("Intro"))
local Cinematic = require(here:WaitForChild("Cinematic"))
local Props = require(here:WaitForChild("Props"))
local Hatch = require(here:WaitForChild("Hatch"))

local player = Players.LocalPlayer
Hud.show(false)
pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false)

-- 화사한 분위기
UI.make("BloomEffect", { Intensity = 0.45, Size = 26, Threshold = 1.6, Parent = Lighting })
UI.make("SunRaysEffect", { Intensity = 0.08, Spread = 0.7, Parent = Lighting })
UI.make("ColorCorrectionEffect", { Name = "Base", Saturation = 0.14, Contrast = 0.06, Parent = Lighting })
UI.make("Atmosphere", { Density = 0.22, Offset = 0.2, Color = Color3.fromRGB(214, 236, 255), Decay = Color3.fromRGB(150, 190, 235), Glare = 0.1, Haze = 0.8, Parent = Lighting })

local state, extra = Net.load()
Sound.preload()
Sound.setVolume(state.settings.musicVolume, state.settings.sfxVolume)
Sound.setTrack(state.settings.music)
task.spawn(Shaft.build)
local plot = Smash.plot()
Ranch.start(plot.Parent, plot)
Smash.readyAt = os.clock() + extra.wait

---------------------------------------------------------------- 가게 앞 안내판
local function board(part, height)
	local gui = UI.make("BillboardGui", { Name = "Board", Size = UDim2.fromOffset(290, 84), StudsOffsetWorldSpace = Vector3.new(0, height, 0), MaxDistance = 110, LightInfluence = 0, Adornee = part, Parent = part })
	local a = UI.text({ Name = "Top", TextSize = 24, Size = UDim2.new(1, 0, 0, 34), Parent = gui }, 3)
	local b = UI.text({ Name = "Price", TextSize = 32, Size = UDim2.new(1, 0, 0, 42), Position = UDim2.fromOffset(0, 34), Parent = gui }, 3.5)
	return function(item, cash, note)
		a.Text = if item then `{item.name} · {note}` else "모두 모았어요!"
		b.Text = if item then `${Format.short(item.cost)}` else ""
		b.TextColor3 = if item and cash >= item.cost then UI.Green else Color3.fromRGB(255, 130, 130)
	end
end
local map = Workspace:WaitForChild("Map")
local hammerPad, trailPad = map:WaitForChild("HammerPad"), map:WaitForChild("TrailPad")
local trainSpot = plot:WaitForChild("Train")
local hammerBoard, trailBoard, anvilBoard = board(hammerPad, 5), board(trailPad, 5), board(plot:WaitForChild("AnvilTop"), 5)

---------------------------------------------------------------- 훈련
local swingTool = Props.tool(1, 0.8)
local anvilTop = plot:WaitForChild("AnvilTop")
local anvilHome = CFrame.new(anvilTop.Position + Vector3.new(0, 0.5, 0)) * plot:WaitForChild("Train").CFrame.Rotation
local lastLift, lifting = 0, false
local zone = nil

local function lift(auto)
	local now = os.clock()
	if lifting or now - lastLift < 1 / Config.TrainRate then
		return
	end
	lastLift = now
	lifting = true
	local hit = CFrame.new(0, 0, 3.4)
	Sound.play("anvil" .. math.random(1, 2), 0.9 + math.random() * 0.25, if auto then 0.5 else 1)
	task.spawn(function()
		for i = 1, 5 do
			swingTool:PivotTo(anvilHome * hit * CFrame.Angles(math.rad(40 - 128 * (i / 5) ^ 2), 0, 0))
			RunService.PreRender:Wait()
		end
		local flash = UI.make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 225, 120), Size = Vector3.one * 1.4, Position = anvilTop.Position + Vector3.new(0, 0.9, 0), Parent = Workspace })
		TweenService:Create(flash, TweenInfo.new(0.22), { Size = Vector3.one * 3.6, Transparency = 1 }):Play()
		task.delay(0.25, flash.Destroy, flash)
		for i = 1, 5 do
			swingTool:PivotTo(anvilHome * hit * CFrame.Angles(math.rad(-88 + 128 * i / 5), 0, 0))
			RunService.PreRender:Wait()
		end
	end)
	local ok, value = Net.call("train")
	lifting = false
	if ok then
		local s = Net.state
		s.power, s.xp, s.xpNeed = value.power, value.xp, value.xpNeed
		Hud.float(`+{Format.short(value.gain)}`, UI.Yellow)
		if value.ups > 0 then
			Sound.play("chime", 1.2)
			Hud.float(`힘 +{value.ups}!`, UI.Orange)
		end
		Hud.refresh(s)
		Tutorial.refresh(s)
	end
end

---------------------------------------------------------------- 자동 내리치기
local autoOn = false
local function autoLoop()
	while true do
		task.wait(0.3)
		if autoOn and not Cinematic.active and not Smash.busy then
			local result, problem = Smash.auto()
			if result then
				local name = string.gsub(Hatch.richName(result.pet), "<[^>]+>", "")
				Hud.toast(`{name} · {Hatch.odds(result.odds)}`, Config.Rarities[Hatch.tier(result.pet)].color:Lerp(UI.Ink, 0.45))
				Sound.play(if Hatch.tier(result.pet) >= 4 then "fanfare" else "crack1", 1, 0.7)
				if result.treasure then
					Sound.play("win")
					Hud.toast(`보물 발견! {Config.Treasures[result.treasure].name}`, UI.Purple)
				end
			elseif problem then
				autoOn = false
				Hud.toast(problem, Color3.fromRGB(235, 90, 100))
			end
		end
	end
end

---------------------------------------------------------------- 버튼과 상태 표시
local function refreshButtons(s)
	local left = Smash.readyAt - os.clock()
	if zone == "train" then
		Hud.main("망치 들기!", Color3.fromRGB(255, 140, 90))
		local item = Config.Anvils[s.anvil + 1]
		if item then
			Hud.side(`모루 강화\n${Format.short(item.cost)}`, if s.cash >= item.cost then UI.Blue else UI.Gray)
		else
			Hud.side(nil)
		end
	else
		Hud.main(if left > 0.1 then `{math.ceil(left)}초` else "내리치기!", UI.Orange, left > 0.1)
		if s.tutorial <= 7 then
			Hud.side(nil)
		elseif s.auto then
			Hud.side(if autoOn then "자동\n켜짐" else "자동\n꺼짐", if autoOn then UI.Green else UI.Gray)
		else
			Hud.side(`자동 해금\n${Format.short(Config.AutoSmashCost)}`, if s.cash >= Config.AutoSmashCost then UI.Blue else UI.Gray)
		end
	end
end

local seenCount = nil
local function onState(s)
	Hud.refresh(s)
	refreshButtons(s)
	hammerBoard(Config.Hammers[s.hammerOwned + 1], s.cash, `주사위 {(Config.Hammers[s.hammerOwned + 1] or { dice = 0 }).dice}개`)
	trailBoard(Config.Trails[s.trailOwned + 1], s.cash, `경험치 ×{(Config.Trails[s.trailOwned + 1] or { mult = 0 }).mult}`)
	anvilBoard(Config.Anvils[s.anvil + 1], s.cash, `경험치 +{Format.short((Config.Anvils[s.anvil + 1] or { xp = 0 }).xp)}`)
	local n = 0
	for _ in s.seen do
		n += 1
	end
	if seenCount and n > seenCount then
		Hud.badge("index", "N")
	end
	seenCount = n
	Hud.badge("bag", if s.petCount >= Config.BagLimit - 15 then "!" else nil)
	if not Cinematic.active then
		Tutorial.refresh(s)
	end
end

Hud.onMenu = function(name)
	if name == "index" then
		Hud.badge("index", nil)
	end
	Panels.toggle(name)
end

local function press()
	if Cinematic.active or Panels.current then
		return
	end
	if zone == "train" then
		lift(false)
		return
	end
	local problem = Smash.start(Tutorial.smashGuide())
	if problem then
		Hud.toast(problem, Color3.fromRGB(235, 90, 100))
	end
end
Hud.onMain = press
Hud.onSide = function()
	local s = Net.state
	if zone == "train" then
		local item = Config.Anvils[s.anvil + 1]
		local ok, value = Net.call("buy", "anvil")
		Sound.play(if ok then "win" else "swish", if ok then 1 else 0.6)
		Hud.toast(if ok then `{item.name} 완성! 경험치 +{Format.short(item.xp)}` else value, if ok then UI.Green else Color3.fromRGB(235, 90, 100))
	elseif s.auto then
		autoOn = not autoOn
		refreshButtons(s)
	else
		local ok, value = Net.call("buy", "auto")
		Hud.toast(if ok then "자동 내리치기를 얻었어요! 버튼으로 켜고 끌 수 있어요" else value, if ok then UI.Green else Color3.fromRGB(235, 90, 100))
		if ok then
			Sound.play("fanfare")
		end
	end
end
UserInputService.InputBegan:Connect(function(input, handled)
	if handled then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		press()
	end
end)

Panels.onReplay = function()
	Intro.play(plot)
end

---------------------------------------------------------------- 위치 확인: 모루 옆, 가게 앞
local function flatDistance(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local autoPanel = nil
task.spawn(function()
	while true do
		task.wait(0.12)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and not Cinematic.active then
			local p = root.Position
			local before = zone
			zone = if flatDistance(p, trainSpot.Position) < 8 then "train" else nil
			swingTool.Parent = if zone == "train" then Workspace else nil
			if zone ~= before and zone == "train" then
				swingTool:PivotTo(anvilHome * CFrame.new(0, 0, 3.4) * CFrame.Angles(math.rad(40), 0, 0))
			end
			local shop = if flatDistance(p, hammerPad.Position) < 6.5 then "hammer" elseif flatDistance(p, trailPad.Position) < 6.5 then "trail" else nil
			if shop ~= autoPanel then
				if shop then
					Panels.open(shop)
				elseif Panels.current == autoPanel then
					Panels.close()
				end
				autoPanel = shop
			end
			refreshButtons(Net.state)
			if zone == "train" and not Panels.current and os.clock() - lastLift > 1 / Config.AutoTrainRate then
				task.spawn(lift, true)
			end
		elseif Cinematic.active then
			swingTool.Parent = nil
			zone = nil
		end
	end
end)

---------------------------------------------------------------- 시작
if not state.introSeen then
	Intro.play(plot)
	Net.call("introSeen")
end
Cinematic.hide = { Hud.screen, player:WaitForChild("PlayerGui"):WaitForChild("Panels") }
Tutorial.start()
Net.onChange(onState)
Hud.show(true)
task.spawn(autoLoop)
if extra.offline > 0 then
	Panels.popup("다녀오셨어요!", { `자리를 비운 동안 펫들이 ${Format.short(extra.offline)} 을 벌었어요` }, "받기", function()
		Net.call("offline")
		Sound.play("coin")
		Sound.play("win")
	end)
end
