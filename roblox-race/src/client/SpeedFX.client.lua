--!strict
-- 달리는 동안의 속도감 연출 (만화처럼)
--  - 화면 가장자리 스피드 라인: 빠를수록 진하고 많이
--  - 카메라 앞에서 날아오는 눈발 줄무늬
--  - 발 뒤로 남는 하얀 꼬리(Trail)
--  - 부스터를 밟으면 화면이 잠깐 번지고(블러) 라인이 확 늘어나요
-- RunnerController가 정해 주는 속성: AutoRun(달리는 중), RunSpeed01(0~1.6)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

---------------------------------------------------------------------
-- 스피드 라인 (화면 가장자리에서 바깥으로 쏘아지는 흰 줄)
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "SpeedLines"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = -1 -- 다른 UI보다 뒤에
gui.Parent = player:WaitForChild("PlayerGui")

type Line = { frame: Frame, angle: number, dist: number, speed: number, len: number }
local LINE_COUNT = 36
local lines: { Line } = {}
local rng = Random.new()

local function resetLine(l: Line, fresh: boolean)
	l.angle = rng:NextNumber(0, math.pi * 2)
	l.dist = if fresh then rng:NextNumber(0.55, 1.1) else rng:NextNumber(0.5, 0.65)
	l.speed = rng:NextNumber(1.4, 2.6)
	l.len = rng:NextNumber(0.12, 0.3)
end

for i = 1, LINE_COUNT do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 1
	f.Parent = gui
	local l: Line = { frame = f, angle = 0, dist = 0, speed = 0, len = 0 }
	resetLine(l, true)
	lines[i] = l
end

---------------------------------------------------------------------
-- 눈발 줄무늬 (카메라 앞 보이지 않는 판에서 카메라 쪽으로 날아와요)
---------------------------------------------------------------------
local emitterPart = Instance.new("Part")
emitterPart.Name = "SpeedSnowEmitter"
emitterPart.Anchored = true
emitterPart.CanCollide = false
emitterPart.CanQuery = false
emitterPart.CanTouch = false
emitterPart.CastShadow = false
emitterPart.Transparency = 1
emitterPart.Size = Vector3.new(46, 26, 1)
emitterPart.Parent = workspace

local snow = Instance.new("ParticleEmitter")
snow.Name = "SpeedSnow"
snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
snow.EmissionDirection = Enum.NormalId.Back -- 판의 뒤쪽 = 카메라 쪽
snow.Orientation = Enum.ParticleOrientation.VelocityParallel
snow.LightEmission = 0.6
snow.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
snow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.22) })
snow.Squash = NumberSequence.new(2.5) -- 날아가는 방향으로 길게 늘린 줄무늬
snow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 0.6) })
snow.Lifetime = NumberRange.new(0.35, 0.55)
snow.Speed = NumberRange.new(60, 90)
snow.SpreadAngle = Vector2.new(8, 8)
snow.Rate = 0
snow.Parent = emitterPart

---------------------------------------------------------------------
-- 부스터 블러
---------------------------------------------------------------------
local blur = Instance.new("BlurEffect")
blur.Name = "SpeedBlur"
blur.Size = 0
blur.Parent = Lighting

local boostKick = 0 -- 부스터 직후 잠깐 1 → 0
local wasBoosting = false

---------------------------------------------------------------------
-- 캐릭터 꼬리 (Trail)
---------------------------------------------------------------------
local trail: Trail? = nil
local function setupTrail(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailTop"
	a0.Position = Vector3.new(0, -1.6, 0.4)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailBottom"
	a1.Position = Vector3.new(0, -2.8, 0.4)
	a1.Parent = root
	local t = Instance.new("Trail")
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Lifetime = 0.28
	t.MinLength = 0.1
	t.LightEmission = 0.5
	t.FaceCamera = true
	t.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 210, 255))
	t.Transparency = NumberSequence.new(0.35, 1)
	t.WidthScale = NumberSequence.new(1, 0.2)
	t.Enabled = false
	t.Parent = root
	trail = t
end
player.CharacterAdded:Connect(setupTrail)
if player.Character then
	task.spawn(setupTrail, player.Character)
end

---------------------------------------------------------------------
-- 매 프레임
---------------------------------------------------------------------
local intensity = 0 -- 화면 효과 세기 0~1 (부드럽게 따라가요)

RunService.RenderStepped:Connect(function(dt: number)
	local running = player:GetAttribute("AutoRun") == true
	local speed01 = player:GetAttribute("RunSpeed01")
	local sp = if typeof(speed01) == "number" then speed01 else 0

	-- 부스터 감지: 걷는 속도가 평소보다 높아지는 순간
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local boosting = humanoid ~= nil and humanoid.WalkSpeed > Config.WalkSpeed + 0.5
	if boosting and not wasBoosting then
		boostKick = 1
		blur.Size = 14
		TweenService:Create(blur, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = 0 }):Play()
	end
	wasBoosting = boosting
	boostKick = math.max(0, boostKick - dt * 1.5)

	local want = if running then math.clamp((sp - 0.55) / 0.45, 0, 1) * 0.75 + math.max(sp - 1, 0) * 0.6 + boostKick * 0.5 else 0
	want = math.clamp(want, 0, 1.2)
	intensity += (want - intensity) * math.min(1, dt * 4)

	-- 스피드 라인
	local size = gui.AbsoluteSize
	local half = math.max(size.X, size.Y) * 0.5
	local active = math.floor(LINE_COUNT * math.clamp(intensity, 0, 1))
	for i, l in lines do
		if i > active or intensity < 0.05 then
			l.frame.BackgroundTransparency = 1
		else
			l.dist += l.speed * dt * (0.8 + intensity)
			if l.dist > 1.25 then
				resetLine(l, false)
			end
			local cx = size.X * 0.5 + math.cos(l.angle) * l.dist * half
			local cy = size.Y * 0.5 + math.sin(l.angle) * l.dist * half
			l.frame.Position = UDim2.fromOffset(cx, cy)
			l.frame.Size = UDim2.fromOffset(l.len * half * (0.7 + intensity), math.max(2, 3 * intensity))
			l.frame.Rotation = math.deg(l.angle)
			l.frame.BackgroundTransparency = 1 - math.clamp(0.25 + 0.45 * intensity, 0, 0.75)
		end
	end

	-- 눈발 줄무늬
	local cam = workspace.CurrentCamera
	if cam then
		emitterPart.CFrame = cam.CFrame * CFrame.new(0, 0, -34)
	end
	snow.Rate = if running then 30 + 220 * math.clamp(intensity, 0, 1.2) else 0

	-- 꼬리
	local t = trail
	if t and t.Parent then
		t.Enabled = running and sp > 0.6
	end
end)
