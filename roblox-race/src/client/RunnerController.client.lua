--!strict
-- 레이스 중 조작: 자동으로 길을 따라 달리고
--   화면 탭 = 점프, 공중에서 한 번 더 탭 = 2단 점프
--   좌우로 밀기 = 줄 바꾸기 (왼쪽·가운데·오른쪽)
-- PC: 스페이스 = 점프, A/D 또는 ←/→ = 줄 바꾸기
-- 로비에서는 원래처럼 조이스틱으로 걸어 다녀요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local PathFollow = require(ReplicatedStorage.Shared.PathFollow)
local States = Config.States

local player = Players.LocalPlayer
local raceState = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RaceState") :: RemoteEvent

-- 기본 조작(조이스틱·점프 버튼) 켜고 끄기
local controls: any = nil
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	if ok and module then
		controls = module:GetControls()
	end
end)

local function setDefaultControls(enabled: boolean)
	if controls then
		if enabled then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end

-- 경로 읽기 (코드로 만든 기본 코스일 때만 있어요. 없으면 원래 조작을 그대로 써요)
local points: { PathFollow.Point } = {}
local cum: { number } = {}
local function loadPath(): boolean
	if #points > 1 then
		return true
	end
	local folder = ReplicatedStorage:FindFirstChild("RacePath")
	if not folder then
		return false
	end
	local count = folder:GetAttribute("Count")
	if typeof(count) ~= "number" then
		return false
	end
	for i = 1, count do
		local p = folder:GetAttribute("P" .. i)
		if typeof(p) == "Vector3" then
			table.insert(points, {
				x = p.X,
				z = p.Z,
				split = folder:GetAttribute("S" .. i) == true,
				narrow = folder:GetAttribute("N" .. i) == true,
			})
		end
	end
	-- 코너를 둥글게 다듬어서 써요 (코너에서 앞뒤로 떨지 않게)
	points = PathFollow.Rounded(points, 14)
	cum = PathFollow.Cumulative(points)
	return #points > 1
end

-- 뒤에서 따라오는 카메라 (터치로 밀어도 카메라가 돌아가지 않게 직접 움직여요)
local camera = workspace.CurrentCamera
local chaseCam = false
local camForward = Vector3.new(0, 0, 1)
local RACE_FOV = 78

local function setChaseCam(on: boolean)
	camera = workspace.CurrentCamera
	if on == chaseCam then
		return
	end
	chaseCam = on
	if on then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = RACE_FOV
	else
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

-- 캐릭터가 새로 나올 때마다(첫 접속·리스폰) 카메라가 캐릭터를 보게 해요
local function focusCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or chaseCam then
		return
	end
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = humanoid
end
player.CharacterAdded:Connect(focusCharacter)
if player.Character then
	task.spawn(focusCharacter, player.Character)
end

-- 갈림길 안내: 가운데 줄로 갈림길에 다가가면 화면에 크게 알려줘요 (자동으로 골라 주지 않아요)
local hintGui = Instance.new("ScreenGui")
hintGui.Name = "SplitHint"
hintGui.ResetOnSpawn = false
hintGui.Parent = player:WaitForChild("PlayerGui")
local hintLabel = Instance.new("TextLabel")
hintLabel.AnchorPoint = Vector2.new(0.5, 0.5)
hintLabel.Position = UDim2.fromScale(0.5, 0.36)
hintLabel.Size = UDim2.fromScale(0.8, 0.1)
hintLabel.BackgroundTransparency = 1
hintLabel.TextColor3 = Color3.fromRGB(255, 236, 120)
hintLabel.TextStrokeTransparency = 0.2
hintLabel.Font = Enum.Font.GothamBlack
hintLabel.TextScaled = true
hintLabel.Text = "← 밀어서 길을 고르세요 →"
hintLabel.Visible = false
hintLabel.Parent = hintGui

-- 알림(방울·썰매·고리)은 갈림길 안내와 따로 띄워요 (예전엔 갈림길 안내가 알림을 바로 지워 버렸어요)
local flashLabel = hintLabel:Clone()
flashLabel.Name = "Flash"
flashLabel.Position = UDim2.fromScale(0.5, 0.26)
flashLabel.Size = UDim2.fromScale(0.86, 0.09)
flashLabel.Text = ""
flashLabel.Parent = hintGui

-- 루돌프 상태 표시 (방울을 먹은 뒤 이륙할 때까지 계속 떠 있어요)
local deerChip = Instance.new("TextLabel")
deerChip.Name = "DeerChip"
deerChip.AnchorPoint = Vector2.new(0.5, 1)
deerChip.Position = UDim2.fromScale(0.5, 0.96)
deerChip.Size = UDim2.fromScale(0.62, 0.065)
deerChip.BackgroundColor3 = Color3.fromRGB(170, 30, 36)
deerChip.BackgroundTransparency = 0.1
deerChip.TextColor3 = Color3.fromRGB(255, 240, 200)
deerChip.Font = Enum.Font.GothamBold
deerChip.TextScaled = true
deerChip.Text = "🦌 루돌프 타는 중 · 11구간 썰매에 닿으면 하늘로!"
deerChip.Visible = false
deerChip.Parent = hintGui
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = deerChip
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = deerChip
end

-- 지금 줄 표시 (화면 아래 가운데 점 3개, 내 줄이 크게 빛나요)
local laneBar = Instance.new("Frame")
laneBar.Name = "LaneBar"
laneBar.AnchorPoint = Vector2.new(0.5, 1)
laneBar.Position = UDim2.fromScale(0.5, 0.885)
laneBar.Size = UDim2.fromOffset(150, 26)
laneBar.BackgroundTransparency = 1
laneBar.Visible = false
laneBar.Parent = hintGui
local laneDots: { Frame } = {}
for i = 1, 3 do
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(0, 25 + (i - 1) * 50, 0.5, 0)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BackgroundTransparency = 0.55
	dot.Parent = laneBar
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = dot
	laneDots[i] = dot
end
local function showLane(l: number)
	for i, dot in laneDots do
		local on = i - 2 == l
		dot.Size = if on then UDim2.fromOffset(24, 24) else UDim2.fromOffset(14, 14)
		dot.BackgroundColor3 = if on then Color3.fromRGB(255, 214, 90) else Color3.fromRGB(255, 255, 255)
		dot.BackgroundTransparency = if on then 0 else 0.55
	end
end

-- 상태
local autoRun = false
local lane = 0
local hint = 1
local usedDoubleJump = false
local steerState: PathFollow.SteerState = {}

local function getHumanoid(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

-- 갈림길이 가까우면 한 번 밀면 바로 그 쪽 길로 가요
-- (예전엔 왼쪽 줄에서 오른쪽으로 밀면 가운데 줄이 돼서 가운데 굴뚝에 막혔어요)
local nearSplit = false
local bellHinted: { [BasePart]: boolean } = {}
local padHinted = false
local function changeLane(delta: number)
	if not autoRun then
		return
	end
	if nearSplit then
		lane = if delta > 0 then 1 else -1
	else
		lane = math.clamp(lane + delta, -1, 1)
	end
	showLane(lane)
end

local isFlying: () -> boolean = function()
	return false
end
local hopFlight: () -> () = function() end
local endFlightHook: () -> () = function() end
local function jump()
	if not autoRun then
		return
	end
	if isFlying() then
		hopFlight()
		return
	end
	local humanoid, root = getHumanoid()
	if not humanoid or not root or humanoid.WalkSpeed == 0 then
		return
	end
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		usedDoubleJump = false
		humanoid.Jump = true
	elseif not usedDoubleJump then
		usedDoubleJump = true
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, Config.DoubleJumpPower, v.Z)
	end
end

-- 출발 자리에서 가까운 줄로 시작
local function pickStartLane()
	local _, root = getHumanoid()
	if not root or #points < 2 then
		lane = 0
		return
	end
	local a, b = points[1], points[2]
	local len = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
	local fx, fz = (b.x - a.x) / len, (b.z - a.z) / len
	local side = (root.Position.X - a.x) * -fz + (root.Position.Z - a.z) * fx
	lane = math.clamp(math.floor(side / Config.LaneWidth + 0.5), -1, 1)
	hint = 1
	steerState = { offset = lane * Config.LaneWidth }
	camForward = Vector3.new(fx, 0, fz)
end

local function startAutoRun()
	if not loadPath() then
		return
	end
	autoRun = true
	usedDoubleJump = false
	laneBar.Visible = true
	showLane(lane)
	bellHinted = {}
	padHinted = false
	player:SetAttribute("AutoRun", true)
	setDefaultControls(false)
end

local function stopAutoRun(restoreControls: boolean)
	autoRun = false
	if isFlying() then
		endFlightHook()
	end
	hintLabel.Visible = false
	flashLabel.Visible = false
	deerChip.Visible = false
	laneBar.Visible = false
	player:SetAttribute("AutoRun", false)
	local humanoid = getHumanoid()
	if humanoid then
		humanoid:Move(Vector3.zero, false)
	end
	if restoreControls then
		setDefaultControls(true)
		setChaseCam(false)
	end
end

raceState.OnClientEvent:Connect(function(state: string, data: any)
	if state == States.Countdown then
		if loadPath() then
			pickStartLane()
			setDefaultControls(false)
			setChaseCam(true)
		end
	elseif state == States.Racing then
		startAutoRun()
	elseif state == States.PlayerFinished then
		if data and data.userId == player.UserId then
			stopAutoRun(false)
		end
	elseif state == States.Results or state == States.Intermission or state == States.Waiting then
		stopAutoRun(true)
	end
end)

---------------------------------------------------------------------
-- 루돌프 하늘길: 방울을 먹은 채 썰매 발판에 닿으면 하늘 트랙을 날아요
--  좌우로 밀기 = 줄 바꾸기, 탭 = 살짝 위로 솟기
--  황금 고리 통과 = 잠깐 빨라짐, 먹구름 = 잠깐 느려짐, 썰매 = 업그레이드(계속 더 빠름)
---------------------------------------------------------------------
local raceAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RaceAction", 10) :: RemoteEvent?
type SkyMark = { pos: Vector3, used: boolean }
local sky = {
	loaded = false,
	pts = {} :: { Vector3 },
	cum = {} :: { number },
	rings = {} :: { SkyMark },
	clouds = {} :: { SkyMark },
	gifts = {} :: { SkyMark & { id: number } },
	landing = nil :: CFrame?,
	pads = {} :: { BasePart },
}
local flying = false
local flyS = 0
local flyOffset = 0
local flyLift = 0
local flyLiftVel = 0
local flyBoostUntil = 0
local flySlowUntil = 0
local giftCount = 0
-- 먹은 하늘 선물은 내 화면에서만 숨겨요
local function setGiftVisible(id: number, visible: boolean)
	local course = workspace:FindFirstChild("Course")
	local route = course and course:FindFirstChild("SkyRoute")
	if not route then
		return
	end
	for _, d in route:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("Gift") == id and d.Name ~= "SkyGift" then
			d.LocalTransparencyModifier = if visible then 0 else 1
		end
	end
end

local function loadSky(): boolean
	if sky.loaded then
		return #sky.pts > 1
	end
	local course = workspace:FindFirstChild("Course")
	local route = course and course:FindFirstChild("SkyRoute")
	if not route then
		return false
	end
	sky.loaded = true
	local folder = route:FindFirstChild("SkyPath")
	local list = {}
	if folder then
		for _, m in folder:GetChildren() do
			if m:IsA("BasePart") then
				table.insert(list, m)
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	for _, m in list do
		table.insert(sky.pts, m.Position)
	end
	sky.cum = { 0 }
	for i = 2, #sky.pts do
		sky.cum[i] = sky.cum[i - 1] + (sky.pts[i] - sky.pts[i - 1]).Magnitude
	end
	for _, m in route:GetChildren() do
		if m:IsA("BasePart") then
			if m.Name == "SkyRing" then
				table.insert(sky.rings, { pos = m.Position, used = false })
			elseif m.Name == "StormCloud" then
				table.insert(sky.clouds, { pos = m.Position, used = false })
			elseif m.Name == "SkyGift" then
				local id = m:GetAttribute("Gift")
				table.insert(sky.gifts, { pos = m.Position, used = false, id = if typeof(id) == "number" then id else 0 })
			elseif m.Name == "SkyLanding" then
				sky.landing = m.CFrame
			end
		end
	end
	for _, d in course:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "SleighPad" then
			table.insert(sky.pads, d)
		end
	end
	return #sky.pts > 1
end

local function skyAt(dist: number): (Vector3, Vector3)
	local n = #sky.pts
	if dist >= sky.cum[n] then
		local dir = (sky.pts[n] - sky.pts[n - 1]).Unit
		return sky.pts[n], dir
	end
	for i = 1, n - 1 do
		if dist <= sky.cum[i + 1] then
			local a, b = sky.pts[i], sky.pts[i + 1]
			local t = (dist - sky.cum[i]) / math.max(sky.cum[i + 1] - sky.cum[i], 1e-6)
			return a:Lerp(b, t), (b - a).Unit
		end
	end
	return sky.pts[1], (sky.pts[2] - sky.pts[1]).Unit
end

-- 화면 가운데 큰 알림 (방울·썰매·고리)
local flashToken = 0
local function flash(text: string, color: Color3?, seconds: number?)
	flashToken += 1
	local token = flashToken
	flashLabel.Text = text
	flashLabel.TextColor3 = color or Color3.fromRGB(255, 236, 120)
	flashLabel.Visible = true
	task.delay(seconds or 2.2, function()
		if flashToken == token then
			flashLabel.Visible = false
		end
	end)
end

local function updateDeerChip()
	deerChip.Visible = autoRun and player:GetAttribute("HasReindeer") == true and player:GetAttribute("Flying") ~= true
end
player:GetAttributeChangedSignal("HasReindeer"):Connect(function()
	if player:GetAttribute("HasReindeer") == true then
		flash("🦌 루돌프 탑승! 더 빠르고 더 높이 뛰어요", Color3.fromRGB(255, 140, 140), 3)
	end
	updateDeerChip()
end)
player:GetAttributeChangedSignal("Flying"):Connect(updateDeerChip)

-- 방울 위치 안내: 방울 앞 90칸쯤에서 한 번, 빨간 발판을 방울 없이 지나면 한 번
local bellParts: { BasePart } = {}
local function loadBells()
	if #bellParts > 0 then
		return
	end
	local course = workspace:FindFirstChild("Course")
	if not course then
		return
	end
	for _, d in course:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "ReindeerBell" then
			table.insert(bellParts, d)
		end
	end
end

local function startFlight()
	if flying or not loadSky() then
		return
	end
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	flying = true
	flyS = 0
	flyOffset = 0
	flyLift = 0
	flyLiftVel = 0
	for _, r in sky.rings do
		r.used = false
	end
	for _, c in sky.clouds do
		c.used = false
	end
	giftCount = 0
	for _, g in sky.gifts do
		g.used = false
		setGiftVisible(g.id, true)
	end
	lane = 0
	humanoid.PlatformStand = true
	if raceAction then
		raceAction:FireServer("FlyStart")
	end
	flash("🛷 썰매 출발! 고리를 지나고 선물을 모아요!", Color3.fromRGB(255, 205, 90))
end

local function endFlight()
	flying = false
	local humanoid, root = getHumanoid()
	if raceAction then
		raceAction:FireServer("FlyEnd")
	end
	if humanoid and root and sky.landing then
		humanoid.PlatformStand = false
		root.CFrame = sky.landing + Vector3.new(0, 1, 0)
		root.AssemblyLinearVelocity = sky.landing.LookVector * Config.WalkSpeed
		camForward = sky.landing.LookVector
	end
	-- 지붕 길을 처음부터 다시 찾게 해요 (착지 지점에서 이어 달리기)
	steerState = { offset = lane * Config.LaneWidth }
	hint = 1
end

isFlying = function()
	return flying
end
endFlightHook = endFlight
hopFlight = function()
	if flyLift < 2 then
		flyLiftVel = 26
	end
end

local function flightStep(dt: number)
	local humanoid, root = getHumanoid()
	if not humanoid or not root then
		flying = false
		return
	end
	local now = os.clock()
	local speed = Config.FlySpeed
	if now < flyBoostUntil then
		speed *= 1.45
	elseif now < flySlowUntil then
		speed *= 0.55
	end
	flyS += speed * dt
	local center, dir = skyAt(flyS)
	local right = dir:Cross(Vector3.yAxis)
	if right.Magnitude < 1e-3 then
		right = Vector3.xAxis
	end
	right = right.Unit
	local upv = right:Cross(dir).Unit
	-- 줄 바꾸기는 부드럽게, 탭은 살짝 솟았다 내려와요
	local want = lane * Config.LaneWidth
	flyOffset += math.clamp(want - flyOffset, -60 * dt, 60 * dt)
	flyLiftVel -= 60 * dt
	flyLift = math.max(0, flyLift + flyLiftVel * dt)
	if flyLift == 0 then
		flyLiftVel = 0
	end
	local pos = center + right * flyOffset + upv * flyLift
	-- 살짝 기울어지는 연출 (줄 바꿀 때)
	local bank = math.clamp((want - flyOffset) * -0.04, -0.35, 0.35)
	root.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, bank)
	root.AssemblyLinearVelocity = dir * speed
	camForward = camForward:Lerp(Vector3.new(dir.X, 0, dir.Z), 0.1)

	-- 고리·먹구름·썰매
	for _, r in sky.rings do
		if not r.used and (r.pos - pos).Magnitude < 5 then
			r.used = true
			flyBoostUntil = now + 1.2
			flash("슈웅! 가속!", Color3.fromRGB(255, 205, 90))
		end
	end
	for _, c in sky.clouds do
		if not c.used and (c.pos - pos).Magnitude < 5.5 then
			c.used = true
			flySlowUntil = now + 1
			flash("눈구름에 풍덩! 느려졌어요", Color3.fromRGB(200, 214, 240))
		end
	end
	for _, g in sky.gifts do
		if not g.used and (g.pos - pos).Magnitude < 4.5 then
			g.used = true
			giftCount += 1
			setGiftVisible(g.id, false)
			flash("🎁 선물 " .. giftCount .. "개!", Color3.fromRGB(255, 220, 120), 0.9)
		end
	end
	if flyS >= sky.cum[#sky.cum] then
		endFlight()
	end
end

-- 매 프레임 길 따라 달리기
RunService.RenderStepped:Connect(function(dt: number)
	if not autoRun then
		return
	end
	if flying then
		flightStep(dt)
		return
	end
	local humanoid, root = getHumanoid()
	if not humanoid or not root then
		return
	end
	-- 방울이 있으면 썰매 발판 위에서 하늘로
	local hasDeer = player:GetAttribute("HasReindeer") == true
	if loadSky() then
		for _, pad in sky.pads do
			local d = root.Position - pad.Position
			local lp = pad.CFrame:PointToObjectSpace(root.Position)
			if math.abs(lp.X) < pad.Size.X / 2 + 1 and math.abs(lp.Z) < pad.Size.Z / 2 + 1 and d.Y > -1 and d.Y < 7 then
				if hasDeer then
					startFlight()
					return
				elseif not padHinted then
					padHinted = true
					flash("루돌프가 있어야 썰매를 끌어요! (7·10구간 오른쪽 줄 방울)", Color3.fromRGB(200, 210, 230), 3)
				end
			end
		end
	end
	if not hasDeer then
		loadBells()
		for _, bell in bellParts do
			local d = bell.Position - root.Position
			if not bellHinted[bell] and d.Magnitude < 90 and d.Magnitude > 20 and math.abs(d.Y) < 20 then
				bellHinted[bell] = true
				flash("🔔 루돌프 방울이 오른쪽 줄에! 먹으면 루돌프를 타요 →", Color3.fromRGB(255, 220, 110), 3.5)
			end
		end
	end
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		usedDoubleJump = false
	end
	local pos = root.Position
	local steer = PathFollow.Steer(points, cum, pos.X, pos.Z, hint, lane, Config.LaneWidth, Config.SplitLaneWidth, 6, steerState, dt)
	hint = steer.segment
	humanoid:Move(Vector3.new(steer.dx, 0, steer.dz), false)
	-- 속도: 평소/루돌프/부스터. 옆으로 비킬 때는 앞으로 가는 속도가 줄지 않게 그만큼 더해요 (steer.scale)
	if humanoid.WalkSpeed > 0 then
		local base = if player:GetAttribute("Riding") == true then Config.RideSpeed else Config.WalkSpeed
		local boostUntil = player:GetAttribute("BoostUntil")
		if typeof(boostUntil) == "number" and os.clock() < boostUntil then
			base *= Config.BoostMultiplier
		end
		humanoid.WalkSpeed = base * steer.scale
	end
	-- 앞 50칸 안에 갈림길이 있는데 가운데 줄이면 안내
	local _, _, _, _, splitAhead = PathFollow.PointAt(points, cum, steer.distance + 50)
	local _, _, _, _, splitMid = PathFollow.PointAt(points, cum, steer.distance + 25)
	local _, _, _, _, splitNear = PathFollow.PointAt(points, cum, steer.distance + 6)
	local _, _, _, _, splitHere = PathFollow.PointAt(points, cum, steer.distance)
	nearSplit = splitAhead or splitMid or splitNear or splitHere
	hintLabel.Visible = lane == 0 and nearSplit
	local _, _, fx, fz = PathFollow.PointAt(points, cum, steer.distance + 8)
	camForward = camForward:Lerp(Vector3.new(fx, 0, fz), 0.08)
end)

-- 카메라는 달리기가 끝나도(결승 후) 결과가 나올 때까지 따라가요
-- 속도감: 빠를수록 화면이 넓어지고(FOV), 카메라가 낮고 가까워지고, 살짝 흔들리고, 옆으로 움직이면 기울어요
local camRoll = 0
local camShakeT = 0
RunService:BindToRenderStep("RaceChaseCam", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	if not chaseCam then
		return
	end
	local humanoid, root = getHumanoid()
	if not root or not humanoid then
		return
	end
	local forward = if camForward.Magnitude > 0.01 then camForward.Unit else Vector3.new(0, 0, 1)
	local right = forward:Cross(Vector3.yAxis)
	local vel = root.AssemblyLinearVelocity
	local flat = Vector3.new(vel.X, 0, vel.Z)
	-- 0 = 멈춤, 1 = 평소 최고 속도, 1 넘으면 부스터
	local speed01 = math.clamp(flat.Magnitude / Config.WalkSpeed, 0, 1.6)
	player:SetAttribute("RunSpeed01", speed01)

	-- 레퍼런스 영상 느낌: 카메라를 낮고 가깝게, 화면은 넓게 (주변 물체가 화면 가장자리로 휙휙 지나가요)
	local fov = 78 + 14 * math.min(speed01, 1) + 14 * math.max(speed01 - 1, 0)
	camera.FieldOfView += (fov - camera.FieldOfView) * math.min(1, dt * 5)

	local back = 10.5 - 2.5 * math.min(speed01, 1.3)
	local up = 4.6 - 1.2 * math.min(speed01, 1.3)
	local side = flat:Dot(right)
	camRoll += (math.clamp(-side * 0.012, -0.14, 0.14) - camRoll) * math.min(1, dt * 6)

	camShakeT += dt
	local shake = Vector3.zero
	if speed01 > 0.7 then
		local amp = 0.08 * (speed01 - 0.7)
		shake = Vector3.new(math.noise(camShakeT * 18, 0.3) * amp, math.noise(0.7, camShakeT * 18) * amp, 0)
	end

	-- 살짝 위를 올려다보게: 머리 위로 지나가는 아치와 하늘이 화면 위쪽을 채워요
	local target = root.Position + forward * 14 + Vector3.new(0, 3.2, 0)
	local eye = root.Position - forward * back + Vector3.new(0, up, 0)
	local goal = CFrame.lookAt(eye, target) * CFrame.Angles(0, 0, camRoll) * CFrame.new(shake)
	camera.CFrame = camera.CFrame:Lerp(goal, math.min(1, dt * 15))
end)

-- 터치: 짧게 탭하면 점프, 좌우로 밀면 줄 바꾸기
type TouchInfo = { start: Vector3, swiped: boolean, jumped: boolean }
local touches: { [InputObject]: TouchInfo } = {}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = { start = input.Position, swiped = false, jumped = false }
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		local key = input.KeyCode
		if key == Enum.KeyCode.Space then
			jump()
		elseif key == Enum.KeyCode.A or key == Enum.KeyCode.Left then
			changeLane(-1)
		elseif key == Enum.KeyCode.D or key == Enum.KeyCode.Right then
			changeLane(1)
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		jump()
	end
end)

local function swipeThreshold(): number
	local cam = workspace.CurrentCamera
	local w = if cam then cam.ViewportSize.X else 800
	return math.max(Config.SwipeMinPixels, w * Config.SwipeFraction)
end

UserInputService.InputChanged:Connect(function(input)
	local info = touches[input]
	if not info then
		return
	end
	local dx = input.Position.X - info.start.X
	local dy = input.Position.Y - info.start.Y
	local th = swipeThreshold()
	if math.abs(dx) >= th and math.abs(dx) > math.abs(dy) then
		-- 짧게 밀어도 바로 바뀌고, 손을 떼지 않고 계속 밀면 한 줄 더 (시작점을 지금 위치로 옮겨요)
		info.swiped = true
		info.start = input.Position
		changeLane(if dx > 0 then 1 else -1)
	elseif dy <= -th and math.abs(dy) > math.abs(dx) and not info.jumped then
		-- 위로 밀기 = 점프
		info.swiped = true
		info.jumped = true
		info.start = input.Position
		jump()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local info = touches[input]
	if not info then
		return
	end
	touches[input] = nil
	if not info.swiped then
		jump()
	end
end)

player.CharacterAdded:Connect(function()
	-- 리스폰되면 가까운 경로부터 다시 찾게 해요
	hint = 1
	usedDoubleJump = false
	if autoRun then
		task.defer(setDefaultControls, false)
	end
end)
