--!strict
-- 비비하우스 카페 테마 레이스 코스를 코드로 만들어요.
-- Workspace에 "Course"라는 모델이 이미 있으면(Studio에서 직접 만든 맵) 아무것도 만들지 않아요.
-- 직접 맵을 만들 때는 README의 "태그 규칙"을 따라주세요.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Tags = Config.Tags
local C = Config.Colors

local CourseBuilder = {}

-- 코스 기준 위치: 로비(원점)와 떨어진 공중
local ORIGIN = Vector3.new(200, 30, 0)
local WIDTH = 24

type PartProps = {
	Name: string?,
	Size: Vector3,
	Position: Vector3,
	Color: Color3?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Anchored: boolean?,
	CanCollide: boolean?,
	Transparency: number?,
	Parent: Instance,
}

local function part(props: PartProps): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Size = props.Size
	p.Position = props.Position
	p.Color = props.Color or C.Floor
	p.Material = props.Material or Enum.Material.SmoothPlastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Anchored = if props.Anchored == nil then true else props.Anchored
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Transparency = props.Transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

-- 코스 좌표 → 월드 좌표 (x: 좌우, y: 높이, z: 진행 방향)
local function at(x: number, y: number, z: number): Vector3
	return ORIGIN + Vector3.new(x, y, z)
end

local function floor(parent: Instance, name: string, x: number, z: number, w: number, d: number, y: number?, color: Color3?): Part
	return part({
		Name = name,
		Size = Vector3.new(w, 2, d),
		Position = at(x, y or 0, z),
		Color = color or C.Floor,
		Material = Enum.Material.WoodPlanks,
		Parent = parent,
	})
end

local function checkpoint(p: Part, index: number)
	p.Color = C.Mint
	p.Material = Enum.Material.SmoothPlastic
	p:SetAttribute("Index", index)
	CollectionService:AddTag(p, Tags.Checkpoint)
end

local function sign(parent: Instance, text: string, position: Vector3, size: Vector3, facing: Vector3)
	local board = part({
		Name = "Sign",
		Size = size,
		Position = position,
		Color = C.Coffee,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	board.CFrame = CFrame.lookAt(position, position + facing)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 40
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = C.Floor
	label.Parent = gui
end

-- 회전하는 커피 스틱 (물리로 플레이어를 밀어내요)
local function spinner(parent: Instance, z: number, speed: number)
	local floorTop = 1
	local post = part({
		Name = "SpinnerPost",
		Size = Vector3.new(4, 2, 2), -- 원통은 X가 길이
		Position = at(0, floorTop + 2, z),
		Color = C.Wood,
		Shape = Enum.PartType.Cylinder,
		Parent = parent,
	})
	post.CFrame = CFrame.new(post.Position) * CFrame.Angles(0, 0, math.rad(90))

	local bar = part({
		Name = "SpinnerBar",
		Size = Vector3.new(WIDTH - 2, 1.5, 1.5),
		Position = at(0, floorTop + 2.5, z),
		Color = C.Pink,
		Anchored = false,
		Parent = parent,
	})
	CollectionService:AddTag(bar, Tags.Spinner)

	-- 힌지는 Attachment의 X축을 중심으로 돌아요. X축을 위(세로)로 맞춰요.
	local pivot = CFrame.fromMatrix(at(0, floorTop + 2.5, z), Vector3.yAxis, Vector3.xAxis)
	local a0 = Instance.new("Attachment")
	a0.Parent = post
	a0.WorldCFrame = pivot
	local a1 = Instance.new("Attachment")
	a1.Parent = bar
	a1.WorldCFrame = pivot

	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = a0
	hinge.Attachment1 = a1
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.MotorMaxTorque = math.huge
	hinge.MotorMaxAcceleration = math.huge
	hinge.AngularVelocity = speed
	hinge.Parent = bar

	local noCollide = Instance.new("NoCollisionConstraint")
	noCollide.Part0 = post
	noCollide.Part1 = bar
	noCollide.Parent = bar
end

local function buildLobby(root: Model)
	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	lobby.Parent = root

	part({ Name = "LobbyFloor", Size = Vector3.new(80, 2, 80), Position = Vector3.new(0, -1, 0), Color = C.Floor, Material = Enum.Material.WoodPlanks, Parent = lobby })
	-- 벽
	for _, w in
		{
			{ Vector3.new(80, 16, 2), Vector3.new(0, 8, 40) },
			{ Vector3.new(80, 16, 2), Vector3.new(0, 8, -40) },
			{ Vector3.new(2, 16, 80), Vector3.new(40, 8, 0) },
			{ Vector3.new(2, 16, 80), Vector3.new(-40, 8, 0) },
		}
	do
		part({ Name = "Wall", Size = w[1], Position = w[2], Color = C.Floor, Material = Enum.Material.Plaster, Parent = lobby })
	end
	-- 카운터와 테이블 (카페 느낌)
	part({ Name = "Counter", Size = Vector3.new(30, 4, 4), Position = Vector3.new(0, 2, -32), Color = C.Wood, Material = Enum.Material.Wood, Parent = lobby })
	for _, pos in { Vector3.new(-20, 0, 10), Vector3.new(20, 0, 10), Vector3.new(-20, 0, 25), Vector3.new(20, 0, 25) } do
		part({ Name = "TableTop", Size = Vector3.new(1, 6, 6), Position = pos + Vector3.new(0, 3, 0), Color = C.Wood, Shape = Enum.PartType.Cylinder, Parent = lobby }).CFrame =
			CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
	sign(lobby, "비비하우스 레이스\n잠시 후 경기가 시작돼요!", Vector3.new(0, 10, -38.5), Vector3.new(30, 8, 0.5), Vector3.new(0, 0, 1))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = C.Mint
	spawn.Parent = lobby
end

local function buildCourse(root: Model)
	local course = Instance.new("Model")
	course.Name = "Track"
	course.Parent = root

	-- 0. 출발대 (체크포인트 0)
	local start = floor(course, "StartPad", 0, 0, 30, 30)
	checkpoint(start, 0)
	start.Color = C.Gold
	sign(course, "START", at(0, 9, -14), Vector3.new(16, 5, 0.5), Vector3.new(0, 0, 1))

	-- 1. 직선 구간
	floor(course, "Straight", 0, 35, WIDTH, 40)

	-- 2. 커피 스틱 회전 구간
	floor(course, "SpinnerZone", 0, 85, WIDTH, 60, nil, C.Coffee)
	spinner(course, 70, 1.6)
	spinner(course, 95, -2.0)

	-- 체크포인트 1
	checkpoint(floor(course, "Checkpoint1", 0, 120, WIDTH, 10), 1)

	-- 3. 쿠키 발판 (밟으면 떨어져요)
	for row = 0, 5 do
		for col = -1, 1 do
			local tile = part({
				Name = "CookieTile",
				Size = Vector3.new(6, 1.5, 6),
				Position = at(col * 8, 0, 131 + row * 10),
				Color = Color3.fromRGB(214, 160, 96),
				Material = Enum.Material.Sand,
				Parent = course,
			})
			CollectionService:AddTag(tile, Tags.FallingTile)
		end
	end

	-- 체크포인트 2
	checkpoint(floor(course, "Checkpoint2", 0, 190, WIDTH, 10), 2)

	-- 4. 갈림길: 왼쪽 쉬운 길 / 오른쪽 어려운 지름길(부스터)
	floor(course, "EasyPath", -9, 236, 8, 82)
	sign(course, "쉬운 길", at(-9, 6, 197), Vector3.new(8, 3, 0.5), Vector3.new(0, 0, -1))
	sign(course, "빠른 길", at(9, 6, 197), Vector3.new(8, 3, 0.5), Vector3.new(0, 0, -1))
	for i = 0, 5 do
		local p = floor(course, "HardStep", 9, 201 + i * 14, 8, 8, nil, C.Pink)
		if i == 1 or i == 3 then
			local boost = part({
				Name = "Booster",
				Size = Vector3.new(6, 0.3, 6),
				Position = p.Position + Vector3.new(0, 1.15, 0),
				Color = C.Gold,
				Material = Enum.Material.Neon,
				Parent = course,
			})
			CollectionService:AddTag(boost, Tags.Booster)
		end
	end
	floor(course, "PathMerge", 0, 282, WIDTH, 10)

	-- 5. 점프대 → 높은 단
	local pad = part({
		Name = "JumpPad",
		Size = Vector3.new(WIDTH, 0.4, 4),
		Position = at(0, 1.2, 284),
		Color = C.Mint,
		Material = Enum.Material.Neon,
		Parent = course,
	})
	CollectionService:AddTag(pad, Tags.JumpPad)
	local high = floor(course, "HighDeck", 0, 302, WIDTH, 26, 12)
	checkpoint(high, 3)
	-- 높은 단 아래 기둥 (벽 역할)
	part({ Name = "DeckWall", Size = Vector3.new(WIDTH, 12, 2), Position = at(0, 6, 290), Color = C.Wood, Material = Enum.Material.Wood, Parent = course })

	-- 6. 결승
	floor(course, "FinishDeck", 0, 327, WIDTH, 24, 12, C.Gold)
	local finish = part({
		Name = "FinishLine",
		Size = Vector3.new(WIDTH, 12, 1),
		Position = at(0, 19, 330),
		Color = C.Gold,
		Transparency = 0.6,
		CanCollide = false,
		Material = Enum.Material.Neon,
		Parent = course,
	})
	CollectionService:AddTag(finish, Tags.Finish)
	for _, x in { -WIDTH / 2 - 1, WIDTH / 2 + 1 } do
		part({ Name = "GatePost", Size = Vector3.new(2, 14, 2), Position = at(x, 20, 330), Color = C.Coffee, Parent = course })
	end
	sign(course, "FINISH", at(0, 28, 330), Vector3.new(WIDTH + 4, 4, 1), Vector3.new(0, 0, -1))

	-- 우유 바다: 떨어지면 마지막 체크포인트로 돌아가요
	local milk = part({
		Name = "MilkSea",
		Size = Vector3.new(300, 1, 520),
		Position = at(0, -18, 165),
		Color = Color3.fromRGB(250, 246, 238),
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		CanCollide = false,
		Parent = course,
	})
	CollectionService:AddTag(milk, Tags.FallZone)

	-- 장식: 큰 컵들
	for i, pos in { at(-30, -10, 60), at(32, -8, 150), at(-34, -6, 250), at(30, -4, 310) } do
		local cup = part({
			Name = "GiantCup",
			Size = Vector3.new(16, 14, 14),
			Position = pos,
			Color = if i % 2 == 0 then C.Pink else C.Mint,
			Shape = Enum.PartType.Cylinder,
			Parent = course,
		})
		cup.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	end
end

function CourseBuilder.Build()
	if workspace:FindFirstChild("Course") then
		return
	end
	local root = Instance.new("Model")
	root.Name = "Course"
	buildLobby(root)
	buildCourse(root)
	root.Parent = workspace

	for _, bar in CollectionService:GetTagged(Tags.Spinner) do
		if bar:IsA("BasePart") then
			bar:SetNetworkOwner(nil)
		end
	end
end

return CourseBuilder
