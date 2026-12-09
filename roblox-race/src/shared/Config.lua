--!strict
-- 게임 전체 설정. 숫자만 바꾸면 게임 밸런스가 바뀌어요.
local Config = {}

Config.GameName = "스노우 루프 레이스"

-- 코스 길이: false = 긴 코스 (코너 12곳, 완주 약 1분 40초~2분), true = 짧은 코스 (어린이용, 코너 4곳, 약 30~50초)
Config.ShortCourse = false

-- 인원
Config.MinPlayersForRace = 2 -- 이보다 적으면 혼자 타임어택
Config.MinPlayersForTeam = 4 -- 이 인원 이상이면 팀전이 번갈아 나와요
Config.MaxRacers = 8

-- 로비: 모두 '준비 완료'를 누르면 ReadyCountdown초 뒤 출발
-- (2명 이상이 준비했고 절반 이상이 준비한 채로 ReadyTimeout초가 지나면, 준비한 사람끼리 먼저 출발해요: 잠수 방지)
Config.ReadyCountdown = 5
Config.ReadyTimeout = 30
Config.PartyMax = 8 -- 파티(우리끼리 방) 최대 인원

-- 배경음악: Studio에서 음악 파일을 올리고 받은 번호(애셋 ID)를 넣어요. 비어 있으면 음악 없이 진행돼요
Config.Music = {
	-- 곡이 서로 바뀌어 들리면 번호만 맞바꿔 주세요
	Lobby = "rbxassetid://80727922609674", -- 로비 (SnowRoofRace-로비.ogg)
	Race = "rbxassetid://129329240581769", -- 레이스 (SnowRoofRace-레이스.ogg)
	Sky = "rbxassetid://100615775617193", -- 루돌프 비행 중 (SnowRoofRace-하늘길.ogg)
}
Config.MusicVolume = 0.45

-- 시간 (초)
Config.IntermissionTime = 15
Config.CountdownTime = 3
Config.RaceTimeLimit = 300
Config.AfterFirstFinishTime = 45 -- 1등 도착 후 남은 사람에게 주는 시간
Config.ResultsTime = 8

-- 캐릭터 (레이스 중에는 자동으로 달려요)
Config.WalkSpeed = 24
-- 길 건너 줄집 최대 개수 (블록 집 1채 ≈ 부품 7개. 폰에서 안 끊기는 선으로 잡았어요)
-- Studio에서 3D 집 모델로 바꾸면(HouseSkin) 1채 ≈ 부품 1~2개라 300채까지 늘려도 괜찮아요
Config.RowHouseLimit = 180
Config.JumpPower = 50
-- 루돌프를 타고 달릴 때 (방울을 먹으면 썰매 정류장까지)
Config.RideSpeed = 32
Config.RideJumpPower = 64
Config.RideHipLift = 2 -- 루돌프 등에 올라탄 만큼 캐릭터가 높아져요
-- 썰매 비행 속도
Config.FlySpeed = 42
Config.DoubleJumpPower = 45 -- 공중에서 한 번 더 탭하면 위로 튀는 힘
Config.LaneWidth = 8 -- 좌우 줄 간격 (줄은 왼쪽·가운데·오른쪽 3개)
Config.SplitLaneWidth = 9 -- 갈림길에서 쉬운 길/빠른 길 중심까지 거리
-- 밀기(스와이프): 화면 폭의 3.5%(최소 18픽셀)만 밀어도 바로 줄이 바뀌어요. 손을 떼지 않고 한 번 더 밀면 한 줄 더
-- 위로 밀기 = 점프, 짧게 탭 = 점프
Config.SwipeFraction = 0.035
Config.SwipeMinPixels = 18
Config.BoostMultiplier = 1.6
Config.BoostDuration = 2
Config.JumpPadPower = 90

-- 팀전 (이름과 색은 마음대로 바꿀 수 있어요)
Config.Teams = {
	{ Name = "빨간목도리팀", Color = BrickColor.new("Really red") },
	{ Name = "초록목도리팀", Color = BrickColor.new("Dark green") },
}

-- 순위별 점수: 1등 10점, 2등 8점 ... (팀전 합산용)
Config.PointsByRank = { 10, 8, 6, 5, 4, 3, 2, 1 }

-- 겨울 마을 테마 색상
Config.Colors = {
	Snow = Color3.fromRGB(240, 246, 252), -- 눈
	Roof = Color3.fromRGB(120, 62, 52), -- 기와 지붕
	Brick = Color3.fromRGB(150, 78, 60), -- 벽돌 굴뚝
	Plaster = Color3.fromRGB(232, 220, 196), -- 회벽
	Wood = Color3.fromRGB(110, 74, 48), -- 목재
	Pine = Color3.fromRGB(38, 96, 62), -- 전나무
	Ice = Color3.fromRGB(170, 214, 240), -- 얼음
	Light = Color3.fromRGB(255, 200, 110), -- 전구 불빛
	Gold = Color3.fromRGB(255, 205, 90),
	Danger = Color3.fromRGB(230, 90, 80),
	-- UI 색
	Panel = Color3.fromRGB(34, 44, 72), -- 밤하늘 남색
	Text = Color3.fromRGB(250, 246, 238),
	Accent = Color3.fromRGB(152, 214, 190),
}

-- 오브젝트 태그 (CollectionService)
Config.Tags = {
	Spinner = "Spinner",
	FallingTile = "FallingTile",
	JumpPad = "JumpPad",
	Booster = "Booster",
	Checkpoint = "Checkpoint",
	FallZone = "FallZone",
	Finish = "Finish",
}

-- 서버 -> 클라이언트 상태 이름
Config.States = {
	Waiting = "Waiting",
	Intermission = "Intermission",
	Countdown = "Countdown",
	Racing = "Racing",
	PlayerFinished = "PlayerFinished",
	Results = "Results",
}

Config.Modes = {
	Solo = "Solo",
	Team = "Team",
	TimeTrial = "TimeTrial",
}

Config.ModeLabels = {
	Solo = "개인전",
	Team = "팀 대항전",
	TimeTrial = "타임어택",
}

return Config
