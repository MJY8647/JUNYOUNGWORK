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
	sign(lobby, Config.GameName .. "\n모두 '준비 완료'를 누르면 출발해요!", Vector3.new(0, 14, -41.5), Vector3.new(32, 8, 0.5), Vector3.new(0, 0, 1))
	-- 루돌프 안내판 (오른쪽 벽)
	sign(lobby, "🦌 루돌프 하늘길\n① 10구간 오른쪽 줄 '방울'을 먹고\n② 12구간 빨간 발판에 올라타면\n③ 하늘 지름길! 중간에 썰매도 있어요", Vector3.new(41.5, 10, 0), Vector3.new(26, 12, 0.5), Vector3.new(-1, 0, 0))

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
type PathPoint = { pos: Vector3, split: boolean, narrow: boolean, section: number }
local pathPoints: { PathPoint } = {}
local currentSection = 0
-- 루돌프 하늘길: 썰매 발판(출발)과 착지 지점
local skyTakeoff: CFrame? = nil -- 썰매 정류장 (11구간)
local skyLanding: CFrame? = nil
local splitMode = false -- 갈림길: 가운데 줄은 쉬운 길로
local narrowMode = false -- 좁은 길: 모두 가운데 줄로

local function advance(cur: Cursor, f: number, up: number?)
	cur.cf = loc(cur, 0, up or 0, f)
	track(cur.cf.Position)
	table.insert(pathPoints, { pos = cur.cf.Position, split = splitMode, narrow = narrowMode, section = currentSection })
end

local function facingBack(cur: Cursor): Vector3
	return -cur.cf.LookVector
end

-- 구간마다 다른 동네 느낌: 벽 색 두 가지 + 가게 차양 색 + 길가 소품 종류
type Theme = { a: Color3, b: Color3, awning: Color3, roof: Color3, stone: Enum.Material, props: { string } }
-- 크리스마스 마을: 크림·흰 돌벽 + 빨간 기와 + 초록 덧창. 동네마다 벽 톤·기와 색·소품만 살짝 달라요
local THEMES: { Theme } = {
	{ a = Color3.fromRGB(240, 232, 214), b = Color3.fromRGB(226, 212, 186), awning = Color3.fromRGB(196, 40, 44), roof = Color3.fromRGB(186, 52, 42), stone = Enum.Material.Limestone, props = { "lamp", "gate" } },
	{ a = Color3.fromRGB(248, 246, 240), b = Color3.fromRGB(232, 222, 204), awning = Color3.fromRGB(34, 120, 70), roof = Color3.fromRGB(204, 82, 52), stone = Enum.Material.Plaster, props = { "tree", "laundry", "wreath" } },
	{ a = Color3.fromRGB(230, 214, 188), b = Color3.fromRGB(244, 236, 220), awning = Color3.fromRGB(196, 40, 44), roof = Color3.fromRGB(160, 40, 36), stone = Enum.Material.Cobblestone, props = { "lamp", "laundry", "tree" } },
	{ a = Color3.fromRGB(244, 240, 230), b = Color3.fromRGB(220, 206, 182), awning = Color3.fromRGB(34, 120, 70), roof = Color3.fromRGB(196, 66, 46), stone = Enum.Material.Limestone, props = { "gate", "wreath" } },
	{ a = Color3.fromRGB(236, 224, 200), b = Color3.fromRGB(250, 248, 242), awning = Color3.fromRGB(196, 40, 44), roof = Color3.fromRGB(176, 46, 40), stone = Enum.Material.Plaster, props = { "lamp", "gate", "tree" } },
}
local SHUTTER = Color3.fromRGB(30, 110, 64) -- 초록 덧창
local XMAS_RED = Color3.fromRGB(200, 36, 40)
local theme: Theme = THEMES[1]
local function setSection(n: number)
	currentSection = n
	theme = THEMES[(n - 1) % #THEMES + 1]
end

-- 집 한 채(지붕 윗면 = 커서 높이 + y), 커서 기준 위치/크기
local function roofBlock(parent: Instance, cur: Cursor, name: string, x: number, f: number, w: number, d: number, y: number, wallColor: Color3?, windows: boolean?): Part
	local wallHeight = (cur.cf.Position.Y + y - 1) - (ORIGIN.Y + GROUND)
	local wallCF = loc(cur, x, y - 1 - wallHeight / 2, f)
	-- 구간 테마 색으로 바꿔요 (같은 모양이어도 동네마다 다르게 보여요)
	local color = wallColor or C.Plaster
	if color == C.Brick then
		color = theme.a
	elseif color == C.Plaster then
		color = theme.b
	end
	part({
		Name = name .. "Wall",
		Size = Vector3.new(w - 2, wallHeight, d - 2),
		CFrame = wallCF,
		Color = color,
		Material = theme.stone,
		Parent = parent,
	})
	if d >= 8 and wallHeight > 6 then
		-- 지붕 바로 아래 빨간 띠 (처마 장식)
		local band = part({
			Name = "Cornice",
			Size = Vector3.new(w - 1.4, 1.2, d - 1.4),
			CFrame = loc(cur, x, y - 2.6, f),
			Color = XMAS_RED,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = parent,
		})
		band.CastShadow = false
		-- 양옆 빨간 기와 처마 (지붕 밖으로 비스듬히 내려가요. 밟는 곳이 아니라서 부딪히지 않아요)
		for _, side in { -1, 1 } do
			local eave = wedge({
				Name = "RoofEave",
				Size = Vector3.new(d, 2.2, 3),
				CFrame = loc(cur, x + side * (w / 2 + 1.3), y - 2.1, f) * CFrame.Angles(0, math.rad(-side * 90), 0),
				Color = theme.roof,
				Material = Enum.Material.Slate,
				CanCollide = false,
				Parent = parent,
			})
			eave.CanQuery = false
		end
	end
	if windows ~= false and d >= 10 then
		local count = math.max(1, math.floor(d / 16))
		local floors = math.clamp(math.floor((wallHeight - 10) / 8), 1, 3)
		for _, side in { -1, 1 } do
			for i = 1, count do
				local wf = f - d / 2 + i * (d / (count + 1))
				for floorY = 1, floors do
					local win: Part = part({
						Name = "Window",
						Size = Vector3.new(0.4, 3, 2.4),
						CFrame = loc(cur, x + side * (w / 2 - 0.9), y - 1 - floorY * 8, wf),
						Color = C.Light,
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = parent,
					})
					win.CastShadow = false
					-- 초록 덧창 (창문 뒤 조금 큰 초록 판)
					if floorY == 1 then
						local sh = part({
							Name = "Shutter",
							Size = Vector3.new(0.3, 3.6, 4.6),
							CFrame = loc(cur, x + side * (w / 2 - 1.05), y - 1 - floorY * 8, wf),
							Color = SHUTTER,
							Material = Enum.Material.Wood,
							CanCollide = false,
							Parent = parent,
						})
						sh.CastShadow = false
					end
					-- 맨 위층 첫 창문엔 집주인이 살아요 (지붕 위로 지나가면 창문을 열고 한마디 해요)
					if floorY == 1 and i == 1 and wallHeight > 14 then
						win:SetAttribute("Side", side)
						CollectionService:AddTag(win, "ResidentWindow")
					end
				end
			end
			-- 1층 가게: 문 + 차양 (아래 길에서 보는 맛)
			if wallHeight > 16 and d >= 14 then
				local groundY = y - 1 - wallHeight
				local door = part({
					Name = "ShopDoor",
					Size = Vector3.new(0.4, 6, 4),
					CFrame = loc(cur, x + side * (w / 2 - 0.9), groundY + 3, f),
					Color = SHUTTER,
					Material = Enum.Material.Wood,
					CanCollide = false,
					Parent = parent,
				})
				door.CastShadow = false
				local aw = wedge({
					Name = "ShopAwning",
					Size = Vector3.new(math.min(d - 4, 16), 1.6, 3.2),
					CFrame = loc(cur, x + side * (w / 2 + 0.6), groundY + 8, f) * CFrame.Angles(0, math.rad(side * -90), 0),
					Color = theme.awning,
					Material = Enum.Material.Fabric,
					CanCollide = false,
					Parent = parent,
				})
				aw.CastShadow = false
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

local chimneyCount = 0
local function chimneyAt(parent: Instance, cf: CFrame, height: number, size: number?): Part
	local s = size or 3
	chimneyCount += 1
	local c = part({
		Name = "Chimney",
		Size = Vector3.new(s, height, s),
		CFrame = cf * CFrame.new(0, height / 2, 0),
		Color = C.Brick,
		Material = Enum.Material.Brick,
		Parent = parent,
	})
	local cap = part({
		Name = "ChimneySnow",
		Size = Vector3.new(s + 0.6, 0.6, s + 0.6),
		CFrame = cf * CFrame.new(0, height + 0.3, 0),
		Color = C.Snow,
		Parent = parent,
	})
	-- 세 개에 하나꼴로 굴뚝 연기 (집 안에서 불 때는 중)
	if chimneyCount % 3 == 0 and s <= 4 then
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(220, 220, 228)
		smoke.Opacity = 0.12
		smoke.RiseVelocity = 5
		smoke.Size = 3
		smoke.Parent = cap
	end
	return c
end

-- 낮은 눈 울타리 (코너 바깥쪽에 둬서 튕겨 나가지 않게)
local function fence(parent: Instance, cf: CFrame, length: number)
	part({ Name = "Fence", Size = Vector3.new(length, 2.5, 0.8), CFrame = cf * CFrame.new(0, 1.25, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = parent })
	part({ Name = "FenceSnow", Size = Vector3.new(length + 0.4, 0.4, 1.2), CFrame = cf * CFrame.new(0, 2.7, 0), Color = C.Snow, Parent = parent })
end

-- 양옆 장식 집 (코스보다 낮게)
local function sideHouses(_parent: Instance, _cur: Cursor, _length: number)
	-- 예전엔 코스 양옆에 낮은 집을 붙였지만, 이제 그 자리는 차가 다니는 길이에요 (buildStreets)
end

-------------------------------------------------------------------------
-- 구간들
-------------------------------------------------------------------------
-- 반짝이 아치: 트리 가지(초록) 반원 + 금색 전구 + 빨간 리본. 달리면서 계속 아치 밑을 지나가요 (부딪히지 않는 장식)
local ARCH_GREEN = Color3.fromRGB(34, 110, 60)
local function lightArch(parent: Instance, base: CFrame, gold: boolean?)
	local r = WIDTH / 2 - 0.8
	local cy = 2
	local n = 9
	for i = 0, n - 1 do
		local a0 = math.pi * i / n
		local a1 = math.pi * (i + 1) / n
		local p0 = Vector3.new(math.cos(a0) * r, cy + math.sin(a0) * r, 0)
		local p1 = Vector3.new(math.cos(a1) * r, cy + math.sin(a1) * r, 0)
		local mid = (p0 + p1) / 2
		local len = (p1 - p0).Magnitude + 0.6
		local ang = math.atan2(p1.Y - p0.Y, p1.X - p0.X)
		local g = part({ Name = "ArchGarland", Size = Vector3.new(len, 1.3, 1.3), CFrame = base * CFrame.new(mid) * CFrame.Angles(0, 0, ang), Color = if gold then C.Gold else ARCH_GREEN, Material = if gold then Enum.Material.Neon else Enum.Material.Grass, CanCollide = false, Parent = parent })
		g.CanTouch = false
		g.CanQuery = false
		if i > 0 then
			local bulb = part({ Name = "ArchBulb", Size = Vector3.new(1.1, 1.1, 1.1), CFrame = base * CFrame.new(p0 + Vector3.new(0, 0, 0.8)), Color = if i % 2 == 0 then C.Light else Color3.fromRGB(255, 120, 110), Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, Parent = parent })
			bulb.CanTouch = false
			bulb.CanQuery = false
		end
	end
	-- 꼭대기 빨간 리본
	local top = base * CFrame.new(0, cy + r + 0.4, 0.9)
	for _, sx in { -1, 1 } do
		local bow = part({ Name = "ArchBow", Size = Vector3.new(2.4, 1.6, 0.5), CFrame = top * CFrame.new(sx * 1.1, 0, 0) * CFrame.Angles(0, 0, math.rad(sx * 20)), Color = Color3.fromRGB(200, 36, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
		bow.CanTouch = false
		bow.CanQuery = false
	end
end

-- 지붕 양쪽 가장자리 꼬마전구 (빨강·초록·금색이 번갈아요)
local EDGE_COLORS = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(60, 200, 110), C.Light }
local function edgeBulbs(parent: Instance, cur: Cursor, length: number)
	local k = 0
	for f = 2, length - 1, 4 do
		for _, sx in { -1, 1 } do
			k += 1
			local b = part({ Name = "EdgeBulb", Size = Vector3.new(0.7, 0.7, 0.7), CFrame = loc(cur, sx * (WIDTH / 2 - 0.35), 0.45, f), Color = EDGE_COLORS[k % 3 + 1], Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, Parent = parent })
			b.CanTouch = false
			b.CanQuery = false
		end
	end
end

local function segFlat(parent: Instance, cur: Cursor, name: string, length: number, wallColor: Color3?): Part
	local p = roofBlock(parent, cur, name, 0, length / 2, WIDTH, length, 0, wallColor)
	lightArch(parent, loc(cur, 0, 0, length / 2))
	edgeBulbs(parent, cur, length)
	advance(cur, length)
	return p
end

-- 굴뚝 피하기: 줄마다 굴뚝이 1~2개 있고, 비어 있는 줄로 옮기거나 점프로 넘어요
local function segChimneys(parent: Instance, cur: Cursor, length: number)
	sideHouses(parent, cur, length)
	roofBlock(parent, cur, "ChimneyRoof", 0, length / 2, WIDTH, length, 0, C.Plaster)
	lightArch(parent, loc(cur, 0, 0, 1))
	edgeBulbs(parent, cur, length)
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

-- 고드름 발판 (밟으면 떨어져요). 발판 사이가 8칸 비어 있어서 한 칸씩 점프해야 해요
local function segIcicles(parent: Instance, cur: Cursor, rows: number)
	for row = 0, rows - 1 do
		for col = -1, 1 do
			local tile = part({
				Name = "IcicleTile",
				Size = Vector3.new(6, 1.5, 6),
				CFrame = loc(cur, col * 8, -0.75, 3 + row * 14),
				Color = C.Ice,
				Material = Enum.Material.Glass,
				Transparency = 0.1,
				Parent = parent,
			})
			CollectionService:AddTag(tile, Tags.FallingTile)
		end
	end
	-- 발판 사이 8칸은 점프해야 건너요
	advance(cur, rows * 14)
end

-- 갈림길: 가운데는 큰 굴뚝이 막고 있어서 직접 골라야 해요 (안 고르면 굴뚝에 막혀 시간을 잃어요)
--   왼쪽: 끊기지 않는 나무다리지만 눈 더미를 점프로 넘어야 해요
--   오른쪽: 8칸씩 떨어진 굴뚝 징검다리 + 썰매 부스터 (빠르지만 떨어질 수 있어요)
local function segSplit(parent: Instance, cur: Cursor, requested: number)
	local count = math.max(3, math.floor(requested / 16))
	local length = count * 16
	part({ Name = "PlankBridge", Size = Vector3.new(8, 1, length), CFrame = loc(cur, -9, -0.5, length / 2), Color = C.Wood, Material = Enum.Material.WoodPlanks, Parent = parent })
	for k = 1, 2 do
		local f = length * k / 3
		part({ Name = "SnowPile", Size = Vector3.new(8, 3, 3), CFrame = loc(cur, -9, 1.5, f), Color = C.Snow, Material = Enum.Material.Snow, Parent = parent })
	end
	-- 가운데 굴뚝은 마름모(45도)로 세워서, 모서리가 달려오는 쪽을 향해요.
	-- 고른 쪽으로 미끄러지듯 비켜 가고, 안 고르면 가운데 틈으로 떨어져요(체크포인트에서 다시 시작)
	local wall = chimneyAt(parent, loc(cur, 0, -1, 4.5) * CFrame.Angles(0, math.rad(45), 0), 12, 6)
	wall.Name = "SplitWall"
	sign(parent, "← 안전한 길   지름길 →", loc(cur, 0, 14, 1).Position, Vector3.new(22, 3.5, 0.5), facingBack(cur))
	-- 바닥 안내선: 왼쪽 하늘색(안전), 오른쪽 금색(지름길). 앞 지붕(체크포인트)부터 이어져요
	for _, side in { -1, 1 } do
		local color = if side < 0 then Color3.fromRGB(120, 200, 255) else C.Gold
		part({ Name = "SplitGuide", Size = Vector3.new(2.4, 0.12, 11), CFrame = loc(cur, side * 8, 0.06, -6.5), Color = color, Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		sign(parent, if side < 0 then "← 안전" else "지름길 →", loc(cur, side * 9, 6, -2).Position, Vector3.new(8, 2.4, 0.4), facingBack(cur))
	end
	local heights = { 0, 1.5, 3, 1.5, 0, 1.5, 3, 1.5 }
	for i = 1, count do
		local top = heights[(i - 1) % #heights + 1]
		local f = (i - 1) * 16 + 4
		local base = (ORIGIN.Y + GROUND) - cur.cf.Position.Y
		local stack = chimneyAt(parent, loc(cur, 9, base, f), top - base - 0.6, 8)
		stack.Name = "ChimneyStep"
		if i % 2 == 0 then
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
	-- 마지막 굴뚝에서 다음 지붕까지 8칸 점프
	splitMode = true
	advance(cur, length)
	splitMode = false
end

-- 굴뚝 연기 점프대 → 높은 지붕 (rise 12: 보통, 24: 시계탑처럼 아주 높은 곳)
local function segJumpUp(parent: Instance, cur: Cursor, rise: number?): Part
	local up = rise or 12
	local power = if up > 16 then 112 else Config.JumpPadPower
	roofBlock(parent, cur, "JumpRoof", 0, 6, WIDTH, 12, 0, C.Plaster)
	local pad = part({
		Name = "SmokeJumpPad",
		Size = Vector3.new(WIDTH, 0.4, 4),
		CFrame = loc(cur, 0, 0.2, if up > 16 then 4 else 9),
		Color = C.Snow,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	pad:SetAttribute("Power", power)
	CollectionService:AddTag(pad, Tags.JumpPad)
	local smoke = Instance.new("Smoke")
	smoke.Color = C.Snow
	smoke.Opacity = 0.15
	smoke.RiseVelocity = 8
	smoke.Parent = pad
	if up > 16 then
		sign(parent, "슈퍼 점프!", loc(cur, 0, 9, 1).Position, Vector3.new(12, 3.5, 0.5), facingBack(cur))
	end
	advance(cur, 14)
	local depth = if up > 16 then 34 else 26
	local high = roofBlock(parent, cur, "HighRoof", 0, depth / 2, WIDTH, depth, up, C.Brick)
	advance(cur, depth, up)
	return high
end

-- 뛰어내리기: 지붕 끝에서 8칸 틈 너머 아래 낮은 지붕으로 떨어져요 (계속 달리면 저절로 떨어져요)
local function segDropDown(parent: Instance, cur: Cursor, drop: number)
	sign(parent, "뛰어내려요!", loc(cur, 0, 8, -1).Position, Vector3.new(12, 3.5, 0.5), facingBack(cur))
	local landing = roofBlock(parent, cur, "LandingRoof", 0, 8 + 16, WIDTH, 32, -drop, C.Plaster)
	-- 착지 지붕 눈 더미
	part({ Name = "SnowDrift", Size = Vector3.new(WIDTH - 2, 0.6, 10), CFrame = loc(cur, 0, -drop + 0.3, 8 + 8), Color = C.Snow, Material = Enum.Material.Snow, Parent = parent })
	advance(cur, 40, -drop)
	return landing
end

-- 거리 바로 위 낮은 지붕들: 높이가 살짝씩 다르고 굴뚝(연기)이 길을 막아요
local function segLowRoofs(parent: Instance, cur: Cursor, count: number)
	local rows = { { 1 }, { -1, 0 }, { 0 }, { 1, -1 }, { -1 } }
	for i = 1, count do
		local y = if i % 2 == 0 then 1 else 0
		roofBlock(parent, cur, "LowRoof", 0, (i - 0.5) * 14, WIDTH, 14, y, if i % 2 == 0 then C.Brick else C.Plaster)
		for _, lane in rows[(i - 1) % #rows + 1] do
			chimneyAt(parent, loc(cur, lane * Config.LaneWidth, y, (i - 0.5) * 14), 3.5, 3.6)
		end
	end
	advance(cur, count * 14, if count % 2 == 0 then 1 else 0)
end

-- 징검다리 지붕: 지붕 사이가 8칸 비어 있어서 점프해야 건너요.
-- stagger면 지붕이 좌우로 엇갈려서 가운데 줄만 늘 지붕 위예요 (옆줄은 줄을 바꾸거나 떨어져요)
local function segZigzag(parent: Instance, cur: Cursor, count: number, stagger: boolean?)
	for i = 1, count do
		local x, w = 0, WIDTH
		if stagger then
			x = if i % 2 == 1 then -5 else 5
			w = 14
		end
		roofBlock(parent, cur, "ZigzagRoof", x, (i - 1) * 20 + 6, w, 12, 0, if i % 2 == 0 then C.Brick else C.Plaster)
	end
	advance(cur, count * 20)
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
	-- 결승 문: 금색으로 빛나는 아치 두 겹
	lightArch(parent, loc(cur, 0, 0, 4), true)
	lightArch(parent, loc(cur, 0, 0, 9))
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

-- 루돌프 방울: 먹은 사람만 썰매 발판에서 하늘로 날아가요 (지붕 위 한 줄에 떠 있어요)
-- 멀리서도 보이는 표시: 하늘로 솟는 빛기둥 + 벽 너머로도 보이는 이름표
local function beacon(parent: Instance, base: CFrame, color: Color3, text: string, height: number)
	local pillar = part({
		Name = "Beacon",
		Size = Vector3.new(height, 2.4, 2.4),
		CFrame = base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Cylinder,
		CanCollide = false,
		Transparency = 0.55,
		Parent = parent,
	})
	pillar.CanTouch = false
	pillar.CanQuery = false
	pillar.CastShadow = false
	local gui = Instance.new("BillboardGui")
	gui.Name = "BeaconLabel"
	gui.Size = UDim2.new(0, 230, 0, 54)
	gui.StudsOffsetWorldSpace = Vector3.new(0, -height / 2 + 10, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 260
	gui.Adornee = pillar
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(170, 30, 36)
	label.BackgroundTransparency = 0.15
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(255, 240, 200)
	label.Parent = gui
	gui.Parent = pillar
end

local function reindeerBell(parent: Instance, cf: CFrame)
	local bell = part({ Name = "ReindeerBell", Size = Vector3.new(3.6, 3.6, 3.6), CFrame = cf, Color = C.Gold, Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, Parent = parent })
	part({ Name = "ReindeerBellBow", Size = Vector3.new(3, 1, 1), CFrame = cf * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(200, 36, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	local light = Instance.new("PointLight")
	light.Color = C.Gold
	light.Range = 24
	light.Brightness = 3
	light.Parent = bell
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = C.Gold
	sparkle.Parent = bell
	CollectionService:AddTag(bell, "ReindeerPickup")
	sign(parent, "루돌프 방울!", (cf * CFrame.new(0, 5.5, 0)).Position, Vector3.new(8, 2.2, 0.4), -cf.LookVector)
	beacon(parent, cf * CFrame.new(0, 2, 0), C.Gold, "🔔 루돌프 방울", 60)
end

-- 썰매 정류장: 지붕 위에 빨간 썰매가 서 있어요. 루돌프를 타고 오면 썰매에 올라 하늘로 날아요
-- (루돌프가 없으면 그냥 지나가요. 썰매는 부딪히지 않는 장식이에요)
local function segSleighPark(parent: Instance, cur: Cursor)
	roofBlock(parent, cur, "SleighRoof", 0, 11, WIDTH, 22, 0, C.Plaster)
	local base = loc(cur, 0, 0, 13)
	local red = Color3.fromRGB(200, 36, 40)
	part({ Name = "ParkedSleighBody", Size = Vector3.new(7, 2.6, 9), CFrame = base * CFrame.new(0, 2.2, 0), Color = red, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	part({ Name = "ParkedSleighBack", Size = Vector3.new(7, 3.6, 1.2), CFrame = base * CFrame.new(0, 4.2, 4), Color = red, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	part({ Name = "ParkedSleighFront", Size = Vector3.new(7, 2, 1.2), CFrame = base * CFrame.new(0, 3.6, -4.2) * CFrame.Angles(math.rad(-25), 0, 0), Color = red, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	for _, sx in { -1, 1 } do
		part({ Name = "ParkedSleighRunner", Size = Vector3.new(0.5, 0.5, 11), CFrame = base * CFrame.new(sx * 2.8, 0.5, -0.5), Color = C.Gold, Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
	end
	part({ Name = "ParkedSleighGift", Size = Vector3.new(2.2, 2.2, 2.2), CFrame = base * CFrame.new(1.5, 4.6, 2.2), Color = Color3.fromRGB(30, 110, 64), Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	-- 썰매에 닿는 구역 (보이지 않아요. 지붕 전체 폭)
	local zone = part({ Name = "SleighPad", Size = Vector3.new(WIDTH - 2, 6, 8), CFrame = base * CFrame.new(0, 3, 0), Transparency = 1, CanCollide = false, Parent = parent })
	zone.CanQuery = false
	CollectionService:AddTag(zone, "SleighPad")
	sign(parent, "루돌프 타고 왔으면 썰매로 하늘로!", loc(cur, 0, 11, 3).Position, Vector3.new(24, 3, 0.5), facingBack(cur))
	beacon(parent, base * CFrame.new(WIDTH / 2 - 3, 0.4, 0), Color3.fromRGB(230, 50, 56), "🛷 썰매", 45)
	skyTakeoff = loc(cur, 0, 4, 13)
	advance(cur, 22)
end

local function buildCourse(root: Model)
	local course = Instance.new("Model")
	course.Name = "Track"
	course.Parent = root

	setSection(1)
	local cur: Cursor = { cf = CFrame.lookAt(ORIGIN, ORIGIN + Vector3.new(0, 0, 1)) }
	track(ORIGIN)
	table.insert(pathPoints, { pos = ORIGIN, split = false, narrow = false, section = 1 })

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
		setSection(2)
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
		-- 긴 코스: 15개 동네, 높낮이가 크게 바뀌어요 (지붕 높이 땅 위 21칸 ~ 79칸)
		-- 1. 빨간 벽돌 거리: 굴뚝 피하기
		setSection(1)
		segChimneys(course, cur, 56)
		segCorner(course, cur, "Right")
		-- 2. 파스텔 골목: 지붕 계단 오르기 → 8칸 틈 징검다리
		setSection(2)
		segRoofSteps(course, cur, 5, 3, 9)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		segZigzag(course, cur, 3)
		segFlat(course, cur, "AfterGaps", 10, C.Brick)
		segCorner(course, cur, "Left", C.Plaster)
		-- 3. 시계탑: 슈퍼 점프로 아주 높은 곳 → 고드름 발판
		setSection(3)
		nextCheckpoint(segJumpUp(course, cur, 24))
		segIcicles(course, cur, 4)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Right", C.Plaster)
		-- 4. 푸른 돌집: 높은 곳에서 뛰어내리기 → 박공지붕
		setSection(4)
		segDropDown(course, cur, 22)
		segGable(course, cur, 40, 8)
		segFlat(course, cur, "AfterGable", 8, C.Plaster)
		segCorner(course, cur, "Left", C.Brick)
		-- 5. 시장 거리: 첫 갈림길 (직접 골라요)
		setSection(5)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		segSplit(course, cur, 96)
		segCorner(course, cur, "Right", C.Brick)
		-- 6. 거리 바로 위 낮은 동네: 얼음 미끄럼 → 두 번 뛰어내리기 → 굴뚝 연기 낮은 지붕
		setSection(6)
		segSlide(course, cur, 32, 10)
		segDropDown(course, cur, 14)
		segDropDown(course, cur, 12)
		segLowRoofs(course, cur, 5)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		segCorner(course, cur, "Left", C.Brick)
		-- 7. 나무 골조 집: 높은 지붕 계단 오르기 → 풍차
		setSection(7)
		segRoofSteps(course, cur, 7, 4, 10)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		-- 첫 번째 루돌프 방울: 체크포인트 지붕 오른쪽 줄 (여기서 먹으면 11구간 썰매까지 루돌프를 타고 달려요)
		reindeerBell(course, loc(cur, Config.LaneWidth, 2.6, -5))
		segWindmill(course, cur, 40)
		segCorner(course, cur, "Right", C.Plaster)
		-- 8. 푸른 돌집 2: 좁은 용마루 → 길 위 나무다리
		setSection(8)
		segNarrow(course, cur, 48, false)
		segNarrow(course, cur, 36, true)
		segFlat(course, cur, "AfterBridge", 8, C.Plaster)
		segCorner(course, cur, "Left", C.Brick)
		-- 9. 노란 거리: 눈 트램펄린 → 점프대
		setSection(9)
		segTrampolines(course, cur, 4)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		nextCheckpoint(segJumpUp(course, cur, 12))
		segCorner(course, cur, "Right", C.Plaster)
		-- 10. 고지대: 굴뚝 숲 → 엇갈린 징검다리 (가운데 줄만 안전)
		setSection(10)
		segChimneys(course, cur, 40)
		-- 두 번째 방울 (7구간에서 놓쳤으면 여기서): 오른쪽 줄, 굴뚝 바로 뒤
		reindeerBell(course, loc(cur, Config.LaneWidth, 2.6, -14))
		segZigzag(course, cur, 4, true)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Left", C.Plaster)
		-- 11. 두 번째 갈림길
		setSection(11)
		-- 썰매 정류장: 루돌프를 타고 왔으면 여기서 하늘로 (11·12·13구간 위를 날아 14구간에 내려요)
		segSleighPark(course, cur)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Brick))
		segSplit(course, cur, 80)
		segCorner(course, cur, "Right", C.Brick)
		-- 12. 큰 낙하 → 고드름 발판
		setSection(12)
		segFlat(course, cur, "BigDropTop", 10, C.Plaster)
		segDropDown(course, cur, 24)
		segIcicles(course, cur, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		segCorner(course, cur, "Left", C.Brick)
		-- 13. 나무 계단 → 틈 건너 박공지붕
		setSection(13)
		segStairs(course, cur, 10, 1, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		advance(cur, 8)
		segGable(course, cur, 36, 6)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 12, C.Plaster))
		-- 하늘길은 여기(13구간 끝 코너 지붕)로 곧게 내려와요. 내려서 코너를 돌아 14구간으로
		skyLanding = loc(cur, 0, 3, 8)
		segCorner(course, cur, "Right", C.Brick)
		-- 14. 마지막 탑: 슈퍼 점프 → 징검다리
		setSection(14)
		nextCheckpoint(segJumpUp(course, cur, 24))
		segZigzag(course, cur, 3)
		segFlat(course, cur, "AfterGaps", 10, C.Plaster)
		segCorner(course, cur, "Left", C.Brick)
		-- 15. 연기 나는 굴뚝 골목: 엇갈린 징검다리 → 트램펄린 → 풍차
		setSection(15)
		segChimneys(course, cur, 40)
		segZigzag(course, cur, 4, true)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Brick))
		segCorner(course, cur, "Right", C.Plaster)
		setSection(16)
		segTrampolines(course, cur, 3)
		nextCheckpoint(segFlat(course, cur, "Checkpoint", 10, C.Plaster))
		segWindmill(course, cur, 44)
		segCorner(course, cur, "Left", C.Brick)
		-- 17. 썰매 내리막 → 결승
		setSection(17)
		segSlide(course, cur, 36, 12)
		segBoostRun(course, cur, 60)
		segCorner(course, cur, "Right", C.Plaster)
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
local function gableRoof(parent: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3, far: boolean?, material: Enum.Material?)
	local m = material or Enum.Material.Snow
	dwedge({ Name = "RoofA", Size = Vector3.new(w, h, d / 2), CFrame = cf * CFrame.new(0, h / 2, d / 4) * CFrame.Angles(0, math.rad(180), 0), Color = color, Material = m, Parent = parent }, far)
	dwedge({ Name = "RoofB", Size = Vector3.new(w, h, d / 2), CFrame = cf * CFrame.new(0, h / 2, -d / 4), Color = color, Material = m, Parent = parent }, far)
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

-- 빨래줄: 길 건너 집 사이에 걸린 옷들 (머리 위로 지나가요)
local CLOTHES = { Color3.fromRGB(240, 240, 250), Color3.fromRGB(214, 70, 70), Color3.fromRGB(80, 140, 210), Color3.fromRGB(250, 210, 90), Color3.fromRGB(120, 190, 130) }
local function nearLaundry(parent: Instance, cf: CFrame, roofY: number)
	local topY = roofY + 18
	for _, side in { -1, 1 } do
		local p = (cf * CFrame.new(side * 13.8, 0, 0)).Position
		local h = topY - GROUND_Y
		dpart({ Name = "LaundryPole", Size = Vector3.new(0.6, h, 0.6), Position = Vector3.new(p.X, GROUND_Y + h / 2, p.Z), Color = Color3.fromRGB(90, 90, 96), Material = Enum.Material.Metal, Parent = parent })
	end
	local mid = cf.Position
	local flat = CFrame.new(mid.X, topY - 0.5, mid.Z) * cf.Rotation
	dpart({ Name = "LaundryRope", Size = Vector3.new(27.6, 0.15, 0.15), CFrame = flat, Color = Color3.fromRGB(230, 230, 230), Material = Enum.Material.Fabric, Parent = parent })
	for k = -2, 2 do
		local shirt = k % 2 == 0
		dpart({
			Name = "LaundryCloth",
			Size = if shirt then Vector3.new(2.4, 2.6, 0.15) else Vector3.new(1, 1.8, 0.15),
			CFrame = flat * CFrame.new(k * 4.4 + (if shirt then 0 else 1.2), if shirt then -1.4 else -1, 0),
			Color = CLOTHES[(k + 3) % #CLOTHES + 1],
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
					-- 동네(구간)마다 길가 소품 종류가 달라요
					local th = THEMES[(math.max(1, pathPoints[i + 1].section) - 1) % #THEMES + 1]
					local kind = th.props[(k - 1) % #th.props + 1]
					local lateral = if kind == "tree" then 15.2 else 13.8
					local base = center + right * side * lateral
					local clearance = pathDistance(base.X, base.Z)
					if kind == "gate" or kind == "laundry" then
						local gateCF = CFrame.lookAt(center, center + dir)
						local l = pathDistance((center + right * 13.8).X, (center + right * 13.8).Z)
						local r = pathDistance((center - right * 13.8).X, (center - right * 13.8).Z)
						-- 계단처럼 높이가 바뀌는 곳은 지붕 높이를 정확히 모르니 줄을 걸지 않아요
						if l > 12.5 and r > 12.5 and math.abs(b.Y - a.Y) < 0.5 then
							if kind == "gate" then
								nearGate(parent, gateCF, roofY)
							else
								nearLaundry(parent, gateCF, roofY)
							end
						end
					elseif clearance > lateral - 1.5 then
						if kind == "lamp" then
							nearLamp(parent, base, roofY + 9, k % 3 == 0)
						elseif kind == "tree" then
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
local HOUSE_WALLS = { Color3.fromRGB(244, 238, 226), Color3.fromRGB(232, 220, 198), Color3.fromRGB(250, 248, 242), Color3.fromRGB(226, 210, 182), Color3.fromRGB(238, 226, 206) }
local ROOF_COLORS = { Color3.fromRGB(186, 52, 42), Color3.fromRGB(204, 82, 52), Color3.fromRGB(160, 40, 36), Color3.fromRGB(196, 66, 46) }

local function villageHouse(parent: Instance, x: number, z: number, maxTop: number, far: boolean)
	local w = rng:NextNumber(14, 24)
	local d = rng:NextNumber(14, 22)
	local top = math.min(maxTop, GROUND_Y + rng:NextNumber(18, 46))
	local h = math.max(10, top - GROUND_Y)
	local yaw = if rng:NextNumber() < 0.5 then 0 else math.rad(90)
	local base = CFrame.new(x, GROUND_Y, z) * CFrame.Angles(0, yaw, 0)
	local wall = HOUSE_WALLS[rng:NextInteger(1, #HOUSE_WALLS)]
	dpart({ Name = "VillageHouse", Size = Vector3.new(w, h, d), CFrame = base * CFrame.new(0, h / 2, 0), Color = wall, Material = Enum.Material.Plaster, Parent = parent }, far)
	gableRoof(parent, base * CFrame.new(0, h, 0), w + 1, d + 1.5, math.min(10, d * 0.45), ROOF_COLORS[rng:NextInteger(1, #ROOF_COLORS)], far, Enum.Material.Slate)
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

-- 아래 거리: 코스 건물 줄 양옆으로 인도 + 차도 + 건너편 인도. 사람들이 서서 지붕 위를 올려다봐요.
-- 차는 TownLife(클라이언트)가 "Road" 부품을 따라 움직여요. 도로는 밟지 않으니 부딪힘 없음(떨어지면 낙하 구역이 먼저 잡아요).
local COATS = { Color3.fromRGB(190, 50, 50), Color3.fromRGB(40, 90, 160), Color3.fromRGB(60, 120, 70), Color3.fromRGB(230, 170, 60), Color3.fromRGB(120, 80, 150), Color3.fromRGB(70, 70, 80) }
local SKINS = { Color3.fromRGB(255, 220, 190), Color3.fromRGB(230, 190, 150), Color3.fromRGB(180, 130, 95), Color3.fromRGB(120, 85, 60) }
local HATS = { Color3.fromRGB(214, 50, 50), Color3.fromRGB(240, 240, 250), Color3.fromRGB(50, 130, 80), Color3.fromRGB(250, 200, 70) }

local function pedestrian(parent: Instance, pos: Vector3, facing: Vector3, kid: boolean, pointing: boolean)
	local model = Instance.new("Model")
	model.Name = "Pedestrian"
	model:SetAttribute("Pointing", pointing)
	model.Parent = parent
	local s = if kid then 0.7 else 1
	local base = CFrame.lookAt(pos, pos + facing)
	local coat = COATS[rng:NextInteger(1, #COATS)]
	local skin = SKINS[rng:NextInteger(1, #SKINS)]
	dpart({ Name = "Legs", Size = Vector3.new(1.8, 2.4, 1) * s, CFrame = base * CFrame.new(0, 1.2 * s, 0), Color = Color3.fromRGB(50, 50, 60), Material = Enum.Material.Fabric, Parent = model })
	dpart({ Name = "Torso", Size = Vector3.new(2.2, 2.4, 1.2) * s, CFrame = base * CFrame.new(0, 3.6 * s, 0), Color = coat, Material = Enum.Material.Fabric, Parent = model })
	-- 머리는 살짝 위를 봐요 (지붕 위 달리는 사람 구경)
	local headCF = base * CFrame.new(0, 5.5 * s, 0) * CFrame.Angles(math.rad(28), 0, 0)
	local head = dpart({ Name = "Head", Size = Vector3.new(1.4, 1.4, 1.4) * s, CFrame = headCF, Color = skin, Material = Enum.Material.SmoothPlastic, Parent = model })
	dpart({ Name = "Hat", Size = Vector3.new(1.5, 0.6, 1.5) * s, CFrame = headCF * CFrame.new(0, 0.85 * s, 0), Color = HATS[rng:NextInteger(1, #HATS)], Material = Enum.Material.Fabric, Parent = model })
	dpart({ Name = "ArmL", Size = Vector3.new(0.7, 2.2, 0.7) * s, CFrame = base * CFrame.new(-1.5 * s, 3.6 * s, 0), Color = coat, Material = Enum.Material.Fabric, Parent = model })
	-- 오른팔: 손가락질하는 사람은 하늘(지붕)을 가리켜요
	local armCF = if pointing
		then base * CFrame.new(1.5 * s, 4.4 * s, -0.6 * s) * CFrame.Angles(math.rad(140), 0, 0) * CFrame.new(0, -1.1 * s, 0)
		else base * CFrame.new(1.5 * s, 3.6 * s, 0)
	dpart({ Name = "ArmR", Size = Vector3.new(0.7, 2.2, 0.7) * s, CFrame = armCF, Color = coat, Material = Enum.Material.Fabric, Parent = model })
	model.PrimaryPart = head
end

-- 길 건너편 줄지어 선 집 한 채. cf = 집 앞(길 쪽) 바닥 가운데, LookVector = 길 쪽
local function rowHouse(streetParent: Instance, cf: CFrame, w: number, idx: number)
	local depth = 14
	local h = rng:NextNumber(20, 44)
	-- 집 한 채 = 모델 하나. Studio에서 3D 집 모델을 넣으면 HouseSkin이 이 모델을 통째로 바꿔요
	local parent = Instance.new("Model")
	parent.Name = "RowHouseModel"
	parent:SetAttribute("Width", w)
	parent:SetAttribute("Height", h)
	parent:SetAttribute("Depth", depth)
	parent:SetAttribute("Variant", idx)
	parent.Parent = streetParent
	local base = cf * CFrame.new(0, -0.1, depth / 2) -- 집 가운데 (앞면이 길 쪽)
	local body = dpart({ Name = "RowHouse", Size = Vector3.new(w - 0.2, h, depth), CFrame = base * CFrame.new(0, h / 2, 0), Color = HOUSE_WALLS[rng:NextInteger(1, #HOUSE_WALLS)], Material = if idx % 3 == 0 then Enum.Material.Limestone else Enum.Material.Plaster, Parent = parent })
	parent.PrimaryPart = body
	-- 박공지붕: 용마루가 길과 나란히 (빨간 기와)
	local roofH = rng:NextNumber(5, 8)
	gableRoof(parent, base * CFrame.new(0, h, 0), w + 0.6, depth + 2, roofH, ROOF_COLORS[rng:NextInteger(1, #ROOF_COLORS)], false, Enum.Material.Slate)
	dpart({ Name = "RowRidgeSnow", Size = Vector3.new(w + 0.6, 0.5, 1.6), CFrame = base * CFrame.new(0, h + roofH, 0), Color = C.Snow, Parent = parent })
	-- 길 쪽 창문 + 초록 덧창 (층마다 하나)
	local front = -depth / 2 - 0.15
	local floors = math.clamp(math.floor((h - 8) / 10), 1, 2)
	for fl = 1, floors do
		local wy = h - 4 - (fl - 1) * 8
		dpart({ Name = "RowShutter", Size = Vector3.new(4.6, 3.8, 0.3), CFrame = base * CFrame.new(0, wy, front - 0.05), Color = SHUTTER, Material = Enum.Material.Wood, Parent = parent })
		local win = dpart({ Name = "RowWindow", Size = Vector3.new(2.4, 3, 0.3), CFrame = base * CFrame.new(0, wy, front - 0.2), Color = C.Light, Material = Enum.Material.Neon, Parent = parent })
		win.CastShadow = false
	end
	-- 1층: 초록 문 + 리스, 또는 가게 차양
	if idx % 2 == 0 then
		dpart({ Name = "RowDoor", Size = Vector3.new(3, 6, 0.3), CFrame = base * CFrame.new(0, 3, front - 0.05), Color = SHUTTER, Material = Enum.Material.Wood, Parent = parent })
		dpart({ Name = "RowWreath", Size = Vector3.new(0.4, 1.8, 1.8), CFrame = base * CFrame.new(0, 4.6, front - 0.4) * CFrame.Angles(0, math.rad(90), 0), Color = C.Pine, Material = Enum.Material.Grass, Shape = Enum.PartType.Cylinder, Parent = parent })
	else
		dwedge({ Name = "RowAwning", Size = Vector3.new(w - 1.5, 1.4, 3), CFrame = base * CFrame.new(0, 7.2, front - 1.5) * CFrame.Angles(0, math.rad(180), 0), Color = if idx % 4 == 1 then XMAS_RED else SHUTTER, Material = Enum.Material.Fabric, Parent = parent })
	end
	-- 처마 따라 빨강·초록 전구 줄 (셋에 하나)
	if idx % 3 == 1 then
		local lights = dpart({ Name = "RowLights", Size = Vector3.new(w - 0.4, 0.35, 0.35), CFrame = base * CFrame.new(0, h - 0.3, front - 0.4), Color = if idx % 2 == 0 then XMAS_RED else Color3.fromRGB(60, 200, 90), Material = Enum.Material.Neon, Parent = parent })
		lights.CastShadow = false
	end
	-- 굴뚝 (넷에 하나, 연기)
	if idx % 4 == 2 then
		local ch = dpart({ Name = "RowChimney", Size = Vector3.new(2, 6, 2), CFrame = base * CFrame.new(w * 0.25, h + roofH * 0.5 + 2, 2), Color = Color3.fromRGB(150, 70, 56), Material = Enum.Material.Brick, Parent = parent })
		if idx % 8 == 2 then
			local smoke = Instance.new("Smoke")
			smoke.Color = Color3.fromRGB(220, 220, 228)
			smoke.Opacity = 0.1
			smoke.RiseVelocity = 5
			smoke.Size = 3
			smoke.Parent = ch
		end
	end
end

local function buildStreets(parent: Instance)
	local streets = Instance.new("Model")
	streets.Name = "Streets"
	streets.Parent = parent
	-- 꺾이는 점 기준으로 직선 구간(leg)으로 나눠요
	local legs: { { a: Vector3, b: Vector3 } } = {}
	local startP = pathPoints[1].pos
	for i = 2, #pathPoints do
		local a, b = pathPoints[i - 1].pos, pathPoints[i].pos
		local c = if i < #pathPoints then pathPoints[i + 1].pos else nil
		local turn = false
		if c then
			local u = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local v = Vector3.new(c.X - b.X, 0, c.Z - b.Z)
			turn = u.Magnitude > 0.1 and v.Magnitude > 0.1 and u.Unit:Dot(v.Unit) < 0.9
		end
		if turn or not c then
			table.insert(legs, { a = startP, b = b })
			startP = b
		end
	end
	local ROAD_Y = GROUND_Y + 0.1
	local rowHouseCount = 0
	for legIndex, leg in legs do
		local flat = Vector3.new(leg.b.X - leg.a.X, 0, leg.b.Z - leg.a.Z)
		local len = flat.Magnitude
		if len > 20 then
			local dir = flat.Unit
			local mid = Vector3.new((leg.a.X + leg.b.X) / 2, ROAD_Y, (leg.a.Z + leg.b.Z) / 2)
			local frame = CFrame.lookAt(mid, mid + dir)
			local L = len + 24
			for _, side in { -1, 1 } do
				local road = dpart({ Name = "Road", Size = Vector3.new(12, 0.4, L), CFrame = frame * CFrame.new(side * 23, 0, 0), Color = Color3.fromRGB(70, 72, 82), Material = Enum.Material.Asphalt, Parent = streets }, true)
				road:SetAttribute("Side", side)
				dpart({ Name = "RoadLine", Size = Vector3.new(0.35, 0.42, L - 6), CFrame = frame * CFrame.new(side * 23, 0.02, 0), Color = Color3.fromRGB(240, 200, 80), Material = Enum.Material.SmoothPlastic, Parent = streets }, true)
				for _, lat in { 14.5, 31.5 } do
					dpart({ Name = "Sidewalk", Size = Vector3.new(5, 0.9, L), CFrame = frame * CFrame.new(side * lat, 0.25, 0), Color = Color3.fromRGB(196, 200, 210), Material = Enum.Material.Pavement, Parent = streets }, true)
				end
				-- 횡단보도
				for k = -1, 1 do
					dpart({ Name = "Crosswalk", Size = Vector3.new(11, 0.44, 1.2), CFrame = frame * CFrame.new(side * 23, 0.02, -L / 2 + 10 + k * 2.4), Color = Color3.fromRGB(235, 235, 240), Material = Enum.Material.SmoothPlastic, Parent = streets }, true)
				end
				-- 길 건너편: 집이 빈틈없이 다닥다닥 (크림색 돌벽 + 빨간 박공지붕 + 초록 덧창)
				-- 폰에서 안 끊기게: 길마다 한쪽(번갈아)만 줄집을 세우고, 전체 Config.RowHouseLimit채까지만
				local rowSide = if legIndex % 2 == 0 then 1 else -1
				local hf = if side == rowSide then -L / 2 else L
				while hf < L / 2 - 6 and rowHouseCount < Config.RowHouseLimit do
					local hw = rng:NextNumber(11, 16)
					local cfRow = frame * CFrame.new(side * 41, 0, hf + hw / 2)
					local cpos = cfRow.Position
					if pathDistance(cpos.X, cpos.Z) > 30 then
						rowHouseCount += 1
						rowHouse(streets, CFrame.lookAt(cpos, cpos + frame.RightVector * -side), hw, rowHouseCount)
					end
					hf += hw
				end
				-- 인도 위 사람들
				local f = -L / 2 + 14
				while f < L / 2 - 10 do
					if rng:NextNumber() < 0.34 then
						local lat = if rng:NextNumber() < 0.65 then 31.5 else 14.5
						local p = (frame * CFrame.new(side * lat + rng:NextNumber(-1.2, 1.2), 0.7, f)).Position
						-- 코스 쪽(지붕)을 바라봐요
						local toward = (frame.RightVector * -side)
						local facing = (toward + dir * rng:NextNumber(-0.6, 0.6)).Unit
						pedestrian(streets, p, facing, rng:NextNumber() < 0.3, rng:NextNumber() < 0.35)
					end
					f += 22
				end
			end
		end
	end
end

local function buildScenery(root: Model, minX: number, maxX: number, minZ: number, maxZ: number)
	local scenery = Instance.new("Model")
	scenery.Name = "Scenery"
	scenery.Parent = root

	local near = Instance.new("Model")
	near.Name = "NearProps"
	near.Parent = scenery
	buildNearProps(near)
	buildStreets(scenery)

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
				if d >= 52 and d < 100 then
					-- 길 건너 줄집 뒤쪽: 지붕이 코스보다 낮은 집과 나무
					if roll < 0.3 then
						villageHouse(village, px, pz, y - 10 - (100 - d) * 0.08, false)
					elseif roll < 0.4 then
						pineCluster(village, px, pz)
					end
				elseif d >= 100 then
					if roll < 0.08 then
						villageHouse(village, px, pz, y + 30, true)
					elseif roll < 0.14 then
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
-- 하늘길: 썰매 발판에서 떠올라 마을 위를 크게 돌아 시계탑 앞 지붕에 내려요
--   황금 고리(지나가면 빨라짐) · 먹구름(닿으면 느려짐) · 중간에 썰매(먹으면 썰매로 업그레이드, 더 빨라짐)
-- 하늘길: 코스 바로 위를 따라 날아요 (아래로 지붕·거리·다른 선수가 보여요)
-- 이륙해서 금방 40칸 위로 올라가고, 끝에서 착지 지붕으로 부드럽게 내려와요
local SKY_HEIGHT = 38

local function nearestPathIndex(pos: Vector3): number
	local best, bestD = 1, math.huge
	for i, p in pathPoints do
		local d = (p.pos - pos).Magnitude
		if d < bestD then
			best, bestD = i, d
		end
	end
	return best
end

local function smoothstep(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function buildSkyRoute(root: Model)
	local takeoff, landing = skyTakeoff, skyLanding
	if not takeoff or not landing then
		return
	end
	local sky = Instance.new("Model")
	sky.Name = "SkyRoute"
	sky.Parent = root

	-- 1) 이륙~착지 사이 코스 가운데 선
	local ia = nearestPathIndex(takeoff.Position)
	local ib = nearestPathIndex(landing.Position)
	local line: { Vector3 } = { takeoff.Position }
	-- 착지 바로 앞 코너는 건너뛰고 비스듬히 곧게 내려와요 (마지막에 홱 꺾이지 않게)
	for i = ia + 1, ib - 1 do
		local p = pathPoints[i].pos
		if ((p - landing.Position) * Vector3.new(1, 0, 1)).Magnitude > 40 then
			table.insert(line, p)
		end
	end
	table.insert(line, landing.Position)
	-- 2) 거의 일직선인 점은 지워서(모서리만 남겨) 긴 직선으로 만든 뒤, 모서리를 크게 둥글게 (Chaikin)
	local function simplify(list: { Vector3 }, tol: number): { Vector3 }
		if #list <= 2 then
			return list
		end
		local a0, b0 = list[1], list[#list]
		local ab = (b0 - a0) * Vector3.new(1, 0, 1)
		local len = ab.Magnitude
		local worst, wi = 0, 0
		for i = 2, #list - 1 do
			local ap = (list[i] - a0) * Vector3.new(1, 0, 1)
			local d = if len < 1e-6 then ap.Magnitude else math.abs(ap.X * ab.Z - ap.Z * ab.X) / len
			if d > worst then
				worst, wi = d, i
			end
		end
		if worst <= tol then
			return { a0, b0 }
		end
		local left = simplify(table.move(list, 1, wi, 1, {}), tol)
		local right = simplify(table.move(list, wi, #list, 1, {}), tol)
		table.remove(left)
		return table.move(right, 1, #right, #left + 1, left)
	end
	line = simplify(line, 6)
	for _ = 1, 4 do
		local out: { Vector3 } = { line[1] }
		for i = 1, #line - 1 do
			local a0, b0 = line[i], line[i + 1]
			if i > 1 then
				table.insert(out, a0:Lerp(b0, 0.25))
			end
			if i < #line - 1 then
				table.insert(out, a0:Lerp(b0, 0.75))
			end
		end
		table.insert(out, line[#line])
		line = out
	end
	-- 3) 8칸 간격으로 다시 찍으면서 높이 더하기
	local cumLen: { number } = { 0 }
	for i = 2, #line do
		local d = (line[i] - line[i - 1]) * Vector3.new(1, 0, 1)
		cumLen[i] = cumLen[i - 1] + d.Magnitude
	end
	local total = cumLen[#line]
	local function along(dist: number): Vector3
		for i = 2, #line do
			if dist <= cumLen[i] then
				local seg = math.max(cumLen[i] - cumLen[i - 1], 1e-6)
				return line[i - 1]:Lerp(line[i], (dist - cumLen[i - 1]) / seg)
			end
		end
		return line[#line]
	end
	local riseLen, fallLen = 70, 90
	local pts: { Vector3 } = {}
	local count = math.max(2, math.floor(total / 8))
	for k = 0, count do
		local dist = total * k / count
		local ground = along(dist)
		local lift = smoothstep(dist / riseLen) * smoothstep((total - dist) / fallLen)
		local wave = math.sin(dist / 45) * 4 * lift
		-- 시작 높이(이륙 지점)와 끝 높이(착지 지점)를 이어 주는 기본 높이
		local baseY = takeoff.Position.Y + (landing.Position.Y - takeoff.Position.Y) * smoothstep(dist / total)
		local y = math.max(ground.Y + 3, baseY) + (SKY_HEIGHT + wave) * lift
		table.insert(pts, Vector3.new(ground.X, y, ground.Z))
	end
	pts[#pts] = landing.Position

	local folder = Instance.new("Folder")
	folder.Name = "SkyPath"
	folder.Parent = sky
	local land = part({ Name = "SkyLanding", Size = Vector3.new(1, 1, 1), CFrame = landing, Transparency = 1, CanCollide = false, Parent = sky })
	land.CanQuery = false
	land.CanTouch = false
	for i, p in pts do
		local m = part({ Name = string.format("F%03d", i), Size = Vector3.new(1, 1, 1), Position = p, Transparency = 1, CanCollide = false, Parent = folder })
		m.CanQuery = false
		m.CanTouch = false
	end
	local function frameAt(frac: number): CFrame
		local idx = math.clamp(math.floor(frac * (#pts - 1)) + 1, 1, #pts - 1)
		local a0, b0 = pts[idx], pts[idx + 1]
		local flat = (b0 - a0) * Vector3.new(1, 0, 1)
		if flat.Magnitude < 1e-3 then
			flat = Vector3.new(0, 0, 1)
		end
		return CFrame.lookAt(a0, a0 + flat.Unit)
	end
	local function marker(name: string, cf: CFrame, lane: number)
		local m = part({ Name = name, Size = Vector3.new(1, 1, 1), CFrame = cf, Transparency = 1, CanCollide = false, Parent = sky })
		m.CanQuery = false
		m.CanTouch = false
		m:SetAttribute("Lane", lane)
		return m
	end
	-- 황금 고리 (둥근 고리: 16조각, 통과하면 잠깐 가속)
	local ringLanes = { 0, 1, -1, 0, -1, 1, 0 }
	local ringFracs = { 0.2, 0.3, 0.4, 0.52, 0.62, 0.72, 0.82 }
	for k, frac in ringFracs do
		local lane = ringLanes[k]
		local cf = frameAt(frac) * CFrame.new(lane * Config.LaneWidth, 0, 0)
		marker("SkyRing", cf, lane)
		for j = 0, 15 do
			local ang = j / 16 * math.pi * 2
			dpart({ Name = "SkyRingPiece", Size = Vector3.new(2.3, 0.6, 0.6), CFrame = cf * CFrame.Angles(0, 0, ang) * CFrame.new(0, 5.5, 0), Color = C.Gold, Material = Enum.Material.Neon, Parent = sky })
		end
	end
	-- 눈구름 (하얗고 몽실몽실. 부딪히면 잠깐 느려져요)
	local cloudFracs = { 0.25, 0.35, 0.47, 0.57, 0.67, 0.77 }
	local cloudLanes = { -1, 0, 1, 1, 0, -1 }
	for k, frac in cloudFracs do
		local lane = cloudLanes[k]
		local cf = frameAt(frac) * CFrame.new(lane * Config.LaneWidth, 0, 0)
		marker("StormCloud", cf, lane)
		for j, off in { Vector3.new(-2.4, 0, 0), Vector3.new(0, 1.2, 0.5), Vector3.new(2.4, 0.2, -0.3), Vector3.new(0.6, -0.8, 1.2) } do
			dpart({ Name = "SnowCloudPuff", Size = Vector3.new(5, 5, 5) * (0.75 + 0.12 * j), CFrame = cf * CFrame.new(off), Color = Color3.fromRGB(246, 249, 255), Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Ball, Transparency = 0.08, Parent = sky })
		end
	end
	-- 하늘 선물 상자 (줄마다 흩어져 있어요. 모을수록 화면에 개수가 올라가요)
	local giftColors = { Color3.fromRGB(200, 36, 40), Color3.fromRGB(30, 110, 64), C.Gold }
	local gk = 0
	for frac = 0.16, 0.88, 0.04 do
		gk += 1
		local lane = ({ -1, 0, 1, 0 })[gk % 4 + 1]
		local cf = frameAt(frac) * CFrame.new(lane * Config.LaneWidth, -1, 0)
		local near = false
		for _, rf in ringFracs do
			near = near or math.abs(rf - frac) < 0.02
		end
		for _, cfr in cloudFracs do
			near = near or math.abs(cfr - frac) < 0.02
		end
		if not near then
			local m = marker("SkyGift", cf, lane)
			m:SetAttribute("Gift", gk)
			local box = dpart({ Name = "SkyGiftBox", Size = Vector3.new(2, 2, 2), CFrame = cf * CFrame.Angles(0, math.rad(35), 0), Color = giftColors[gk % 3 + 1], Material = Enum.Material.SmoothPlastic, Parent = sky })
			box:SetAttribute("Gift", gk)
			dpart({ Name = "SkyGiftRibbon", Size = Vector3.new(2.1, 0.4, 2.1), CFrame = cf * CFrame.Angles(0, math.rad(35), 0) * CFrame.new(0, 0.2, 0), Color = C.Gold, Material = Enum.Material.Neon, Parent = sky }):SetAttribute("Gift", gk)
		end
	end
end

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
	buildSkyRoute(root)
	addPathMarkers(root)
	return root
end

return CourseBuilder
