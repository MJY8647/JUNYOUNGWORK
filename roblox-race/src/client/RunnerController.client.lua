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

local function changeLane(delta: number)
	if not autoRun then
		return
	end
	lane = math.clamp(lane + delta, -1, 1)
end

local function jump()
	if not autoRun then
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
	player:SetAttribute("AutoRun", true)
	setDefaultControls(false)
end

local function stopAutoRun(restoreControls: boolean)
	autoRun = false
	hintLabel.Visible = false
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

-- 매 프레임 길 따라 달리기
RunService.RenderStepped:Connect(function(dt: number)
	if not autoRun then
		return
	end
	local humanoid, root = getHumanoid()
	if not humanoid or not root then
		return
	end
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		usedDoubleJump = false
	end
	local pos = root.Position
	local steer = PathFollow.Steer(points, cum, pos.X, pos.Z, hint, lane, Config.LaneWidth, Config.SplitLaneWidth, 6, steerState, dt)
	hint = steer.segment
	humanoid:Move(Vector3.new(steer.dx, 0, steer.dz), false)
	-- 앞 40칸 안에 갈림길이 있는데 가운데 줄이면 안내
	local _, _, _, _, splitAhead = PathFollow.PointAt(points, cum, steer.distance + 40)
	local _, _, _, _, splitNear = PathFollow.PointAt(points, cum, steer.distance + 12)
	hintLabel.Visible = lane == 0 and (splitAhead or splitNear)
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

	local fov = 70 + 14 * math.min(speed01, 1) + 16 * math.max(speed01 - 1, 0)
	camera.FieldOfView += (fov - camera.FieldOfView) * math.min(1, dt * 5)

	local back = 15 - 3 * math.min(speed01, 1.3)
	local up = 8 - 2 * math.min(speed01, 1.3)
	local side = flat:Dot(right)
	camRoll += (math.clamp(-side * 0.012, -0.14, 0.14) - camRoll) * math.min(1, dt * 6)

	camShakeT += dt
	local shake = Vector3.zero
	if speed01 > 0.7 then
		local amp = 0.08 * (speed01 - 0.7)
		shake = Vector3.new(math.noise(camShakeT * 18, 0.3) * amp, math.noise(0.7, camShakeT * 18) * amp, 0)
	end

	local target = root.Position + forward * 10 + Vector3.new(0, 2, 0)
	local eye = root.Position - forward * back + Vector3.new(0, up, 0)
	local goal = CFrame.lookAt(eye, target) * CFrame.Angles(0, 0, camRoll) * CFrame.new(shake)
	camera.CFrame = camera.CFrame:Lerp(goal, math.min(1, dt * 15))
end)

-- 터치: 짧게 탭하면 점프, 좌우로 밀면 줄 바꾸기
type TouchInfo = { start: Vector3, swiped: boolean }
local touches: { [InputObject]: TouchInfo } = {}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = { start = input.Position, swiped = false }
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

UserInputService.InputChanged:Connect(function(input)
	local info = touches[input]
	if not info or info.swiped then
		return
	end
	local dx = input.Position.X - info.start.X
	if math.abs(dx) >= Config.SwipeDistance then
		info.swiped = true
		changeLane(if dx > 0 then 1 else -1)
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
