--!strict
-- 마을 배치: 목장은 부채꼴로 한 줄, 가게와 순위표는 맞은편. 서버(맵 만들기, 거리 확인)와 화면이 함께 씁니다.
local Layout = {}
local V = Vector3.new

Layout.Half = V(25.6, 0, 20.5) -- 목장 울타리의 절반 크기
Layout.Yard = 21 -- 목장 앞마당의 깊이
Layout.Radius = 120
Layout.Wall = 160 -- 마을 바깥 벽

-- 목장 기준 위치. -Z 가 마을 한가운데 방향입니다.
local D = Layout.Half.Z
Layout.Markers = {
	Altar = V(-13.5, 1.6, -D - 10.5), -- 내리치는 자리
	Train = V(13.5, 0.6, -D - 14), -- 망치를 드는 자리
	AnvilPad = V(21.2, 0.6, -D - 16), -- 모루를 사는 발판
	SlotPad = V(4.4, 0.6, -D - 5.4), -- 목장을 넓히는 발판
	Ranch = V(0, 0.42, 0),
	Spawn = V(0, 3.4, -D - 17),
}

-- 목장 1~6은 북쪽 부채꼴, 7~10은 사람이 더 들어왔을 때 남쪽
local SPOTS = { -18, 18, -54, 54, -90, 90, 126, -126, 162, -162 }
function Layout.plot(index: number): CFrame
	local ring = (index - 1) // #SPOTS
	local angle = math.rad(SPOTS[(index - 1) % #SPOTS + 1])
	local radius = Layout.Radius + ring * 90
	return CFrame.new(math.sin(angle) * radius, 0, math.cos(angle) * radius) * CFrame.Angles(0, angle, 0)
end

-- 펫을 놓을 수 있는 범위 안으로 맞춥니다.
function Layout.clampSpot(x: number, z: number): (number, number)
	return math.clamp(x, -20, 20), math.clamp(z, -14, 15)
end

-- 자동으로 놓을 때의 자리
function Layout.spot(index: number): (number, number)
	local column, row = (index - 1) % 5, (index - 1) // 5
	return -17 + column * 8.5, 11 - row * 7.5
end

return Layout
