--!strict
-- 마을 배치. 직사각형 마당: 북쪽에 목장 한 줄, 서쪽 끝에 가게 두 곳, 남쪽에 시설, 동쪽 끝에 광산.
-- 서버(맵 만들기, 거리 확인)와 화면(카메라, 안내)이 함께 씁니다. 단위는 스터드입니다.
local Layout = {}
local V = Vector3.new

Layout.Half = V(14.5, 0, 20) -- 목장 울타리의 절반 크기
Layout.Pitch = 34 -- 목장 사이 간격
Layout.RanchZ = 77 -- 목장 한가운데의 z
Layout.West, Layout.East = -87, 87

-- 목장 기준 위치. -Z 가 마당(남쪽) 방향입니다.
Layout.Markers = {
	Altar = V(0, 0.45, -8), -- 알을 놓고 내리치는 자리 (목장 안, 입구를 등지고 섭니다)
	Train = V(6.5, 0.6, -40), -- 망치를 드는 자리
	AnvilPad = V(14.5, 0.6, -46), -- 모루를 사는 발판
	SlotPad = V(-9.8, 0.6, -28.6), -- 목장을 넓히는 발판
	Ranch = V(0, 0.42, 0),
	Spawn = V(0, 3.4, -31),
}

local ORDER = { -1, 0, 1, -2, 2 }
function Layout.plot(index: number): CFrame
	local ring = (index - 1) // #ORDER
	return CFrame.new(ORDER[(index - 1) % #ORDER + 1] * Layout.Pitch, 0, Layout.RanchZ + ring * 170)
end

-- 펫을 놓을 수 있는 범위 안으로 맞춥니다.
function Layout.clampSpot(x: number, z: number): (number, number)
	return math.clamp(x, -11, 11), math.clamp(z, -13, 16)
end

-- 자동으로 놓을 때의 자리: 안쪽부터
function Layout.spot(index: number): (number, number)
	local column, row = (index - 1) % 4, (index - 1) // 4
	return -10.5 + column * 7, 15 - row * 6
end

return Layout
