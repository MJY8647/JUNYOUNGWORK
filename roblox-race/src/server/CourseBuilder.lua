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
local ORIGIN = Vector3.new(360, 30, 0)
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
		CanCollide = false, -- 달리다 머리를 부딪히지 않게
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

-- 코스는 "커서"를 앞으로 옮기며 구간을 하나씩 이어 붙여요.
-- 커서의 앞(LookVector) = 진행 방향, 위치 = 다음 구간이 시작되는 지붕 윗면.
-- local(x, y, f): x = 오른쪽(+)/왼쪽(-), y = 높이, f = 앞으로 간 거리
type Cursor = { cf: CFrame }

local bounds = { minX = math.huge, maxX = -math.huge, minZ = math.huge, maxZ = -math.huge }
local function track(pos: Vector3)
	bounds.minX = math.min(bounds.minX, pos.X)
	bounds.maxX = math.max(bounds.maxX, pos.X)
	bounds.minZ = math.min(bounds.minZ, pos.Z)
	bounds.maxZ = math.max(bounds.maxZ, pos.Z)
end

local function loc(cur: Cursor, x: number, y: number, f: number): CFrame
	-- Roblox에서 앞은 -Z, 오른쪽은 +X
	return cur.cf * CFrame.new(x, y, -f)
end

-- 자동 달리기가 따라갈 경로 (코스 가운데 선)
type PathPoint = { pos: Vector3, split: boolean, narrow: boolean }
local pathPoints: { PathPoint } = {}
local splitMode = false -- 갈림길: 가운데 줄은 쉬운 길로
local narrowMode = false -- 좁은 길: 모두 가운데 줄로

local function advance(cur: Cursor, f: number, up: number?)
	cur.cf = loc(cur, 0, up or 0, f)
	track(cur.cf.Position)
	table.insert(pathPoints, { pos = cur.cf.Position, split = splitMode, narrow = narrowMode })
end

local function facingBack(cur: Cursor): Vector3
	return -cur.cf.LookVector
end

-- 집 한 채(지붕 윗면 = 커서 높이 + y), 커서 기준 위치/크기
local function roofBlock(parent: Instance, cur: Cursor, name: string, x: number, f: number, w: number, d: number, y: number, wallColor: Color3?, windows: boolean?): Part
	local wallHeight = (cur.cf.Position.Y + y - 1) - (ORIGIN.Y + GROUND)
	local wallCF = loc(cur, x, y - 1 - wallHeight / 2, f)
	part({
		Name = name .. "Wall",
		Size = Vector3.new(w - 2, wallHeight, d - 2),
		CFrame = wallCF,
		Color = wallColor or C.Plaster,
		Material = Enum.Material.Plaster,
		Parent = parent,
	})
	if windows ~= false and d >= 10 then
		local count = math.max(1, math.floor(d / 12))
		for _, side in { -1, 1 } do
			for i = 1, count do
				local wf = f - d / 2 + i * (d / (count + 1))
				for floorY = 1, 2 do
					local win = part({
						Name = "Window",
						Size = Vector3.new(0.4, 3, 2.4),
						CFrame = loc(cur, x + side * (w / 2 - 0.9), y - 1 - floorY * 7, wf),
						Color = C.Light,
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = parent,
					})
					win.CastShadow = false
				end
			end
		end
	end
	track(loc(cur, x, y, f).Position)
	return part({
		Name = name,
		Size = Vector3.new(w, 2, d),
		CFrame = loc(cur, x, y - 1, f),
		Color = C.Snow,
		Material = Enum.Material.Snow,
		Parent = parent,
	})
end

local function chimneyAt(parent: Instance, cf: CFrame, height: number, size: number?): Part
	local s = size or 3
	local c = part({
		Name = "Chimney",
		Size = Vector3.new(s, height, s),
		CFrame = cf * CFrame.new(0, height / 2, 0),
		Color = C.Brick,
		Material = Enum.Material.Brick,
		Parent = parent,
	})
	part({
		Name = "ChimneySnow",
		Size = Vector3.new(s + 0.6, 0.6, s + 0.6),
		CFrame = cf * CFrame.new(0, height + 0.3, 0),
		Color = C.Snow,
		Parent = parent,
	})
	return c
end

-- 낮은 눈 울타리 (코너 바깥쪽에 둬서 튕겨 나가지 않게)
local function fence(parent: Instance, cf: CFrame, length: number)
	part({ Name = "Fence", Size = Vector3.new(length, 2.5, 0.8), CFrame = cf * CFrame.new(0, 1.25, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "FenceSnow", Size = Vector3.new(length + 0.4, 0.4, 1.2), CFrame = cf * CFrame.new(0, 2.7, 0), Color = C.Snow, Parent = parent })
end

-- 양옆 장식 집 (코스보다 낮게)
local function sideHouses(parent: Instance, cur: Cursor, length: number)
	local n = math.max(1, math.floor(length / 30))
	for i = 1, n do
		local f = (i - 0.5) * (length / n)
		for _, side in { -1, 1 } do
			local drop = -6 - ((i + (side > 0 and 1 or 0)) % 3) * 5
			local top = roofBlock(parent, cur, "SideHouse", side * (WIDTH / 2 + 12), f, 18, math.min(28, length / n - 2), drop, if (i + side) % 2 == 0 then C.Brick else C.Plaster)
			-- 코스 밖 낮은 지붕에 떨어지면 갇히지 않게 체크포인트로 돌려보내요
			CollectionService:AddTag(top, Tags.FallZone)
			chimneyAt(parent, top.CFrame * CFrame.new(side * -3, 1, 4), 5)
		end
	end
end

-------------------------------------------------------------------------
-- 구간들
-------------------------------------------------------------------------
local function segFlat(parent: Instance, cur: Cursor, name: string, length: number, wallColor: Color3?): Part
	local p = roofBlock(parent, cur, name, 0, length / 2, WIDTH, length, 0, wallColor)
	advance(cur, length)
	return p
end

-- 굴뚝 피하기: 줄마다 굴뚝이 1~2개 있고, 비어 있는 줄로 옮기거나 점프로 넘어요
local function segChimneys(parent: Instance, cur: Cursor, length: number)
	sideHouses(parent, cur, length)
	roofBlock(parent, cur, "ChimneyRoof", 0, length / 2, WIDTH, length, 0, C.Plaster)
	local rows = {
		{ -1, 0 }, -- 오른쪽만 비어요
		{ 1 }, -- 왼쪽·가운데 비어요
		{ -1, 1 }, -- 가운데만 비어요
		{ 0 },
		{ 0, 1 },
	}
	local count = math.max(2, math.floor((length - 8) / 8))
	for r = 1, math.min(count, #rows) do
		for _, lane in rows[r] do
			chimneyAt(parent, loc(cur, lane * Config.LaneWidth, 0, 6 + (r - 1) * 8), 3.5, 4)
		end
	end
	advance(cur, length)
end

-- 코너: 정사각 지붕에서 좌/우로 90도 꺾어요
local function segCorner(parent: Instance, cur: Cursor, dir: "Left" | "Right", wallColor: Color3?)
	roofBlock(parent, cur, "Corner" .. dir, 0, WIDTH / 2, WIDTH, WIDTH, 0, wallColor or C.Brick)
	local outer = if dir == "Left" then 1 else -1
	-- 바깥쪽 두 변에 울타리
	fence(parent, loc(cur, 0, 0, WIDTH - 0.4), WIDTH)
	fence(parent, loc(cur, outer * (WIDTH / 2 - 0.4), 0, WIDTH / 2) * CFrame.Angles(0, math.rad(90), 0), WIDTH)
	chimneyAt(parent, loc(cur, outer * (WIDTH / 2 - 3), 0, WIDTH - 3), 7, 4)
	-- 화살표 표지판
	local arrow = if dir == "Left" then "← 왼쪽" else "오른쪽 →"
	local signPos = loc(cur, 0, 7, WIDTH - 0.5).Position
	sign(parent, arrow, signPos, Vector3.new(10, 3.5, 0.5), facingBack(cur))
	-- 중심으로 가서 회전 후 반 칸 전진
	advance(cur, WIDTH / 2)
	cur.cf = cur.cf * CFrame.Angles(0, math.rad(if dir == "Left" then 90 else -90), 0)
	advance(cur, WIDTH / 2)
end

-- 지붕 계단: 높이가 점점 올라가는 집들을 점프로 올라가요
local function segRoofSteps(parent: Instance, cur: Cursor, steps: number, rise: number, depth: number)
	for i = 1, steps do
		local top = roofBlock(parent, cur, "RoofStep", 0, (i - 0.5) * depth, WIDTH, depth, i * rise, if i % 2 == 0 then C.Brick else C.Plaster, false)
		top.Color = C.Snow
		if i % 2 == 1 then
			chimneyAt(parent, loc(cur, (i % 4 == 1) and -8 or 8, i * rise, (i - 0.5) * depth), 3)
		end
	end
	advance(cur, steps * depth, steps * rise)
end

-- 나무 계단: 걸어서 올라가는 낮은 계단
local function segStairs(parent: Instance, cur: Cursor, steps: number, rise: number, depth: number)
	for i = 1, steps do
		part({
			Name = "Stair",
			Size = Vector3.new(WIDTH - 6, i * rise + 2, depth),
			CFrame = loc(cur, 0, (i * rise) / 2 - 1, (i - 0.5) * depth),
			Color = if i % 2 == 0 then C.Wood else Color3.fromRGB(130, 90, 60),
			Material = Enum.Material.WoodPlanks,
			Parent = parent,
		})
	end
	-- 계단 아래 받침 집
	roofBlock(parent, cur, "StairBase", 0, steps * depth / 2, WIDTH, steps * depth, 0, C.Brick)
	-- 난간
	for _, side in { -1, 1 } do
		local len = math.sqrt((steps * depth) ^ 2 + (steps * rise) ^ 2)
		local mid = loc(cur, side * (WIDTH / 2 - 2.5), steps * rise / 2 + 3, steps * depth / 2)
		local slope = math.atan2(steps * rise, steps * depth)
		part({ Name = "Rail", Size = Vector3.new(0.6, 0.6, len), CFrame = mid * CFrame.Angles(slope, 0, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	end
	advance(cur, steps * depth, steps * rise)
end

-- 회전 막대 (풍향계·풍차). surface = 지붕 윗면 위치
local function vane(parent: Instance, surface: Vector3, speed: number)
	part({
		Name = "VanePost",
		Size = Vector3.new(4, 1.5, 1.5), -- 원통은 X가 길이
		CFrame = CFrame.new(surface + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C.Wood,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Cylinder,
		CanCollide = false, -- 막대와 부딪히지 않게
		Parent = parent,
	})
	-- 막대는 게임이 시작되면 Obstacles가 힌지 모터를 달아 돌려요 (편집 화면에서는 고정)
	local bar = part({
		Name = "VaneBar",
		Size = Vector3.new(WIDTH - 4, 1.2, 1.2),
		Position = surface + Vector3.new(0, 1.5, 0),
		Color = C.Danger,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	bar:SetAttribute("SpinSpeed", speed)
	CollectionService:AddTag(bar, Tags.Spinner)
end

-- 박공지붕: 오르막(눈) → 내리막(얼음, 미끄러움) + 꼭대기 풍향계
local function segGable(parent: Instance, cur: Cursor, length: number, height: number)
	sideHouses(parent, cur, length)
	roofBlock(parent, cur, "GableBase", 0, length / 2, WIDTH, length, 0, C.Brick)
	local half = length / 2
	-- WedgePart는 자기 +Z(뒤) 쪽이 높아요. 앞(-Z)으로 갈수록 높게 하려면 180도 돌려요.
	wedge({
		Name = "RoofUp",
		Size = Vector3.new(WIDTH, height, half),
		CFrame = loc(cur, 0, height / 2, half / 2) * CFrame.Angles(0, math.rad(180), 0),
		Color = C.Snow,
		Material = Enum.Material.Snow,
		Parent = parent,
	})
	wedge({
		Name = "RoofDownIce",
		Size = Vector3.new(WIDTH, height, half),
		CFrame = loc(cur, 0, height / 2, half + half / 2),
		Color = C.Ice,
		Material = Enum.Material.Ice,
		Parent = parent,
	})
	vane(parent, loc(cur, 0, height, half).Position, 1.4)
	advance(cur, length)
end

-- 고드름 발판 (밟으면 떨어져요)
local function segIcicles(parent: Instance, cur: Cursor, rows: number)
	for row = 0, rows - 1 do
		for col = -1, 1 do
			local tile = part({
				Name = "IcicleTile",
				Size = Vector3.new(6, 1.5, 6),
				CFrame = loc(cur, col * 8, -0.75, 6 + row * 10),
				Color = C.Ice,
				Material = Enum.Material.Glass,
				Transparency = 0.1,
				Parent = parent,
			})
			CollectionService:AddTag(tile, Tags.FallingTile)
		end
	end
	advance(cur, rows * 10 + 2)
end

-- 갈림길: 왼쪽 나무다리(쉬운 길) / 오른쪽 굴뚝 징검다리 + 썰매 부스터(빠른 길)
local function segSplit(parent: Instance, cur: Cursor, length: number)
	part({ Name = "PlankBridge", Size = Vector3.new(8, 1, length), CFrame = loc(cur, -9, -0.5, length / 2), Color = C.Wood, Material = Enum.Material.WoodPlanks, Parent = parent })
	for f = 8, length - 8, 20 do
		lamp(parent, loc(cur, -13.5, 0, f).Position)
	end
	sign(parent, "쉬운 길", loc(cur, -9, 9, 1).Position, Vector3.new(8, 3, 0.5), facingBack(cur))
	sign(parent, "빠른 길", loc(cur, 9, 9, 1).Position, Vector3.new(8, 3, 0.5), facingBack(cur))
	local heights = { 0, 1.5, 3, 1.5, 0, 0 }
	local spacing = length / #heights
	for i, top in heights do
		local f = (i - 0.5) * spacing
		local base = (ORIGIN.Y + GROUND) - cur.cf.Position.Y
		local stack = chimneyAt(parent, loc(cur, 9, base, f), top - base - 0.6, 8)
		stack.Name = "ChimneyStep"
		if i == 2 or i == 4 then
			local boost = part({
				Name = "SledBooster",
				Size = Vector3.new(6, 0.3, 6),
				CFrame = loc(cur, 9, top + 0.15, f),
				Color = C.Gold,
				Material = Enum.Material.Neon,
				Parent = parent,
			})
			CollectionService:AddTag(boost, Tags.Booster)
		end
	end
	splitMode = true
	advance(cur, length)
	splitMode = false
end

-- 굴뚝 연기 점프대 → 12칸 높은 지붕
local function segJumpUp(parent: Instance, cur: Cursor): Part
	roofBlock(parent, cur, "JumpRoof", 0, 6, WIDTH, 12, 0, C.Plaster)
	local pad = part({
		Name = "SmokeJumpPad",
		Size = Vector3.new(WIDTH, 0.4, 4),
		CFrame = loc(cur, 0, 0.2, 9),
		Color = C.Snow,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	CollectionService:AddTag(pad, Tags.JumpPad)
	local smoke = Instance.new("Smoke")
	smoke.Color = C.Snow
	smoke.Opacity = 0.15
	smoke.RiseVelocity = 8
	smoke.Parent = pad
	advance(cur, 14)
	local high = roofBlock(parent, cur, "HighRoof", 0, 13, WIDTH, 26, 12, C.Brick)
	advance(cur, 26, 12)
	return high
end


-- 징검다리 지붕: 좌우로 엇갈린 지붕을 건너요. 가운데 줄은 늘 지붕 위라 아이도 OK
local function segZigzag(parent: Instance, cur: Cursor, count: number)
	for i = 1, count do
		local x = if i % 2 == 1 then -5 else 5
		roofBlock(parent, cur, "ZigzagRoof", x, (i - 0.5) * 14, 14, 10, 0, if i % 2 == 0 then C.Brick else C.Plaster)
	end
	advance(cur, count * 14)
end

-- 좁은 길: 폭 6 지붕 용마루(또는 나무다리). 모두 가운데 줄로 달려요
local function segNarrow(parent: Instance, cur: Cursor, length: number, wooden: boolean)
	sign(parent, "좁은 길!", loc(cur, 0, 9, 1).Position, Vector3.new(10, 3, 0.5), facingBack(cur))
	if wooden then
		part({ Name = "NarrowBridge", Size = Vector3.new(6, 1, length), CFrame = loc(cur, 0, -0.5, length / 2), Color = C.Wood, Material = Enum.Material.WoodPlanks, Parent = parent })
		for f = 6, length - 4, 12 do
			for _, side in { -1, 1 } do
				lamp(parent, loc(cur, side * 3.6, 0, f).Position)
			end
		end
	else
		roofBlock(parent, cur, "Ridge", 0, length / 2, 6, length, 0, C.Brick, false)
		sideHouses(parent, cur, length)
	end
	narrowMode = true
	advance(cur, length)
	narrowMode = false
end

-- 얼음 미끄럼 내리막: 쭉 미끄러져 내려가며 속도가 붙어요
local function segSlide(parent: Instance, cur: Cursor, length: number, drop: number)
	roofBlock(parent, cur, "SlideBase", 0, length / 2, WIDTH, length, -drop, C.Plaster)
	-- WedgePart 기본 방향은 뒤가 높아서 앞으로 갈수록 내려가요
	wedge({
		Name = "IceSlide",
		Size = Vector3.new(WIDTH, drop, length),
		CFrame = loc(cur, 0, -drop / 2, length / 2),
		Color = C.Ice,
		Material = Enum.Material.Ice,
		Parent = parent,
	})
	advance(cur, length, -drop)
end

-- 눈 트램펄린: 지붕 끝 쿠션을 밟으면 다음 지붕으로 튀어 올라요
local function segTrampolines(parent: Instance, cur: Cursor, count: number)
	local roof, gap = 10, 9
	for i = 1, count do
		local f0 = (i - 1) * (roof + gap)
		roofBlock(parent, cur, "TrampolineRoof", 0, f0 + roof / 2, WIDTH, roof, 0, if i % 2 == 0 then C.Brick else C.Plaster)
		local pad = part({
			Name = "SnowCushion",
			Size = Vector3.new(WIDTH, 0.6, 3),
			CFrame = loc(cur, 0, 0.3, f0 + roof - 1.5),
			Color = C.Snow,
			Material = Enum.Material.Neon,
			Parent = parent,
		})
		pad:SetAttribute("Power", 65)
		CollectionService:AddTag(pad, Tags.JumpPad)
	end
	-- 마지막 쿠션 뒤 틈을 지나 다음 구간으로
	advance(cur, count * (roof + gap))
end

-- 풍차 지붕: 회전 막대 두 개를 점프로 넘어요
local function segWindmill(parent: Instance, cur: Cursor, length: number)
	sideHouses(parent, cur, length)
	roofBlock(parent, cur, "WindmillRoof", 0, length / 2, WIDTH, length, 0, C.Brick)
	vane(parent, loc(cur, 0, 0, length / 3).Position, 1.6)
	vane(parent, loc(cur, 0, 0, length * 2 / 3).Position, -1.9)
	advance(cur, length)
end

-- 썰매 직선: 부스터가 줄줄이 깔린 신나는 직선
local function segBoostRun(parent: Instance, cur: Cursor, length: number)
	sideHouses(parent, cur, length)
	roofBlock(parent, cur, "BoostRoof", 0, length / 2, WIDTH, length, 0, C.Plaster)
	for f = 6, length - 4, 12 do
		for lane = -1, 1 do
			local boost = part({
				Name = "SledBooster",
				Size = Vector3.new(5, 0.3, 4),
				CFrame = loc(cur, lane * Config.LaneWidth, 0.15, f),
				Color = C.Gold,
				Material = Enum.Material.Neon,
				Parent = parent,
			})
			CollectionService:AddTag(boost, Tags.Booster)
		end
	end
	advance(cur, length)
end

local function segFinish(parent: Instance, cur: Cursor)
	roofBlock(parent, cur, "FinishRoof", 0, 12, WIDTH, 24, 0, C.Plaster).Color = C.Gold
	local finish = part({
		Name = "FinishLine",
		Size = Vector3.new(WIDTH, 12, 1),
		CFrame = loc(cur, 0, 6, 8),
		Color = C.Gold,
		Transparency = 0.85, -- 너무 밝으면 앞이 안 보여요
		CanCollide = false,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	CollectionService:AddTag(finish, Tags.Finish)
	for _, x in { -WIDTH / 2 - 1, WIDTH / 2 + 1 } do
		part({ Name = "GatePost", Size = Vector3.new(2, 14, 2), CFrame = loc(cur, x, 7, 8), Color = C.Pine, Material = Enum.Material.Grass, Parent = parent })
	end
	sign(parent, "FINISH", loc(cur, 0, 15, 8).Position, Vector3.new(WIDTH + 4, 4, 1), facingBack(cur))
	tree(parent, loc(cur, 0, 0, 19).Position, 0.8)
	advance(cur, 24)
end

local function buildCourse(root: Model)
	local course = Instance.new("Model")
	course.Name = "Track"
	course.Parent = root

	local cur: Cursor = { cf = CFrame.lookAt(ORIGIN, ORIGIN + Vector3.new(0, 0, 1)) }
	track(ORIGIN)
	table.insert(pathPoints, { pos = ORIGIN, split = false, narrow = false })

	local short = Config.ShortCourse
	local cpIndex = 0
	local function nextCheckpoint(p: BasePart)
		cpIndex += 1
		checkpoint(p, cpIndex)
	end

	-- 0. 시계탑 출발 (체크포인트 0)
	local start = roofBlock(course, cur, "StartRoof", 0, 0, 30, 30, 0, C.Brick)
	checkpoint(start, 0)
	start.Color = C.Gold
	sign(course, "START", loc(cur, 0, 9, -14).Position, Vector3.new(16, 5, 0.5), cur.cf.LookVector)
	part({ Name = "ClockTower", Size = Vector3.new(10, 30, 6), CFrame = loc(cur, 0, 15, -20), Color = C.Plaster, Material = Enum.Material.Plaster, Parent = course })
	part({ Name = "ClockFace", Size = Vector3.new(6, 6, 0.4), CFrame = loc(cur, 0, 22, -16.8), Color = C.Light, Material = Enum.Material.Neon, Parent = course })
	advance(cur, 15)

	if short then
		-- 짧은 코스 (어린이용, 코너 4곳)
		segChimneys(course, cur, 28)
		segCorner(course, cur, "Right")
		segRoofSteps(course, cur, 3, 3, 9)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		segCorner(course, cur, "Left", C.Plaster)
		segIcicles(course, cur, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Right", C.Plaster)
		segStairs(course, cur, 6, 1, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		nextCheckpoint(segJumpUp(course, cur))
		segCorner(course, cur, "Left", C.Brick)
		segFinish(course, cur)
	else
		-- 긴 코스 (16구간, 코너 18곳, 완주 약 2분 20초~2분 40초)
		-- 1구간: 굴뚝 피하기
		segChimneys(course, cur, 44)
		segCorner(course, cur, "Right")
		-- 2구간: 지붕 계단 오르기 → 박공지붕
		segRoofSteps(course, cur, 5, 3, 9)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		advance(cur, 6)
		segGable(course, cur, 40, 8)
		segFlat(course, cur, "AfterGable", 8, C.Plaster)
		segCorner(course, cur, "Left", C.Plaster)
		-- 3구간: 고드름 발판 → 징검다리 지붕
		segIcicles(course, cur, 6)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segZigzag(course, cur, 7)
		segFlat(course, cur, "AfterZigzag", 10, C.Plaster)
		segCorner(course, cur, "Right", C.Brick)
		-- 4구간: 좁은 용마루 → 얼음 미끄럼 → 갈림길
		segNarrow(course, cur, 44, false)
		segSlide(course, cur, 32, 8)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Brick))
		segSplit(course, cur, 90)
		segCorner(course, cur, "Left", C.Plaster)
		-- 5구간: 눈 트램펄린 → 풍차 지붕
		segTrampolines(course, cur, 4)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		segWindmill(course, cur, 48)
		segCorner(course, cur, "Right", C.Brick)
		-- 6구간: 나무 계단 오르기 → 내리막 지붕 계단 → 골목 위 나무다리
		segStairs(course, cur, 10, 1, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segRoofSteps(course, cur, 4, -2, 8)
		segFlat(course, cur, "BeforeBridge", 8, C.Plaster)
		segNarrow(course, cur, 36, true)
		segCorner(course, cur, "Left", C.Plaster)
		-- 7구간: 굴뚝 피하기 2 → 징검다리 지붕
		segChimneys(course, cur, 36)
		segZigzag(course, cur, 5)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Right", C.Plaster)
		-- 8구간: 얼음 미끄럼 → 고드름 발판
		segSlide(course, cur, 28, 6)
		segIcicles(course, cur, 4)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		segCorner(course, cur, "Left", C.Brick)
		-- 9구간: 지붕 계단 → 연기 점프대로 마을에서 제일 높은 지붕
		segRoofSteps(course, cur, 3, 3, 9)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Brick))
		nextCheckpoint(segJumpUp(course, cur))
		segCorner(course, cur, "Right", C.Plaster)
		-- 10구간: 높은 지붕의 굴뚝 숲 → 눈 트램펄린
		segChimneys(course, cur, 40)
		segTrampolines(course, cur, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Left", C.Plaster)
		-- 11구간: 긴 얼음 미끄럼 → 두 번째 갈림길
		segSlide(course, cur, 36, 8)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		segSplit(course, cur, 80)
		segCorner(course, cur, "Right", C.Brick)
		-- 12구간: 나무 계단 → 풍차 지붕 2
		segStairs(course, cur, 8, 1, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segWindmill(course, cur, 40)
		segCorner(course, cur, "Left", C.Plaster)
		-- 13구간: 좁은 용마루 2 → 고드름 발판
		segNarrow(course, cur, 40, false)
		segIcicles(course, cur, 5)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		segCorner(course, cur, "Right", C.Brick)
		-- 14구간: 징검다리 지붕 → 내리막 지붕 계단
		segZigzag(course, cur, 6)
		segFlat(course, cur, "AfterZigzag2", 8, C.Brick)
		segRoofSteps(course, cur, 4, -2, 8)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Left", C.Plaster)
		-- 15구간: 큰 박공지붕 넘기
		segFlat(course, cur, "BeforeGable2", 8, C.Brick)
		advance(cur, 6)
		segGable(course, cur, 36, 6)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		segCorner(course, cur, "Right", C.Brick)
		-- 16구간: 썰매 직선 → 결승
		segBoostRun(course, cur, 60)
		segCorner(course, cur, "Left", C.Brick)
		segFinish(course, cur)
	end

	-- 아래 눈 쌓인 골목: 떨어지면 마지막 체크포인트로 돌아가요 (주변 마을까지 넓게 깔아요)
	local pad = 220
	local sizeX = bounds.maxX - bounds.minX + pad * 2
	local sizeZ = bounds.maxZ - bounds.minZ + pad * 2
	local center = Vector3.new((bounds.minX + bounds.maxX) / 2, ORIGIN.Y + GROUND, (bounds.minZ + bounds.maxZ) / 2)
	part({ Name = "AlleyGround", Size = Vector3.new(sizeX, 2, sizeZ), Position = center - Vector3.new(0, 1, 0), Color = C.Snow, Parent = course })
	local fallZone = part({
		Name = "FallZone",
		Size = Vector3.new(sizeX, 2, sizeZ),
		Position = center + Vector3.new(0, 2, 0),
		Transparency = 1,
		CanCollide = false,
		Parent = course,
	})
	CollectionService:AddTag(fallZone, Tags.FallZone)
	tree(course, center + Vector3.new(-20, 0, 10), 1.6)
end

-------------------------------------------------------------------------
-- 코스 주변 풍경: 스쳐 지나가는 가까운 소품 + 중간 거리 마을 + 먼 산
-- 모두 부딪히지 않는 장식이에요(CanCollide/CanTouch/CanQuery 끔). 폰에서도 돌게 단순한 모양만 써요.
-------------------------------------------------------------------------
local function deco(p: BasePart, far: boolean?)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if far then
		p.CastShadow = false
	end
end

local function dpart(props: PartProps, far: boolean?): Part
	local p = part(props)
	deco(p, far)
	return p
end

local function dwedge(props: PartProps, far: boolean?): WedgePart
	local p = wedge(props)
	deco(p, far)
	return p
end

-- 평면(x, z)에서 코스 가운데 선까지 거리와 그 지점의 높이
local function pathDistance(x: number, z: number): (number, number)
	local best, bestY = math.huge, ORIGIN.Y
	for i = 1, #pathPoints - 1 do
		local a, b = pathPoints[i].pos, pathPoints[i + 1].pos
		local vx, vz = b.X - a.X, b.Z - a.Z
		local len2 = vx * vx + vz * vz
		local t = 0
		if len2 > 1e-6 then
			t = math.clamp(((x - a.X) * vx + (z - a.Z) * vz) / len2, 0, 1)
		end
		local qx, qz = a.X + vx * t, a.Z + vz * t
		local d = math.sqrt((x - qx) ^ 2 + (z - qz) ^ 2)
		if d < best then
			best, bestY = d, a.Y + (b.Y - a.Y) * t
		end
	end
	return best, bestY
end

-- 박공지붕 (두 쐐기를 맞대요). cf = 지붕 밑면 가운데, 용마루는 X 방향
local function gableRoof(parent: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3, far: boolean?)
	dwedge({ Name = "RoofA", Size = Vector3.new(w, h, d / 2), CFrame = cf * CFrame.new(0, h / 2, d / 4) * CFrame.Angles(0, math.rad(180), 0), Color = color, Material = Enum.Material.Snow, Parent = parent }, far)
	dwedge({ Name = "RoofB", Size = Vector3.new(w, h, d / 2), CFrame = cf * CFrame.new(0, h / 2, -d / 4), Color = color, Material = Enum.Material.Snow, Parent = parent }, far)
end

local GROUND_Y = ORIGIN.Y + GROUND
local rng = Random.new(20261209) -- 늘 같은 마을이 나오게 고정

-- 가까운 소품 ---------------------------------------------------------
local function nearLamp(parent: Instance, base: Vector3, topY: number, withLight: boolean)
	local h = topY - GROUND_Y
	dpart({ Name = "StreetLampPost", Size = Vector3.new(0.8, h, 0.8), Position = Vector3.new(base.X, GROUND_Y + h / 2, base.Z), Color = Color3.fromRGB(40, 40, 46), Material = Enum.Material.Metal, Parent = parent })
	local bulb = dpart({ Name = "StreetLampLight", Size = Vector3.new(1.8, 1.8, 1.8), Position = Vector3.new(base.X, topY + 0.9, base.Z), Color = C.Light, Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, Parent = parent })
	if withLight then
		local light = Instance.new("PointLight")
		light.Color = C.Light
		light.Range = 16
		light.Brightness = 1.4
		light.Parent = bulb
	end
end

local function nearTree(parent: Instance, base: Vector3, roofY: number)
	local trunkTop = roofY - 1
	local h = trunkTop - GROUND_Y
	dpart({ Name = "PineTrunk", Size = Vector3.new(1.4, h, 1.4), Position = Vector3.new(base.X, GROUND_Y + h / 2, base.Z), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	for i = 0, 3 do
		local r = 5.2 - i * 1.15
		dpart({
			Name = "PineLayer",
			Size = Vector3.new(2.6, r, r),
			CFrame = CFrame.new(base.X, trunkTop + 1 + i * 2.6, base.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Color = if i % 2 == 0 then C.Pine else Color3.fromRGB(30, 82, 52),
			Material = Enum.Material.Grass,
			Shape = Enum.PartType.Cylinder,
			Parent = parent,
		})
	end
	dpart({ Name = "PineSnowTop", Size = Vector3.new(1.4, 1.4, 1.4), Position = Vector3.new(base.X, trunkTop + 11.6, base.Z), Color = C.Snow, Shape = Enum.PartType.Ball, Parent = parent })
end

local FLAG_COLORS = { Color3.fromRGB(214, 60, 60), Color3.fromRGB(60, 150, 90), C.Gold, Color3.fromRGB(240, 240, 250) }
local function nearGate(parent: Instance, cf: CFrame, roofY: number)
	-- 코스를 가로지르는 깃발 줄 (카메라보다 높이 지나가요: 카메라는 지붕 위 약 11칸)
	local topY = roofY + 19
	for _, side in { -1, 1 } do
		local p = (cf * CFrame.new(side * 13.8, 0, 0)).Position
		local h = topY - GROUND_Y
		dpart({ Name = "BuntingPole", Size = Vector3.new(0.7, h, 0.7), Position = Vector3.new(p.X, GROUND_Y + h / 2, p.Z), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	end
	local mid = cf.Position
	local flat = CFrame.new(mid.X, topY - 0.6, mid.Z) * cf.Rotation
	dpart({ Name = "BuntingRope", Size = Vector3.new(27.6, 0.2, 0.2), CFrame = flat, Color = Color3.fromRGB(70, 60, 55), Material = Enum.Material.Fabric, Parent = parent })
	for k = -3, 3 do
		dwedge({
			Name = "BuntingFlag",
			Size = Vector3.new(0.15, 2, 1.6),
			CFrame = flat * CFrame.new(k * 3.6, -1.1, 0) * CFrame.Angles(math.rad(180), math.rad(90), 0),
			Color = FLAG_COLORS[(k + 4) % #FLAG_COLORS + 1],
			Material = Enum.Material.Fabric,
			Parent = parent,
		})
	end
end

local function nearWreathPost(parent: Instance, base: Vector3, roofY: number, facing: Vector3)
	local topY = roofY + 7
	local h = topY - GROUND_Y
	dpart({ Name = "WreathPost", Size = Vector3.new(0.8, h, 0.8), Position = Vector3.new(base.X, GROUND_Y + h / 2, base.Z), Color = Color3.fromRGB(235, 235, 240), Material = Enum.Material.SmoothPlastic, Parent = parent })
	local at = Vector3.new(base.X, topY - 1.5, base.Z)
	dpart({ Name = "Wreath", Size = Vector3.new(0.6, 3.4, 3.4), CFrame = CFrame.lookAt(at, at + facing) * CFrame.Angles(0, math.rad(90), 0), Color = C.Pine, Material = Enum.Material.Grass, Shape = Enum.PartType.Cylinder, Parent = parent })
	dpart({ Name = "WreathBow", Size = Vector3.new(1.1, 1.1, 1.1), Position = at + Vector3.new(0, 1.5, 0) + facing * 0.4, Color = Color3.fromRGB(214, 50, 50), Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Ball, Parent = parent })
end

local function buildNearProps(parent: Instance)
	-- 꺾이는 점 (코너) 목록
	local turns: { Vector3 } = {}
	for i = 2, #pathPoints - 1 do
		local a, b, c = pathPoints[i - 1].pos, pathPoints[i].pos, pathPoints[i + 1].pos
		local u = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local v = Vector3.new(c.X - b.X, 0, c.Z - b.Z)
		if u.Magnitude > 0.1 and v.Magnitude > 0.1 and u.Unit:Dot(v.Unit) < 0.9 then
			table.insert(turns, b)
		end
	end
	local function nearTurn(p: Vector3): boolean
		for _, t in turns do
			if (Vector3.new(p.X - t.X, 0, p.Z - t.Z)).Magnitude < 16 then
				return true
			end
		end
		return false
	end

	local SPACING = 15
	local carry = SPACING * 0.5
	local k = 0
	for i = 1, #pathPoints - 1 do
		local a, b = pathPoints[i].pos, pathPoints[i + 1].pos
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local len = flat.Magnitude
		if len > 0.1 then
			local dir = flat.Unit
			local right = Vector3.new(-dir.Z, 0, dir.X)
			local s = carry
			while s < len do
				local t = s / len
				local center = Vector3.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
				local roofY = center.Y - 3 -- 경로 표시점은 지붕 위 3칸
				if not nearTurn(center) then
					k += 1
					local side = if k % 2 == 0 then 1 else -1
					local kind = k % 4
					local lateral = if kind == 1 then 15.2 else 13.8
					local base = center + right * side * lateral
					local clearance = pathDistance(base.X, base.Z)
					if kind == 2 then
						local gateCF = CFrame.lookAt(center, center + dir)
						local l = pathDistance((center + right * 13.8).X, (center + right * 13.8).Z)
						local r = pathDistance((center - right * 13.8).X, (center - right * 13.8).Z)
						-- 계단처럼 높이가 바뀌는 곳은 지붕 높이를 정확히 모르니 깃발 줄을 걸지 않아요
						if l > 12.5 and r > 12.5 and math.abs(b.Y - a.Y) < 0.5 then
							nearGate(parent, gateCF, roofY)
						end
					elseif clearance > lateral - 1.5 then
						if kind == 0 then
							nearLamp(parent, base, roofY + 9, k % 3 == 0)
						elseif kind == 1 then
							nearTree(parent, base, roofY)
						else
							nearWreathPost(parent, base, roofY, -right * side)
						end
					end
				end
				s += SPACING
			end
			carry = s - len
		end
	end
end

-- 중간 거리 마을 -------------------------------------------------------
local HOUSE_WALLS = { C.Plaster, C.Brick, Color3.fromRGB(196, 170, 140), Color3.fromRGB(170, 120, 96), Color3.fromRGB(214, 200, 176) }
local ROOF_COLORS = { C.Snow, Color3.fromRGB(230, 236, 244) }

local function villageHouse(parent: Instance, x: number, z: number, maxTop: number, far: boolean)
	local w = rng:NextNumber(14, 24)
	local d = rng:NextNumber(14, 22)
	local top = math.min(maxTop, GROUND_Y + rng:NextNumber(18, 46))
	local h = math.max(10, top - GROUND_Y)
	local yaw = if rng:NextNumber() < 0.5 then 0 else math.rad(90)
	local base = CFrame.new(x, GROUND_Y, z) * CFrame.Angles(0, yaw, 0)
	local wall = HOUSE_WALLS[rng:NextInteger(1, #HOUSE_WALLS)]
	dpart({ Name = "VillageHouse", Size = Vector3.new(w, h, d), CFrame = base * CFrame.new(0, h / 2, 0), Color = wall, Material = Enum.Material.Plaster, Parent = parent }, far)
	gableRoof(parent, base * CFrame.new(0, h, 0), w + 1, d + 1.5, math.min(10, d * 0.45), ROOF_COLORS[rng:NextInteger(1, #ROOF_COLORS)], far)
	if not far then
		-- 불 켜진 창문 줄
		dpart({ Name = "VillageWindows", Size = Vector3.new(w * 0.7, 2.2, 0.3), CFrame = base * CFrame.new(0, h * 0.62, -d / 2 - 0.1), Color = C.Light, Material = Enum.Material.Neon, Parent = parent })
		dpart({ Name = "VillageWindows", Size = Vector3.new(w * 0.7, 2.2, 0.3), CFrame = base * CFrame.new(0, h * 0.62, d / 2 + 0.1), Color = C.Light, Material = Enum.Material.Neon, Parent = parent })
		if rng:NextNumber() < 0.6 then
			dpart({ Name = "VillageChimney", Size = Vector3.new(2.4, 6, 2.4), CFrame = base * CFrame.new(w * 0.25, h + 5, d * 0.15), Color = C.Brick, Material = Enum.Material.Brick, Parent = parent })
		end
	end
end

local function pineCluster(parent: Instance, x: number, z: number)
	for _ = 1, rng:NextInteger(1, 2) do
		local px, pz = x + rng:NextNumber(-8, 8), z + rng:NextNumber(-8, 8)
		local s = rng:NextNumber(1.6, 2.6)
		dpart({ Name = "FarPineTrunk", Size = Vector3.new(1.5 * s, 3 * s, 1.5 * s), Position = Vector3.new(px, GROUND_Y + 1.5 * s, pz), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent }, true)
		for i = 0, 1 do
			local r = (10 - i * 4) * s
			dpart({ Name = "FarPineLayer", Size = Vector3.new(4 * s, r, r), CFrame = CFrame.new(px, GROUND_Y + (4.5 + i * 4) * s, pz) * CFrame.Angles(0, 0, math.rad(90)), Color = C.Pine, Material = Enum.Material.Grass, Shape = Enum.PartType.Cylinder, Parent = parent }, true)
		end
	end
end

local function church(parent: Instance, x: number, z: number, faceYaw: number)
	local base = CFrame.new(x, GROUND_Y, z) * CFrame.Angles(0, faceYaw, 0)
	dpart({ Name = "ChurchHall", Size = Vector3.new(22, 34, 40), CFrame = base * CFrame.new(0, 17, 0), Color = Color3.fromRGB(226, 214, 192), Material = Enum.Material.Plaster, Parent = parent })
	gableRoof(parent, base * CFrame.new(0, 34, 0) * CFrame.Angles(0, math.rad(90), 0), 42, 24, 12, C.Snow)
	dpart({ Name = "ChurchTower", Size = Vector3.new(12, 62, 12), CFrame = base * CFrame.new(0, 31, -24), Color = Color3.fromRGB(226, 214, 192), Material = Enum.Material.Plaster, Parent = parent })
	dpart({ Name = "ChurchClock", Size = Vector3.new(7, 7, 0.4), CFrame = base * CFrame.new(0, 52, -30.2), Color = C.Light, Material = Enum.Material.Neon, Parent = parent })
	-- 뾰족한 첨탑 (쐐기 4개)
	for q = 0, 3 do
		dwedge({ Name = "ChurchSpire", Size = Vector3.new(12, 26, 6), CFrame = base * CFrame.new(0, 62 + 13, -24) * CFrame.Angles(0, math.rad(90 * q), 0) * CFrame.new(0, 0, 3) * CFrame.Angles(0, math.rad(180), 0), Color = Color3.fromRGB(70, 96, 110), Material = Enum.Material.Slate, Parent = parent })
	end
	dpart({ Name = "ChurchCross", Size = Vector3.new(0.8, 6, 0.8), CFrame = base * CFrame.new(0, 91, -24), Color = C.Gold, Material = Enum.Material.Metal, Parent = parent })
	dpart({ Name = "ChurchCross", Size = Vector3.new(3.6, 0.8, 0.8), CFrame = base * CFrame.new(0, 92, -24), Color = C.Gold, Material = Enum.Material.Metal, Parent = parent })
end

local STALL_COLORS = { Color3.fromRGB(214, 60, 60), Color3.fromRGB(60, 140, 90), Color3.fromRGB(60, 100, 170) }
local function marketStall(parent: Instance, cf: CFrame, i: number)
	dpart({ Name = "StallCounter", Size = Vector3.new(10, 4, 6), CFrame = cf * CFrame.new(0, 2, 0), Color = C.Wood, Material = Enum.Material.WoodPlanks, Parent = parent })
	for _, sx in { -4.6, 4.6 } do
		dpart({ Name = "StallPost", Size = Vector3.new(0.6, 9, 0.6), CFrame = cf * CFrame.new(sx, 4.5, 2.6), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	end
	gableRoof(parent, cf * CFrame.new(0, 9, 0), 11, 8, 3, STALL_COLORS[(i % #STALL_COLORS) + 1])
	dpart({ Name = "StallLights", Size = Vector3.new(10, 0.4, 0.4), CFrame = cf * CFrame.new(0, 8.6, 3.2), Color = C.Light, Material = Enum.Material.Neon, Parent = parent })
end

local function bigTree(parent: Instance, pos: Vector3)
	dpart({ Name = "XmasTrunk", Size = Vector3.new(4, 8, 4), Position = pos + Vector3.new(0, 4, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	for i = 0, 4 do
		local r = 30 - i * 5.6
		dpart({ Name = "XmasLayer", Size = Vector3.new(7, r, r), CFrame = CFrame.new(pos + Vector3.new(0, 10 + i * 7, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C.Pine, Material = Enum.Material.Grass, Shape = Enum.PartType.Cylinder, Parent = parent })
		for j = 0, 3 do
			local ang = math.rad(j * 90 + i * 37)
			dpart({ Name = "XmasBall", Size = Vector3.new(2, 2, 2), Position = pos + Vector3.new(math.cos(ang) * r * 0.48, 9 + i * 7, math.sin(ang) * r * 0.48), Color = FLAG_COLORS[(i + j) % #FLAG_COLORS + 1], Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, Parent = parent })
		end
	end
	local star = dpart({ Name = "XmasStar", Size = Vector3.new(4, 4, 4), Position = pos + Vector3.new(0, 47, 0), Color = C.Gold, Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, Parent = parent })
	local light = Instance.new("PointLight")
	light.Color = C.Gold
	light.Range = 30
	light.Parent = star
end

-- 먼 눈 덮인 산 ----------------------------------------------------------
local function mountain(parent: Instance, cf: CFrame, w: number, h: number, d: number)
	gableRoof(parent, cf, w, d, h, Color3.fromRGB(120, 134, 160), true)
	-- 위쪽 눈
	gableRoof(parent, cf * CFrame.new(0, h * 0.55 + 0.5, 0), w * 0.98, d * 0.45 + 2, h * 0.45 + 0.5, C.Snow, true)
end

local function buildScenery(root: Model, minX: number, maxX: number, minZ: number, maxZ: number)
	local scenery = Instance.new("Model")
	scenery.Name = "Scenery"
	scenery.Parent = root

	local near = Instance.new("Model")
	near.Name = "NearProps"
	near.Parent = scenery
	buildNearProps(near)

	local village = Instance.new("Model")
	village.Name = "Village"
	village.Parent = scenery

	-- 특별한 건물: 출발 근처 큰 트리, 중간쯤 교회, 긴 직선 옆 시장
	local function findSpot(fromIndex: number, wantDist: number): Vector3?
		for i = fromIndex, #pathPoints - 1 do
			local a, b = pathPoints[i].pos, pathPoints[i + 1].pos
			local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			if flat.Magnitude > 30 then
				local mid = (a + b) / 2
				local right = Vector3.new(-flat.Unit.Z, 0, flat.Unit.X)
				for _, side in { 1, -1 } do
					local p = mid + right * side * wantDist
					local d = pathDistance(p.X, p.Z)
					if d > wantDist - 4 and math.abs(p.X) > 90 then
						return p
					end
				end
			end
		end
		return nil
	end
	local used: { Vector3 } = {}
	local treeSpot = findSpot(2, 46)
	if treeSpot then
		bigTree(village, Vector3.new(treeSpot.X, GROUND_Y, treeSpot.Z))
		table.insert(used, treeSpot)
	end
	local churchSpot = findSpot(math.floor(#pathPoints * 0.45), 72)
	if churchSpot then
		church(village, churchSpot.X, churchSpot.Z, rng:NextNumber(0, math.pi * 2))
		table.insert(used, churchSpot)
	end
	local marketSpot = findSpot(math.floor(#pathPoints * 0.7), 34)
	if marketSpot then
		for i = 0, 3 do
			marketStall(village, CFrame.new(marketSpot.X + (i - 1.5) * 13, GROUND_Y, marketSpot.Z) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0), i)
		end
		table.insert(used, marketSpot)
	end

	-- 집과 숲: 격자에 흩어 놓되 코스와 로비는 피해요
	local STEP = 44
	local margin = 190
	local x = minX - margin
	while x <= maxX + margin do
		local z = minZ - margin
		while z <= maxZ + margin do
			local px, pz = x + rng:NextNumber(-12, 12), z + rng:NextNumber(-12, 12)
			local inLobby = math.abs(px) < 75 and math.abs(pz) < 75
			local tooCloseToSpecial = false
			for _, u in used do
				if (Vector3.new(px - u.X, 0, pz - u.Z)).Magnitude < 40 then
					tooCloseToSpecial = true
				end
			end
			if not inLobby and not tooCloseToSpecial then
				local d, y = pathDistance(px, pz)
				local roll = rng:NextNumber()
				if d >= 34 and d < 100 then
					if roll < 0.65 then
						-- 가까운 집은 지붕이 코스보다 낮게(코스가 잘 보이게)
						villageHouse(village, px, pz, y - 8 - (100 - d) * 0.08, false)
					elseif roll < 0.8 then
						pineCluster(village, px, pz)
					end
				elseif d >= 100 then
					if roll < 0.16 then
						villageHouse(village, px, pz, y + 30, true)
					elseif roll < 0.28 then
						pineCluster(village, px, pz)
					end
				end
			end
			z += STEP
		end
		x += STEP
	end

	-- 먼 산: 마을을 빙 둘러요
	local far = Instance.new("Model")
	far.Name = "Mountains"
	far.Parent = scenery
	local cx, cz = (minX + maxX) / 2, (minZ + maxZ) / 2
	local radius = math.max(maxX - minX, maxZ - minZ) / 2 + margin + 260
	local count = 14
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local r = radius + rng:NextNumber(-40, 80)
		local pos = Vector3.new(cx + math.cos(ang) * r, GROUND_Y, cz + math.sin(ang) * r)
		local face = CFrame.lookAt(pos, Vector3.new(cx, GROUND_Y, cz))
		local h = rng:NextNumber(160, 280)
		mountain(far, face * CFrame.Angles(0, math.rad(90), 0), rng:NextNumber(260, 420), h, rng:NextNumber(220, 320))
	end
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

-- 경로 표시점(투명 부품)을 Course 안에 남겨요. Studio에서 맵을 고치면 이 점들도 같이 옮기면 돼요.
local function addPathMarkers(root: Model)
	local folder = Instance.new("Folder")
	folder.Name = "RacePath"
	for i, p in pathPoints do
		local m = part({
			Name = string.format("P%03d", i),
			Size = Vector3.new(1, 1, 1),
			Position = p.pos + Vector3.new(0, 3, 0),
			Color = C.Accent,
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			Parent = folder,
		})
		m.CanQuery = false
		m.CanTouch = false
		m.CastShadow = false
		m:SetAttribute("Split", p.split)
		m:SetAttribute("Narrow", p.narrow)
	end
	folder.Parent = root
end

-- Course.RacePath 표시점을 읽어 클라이언트용 ReplicatedStorage.RacePath로 올려요
local function publishPath()
	local course = workspace:FindFirstChild("Course")
	local markers = course and course:FindFirstChild("RacePath")
	if not markers then
		return
	end
	local list = {}
	for _, m in markers:GetChildren() do
		if m:IsA("BasePart") then
			table.insert(list, m)
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	local folder = Instance.new("Folder")
	folder.Name = "RacePath"
	folder:SetAttribute("Count", #list)
	for i, m in list do
		folder:SetAttribute("P" .. i, m.Position)
		folder:SetAttribute("S" .. i, m:GetAttribute("Split") == true)
		folder:SetAttribute("N" .. i, m:GetAttribute("Narrow") == true)
	end
	folder.Parent = ReplicatedStorage
end

-- 맵 만들기. 게임 파일에 이미 Course가 들어 있으면(미리 구운 맵, 또는 Studio에서 고친 맵) 그대로 써요.
function CourseBuilder.Build()
	setupLighting()
	if not workspace:FindFirstChild("Course") then
		workspace:SetAttribute("CourseBuiltByScript", true)
		local root = CourseBuilder.Create()
		root.Parent = workspace
	end
	publishPath()
end

-- Course 모델을 새로 만들어 돌려줘요 (부모는 정하지 않음). 맵 굽기 도구도 이걸 써요.
function CourseBuilder.Create(): Model
	local root = Instance.new("Model")
	root.Name = "Course"
	buildLobby(root)
	buildCourse(root)
	buildScenery(root, bounds.minX, bounds.maxX, bounds.minZ, bounds.maxZ)
	addPathMarkers(root)
	return root
end

return CourseBuilder
