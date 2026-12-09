--!strict
-- 눈 덮인 겨울 마을 지붕 레이스 코스를 코드로 만들어요.
-- Workspace에 "Course"라는 모델이 이미 있으면(Studio에서 직접 만든 맵) 아무것도 만들지 않아요.
-- 직접 맵을 만들 때는 README의 "태그 규칙"을 따라주세요.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Tags = Config.Tags
local C = Config.Colors

local CourseBuilder = {}

-- 코스 기준 위치: 로비 광장(원점)과 떨어진 곳
local ORIGIN = Vector3.new(200, 30, 0)
local WIDTH = 24
local GROUND = -40 -- 코스 아래 골목 바닥 높이 (코스 기준)

type PartProps = {
	Name: string?,
	Size: Vector3,
	Position: Vector3?,
	CFrame: CFrame?,
	Color: Color3?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Anchored: boolean?,
	CanCollide: boolean?,
	Transparency: number?,
	Parent: Instance,
}

local function applyProps(p: BasePart, props: PartProps)
	p.Name = props.Name or p.ClassName
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color or C.Snow
	p.Material = props.Material or Enum.Material.Snow
	p.Anchored = if props.Anchored == nil then true else props.Anchored
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Transparency = props.Transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
end

local function part(props: PartProps): Part
	local p = Instance.new("Part")
	if props.Shape then
		p.Shape = props.Shape
	end
	applyProps(p, props)
	return p
end

local function wedge(props: PartProps): WedgePart
	local p = Instance.new("WedgePart")
	applyProps(p, props)
	return p
end

-- 코스 좌표 → 월드 좌표 (x: 좌우, y: 높이, z: 진행 방향)
local function at(x: number, y: number, z: number): Vector3
	return ORIGIN + Vector3.new(x, y, z)
end

local function checkpoint(p: BasePart, index: number)
	p.Color = C.Accent
	p.Material = Enum.Material.SmoothPlastic
	p:SetAttribute("Index", index)
	CollectionService:AddTag(p, Tags.Checkpoint)
	local light = Instance.new("PointLight")
	light.Color = C.Accent
	light.Range = 14
	light.Parent = p
end

local function sign(parent: Instance, text: string, position: Vector3, size: Vector3, facing: Vector3)
	local board = part({
		Name = "Sign",
		Size = size,
		CFrame = CFrame.lookAt(position, position + facing),
		Color = C.Wood,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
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
	label.TextColor3 = C.Snow
	label.Parent = gui
end

-- 집 한 채: 벽(아래로 길게) + 눈 덮인 평지붕. 지붕 윗면 높이 = top
local function house(parent: Instance, name: string, x: number, z: number, w: number, d: number, top: number, wallColor: Color3?): Part
	local wallHeight = top - 1 - GROUND
	part({
		Name = name .. "Wall",
		Size = Vector3.new(w - 2, wallHeight, d - 2),
		Position = at(x, GROUND + wallHeight / 2, z),
		Color = wallColor or C.Plaster,
		Material = Enum.Material.Plaster,
		Parent = parent,
	})
	-- 창문 불빛 (옆면)
	for _, side in { -1, 1 } do
		for i = 1, math.max(1, math.floor(d / 12)) do
			local wz = z - d / 2 + i * (d / (math.floor(d / 12) + 1))
			for floorY = 1, 2 do
				local win = part({
					Name = "Window",
					Size = Vector3.new(0.4, 3, 2.4),
					Position = at(x + side * (w / 2 - 0.9), top - 1 - floorY * 7, wz),
					Color = C.Light,
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = parent,
				})
				win.CastShadow = false
			end
		end
	end
	return part({
		Name = name,
		Size = Vector3.new(w, 2, d),
		Position = at(x, top - 1, z),
		Color = C.Snow,
		Material = Enum.Material.Snow,
		Parent = parent,
	})
end

-- 굴뚝 (장애물/발판). 윗면 높이 = top
local function chimney(parent: Instance, x: number, z: number, baseTop: number, height: number, size: number?): Part
	local s = size or 3
	local c = part({
		Name = "Chimney",
		Size = Vector3.new(s, height, s),
		Position = at(x, baseTop + height / 2, z),
		Color = C.Brick,
		Material = Enum.Material.Brick,
		Parent = parent,
	})
	part({
		Name = "ChimneySnow",
		Size = Vector3.new(s + 0.6, 0.6, s + 0.6),
		Position = at(x, baseTop + height + 0.3, z),
		Color = C.Snow,
		Parent = parent,
	})
	return c
end

-- 박공지붕: z0에서 올라가 z1에서 내려옴. 내려가는 쪽은 얼음이라 미끄러워요.
local function gableRoof(parent: Instance, z0: number, z1: number, baseTop: number, height: number)
	local half = (z1 - z0) / 2
	-- WedgePart는 +Z 쪽으로 높아져요
	wedge({
		Name = "RoofUp",
		Size = Vector3.new(WIDTH, height, half),
		Position = at(0, baseTop + height / 2, z0 + half / 2),
		Color = C.Snow,
		Material = Enum.Material.Snow,
		Parent = parent,
	})
	wedge({
		Name = "RoofDownIce",
		Size = Vector3.new(WIDTH, height, half),
		CFrame = CFrame.new(at(0, baseTop + height / 2, z1 - half / 2)) * CFrame.Angles(0, math.rad(180), 0),
		Color = C.Ice,
		Material = Enum.Material.Ice,
		Parent = parent,
	})
end

-- 지붕 꼭대기에서 도는 풍향계 막대 (물리로 플레이어를 밀어내요)
local function spinner(parent: Instance, z: number, baseTop: number, speed: number)
	local post = part({
		Name = "VanePost",
		Size = Vector3.new(4, 1.5, 1.5), -- 원통은 X가 길이
		CFrame = CFrame.new(at(0, baseTop + 2, z)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C.Wood,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Cylinder,
		Parent = parent,
	})
	local bar = part({
		Name = "VaneBar",
		Size = Vector3.new(WIDTH - 4, 1.2, 1.2),
		Position = at(0, baseTop + 1.5, z),
		Color = C.Danger,
		Material = Enum.Material.SmoothPlastic,
		Anchored = false,
		Parent = parent,
	})
	CollectionService:AddTag(bar, Tags.Spinner)

	-- 힌지는 Attachment의 X축을 중심으로 돌아요. X축을 위(세로)로 맞춰요.
	local pivot = CFrame.fromMatrix(at(0, baseTop + 1.5, z), Vector3.yAxis, Vector3.xAxis)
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

-- 크리스마스 트리 (원통을 층층이 쌓아 원뿔처럼)
local function tree(parent: Instance, pos: Vector3, scale: number)
	part({
		Name = "TreeTrunk",
		Size = Vector3.new(4 * scale, 2 * scale, 2 * scale),
		CFrame = CFrame.new(pos + Vector3.new(0, 2 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C.Wood,
		Material = Enum.Material.Wood,
		Shape = Enum.PartType.Cylinder,
		Parent = parent,
	})
	for i = 0, 3 do
		local r = (12 - i * 2.6) * scale
		local y = (4 + i * 3.2) * scale
		part({
			Name = "TreeLayer",
			Size = Vector3.new(3.2 * scale, r, r),
			CFrame = CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = C.Pine,
			Material = Enum.Material.Grass,
			Shape = Enum.PartType.Cylinder,
			Parent = parent,
		})
		-- 전구
		for k = 0, 5 do
			local angle = k / 6 * math.pi * 2 + i
			local bulb = part({
				Name = "Bulb",
				Size = Vector3.new(0.8, 0.8, 0.8) * scale,
				Position = pos + Vector3.new(math.cos(angle) * r / 2, y, math.sin(angle) * r / 2),
				Color = if k % 2 == 0 then C.Light else C.Danger,
				Material = Enum.Material.Neon,
				Shape = Enum.PartType.Ball,
				CanCollide = false,
				Parent = parent,
			})
			bulb.CastShadow = false
		end
	end
	local star = part({
		Name = "Star",
		Size = Vector3.new(2, 2, 2) * scale,
		Position = pos + Vector3.new(0, 16.5 * scale, 0),
		Color = C.Gold,
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		Parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Color = C.Light
	light.Range = 24 * scale
	light.Parent = star
end

local function lamp(parent: Instance, pos: Vector3)
	part({ Name = "LampPost", Size = Vector3.new(0.6, 10, 0.6), Position = pos + Vector3.new(0, 5, 0), Color = Color3.fromRGB(40, 40, 46), Material = Enum.Material.Metal, Parent = parent })
	local bulb = part({ Name = "LampLight", Size = Vector3.new(1.6, 1.6, 1.6), Position = pos + Vector3.new(0, 10.6, 0), Color = C.Light, Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, Parent = parent })
	local light = Instance.new("PointLight")
	light.Color = C.Light
	light.Range = 18
	light.Parent = bulb
end

local function buildLobby(root: Model)
	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	lobby.Parent = root

	-- 눈 덮인 마을 광장
	part({ Name = "PlazaGround", Size = Vector3.new(100, 2, 100), Position = Vector3.new(0, -1, 0), Color = C.Snow, Material = Enum.Material.Snow, Parent = lobby })
	-- 광장을 둘러싼 집들 (벽 역할)
	type PlazaHouse = { pos: Vector3, size: Vector3, color: Color3 }
	local houses: { PlazaHouse } = {
		{ pos = Vector3.new(0, 0, -46), size = Vector3.new(90, 22, 8), color = C.Plaster },
		{ pos = Vector3.new(0, 0, 46), size = Vector3.new(90, 18, 8), color = C.Brick },
		{ pos = Vector3.new(-46, 0, 0), size = Vector3.new(8, 20, 90), color = C.Plaster },
		{ pos = Vector3.new(46, 0, 0), size = Vector3.new(8, 24, 90), color = C.Brick },
	}
	for _, h in houses do
		part({ Name = "PlazaHouse", Size = h.size, Position = h.pos + Vector3.new(0, h.size.Y / 2, 0), Color = h.color, Material = Enum.Material.Plaster, Parent = lobby })
		part({ Name = "PlazaRoofSnow", Size = Vector3.new(h.size.X + 1, 1.5, h.size.Z + 1), Position = h.pos + Vector3.new(0, h.size.Y + 0.75, 0), Color = C.Snow, Parent = lobby })
	end
	tree(lobby, Vector3.new(-24, 0, -26), 1.4)
	for _, p in { Vector3.new(-24, 0, -10), Vector3.new(24, 0, -10), Vector3.new(-24, 0, 24), Vector3.new(24, 0, 24) } do
		lamp(lobby, p)
	end
	sign(lobby, Config.GameName .. "\n잠시 후 경기가 시작돼요!", Vector3.new(0, 14, -41.5), Vector3.new(32, 8, 0.5), Vector3.new(0, 0, 1))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, 8)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = C.Accent
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = lobby
end

local function buildCourse(root: Model)
	local course = Instance.new("Model")
	course.Name = "Track"
	course.Parent = root

	-- 0. 출발: 시계탑 발코니 (체크포인트 0)
	local start = house(course, "StartRoof", 0, 0, 30, 30, 0, C.Brick)
	checkpoint(start, 0)
	start.Color = C.Gold
	sign(course, "START", at(0, 9, -14), Vector3.new(16, 5, 0.5), Vector3.new(0, 0, 1))
	-- 시계탑
	part({ Name = "ClockTower", Size = Vector3.new(10, 30, 6), Position = at(0, 15, -20), Color = C.Plaster, Material = Enum.Material.Plaster, Parent = course })
	part({ Name = "ClockFace", Size = Vector3.new(6, 6, 0.4), Position = at(0, 22, -16.8), Color = C.Light, Material = Enum.Material.Neon, Parent = course })

	-- 1. 굴뚝 숲 지붕: 굴뚝 사이를 지그재그로
	house(course, "ChimneyRoof", 0, 35, WIDTH, 40, 0, C.Plaster)
	for i, pos in { { -6, 22 }, { 5, 28 }, { -3, 35 }, { 7, 41 }, { -7, 46 }, { 2, 50 } } do
		chimney(course, pos[1], pos[2], 0, 4 + (i % 3) * 2)
	end

	-- 지붕 사이 틈(6칸) → 2. 박공지붕: 눈길로 오르고 얼음으로 미끄러져 내려감
	house(course, "GableBase", 0, 81, WIDTH, 40, 0, C.Brick)
	gableRoof(course, 61, 101, 0, 8)
	spinner(course, 81, 8, 1.4)

	-- 체크포인트 1
	checkpoint(house(course, "Checkpoint1", 0, 106, WIDTH, 10, 0, C.Plaster), 1)

	-- 3. 고드름 발판 (밟으면 떨어져요)
	for row = 0, 5 do
		for col = -1, 1 do
			local tile = part({
				Name = "IcicleTile",
				Size = Vector3.new(6, 1.5, 6),
				Position = at(col * 8, 0, 117 + row * 10),
				Color = C.Ice,
				Material = Enum.Material.Glass,
				Transparency = 0.1,
				Parent = course,
			})
			CollectionService:AddTag(tile, Tags.FallingTile)
		end
	end

	-- 체크포인트 2
	checkpoint(house(course, "Checkpoint2", 0, 176, WIDTH, 10, 0, C.Brick), 2)

	-- 4. 갈림길: 나무다리(쉬운 길) / 굴뚝 꼭대기 징검다리 + 썰매 부스터(빠른 길). 표지판으로 안내
	part({ Name = "PlankBridge", Size = Vector3.new(8, 1, 82), Position = at(-9, -0.5, 222), Color = C.Wood, Material = Enum.Material.WoodPlanks, Parent = course })
	for _, z in { 186, 206, 226, 246 } do
		lamp(course, at(-13.5, 0, z))
	end
	sign(course, "쉬운 길", at(-9, 6, 182), Vector3.new(8, 3, 0.5), Vector3.new(0, 0, -1))
	sign(course, "빠른 길", at(9, 6, 182), Vector3.new(8, 3, 0.5), Vector3.new(0, 0, -1))
	local heights = { 0, 1.5, 3, 1.5, 0, 0 }
	for i = 0, 5 do
		local top = heights[i + 1]
		local stack = chimney(course, 9, 187 + i * 14, GROUND, top - GROUND - 0.6, 8)
		stack.Name = "ChimneyStep"
		if i == 1 or i == 3 then
			local boost = part({
				Name = "SledBooster",
				Size = Vector3.new(6, 0.3, 6),
				Position = at(9, top + 0.15, 187 + i * 14),
				Color = C.Gold,
				Material = Enum.Material.Neon,
				Parent = course,
			})
			CollectionService:AddTag(boost, Tags.Booster)
		end
	end
	house(course, "PathMerge", 0, 269, WIDTH, 12, 0, C.Plaster)

	-- 5. 굴뚝 연기 점프대 → 높은 지붕
	local pad = part({
		Name = "SmokeJumpPad",
		Size = Vector3.new(WIDTH, 0.4, 4),
		Position = at(0, 0.2, 271),
		Color = C.Snow,
		Material = Enum.Material.Neon,
		Parent = course,
	})
	CollectionService:AddTag(pad, Tags.JumpPad)
	local smoke = Instance.new("Smoke")
	smoke.Color = C.Snow
	smoke.Opacity = 0.15
	smoke.RiseVelocity = 8
	smoke.Parent = pad
	local high = house(course, "HighRoof", 0, 288, WIDTH, 26, 12, C.Brick)
	checkpoint(high, 3)

	-- 6. 결승: 마을에서 제일 높은 지붕
	house(course, "FinishRoof", 0, 313, WIDTH, 24, 12, C.Plaster).Color = C.Gold
	local finish = part({
		Name = "FinishLine",
		Size = Vector3.new(WIDTH, 12, 1),
		Position = at(0, 18, 316),
		Color = C.Gold,
		Transparency = 0.85, -- 너무 밝으면 앞이 안 보여요
		CanCollide = false,
		Material = Enum.Material.Neon,
		Parent = course,
	})
	CollectionService:AddTag(finish, Tags.Finish)
	for _, x in { -WIDTH / 2 - 1, WIDTH / 2 + 1 } do
		part({ Name = "GatePost", Size = Vector3.new(2, 14, 2), Position = at(x, 19, 316), Color = C.Pine, Material = Enum.Material.Grass, Parent = course })
	end
	sign(course, "FINISH", at(0, 27, 316), Vector3.new(WIDTH + 4, 4, 1), Vector3.new(0, 0, -1))
	tree(course, at(0, 12, 323), 0.8)

	-- 아래 눈 쌓인 골목: 떨어지면 마지막 체크포인트로 돌아가요
	part({ Name = "AlleyGround", Size = Vector3.new(160, 2, 400), Position = at(0, GROUND - 1, 160), Color = C.Snow, Parent = course })
	local fallZone = part({
		Name = "FallZone",
		Size = Vector3.new(160, 2, 400),
		Position = at(0, GROUND + 2, 160),
		Transparency = 1,
		CanCollide = false,
		Parent = course,
	})
	CollectionService:AddTag(fallZone, Tags.FallZone)

	-- 양옆 장식 집과 트리
	for i = 0, 7 do
		local z = 10 + i * 42
		for _, side in { -1, 1 } do
			local top = -6 - ((i + (side > 0 and 1 or 0)) % 3) * 5
			house(course, "SideHouse", side * 32, z, 20, 30, top, if (i + side) % 2 == 0 then C.Brick else C.Plaster)
			chimney(course, side * 30, z + 6, top, 5)
		end
	end
	tree(course, at(-24, GROUND, 140), 1.6)
	tree(course, at(26, GROUND, 230), 1.3)
end

local function setupLighting()
	Lighting.ClockTime = 17.6 -- 해질녘
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 130, 170)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.3
		atmosphere.Color = Color3.fromRGB(200, 190, 230)
		atmosphere.Decay = Color3.fromRGB(120, 100, 160)
		atmosphere.Parent = Lighting
	end
end

function CourseBuilder.Build()
	setupLighting()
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
