--!strict
-- 게임의 모든 수치. 층·펫·망치를 늘리려면 이 파일의 표에 줄을 추가하면 됩니다.
local Config = {}

Config.GameName = "에그 다이브"
Config.MaxPlots = 5
Config.DataStoreName = "EggDive_v1"

-- 층: depth(m)부터 시작. 알은 떨어진 가장 깊은 층의 알로 바뀝니다.
Config.Layers = {
	{ name = "이끼 동산", depth = 0, egg = "이끼 알", line = "포근한 흙 냄새가 나요",
		wall = Color3.fromRGB(150, 98, 62), accent = Color3.fromRGB(110, 190, 90), glow = Color3.fromRGB(190, 255, 140),
		eggA = Color3.fromRGB(150, 205, 110), eggB = Color3.fromRGB(86, 140, 70), eggC = Color3.fromRGB(240, 245, 200) },
	{ name = "버섯 동굴", depth = 100, egg = "버섯 알", line = "어둠 속에서 버섯이 빛나요",
		wall = Color3.fromRGB(88, 58, 150), accent = Color3.fromRGB(235, 95, 130), glow = Color3.fromRGB(120, 255, 230),
		eggA = Color3.fromRGB(235, 95, 120), eggB = Color3.fromRGB(255, 245, 230), eggC = Color3.fromRGB(150, 50, 90) },
	{ name = "수정 광산", depth = 300, egg = "수정 알", line = "벽 전체가 보석이에요",
		wall = Color3.fromRGB(58, 84, 170), accent = Color3.fromRGB(110, 200, 255), glow = Color3.fromRGB(200, 160, 255),
		eggA = Color3.fromRGB(130, 205, 255), eggB = Color3.fromRGB(190, 140, 255), eggC = Color3.fromRGB(240, 250, 255) },
	{ name = "지하 호수", depth = 900, egg = "물방울 알", line = "땅속에 바다가 숨어 있었어요",
		wall = Color3.fromRGB(26, 128, 160), accent = Color3.fromRGB(60, 210, 200), glow = Color3.fromRGB(150, 245, 255),
		eggA = Color3.fromRGB(60, 170, 220), eggB = Color3.fromRGB(180, 245, 255), eggC = Color3.fromRGB(255, 200, 120) },
	{ name = "용암 협곡", depth = 2500, egg = "용암 알", line = "뜨거워요! 멈추면 익어요",
		wall = Color3.fromRGB(118, 46, 46), accent = Color3.fromRGB(255, 110, 40), glow = Color3.fromRGB(255, 200, 80),
		eggA = Color3.fromRGB(80, 40, 40), eggB = Color3.fromRGB(255, 120, 40), eggC = Color3.fromRGB(255, 215, 90) },
	{ name = "고대 유적", depth = 7000, egg = "문양 알", line = "아무도 모르던 왕국이에요",
		wall = Color3.fromRGB(196, 148, 74), accent = Color3.fromRGB(245, 200, 80), glow = Color3.fromRGB(80, 230, 210),
		eggA = Color3.fromRGB(245, 205, 95), eggB = Color3.fromRGB(45, 120, 140), eggC = Color3.fromRGB(255, 245, 205) },
	{ name = "별의 핵", depth = 20000, egg = "별빛 알", line = "땅의 끝에는 우주가 있었어요",
		wall = Color3.fromRGB(48, 30, 110), accent = Color3.fromRGB(190, 110, 255), glow = Color3.fromRGB(255, 235, 150),
		eggA = Color3.fromRGB(58, 34, 130), eggB = Color3.fromRGB(230, 130, 255), eggC = Color3.fromRGB(255, 240, 160) },
}
Config.BottomDepth = 60000
Config.LayerIncome = { 1, 5, 28, 170, 1100, 7500, 55000 }

-- 깊은 층일수록 귀한 펫의 확률이 이만큼 더 낮아집니다. (주사위를 곱하는 만큼 행운이 빨리 커지기 때문)
Config.LayerOdds = { 1, 1.3, 2.6, 7, 26, 110, 520 }

-- 희귀도. chance 는 1층에서 행운 1배일 때의 확률입니다.
Config.Rarities = {
	{ name = "일반", chance = 1, income = 1, color = Color3.fromRGB(225, 230, 240) },
	{ name = "고급", chance = 1 / 5, income = 2.5, color = Color3.fromRGB(110, 225, 110) },
	{ name = "희귀", chance = 1 / 30, income = 7, color = Color3.fromRGB(85, 175, 255) },
	{ name = "영웅", chance = 1 / 250, income = 24, color = Color3.fromRGB(200, 120, 255) },
	{ name = "전설", chance = 1 / 2500, income = 110, color = Color3.fromRGB(255, 195, 50) },
}

Config.Variants = {
	{ name = "", chance = 1, income = 1, color = Color3.fromRGB(255, 255, 255) },
	{ name = "황금", chance = 1 / 30, income = 3, color = Color3.fromRGB(255, 205, 60) },
	{ name = "유리", chance = 1 / 200, income = 8, color = Color3.fromRGB(150, 230, 255) },
	{ name = "무지개", chance = 1 / 2000, income = 25, color = Color3.fromRGB(255, 130, 200) },
	{ name = "그림자", chance = 1 / 25000, income = 100, color = Color3.fromRGB(150, 70, 255) },
}

Config.Sizes = {
	{ name = "", chance = 1, income = 1, scale = 1 },
	{ name = "통통한", chance = 1 / 8, income = 2, scale = 1.35 },
	{ name = "커다란", chance = 1 / 60, income = 5, scale = 1.8 },
	{ name = "집채만 한", chance = 1 / 1200, income = 15, scale = 2.6 },
	{ name = "말도 안 되는", chance = 1 / 40000, income = 100, scale = 4 },
}

-- 펫 35종: 층마다 희귀도 순서대로 5종. 흔하면 웃기고 귀하면 멋집니다. 모양은 art/pets.py 에 있습니다.
Config.Pets = {
	{ "멍새", "졸린 무당벌레", "당근 도둑 토끼", "이끼 거북 할아범", "숲의 왕사슴" },
	{ "근육 버섯", "멋쟁이 반딧불이", "겁쟁이 박쥐", "배불뚝 개구리 왕", "달빛 여왕나방" },
	{ "시무룩 조약돌", "집게 자랑 게", "보석 먹보 도마뱀", "프리즘 여우", "수정 용" },
	{ "울보 물젤리", "화난 복어", "디스코 해파리", "해적 수달 선장", "호수의 용왕" },
	{ "매운 불씨", "숯검댕 까마귀", "컵라면 도롱뇽", "화산 곰", "불사조" },
	{ "깨진 항아리 요정", "공 굴리는 풍뎅이", "붕대 풀린 고양이", "석상 파수꾼", "황금 스핑크스" },
	{ "길 잃은 별똥이", "관광객 문어", "고장 난 로봇", "은하 고래", "별의 용" },
}

-- 주사위: 모든 눈을 곱한 값이 행운 배수입니다. 금과 무지개 주사위에는 작은 눈이 없습니다.
Config.Dice = {
	white = { faces = { 1, 2, 3, 4, 5, 6 }, color = Color3.fromRGB(255, 255, 255) }, -- 평균 3.5
	gold = { faces = { 3, 4, 5, 6 }, color = Color3.fromRGB(255, 206, 70) }, -- 평균 4.5
	rainbow = { faces = { 4, 5, 6 }, color = Color3.fromRGB(255, 150, 220) }, -- 평균 5
}

-- 내리치는 방법
Config.Hammers = {
	{ name = "나무 망치", dice = { "white" }, cost = 0, desc = "힘껏 내려찍어요" },
	{ name = "프라이팬", dice = { "gold" }, cost = 500, desc = "알을 뒤집었다가 쾅!" },
	{ name = "볼링공", dice = { "gold", "white" }, cost = 30_000, desc = "하늘에서 공이 떨어져요" },
	{ name = "피아노", dice = { "gold", "gold", "white" }, cost = 1_500_000, desc = "그랜드 피아노 한 대 분량" },
	{ name = "로켓 주먹", dice = { "gold", "gold", "gold", "white" }, cost = 60_000_000, desc = "지구 한 바퀴 돌고 와요" },
	{ name = "고래 낙하", dice = { "gold", "gold", "gold", "gold", "white" }, cost = 2_500_000_000, desc = "배치기 한 방" },
	{ name = "거인의 손가락", dice = { "rainbow", "rainbow", "gold", "gold", "gold", "gold" }, cost = 120_000_000_000, desc = "하늘이 열리고, 톡." },
}

-- 꼬리빛: 떨어질 때 남는 빛. 훈련 경험치를 곱해 줍니다.
Config.Trails = {
	{ name = "민들레 홀씨", mult = 1.5, cost = 300, a = Color3.fromRGB(255, 255, 255), b = Color3.fromRGB(230, 240, 200) },
	{ name = "푸른 물결", mult = 2.2, cost = 8_000, a = Color3.fromRGB(90, 200, 255), b = Color3.fromRGB(30, 90, 220) },
	{ name = "단풍 바람", mult = 3.2, cost = 350_000, a = Color3.fromRGB(255, 160, 60), b = Color3.fromRGB(210, 50, 40) },
	{ name = "네온 번개", mult = 4.6, cost = 15_000_000, a = Color3.fromRGB(220, 255, 70), b = Color3.fromRGB(40, 240, 150) },
	{ name = "오로라", mult = 6.8, cost = 600_000_000, a = Color3.fromRGB(80, 255, 190), b = Color3.fromRGB(170, 80, 255) },
	{ name = "은하수", mult = 10, cost = 25_000_000_000, a = Color3.fromRGB(130, 110, 255), b = Color3.fromRGB(255, 130, 230) },
	{ name = "첫 새벽", mult = 15, cost = 900_000_000_000, a = Color3.fromRGB(255, 235, 150), b = Color3.fromRGB(255, 110, 140) },
}

-- 모루: 망치를 한 번 들 때 얻는 경험치.
Config.Anvils = {
	{ name = "낡은 모루", xp = 10, cost = 0, color = Color3.fromRGB(120, 112, 104) },
	{ name = "돌 모루", xp = 35, cost = 50, color = Color3.fromRGB(150, 155, 165) },
	{ name = "구리 모루", xp = 130, cost = 2_500, color = Color3.fromRGB(214, 128, 82) },
	{ name = "강철 모루", xp = 500, cost = 120_000, color = Color3.fromRGB(175, 195, 220) },
	{ name = "수정 모루", xp = 2_000, cost = 5_000_000, color = Color3.fromRGB(120, 200, 255) },
	{ name = "용암 모루", xp = 8_500, cost = 220_000_000, color = Color3.fromRGB(255, 110, 45) },
	{ name = "별 모루", xp = 40_000, cost = 9_000_000_000, color = Color3.fromRGB(200, 130, 255) },
}

-- 보물: 해당 층까지 내려가면 낮은 확률로 발견합니다. 효과는 영구입니다.
Config.Treasures = {
	{ name = "이끼 나침반", kind = "cash", amount = 0.25, desc = "버는 돈 +25%" },
	{ name = "버섯 등불", kind = "xp", amount = 0.25, desc = "훈련 경험치 +25%" },
	{ name = "수정 주사위", kind = "luck", amount = 0.15, desc = "행운 +15%" },
	{ name = "진주 모래시계", kind = "cooldown", amount = 0.25, desc = "내리치기 대기 시간 -25%" },
	{ name = "용암 심장", kind = "depth", amount = 0.1, desc = "깊이 +10%" },
	{ name = "왕의 열쇠", kind = "slots", amount = 2, desc = "목장 자리 +2칸" },
	{ name = "별의 씨앗", kind = "all", amount = 0.5, desc = "돈·경험치·행운 +50%" },
}
Config.TreasureChance = 1 / 25
Config.TreasurePity = 45 -- 이 횟수 안에는 반드시 나옵니다.

-- 날씨: 쉬는 시간이 지나면 순서대로 찾아옵니다.
Config.WeatherGap = 240
Config.WeatherLength = 60
Config.Weathers = {
	{ name = "알 소나기", kind = "luck", amount = 2, desc = "행운 2배", color = Color3.fromRGB(150, 225, 255) },
	{ name = "황금 바람", kind = "cash", amount = 2, desc = "버는 돈 2배", color = Color3.fromRGB(255, 214, 90) },
	{ name = "별똥별 밤", kind = "variant", amount = 3, desc = "황금·유리·무지개 확률 3배", color = Color3.fromRGB(200, 150, 255) },
}

-- 순위표 3개. 점수는 정수로 저장합니다.
Config.Boards = {
	{ key = "depth", title = "가장 깊이 내려간 알바", unit = "m" },
	{ key = "rate", title = "가장 잘 버는 목장", unit = "$" },
	{ key = "luck", title = "행운의 주인공", unit = "x" },
}
Config.BoardStore = "EggDive_rank_v1_"
Config.BoardSeconds = 120 -- 순위표를 새로 읽고 쓰는 간격

Config.BaseSlots = 4
Config.MaxSlots = 14
Config.BagLimit = 150
Config.SmashCooldown = 5
Config.GaugePeriod = 2.3 -- 흰 막대가 한 번 올라갔다 내려오는 시간(초)
Config.TutorialGaugePeriod = 3.8
Config.TrainRate = 4 -- 초당 인정하는 최대 훈련 횟수
Config.AutoTrainRate = 1.5
Config.AutoSmashCost = 100_000
Config.IndexBonus = 0.02 -- 도감 1종마다 돈 +2%
Config.OfflineRate = 0.5
Config.OfflineMaxHours = 8
Config.GiftSeconds = 300
Config.GiftIncomeSeconds = 180
Config.StampSeconds = { 120, 180, 240, 360, 480, 600, 1200 } -- 출근 도장: 초당 수입의 몇 초어치
Config.StampMinimum = { 100, 150, 200, 300, 400, 500, 1000 }
Config.SellSeconds = 45 -- 펫 판매가 = 초당 수입 × 이 값
Config.TutorialReward = 400

Config.Grades = {
	{ key = "miss", name = "빗맞음…", from = 0, mult = 0.5, color = Color3.fromRGB(255, 120, 100) },
	{ key = "good", name = "좋아!", from = 0.35, mult = 0.75, color = Color3.fromRGB(255, 205, 80) },
	{ key = "great", name = "훌륭해!", from = 0.68, mult = 1, color = Color3.fromRGB(110, 235, 130) },
	{ key = "perfect", name = "완벽해!!", from = 0.92, mult = 1.2, color = Color3.fromRGB(120, 210, 255) },
	{ key = "god", name = "신의 한 방!!!", from = 0.985, mult = 1.4, color = Color3.fromRGB(255, 130, 230) },
}

return Config
