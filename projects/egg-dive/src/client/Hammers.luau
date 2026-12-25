-- 내리치는 방법 7종의 컷신. 각각 충돌 직전까지를 연출합니다.
local Sound = require(script.Parent:WaitForChild("Sound"))
local V = Vector3.new
local E = Enum.EasingStyle
local IN, OUT = Enum.EasingDirection.In, Enum.EasingDirection.Out
local NEON = Enum.Material.Neon

local Hammers = {}

-- 1. 나무 망치: 머리 위로 치켜들고 뛰어들어 내려찍기. 카메라는 조준 구도 그대로
Hammers[1] = function(cut, st, tool)
	cut:anim(0.28, function(t)
		st:move(0.3 * t, 0)
		st:grip(tool, -10 + 34 * t)
	end, E.Quad)
	Sound.play("swish", 0.9)
	cut:anim(0.32, function(t)
		st:move(0.3 + 2.9 * t, 0.55 * t)
		st:grip(tool, 24 + 14 * t)
	end, E.Quad)
	Sound.play("whoosh", 1.1)
	cut:anim(0.15, function(t)
		st:move(3.2 - 1.2 * t, 0.55 + 0.45 * t)
		st:grip(tool, 38 - 163 * t)
	end, E.Quad, IN)
end

-- 2. 프라이팬: 알을 높이 뒤집어 올린 뒤 떨어지는 순간 쾅
Hammers[2] = function(cut, st, tool)
	local egg = st.eggModel
	st:move(0, 1)
	st:grip(tool, -92)
	cut:wait(0.2)
	Sound.play("swish", 0.8)
	cut:pan(0.6, st:at(0, 6, -16.7), st:at(0, 12.5, 6), 52, E.Quad, OUT)
	cut:anim(0.6, function(t)
		st:grip(tool, -92 + 117 * math.min(1, t * 2.2))
		egg:PivotTo(st.A * CFrame.new(0, 19 * t, 0) * CFrame.Angles(t * 9, 0, 0))
	end, E.Quad)
	Sound.play("chime", 1.4)
	cut:sfx("x_spin", "빙글빙글~", { x = 0.3, y = 0.3, h = 130, rot = -8, time = 0.55 })
	cut:anim(0.25, function(t)
		egg:PivotTo(st.A * CFrame.new(0, 19, 0) * CFrame.Angles(9 + t * 4, 0, 0))
	end)
	cut:pan(0.3, st:at(0, 4.9, -16.7), st:at(0, 3.2, 12), 35, E.Quad, IN)
	cut:anim(0.32, function(t)
		egg:PivotTo(st.A * CFrame.new(0, 19 * (1 - t), 0) * CFrame.Angles((1 - t) * 6.28, 0, 0))
		st:grip(tool, 25 + 35 * math.min(1, t * 1.6) - (if t > 0.7 then 155 * (t - 0.7) / 0.3 else 0))
	end, E.Quad, IN)
	cut:say(nil)
end

-- 떨어지는 도구를 바로 앞에서 따라가는 카메라. size 는 도구의 키
local function chase(cut, st, tool, o)
	cut:lines(o.time)
	cut:anim(o.time, function(t)
		local y = o.from + (o.to - o.from) * t
		tool:PivotTo(st.A * CFrame.new(0, y, 0) * CFrame.Angles(0, (o.spin or 0) * t, math.sin(t * 14) * (o.wobble or 0)))
		local d = o.size * (2.5 - 0.45 * t)
		cut.cf = CFrame.lookAt(st:at(d * 0.32, y + o.size * (0.15 + 0.5 * t), -d), st:at(0, y + o.size * 0.5, 0))
		cut.fov = 50
	end)
end

-- 하늘에서 떨어지는 공통 동작: 그림자 → 따라가기 → 떨어짐
local function fromSky(cut, st, tool, o)
	local grow = st:shadow(o.radius)
	st:arms(20)
	cut:say(o.line)
	cut:anim(0.4, function(t)
		grow(t * 0.6)
	end)
	Sound.play("riser", o.pitch or 1)
	if o.sfx then
		cut:sfx(o.sfx[1], o.sfx[2], { x = 0.27, y = 0.24, h = o.sfx[3], rot = -6, time = o.time - 0.1 })
	end
	chase(cut, st, tool, { size = o.size, from = 74, to = 34, time = o.time, spin = o.spin, wobble = o.wobble })
	cut:look(st:at(0, 6.6, -23), st:at(0, 6, 6), 48)
	st:arms(165)
	cut:anim(0.24, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 24 + (o.land - 24) * t, 0) * CFrame.Angles(0, (o.spin or 0) * (1 + t * 0.3), 0))
		grow(0.6 + 0.4 * t)
	end, E.Quad, IN)
	cut:say(nil)
end

-- 3. 볼링공
Hammers[3] = function(cut, st, tool)
	fromSky(cut, st, tool, { radius = 3.4, size = 6, land = 1.5, time = 0.95, spin = 6, line = "어디서 휘파람 소리가…" })
	cut:sfx("x_strike", "스트라이크!!", { x = 0.5, y = 0.66, h = 150, rot = 4, time = 0.8 })
	cut:burst(st:at(0, 3, 0), { count = 10, colors = { Color3.new(1, 1, 1), Color3.fromRGB(235, 60, 70) }, size = 1.7, speed = 30, up = 30, round = true, life = 1.3 })
end

-- 4. 피아노
Hammers[4] = function(cut, st, tool)
	for i = 1, 5 do
		task.delay(i * 0.16 / cut.speed, Sound.play, "chime", 0.8 + i * 0.15, 0.7)
	end
	fromSky(cut, st, tool, { radius = 5, size = 10, land = 1, time = 1.15, wobble = 0.16, sfx = { "x_piano", "♪ 도레미파…솔?", 110 } })
	cut:burst(st:at(0, 4, 0), { count = 26, colors = { Color3.new(1, 1, 1), Color3.fromRGB(40, 34, 48), Color3.fromRGB(255, 205, 90) }, size = 1.4, speed = 32, up = 36, life = 1.4 })
	for i = 1, 4 do
		Sound.play("chime", 0.5 + i * 0.37)
	end
end

-- 5. 로켓 주먹: 지구 한 바퀴
Hammers[5] = function(cut, st, tool)
	local flames = {}
	for _, p in tool:GetChildren() do
		if p.Name == "Flame" or string.find(p.Name, "_g", 1, true) then
			table.insert(flames, p)
		end
	end
	st:arms(90)
	tool:PivotTo(st.A * CFrame.new(0, 4.5, 0.5) * CFrame.Angles(math.rad(90), 0, 0))
	cut:sfx("x_launch", "발사!!", { x = 0.3, y = 0.3, h = 190, rot = -8, time = 0.8 })
	cut:lines(0.9)
	cut:wait(0.35)
	Sound.play("whoosh", 0.7)
	cut:shake(0.8, 0.5)
	cut:anim(0.5, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 4.5 + 90 * t * t, -120 * t) * CFrame.Angles(math.rad(90 + 50 * t), 0, 0))
	end, E.Quad, IN)
	cut:say("…지구 한 바퀴 도는 중…")
	-- 작은 지구를 도는 주먹
	local far = st.A * CFrame.new(0, 420, 0)
	local k = cut:kit("Earth", far)
	k:ball(V(30, 30, 30), Vector3.zero, Color3.fromRGB(70, 150, 240), { shadow = false })
	for i = 0, 6 do
		local a = i * 2.4
		local p = V(math.cos(a), math.sin(i * 1.7) * 0.7, math.sin(a)).Unit * 11.5
		k:ball(V(13, 9, 10), p, Color3.fromRGB(110, 200, 110), { shadow = false })
	end
	-- 깜짝 놀란 지구
	for s = -1, 1, 2 do
		k:ball(V(3.4, 5, 1.6), V(s * 4.6, 3.4, -14), Color3.new(1, 1, 1), { shadow = false })
		k:ball(V(1.5, 2.2, 1), V(s * 4.4, 3.1, -14.9), Color3.fromRGB(29, 16, 48), { shadow = false })
	end
	k:ball(V(3, 3.6, 1.4), V(0, -3.4, -14.6), Color3.fromRGB(29, 16, 48), { shadow = false })
	cut:look((far * CFrame.new(0, 10, -58)).Position, far.Position, 52)
	local small = st:tool(5, 0.7)
	tool:PivotTo(st.A * CFrame.new(0, 300, 0))
	cut:anim(0.95, function(t)
		local a = -0.6 + t * 6.9
		small:PivotTo(far * CFrame.Angles(0.35, a, 0) * CFrame.new(0, 0, -23) * CFrame.Angles(0, 0, math.rad(-90)))
	end)
	k.model:Destroy()
	small:Destroy()
	cut:say(nil)
	cut:lines(0.4)
	Sound.play("whoosh", 1.2)
	chase(cut, st, tool, { size = 9, from = 80, to = 40, time = 0.6, wobble = 0.08 })
	cut:look(st:at(0, 6.6, -23), st:at(0, 6, 6), 48)
	cut:anim(0.18, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 24 - 22 * t, 0))
		for _, f in flames do
			f.Transparency = math.random() * 0.4
		end
	end, E.Quad, IN)
	cut:say(nil)
end

-- 6. 고래: 느린 배치기
Hammers[6] = function(cut, st, tool)
	local grow = st:shadow(8)
	cut:mood(0.4, { Brightness = -0.12, TintColor = Color3.fromRGB(190, 220, 255) })
	st:arms(20)
	cut:say("갑자기 어두워졌어요")
	Sound.play("riser", 0.7)
	cut:anim(0.6, function(t)
		grow(t * 0.7)
	end)
	cut:say(nil)
	cut:sfx("x_whale", "고래다아아!!", { x = 0.25, y = 0.2, h = 130, rot = -7, time = 1.2 })
	chase(cut, st, tool, { size = 15, from = 90, to = 58, time = 1.35, wobble = 0.07 }) -- 느리게
	cut:look(st:at(0, 9, -27), st:at(0, 11, 0), 62)
	Sound.play("whoosh", 0.6)
	cut:anim(0.22, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 28 - 27.4 * t, 0))
		grow(0.8 + 0.2 * t)
	end, E.Quad, IN)
	cut:mood(0.3, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	cut:say(nil)
	cut:burst(st:at(0, 2, 0), { count = 40, colors = { Color3.fromRGB(140, 215, 255), Color3.new(1, 1, 1) }, size = 1.6, speed = 36, up = 44, round = true, life = 1.4 })
end

-- 7. 거인의 손가락: 하늘이 열리고, 조용히, 톡
Hammers[7] = function(cut, st, tool)
	Sound.scene("silent")
	cut:mood(0.6, { Brightness = 0.06, TintColor = Color3.fromRGB(255, 236, 196), Saturation = 0.1 })
	cut:look(st:at(6, 1.5, -10), st:at(0, 6, 2), 70)
	cut:pan(0.9, st:at(6, 1.5, -10), st:at(0, 60, 6), 78)
	local k = cut:kit("Heaven", st.A)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		k:ball(V(34, 14, 24), V(math.cos(a) * 40, 118 + i % 3 * 5, math.sin(a) * 40), Color3.new(1, 1, 1), { shadow = false })
	end
	local beam = k:cyl(V(26, 130, 26), V(0, 64, 0), Color3.fromRGB(255, 240, 180), { mat = NEON, trans = 1, shadow = false })
	Sound.play("chimeBig", 0.7)
	cut:say("하늘이 열렸습니다")
	cut:anim(1.1, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 130 - 60 * t, 0))
		beam.Transparency = 1 - 0.22 * t
	end)
	cut:look(st:at(-8, 14, -34), st:at(0, 22, 0), 66)
	cut:anim(1, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 70 - 62 * t, 0))
	end, E.Quad)
	st:shot("aim")
	st:arms(165)
	cut:say("…")
	cut:wait(0.55)
	cut:anim(0.16, function(t)
		tool:PivotTo(st.A * CFrame.new(0, 8 - 4.4 * t, 0))
	end, E.Quad)
	Sound.play("click", 0.8)
	cut:say(nil)
	cut:sfx("x_poke", "톡.", { x = 0.66, y = 0.42, h = 100, rot = 6, time = 0.6 })
	cut:wait(0.7)
	cut:say(nil)
	beam:Destroy()
	cut:mood(0.3, { Brightness = 0, TintColor = Color3.new(1, 1, 1), Saturation = 0 })
end

return Hammers
