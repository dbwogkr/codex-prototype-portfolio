-- 이야기: 꼬 사장의 무전 대사와 마지막 반전
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local PetBuilder = require(Shared:WaitForChild("PetBuilder"))
local Ranch = require(script.Parent:WaitForChild("Ranch"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local UI = require(script.Parent:WaitForChild("UI"))

local Story = {}
local E = Enum.EasingStyle

-- 새 층에 처음 닿을 때의 무전: { 대사, 표정 }
Story.Layers = {
	{ "이끼 미끄러워! 넘어지면 네 탓이다!" },
	{ "버섯 먹지 마! 간식 아니야!" },
	{ "보석 주머니에 넣지 마! 다 보인다!" },
	{ "뭐? 땅속에 바다? 수영복은 네 돈으로 사!", "_shock" },
	{ "알 익는다! 반숙도 완숙도 안 돼! 뛰어!", "_shock" },
	{ "그 석상이랑 눈싸움하지 마! 일해!" },
	{ "거, 거기까지? 혹시 작은 용 하나 못 봤냐…?", "_shock" },
}

-- 튜토리얼 단계별 무전: { 사장의 말, 쉬운 설명, 화면 가운데의 짧은 지시 }
Story.Steps = {
	{ "알바! 밑에 '내리쳐!' 버튼 눌러!", "첫 출근 1/6 · 알을 땅속으로 떨어뜨리는 버튼이에요", "알을 내리치세요!" },
	{ "들고만 있지 말고 목장에 내려놔!", "첫 출근 2/6 · '펫 놓기'를 누르면 펫이 돈을 벌기 시작해요", "펫을 내려놓으세요!" },
	{ "힘이 그게 뭐야! 모루 옆에서 망치 들어!", "첫 출근 3/6 · 힘이 셀수록 알이 더 깊이 내려가요", "모루에서 힘을 키우세요!" },
	{ "모루가 다 낡았네! 노란 발판에서 새로 사!", "첫 출근 4/6 · 한 번에 얻는 경험치가 10에서 35로 늘어요", "모루를 바꾸세요!" },
	{ "이제 좀 세졌네! 다시 내리쳐 봐!", "첫 출근 5/6 · 막대가 별에 닿을 때 누르면 더 깊이 가요", "다시 내리치세요!" },
	{ "꼬리빛 가게 가서 '민들레 홀씨' 사 와!", "첫 출근 6/6 · 앞으로 훈련 경험치가 1.5배가 돼요", "꼬리빛을 사세요!" },
	{ "흥, 제법이네! 아주 조금!", "", "" },
}

function Story.boss(mood, scale)
	if Art.ready() then
		return Art.model(`boss_{mood}`, { scale = scale })
	end
	return nil
end

-- 별의 용을 처음 깨웠을 때: 사실은 꼬 사장이 잃어버린 막내였습니다.
function Story.reunion(cut, st, plot)
	local boss = Story.boss("shock", 1.15)
	if not boss then -- 새 그림이 없으면 대사만
		cut:say("별의 용은 꼬 사장이 잃어버린 막내였어요!", UI.Yellow)
		cut:wait(3)
		cut:say(nil)
		return
	end
	local kid = PetBuilder.build(7, 5, { scale = 0.8 })
	kid:PivotTo(st.A * CFrame.new(-2.6, 0.2, 0) * CFrame.Angles(0, math.rad(-50), 0))
	kid.Parent = cut.folder
	boss.Parent = cut.folder
	local function place(x, y, turn)
		boss:PivotTo(st.A * CFrame.new(x, 0.2 + y, 0) * CFrame.Angles(0, math.rad(turn), 0))
	end
	-- 목장에 놓인 진짜 용은 장면이 끝날 때까지 잠시 숨깁니다.
	local twin = Ranch.find(plot, 7, 5)
	local home = twin and twin.model.Parent
	if twin then
		twin.model.Parent = nil
	end
	st:move(-40, 0)
	Sound.scene("silent")
	cut:look(st:at(2, 5, -19), st:at(3, 3.4, 0), 56)
	place(20, 0, 50)
	cut:wait(0.5)
	cut:sfx("x_what", "헉!!", { x = 0.7, y = 0.3, h = 150, rot = 6, time = 0.9 })
	Sound.play("hit", 1.3)
	cut:anim(0.9, function(t)
		place(20 - 9 * t, math.abs(math.sin(t * 12)) * 1.4, 50)
	end)
	cut:wait(0.35)
	-- 막내를 알아보고 달려와 안기
	cut:sfx("x_youngest", "막내야아!!!", { x = 0.5, y = 0.2, h = 150, rot = -4, time = 1.5 })
	Sound.play("fanfare")
	cut:shake(0.8, 0.5)
	cut:lines(0.8)
	cut:pan(0.7, st:at(0, 5.4, -17.5), st:at(0, 5, 0), 54)
	cut:anim(0.75, function(t)
		place(11 - 8.4 * t, math.abs(math.sin(t * 16)) * 1.8, 50)
	end, E.Quad, Enum.EasingDirection.In)
	Sound.play("boom", 1.5, 0.6)
	cut:confetti(st:at(0, 9, 0), 90, 30)
	cut:also(function()
		while not cut.done do
			local t = os.clock()
			place(2.6, math.abs(math.sin(t * 6)) * 0.7, 50 + math.sin(t * 6) * 8)
			kid:PivotTo(st.A * CFrame.new(-2.6, 0.2 + math.abs(math.cos(t * 6)) * 0.7, 0) * CFrame.Angles(0, math.rad(-50 + math.cos(t * 6) * 8), 0))
			task.wait()
		end
	end)
	Sound.play("cheer")
	cut:wait(1.5)
	cut:say("별의 용은 꼬 사장이 잃어버린 막내였어요", UI.Yellow)
	cut:wait(2.4)
	cut:say("\"고맙다, 알바… 크흠! 우는 거 아니야! 눈에 이끼가 들어간 거야!\"")
	cut:wait(3)
	cut:say(nil)
	cut:sfx("x_raise", "월급 인상!!", { x = 0.5, y = 0.2, h = 160, rot = -4, time = 2.2 })
	Sound.play("win")
	Sound.play("coin")
	cut:burst(st:at(0, 8, 0), { count = 40, colors = { UI.Yellow, Color3.fromRGB(255, 190, 40) }, size = 1.1, speed = 14, up = 16, round = true, life = 1.8 })
	cut:wait(2.4)
	if twin and home then
		twin.model.Parent = home
	end
end

return Story
