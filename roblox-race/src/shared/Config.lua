--!strict
-- 게임 전체 설정. 숫자만 바꾸면 게임 밸런스가 바뀌어요.
local Config = {}

Config.GameName = "비비하우스 레이스"

-- 인원
Config.MinPlayersForRace = 2 -- 이보다 적으면 혼자 타임어택
Config.MinPlayersForTeam = 4 -- 이 인원 이상이면 팀전이 번갈아 나와요
Config.MaxRacers = 8

-- 시간 (초)
Config.IntermissionTime = 15
Config.CountdownTime = 3
Config.RaceTimeLimit = 180
Config.AfterFirstFinishTime = 30 -- 1등 도착 후 남은 사람에게 주는 시간
Config.ResultsTime = 8

-- 캐릭터
Config.WalkSpeed = 20
Config.JumpPower = 50
Config.BoostMultiplier = 1.6
Config.BoostDuration = 2
Config.JumpPadPower = 90

-- 팀전 (카페 메뉴 이름으로 팀 이름을 바꿀 수 있어요)
Config.Teams = {
	{ Name = "라떼팀", Color = BrickColor.new("Nougat") },
	{ Name = "초코팀", Color = BrickColor.new("Reddish brown") },
}

-- 순위별 점수: 1등 10점, 2등 8점 ... (팀전 합산용)
Config.PointsByRank = { 10, 8, 6, 5, 4, 3, 2, 1 }

-- 카페 테마 색상
Config.Colors = {
	Floor = Color3.fromRGB(236, 222, 199), -- 크림
	Wood = Color3.fromRGB(140, 94, 60), -- 원목
	Coffee = Color3.fromRGB(92, 58, 38), -- 커피
	Mint = Color3.fromRGB(152, 214, 190), -- 포인트 민트
	Pink = Color3.fromRGB(246, 178, 190), -- 딸기 크림
	Gold = Color3.fromRGB(255, 205, 90),
	Danger = Color3.fromRGB(230, 90, 80),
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
