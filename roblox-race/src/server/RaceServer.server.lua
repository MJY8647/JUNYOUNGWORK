--!strict
-- 레이스 진행: 대기 → 카운트다운 → 레이스 → 결과 → 다시 대기
-- 모드: 혼자면 타임어택, 2명 이상이면 개인전, 4명 이상이면 개인전/팀전 번갈아

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Config = require(ReplicatedStorage.Shared.Config)
local Scoring = require(ReplicatedStorage.Shared.Scoring)
local CourseBuilder = require(script.Parent.CourseBuilder)
local Obstacles = require(script.Parent.Obstacles)
local Reindeer = require(script.Parent.Reindeer)

local States = Config.States
local Modes = Config.Modes
local Tags = Config.Tags

print("[스노우 루프 레이스] 서버 시작")

-- 캐릭터는 항상 자동으로 나오게 (Studio 설정이 꺼져 있어도 켜요)
Players.CharacterAutoLoads = true

-- 클라이언트와 통신할 RemoteEvent (맵보다 먼저 만들어서, 맵에 문제가 있어도 화면 UI는 떠요)
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local raceState = Instance.new("RemoteEvent")
raceState.Name = "RaceState"
raceState.Parent = remotes

-- 맵 준비. 여기서 오류가 나도 게임 진행은 멈추지 않고 Output에 이유를 남겨요
local mapOk, mapErr = pcall(function()
	CourseBuilder.Build()
end)
if not mapOk then
	warn("[스노우 루프 레이스] 맵 준비 오류: " .. tostring(mapErr))
end
local reindeerOk, reindeerErr = pcall(function()
	Reindeer.Start()
end)
if not reindeerOk then
	warn("[스노우 루프 레이스] 루돌프 준비 오류: " .. tostring(reindeerErr))
end
local obstaclesOk, obstaclesErr = pcall(function()
	Obstacles.Start()
end)
if not obstaclesOk then
	warn("[스노우 루프 레이스] 장애물 준비 오류: " .. tostring(obstaclesErr))
end
print("[스노우 루프 레이스] 맵 준비 완료. 로비에서 기다리면 경기가 시작돼요")

-- 팀 만들기
local teamObjects: { Team } = {}
for _, info in Config.Teams do
	local team = Instance.new("Team")
	team.Name = info.Name
	team.TeamColor = info.Color
	team.AutoAssignable = false
	team.Parent = Teams
	table.insert(teamObjects, team)
end

-- 타임어택 개인 최고기록 저장 (Studio에서는 API 접근을 켜야 저장돼요. 실패해도 게임은 계속돼요)
local bestStore: DataStore? = nil
pcall(function()
	bestStore = DataStoreService:GetDataStore("SnowRoofRace_BestTime_v1")
end)
local bestTimes: { [number]: number } = {}

-- 레이서 상태
type Racer = {
	checkpoint: number,
	finished: boolean,
	time: number?,
	rank: number?,
	team: Team?,
	lastTeleport: number,
}

local racers: { [Player]: Racer } = {}
local raceActive = false
local frozen = false
local currentMode = Modes.Solo
local raceStartClock = 0
local finishOrder: { Player } = {}
local roundNumber = 0

local function broadcast(state: string, data: { [string]: any }?)
	raceState:FireAllClients(state, data or {})
end

local function now(): number
	return workspace:GetServerTimeNow()
end

---------------------------------------------------------------------
-- 코스 정보
---------------------------------------------------------------------
local function getCheckpoint(index: number): BasePart?
	local best: BasePart? = nil
	for _, cp in CollectionService:GetTagged(Tags.Checkpoint) do
		if cp:IsA("BasePart") and cp:GetAttribute("Index") == index then
			best = cp
		end
	end
	return best
end

local function getLobbySpawn(): CFrame
	local spawn = workspace:FindFirstChild("LobbySpawn", true)
	if spawn and spawn:IsA("BasePart") then
		return spawn.CFrame + Vector3.new(0, 4, 0)
	end
	return CFrame.new(0, 10, 0)
end

local function checkpointCFrame(index: number): CFrame
	local cp = getCheckpoint(index) or getCheckpoint(0)
	if not cp then
		return getLobbySpawn()
	end
	-- 체크포인트 발판이 향한 진행 방향을 보게 세워요
	local pos = cp.Position + Vector3.new(0, cp.Size.Y / 2 + 3, 0)
	local look = cp.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then
		look = Vector3.new(0, 0, 1)
	end
	return CFrame.lookAt(pos, pos + look.Unit)
end

-- 출발대 위 격자 자리
local function startSlot(i: number): CFrame
	local base = checkpointCFrame(0)
	local col = (i - 1) % 4
	local row = math.floor((i - 1) / 4)
	return base * CFrame.new((col - 1.5) * 5, 0, row * 5 - 2)
end

---------------------------------------------------------------------
-- 캐릭터 도우미
---------------------------------------------------------------------
local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function setMovement(player: Player, canMove: boolean)
	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end
	humanoid.UseJumpPower = true
	humanoid.WalkSpeed = if canMove then Config.WalkSpeed else 0
	humanoid.JumpPower = if canMove then Config.JumpPower else 0
end

local function teleport(player: Player, cf: CFrame)
	local character = player.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
	end
	character:PivotTo(cf)
end

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end
	return Players:GetPlayerFromCharacter(model)
end

---------------------------------------------------------------------
-- 순위표 (리더보드)
---------------------------------------------------------------------
local function setupLeaderstats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "우승"
	wins.Parent = stats
	stats.Parent = player

	local store = bestStore
	if store then
		task.spawn(function()
			local ok, value = pcall(function()
				return store:GetAsync("best_" .. player.UserId)
			end)
			if ok and typeof(value) == "number" then
				bestTimes[player.UserId] = value
			end
		end)
	end
end

local function addWin(player: Player)
	local stats = player:FindFirstChild("leaderstats")
	local wins = stats and stats:FindFirstChild("우승")
	if wins and wins:IsA("IntValue") then
		wins.Value += 1
	end
end

---------------------------------------------------------------------
-- 코스 이벤트: 체크포인트, 낙하, 결승
---------------------------------------------------------------------
local function onCheckpoint(cp: BasePart, hit: BasePart)
	local player = playerFromHit(hit)
	local racer = player and racers[player]
	if not player or not racer or not raceActive or racer.finished then
		return
	end
	local index = cp:GetAttribute("Index")
	if typeof(index) == "number" and index > racer.checkpoint then
		racer.checkpoint = index
		raceState:FireClient(player, "Checkpoint", { index = index })
	end
end

local function onFall(hit: BasePart)
	local player = playerFromHit(hit)
	if not player then
		return
	end
	local racer = racers[player]
	if racer and raceActive and not racer.finished then
		if os.clock() - racer.lastTeleport < 0.5 then
			return
		end
		racer.lastTeleport = os.clock()
		teleport(player, checkpointCFrame(racer.checkpoint))
	else
		teleport(player, getLobbySpawn())
	end
end

local function onFinish(hit: BasePart)
	local player = playerFromHit(hit)
	local racer = player and racers[player]
	if not player or not racer or not raceActive or frozen or racer.finished then
		return
	end
	racer.finished = true
	racer.time = os.clock() - raceStartClock
	table.insert(finishOrder, player)
	racer.rank = #finishOrder
	broadcast(States.PlayerFinished, {
		name = player.DisplayName,
		userId = player.UserId,
		rank = racer.rank,
		time = racer.time,
	})
end

local function connectTag(tag: string, handler: (BasePart, BasePart) -> ())
	local function hook(inst: Instance)
		if inst:IsA("BasePart") then
			inst.Touched:Connect(function(hit)
				handler(inst, hit)
			end)
		end
	end
	for _, inst in CollectionService:GetTagged(tag) do
		hook(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(hook)
end

connectTag(Tags.Checkpoint, onCheckpoint)
connectTag(Tags.FallZone, function(_, hit)
	onFall(hit)
end)
connectTag(Tags.Finish, function(_, hit)
	onFinish(hit)
end)

---------------------------------------------------------------------
-- 접속/퇴장/리스폰
---------------------------------------------------------------------
local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.UseJumpPower = true
	humanoid.WalkSpeed = Config.WalkSpeed
	humanoid.JumpPower = Config.JumpPower

	local racer = racers[player]
	if racer and raceActive and not racer.finished then
		task.defer(function()
			teleport(player, checkpointCFrame(racer.checkpoint))
			setMovement(player, not frozen)
		end)
	end
end

-- 몇 초가 지나도 캐릭터가 없으면 직접 불러와요
local function ensureCharacter(player: Player)
	task.delay(3, function()
		if player.Parent and not player.Character then
			warn("[스노우 루프 레이스] " .. player.Name .. " 캐릭터가 안 보여서 다시 불러와요")
			local p: any = player
			if not pcall(function()
				p:LoadCharacterAsync()
			end) then
				pcall(function()
					p:LoadCharacter()
				end)
			end
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	setupLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	ensureCharacter(player)
end)

Players.PlayerRemoving:Connect(function(player)
	racers[player] = nil
	bestTimes[player.UserId] = nil
end)

-- 스크립트보다 먼저 들어온 플레이어 처리 (Studio 테스트용)
for _, player in Players:GetPlayers() do
	setupLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
	ensureCharacter(player)
end

---------------------------------------------------------------------
-- 경기 진행
---------------------------------------------------------------------
local function chooseMode(count: number): string
	if count < Config.MinPlayersForRace then
		return Modes.TimeTrial
	end
	if count >= Config.MinPlayersForTeam and roundNumber % 2 == 1 then
		return Modes.Team
	end
	return Modes.Solo
end

local function readyPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		local humanoid = getHumanoid(player)
		if humanoid and humanoid.Health > 0 then
			table.insert(list, player)
		end
	end
	return list
end

local function shuffle<T>(list: { T })
	for i = #list, 2, -1 do
		local j = math.random(1, i)
		list[i], list[j] = list[j], list[i]
	end
end

local function intermission()
	while #readyPlayers() == 0 do
		broadcast(States.Waiting, {})
		task.wait(1)
	end
	local endsAt = now() + Config.IntermissionTime
	broadcast(States.Intermission, {
		endsAt = endsAt,
		mode = chooseMode(#readyPlayers()),
	})
	task.wait(Config.IntermissionTime)
end

local function startRace(): boolean
	local players = readyPlayers()
	if #players == 0 then
		return false
	end
	shuffle(players)
	while #players > Config.MaxRacers do
		table.remove(players)
	end

	currentMode = chooseMode(#players)
	racers = {}
	finishOrder = {}

	local teamNames = {}
	for i, player in players do
		local team: Team? = nil
		if currentMode == Modes.Team then
			team = teamObjects[(i - 1) % #teamObjects + 1]
			player.Team = team
			player.Neutral = false
		end
		Reindeer.Reset(player)
		player:SetAttribute("Racing", true)
		racers[player] = {
			checkpoint = 0,
			finished = false,
			time = nil,
			rank = nil,
			team = team,
			lastTeleport = 0,
		}
		if team then
			teamNames[tostring(player.UserId)] = team.Name
		end
	end

	-- 출발대로 이동하고 멈춤
	frozen = true
	raceActive = true
	for i, player in players do
		teleport(player, startSlot(i))
		setMovement(player, false)
	end

	for n = Config.CountdownTime, 1, -1 do
		broadcast(States.Countdown, { count = n, mode = currentMode, teams = teamNames })
		task.wait(1)
	end

	frozen = false
	raceStartClock = os.clock()
	for player in racers do
		setMovement(player, true)
	end
	broadcast(States.Racing, {
		startedAt = now(),
		limit = Config.RaceTimeLimit,
		mode = currentMode,
	})
	return true
end

local function waitForRaceEnd()
	local deadline = os.clock() + Config.RaceTimeLimit
	local firstFinishDeadline: number? = nil
	while true do
		task.wait(0.25)
		local remaining = 0
		for _, racer in racers do
			if not racer.finished then
				remaining += 1
			end
		end
		if remaining == 0 then
			return
		end
		if #finishOrder >= 1 and not firstFinishDeadline and currentMode ~= Modes.TimeTrial then
			firstFinishDeadline = os.clock() + Config.AfterFirstFinishTime
			broadcast("Hurry", { endsAt = now() + Config.AfterFirstFinishTime })
		end
		if os.clock() > deadline then
			return
		end
		if firstFinishDeadline and os.clock() > firstFinishDeadline then
			return
		end
	end
end

local function showResults()
	raceActive = false

	-- 순위표 만들기 (계산은 Shared/Scoring에서, 자동 테스트 있음)
	local entries: { Scoring.Entry } = {}
	for player, racer in racers do
		table.insert(entries, {
			name = player.DisplayName,
			finished = racer.finished,
			rank = racer.rank,
			time = racer.time,
			team = racer.team and racer.team.Name or nil,
		})
	end
	local teamNames = {}
	for _, team in teamObjects do
		table.insert(teamNames, team.Name)
	end
	local computed = Scoring.Compute(entries, Config.PointsByRank, teamNames)

	local result: { [string]: any } = { mode = currentMode, rows = computed.rows }

	if currentMode == Modes.Team then
		result.teamScores = computed.teamScores
		result.winnerTeam = computed.winnerTeam
		if computed.winnerTeam then
			for player, racer in racers do
				if racer.team and racer.team.Name == computed.winnerTeam then
					addWin(player)
				end
			end
		end
	elseif currentMode == Modes.Solo then
		local first = finishOrder[1]
		if first and first.Parent then
			addWin(first)
		end
	elseif currentMode == Modes.TimeTrial then
		for player, racer in racers do
			result.best = bestTimes[player.UserId]
			if racer.time then
				local old = bestTimes[player.UserId]
				local isNew = old == nil or racer.time < old
				result.best = if isNew then racer.time else old
				result.newBest = isNew
				if isNew then
					bestTimes[player.UserId] = racer.time
					local store = bestStore
					local t = racer.time
					if store then
						task.spawn(pcall, function()
							store:SetAsync("best_" .. player.UserId, t)
						end)
					end
				end
			end
		end
	end

	broadcast(States.Results, result)
	task.wait(Config.ResultsTime)

	-- 로비로 돌려보내기
	for player in racers do
		if player.Parent then
			player:SetAttribute("Racing", false)
			Reindeer.Reset(player)
			player.Team = nil
			player.Neutral = true
			teleport(player, getLobbySpawn() * CFrame.new(math.random(-8, 8), 0, math.random(-8, 8)))
			setMovement(player, true)
		end
	end
	racers = {}
end

while true do
	intermission()
	if startRace() then
		waitForRaceEnd()
		showResults()
		roundNumber += 1
	end
end
