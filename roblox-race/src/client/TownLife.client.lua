--!strict
-- 살아 있는 마을 (내 화면에서만 보여요, 서버·다른 사람 부담 없음)
--  1) 차: 지붕 아래 도로를 오가요
--  2) 거리 사람들: 내가 위로 지나가면 고개를 들어 쳐다보고, 손가락질하고, 한마디 해요
--  3) 집주인: 내가 그 집 지붕 위를 지나가면 창문에서 몸을 내밀고 한마디 (가끔 주먹 흔들기·눈뭉치 던지는 시늉, 맞아도 아무 일 없음)
-- 말풍선은 너무 자주 안 뜨게 쿨다운을 둬요.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local PEDESTRIAN_LINES = {
	"어머 저기 봐봐!!",
	"와 빠르다!",
	"엄마! 지붕 위에 사람이야!",
	"산타 할아버지인가?",
	"멋지다~ 힘내!",
	"조심해!!",
	"우와 날아간다!",
	"저 사람 1등이야?",
	"사진 찍어야지!",
	"눈 떨어진다~",
}
local RESIDENT_LINES = {
	"누구야!",
	"내 지붕에서 내려와!",
	"아이고 깜짝이야!",
	"지붕 눈 다 떨어진다~",
	"조심해서 다녀!",
	"어이쿠, 또 너구나!",
	"썰매는 마당에서 타라!",
	"굴뚝 막히면 안 돼!",
	"우리 고양이 놀라잖아!",
}

local rng = Random.new()

local function getRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- 말풍선 -------------------------------------------------------------
local function say(adornee: BasePart, text: string, duration: number, color: Color3?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "SpeechBubble"
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(190, 52)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	local box = Instance.new("TextLabel")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
	box.BackgroundTransparency = 0.05
	box.TextColor3 = Color3.fromRGB(30, 30, 40)
	box.Font = Enum.Font.GothamBold
	box.TextScaled = true
	box.Text = text
	box.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = box
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = box
	gui.Parent = player:WaitForChild("PlayerGui")
	box.Size = UDim2.fromScale(0.2, 0.2)
	box.Position = UDim2.fromScale(0.4, 0.4)
	TweenService:Create(box, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0) }):Play()
	task.delay(duration, function()
		gui:Destroy()
	end)
end

-- 1) 차 ---------------------------------------------------------------
local CAR_COLORS = {
	Color3.fromRGB(200, 40, 40), Color3.fromRGB(40, 90, 180), Color3.fromRGB(240, 240, 245),
	Color3.fromRGB(30, 30, 36), Color3.fromRGB(240, 190, 40), Color3.fromRGB(60, 140, 90),
}
type Car = { parts: { { part: BasePart, offset: CFrame } }, road: BasePart, lane: number, t: number, speed: number, dirSign: number }
local cars: { Car } = {}
local carFolder = Instance.new("Folder")
carFolder.Name = "TownCars"
carFolder.Parent = workspace

local function carPart(size: Vector3, color: Color3, material: Enum.Material, offset: CFrame, list: { { part: BasePart, offset: CFrame } })
	local p: BasePart = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = carFolder
	table.insert(list, { part = p, offset = offset })
end

local function makeCar(road: BasePart, dirSign: number)
	local list = {}
	local color = CAR_COLORS[rng:NextInteger(1, #CAR_COLORS)]
	local bus = rng:NextNumber() < 0.15
	local len = if bus then 16 else 8
	carPart(Vector3.new(4.4, 2, len), color, Enum.Material.SmoothPlastic, CFrame.new(0, 1.6, 0), list)
	carPart(Vector3.new(4, if bus then 3.4 else 1.8, if bus then len - 1 else 4.4), if bus then color else Color3.fromRGB(150, 190, 220), if bus then Enum.Material.SmoothPlastic else Enum.Material.Glass, CFrame.new(0, if bus then 4.2 else 3.4, if bus then 0 else 0.6), list)
	carPart(Vector3.new(4.2, 0.5, 0.3), Color3.fromRGB(255, 240, 200), Enum.Material.Neon, CFrame.new(0, 1.6, -len / 2), list)
	carPart(Vector3.new(4.2, 0.5, 0.3), Color3.fromRGB(230, 40, 40), Enum.Material.Neon, CFrame.new(0, 1.6, len / 2), list)
	if not bus then
		carPart(Vector3.new(4.6, 0.4, 4.6), Color3.fromRGB(245, 248, 252), Enum.Material.Snow, CFrame.new(0, 4.5, 0.6), list) -- 지붕 위 눈
	end
	table.insert(cars, {
		parts = list,
		road = road,
		lane = dirSign * 3,
		t = rng:NextNumber(0, 1),
		speed = rng:NextNumber(22, 34),
		dirSign = dirSign,
	})
end

local function setupCars()
	local course = workspace:WaitForChild("Course", 30)
	if not course then
		return
	end
	local count = 0
	for _, d in course:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Road" and d.Size.Z > 70 and count < 40 then
			makeCar(d, 1)
			count += 1
			if d.Size.Z > 150 then
				makeCar(d, -1)
				count += 1
			end
		end
	end
end
task.spawn(setupCars)

-- 2) 거리 사람들 -------------------------------------------------------
type Person = { model: Model, head: BasePart, headRest: CFrame, arm: BasePart?, armRest: CFrame?, pointing: boolean, nextTalk: number }
local people: { Person } = {}
local residents: { { window: BasePart, nextTalk: number } } = {}

local function setupPeople()
	local course = workspace:WaitForChild("Course", 30)
	if not course then
		return
	end
	for _, d in course:GetDescendants() do
		if d:IsA("Model") and d.Name == "Pedestrian" then
			local head = d:FindFirstChild("Head")
			local arm = d:FindFirstChild("ArmR")
			if head and head:IsA("BasePart") then
				table.insert(people, {
					model = d,
					head = head,
					headRest = head.CFrame,
					arm = if arm and arm:IsA("BasePart") then arm else nil,
					armRest = if arm and arm:IsA("BasePart") then arm.CFrame else nil,
					pointing = d:GetAttribute("Pointing") == true,
					nextTalk = 0,
				})
			end
		end
	end
	for _, w in CollectionService:GetTagged("ResidentWindow") do
		if w:IsA("BasePart") then
			table.insert(residents, { window = w, nextTalk = 0 })
		end
	end
end
task.spawn(setupPeople)

-- 3) 집주인 ------------------------------------------------------------
local function residentPopOut(window: BasePart, target: Vector3)
	local side = window:GetAttribute("Side")
	local outward = window.CFrame.RightVector * (if typeof(side) == "number" then side else 1)
	local base = window.Position
	local folder = Instance.new("Folder")
	folder.Name = "Resident"
	folder.Parent = workspace
	local function piece(size: Vector3, color: Color3, cf: CFrame, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		if shape then
			p.Shape = shape
		end
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = cf
		p.Parent = folder
		return p
	end
	-- 창문이 열려요 (안쪽이 어두워져요)
	local oldColor = window.Color
	window.Color = Color3.fromRGB(60, 50, 40)
	local look = CFrame.lookAt(base, base + outward)
	local hidden = look * CFrame.new(0, -0.6, 1.2)
	local shown = look * CFrame.new(0, -0.6, -1.0)
	local body = piece(Vector3.new(2.2, 1.8, 1.2), Color3.fromRGB(rng:NextInteger(60, 200), rng:NextInteger(60, 160), rng:NextInteger(60, 160)), hidden)
	local head = piece(Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(240, 205, 175), hidden * CFrame.new(0, 1.6, 0))
	local cap = piece(Vector3.new(1.5, 0.5, 1.5), Color3.fromRGB(230, 230, 236), hidden * CFrame.new(0, 2.5, 0))
	local fist = piece(Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(240, 205, 175), hidden * CFrame.new(1.4, 1.2, 0))
	local info = TweenInfo.new(0.25, Enum.EasingStyle.Back)
	TweenService:Create(body, info, { CFrame = shown }):Play()
	TweenService:Create(head, info, { CFrame = CFrame.lookAt((shown * CFrame.new(0, 1.6, 0)).Position, target) }):Play()
	TweenService:Create(cap, info, { CFrame = shown * CFrame.new(0, 2.5, 0) }):Play()
	TweenService:Create(fist, info, { CFrame = shown * CFrame.new(1.4, 1.4, 0) }):Play()
	task.delay(0.2, function()
		say(head, RESIDENT_LINES[rng:NextInteger(1, #RESIDENT_LINES)], 2.4, Color3.fromRGB(255, 236, 200))
	end)
	-- 주먹 흔들기
	local shakeStart = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - shakeStart
		if t > 2.4 or not fist.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		if t > 0.3 then
			fist.CFrame = shown * CFrame.new(1.4, 2.0 + math.sin(t * 22) * 0.45, -0.4)
		end
	end)
	-- 가끔 눈뭉치 던지는 시늉 (맞아도 아무 일 없어요)
	if rng:NextNumber() < 0.4 then
		task.delay(0.6, function()
			local ball = piece(Vector3.new(1, 1, 1), Color3.fromRGB(250, 252, 255), fist.CFrame, Enum.PartType.Ball)
			ball.Material = Enum.Material.Snow
			local from = fist.Position
			local to = target + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(0, 3), rng:NextNumber(-4, 4))
			local start = os.clock()
			local c2: RBXScriptConnection? = nil
			c2 = RunService.RenderStepped:Connect(function()
				local a = (os.clock() - start) / 0.7
				if a >= 1 or not ball.Parent then
					if c2 then
						c2:Disconnect()
					end
					ball:Destroy()
					return
				end
				local p = from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 6, 0)
				ball.Position = p
			end)
		end)
	end
	task.delay(2.8, function()
		local back = TweenInfo.new(0.25)
		TweenService:Create(body, back, { CFrame = hidden }):Play()
		TweenService:Create(head, back, { CFrame = hidden * CFrame.new(0, 1.6, 0) }):Play()
		TweenService:Create(cap, back, { CFrame = hidden * CFrame.new(0, 2.5, 0) }):Play()
		TweenService:Create(fist, back, { CFrame = hidden * CFrame.new(1.4, 1.2, 0) }):Play()
		task.wait(0.3)
		window.Color = oldColor
		folder:Destroy()
	end)
end

-- 매 프레임 / 주기 처리 -----------------------------------------------------
local nextPedTalk = 0
local nextResidentTalk = 0
local tick = 0

RunService.Heartbeat:Connect(function(dt: number)
	-- 차 움직이기
	for _, car in cars do
		local road = car.road
		local L = road.Size.Z
		car.t += car.speed * dt / L * car.dirSign
		if car.t > 1 then
			car.t -= 1
		elseif car.t < 0 then
			car.t += 1
		end
		local cf = road.CFrame * CFrame.new(car.lane, 0.2, (car.t - 0.5) * L)
		if car.dirSign < 0 then
			cf = cf * CFrame.Angles(0, math.pi, 0)
		end
		for _, item in car.parts do
			item.part.CFrame = cf * item.offset
		end
	end

	tick += dt
	if tick < 0.1 then
		return
	end
	tick = 0
	local root = getRoot()
	if not root then
		return
	end
	local me = root.Position
	local now = os.clock()

	-- 거리 사람들: 가까우면 쳐다보고, 손가락질하고, 가끔 한마디
	for _, person in people do
		local hp = person.head.Position
		local dx, dz = me.X - hp.X, me.Z - hp.Z
		local flatDist = math.sqrt(dx * dx + dz * dz)
		local above = me.Y - hp.Y
		if flatDist < 60 and above > 6 then
			person.head.CFrame = person.head.CFrame:Lerp(CFrame.lookAt(hp, me), 0.35)
			if person.pointing and person.arm and person.armRest then
				local shoulder = (person.armRest * CFrame.new(0, 1.1, 0)).Position
				local aim = CFrame.lookAt(shoulder, me) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, -1.1, 0)
				person.arm.CFrame = person.arm.CFrame:Lerp(aim, 0.35)
			end
			if flatDist < 36 and now > person.nextTalk and now > nextPedTalk and rng:NextNumber() < 0.25 then
				person.nextTalk = now + 14
				nextPedTalk = now + 2.2
				say(person.head, PEDESTRIAN_LINES[rng:NextInteger(1, #PEDESTRIAN_LINES)], 2.2)
			end
		elseif flatDist < 120 then
			person.head.CFrame = person.head.CFrame:Lerp(person.headRest, 0.2)
			if person.arm and person.armRest then
				person.arm.CFrame = person.arm.CFrame:Lerp(person.armRest, 0.2)
			end
		end
	end

	-- 집주인: 내가 그 집 지붕 위(창문보다 높이)를 지나갈 때
	if now > nextResidentTalk then
		for _, r in residents do
			local wp = r.window.Position
			local dx, dz = me.X - wp.X, me.Z - wp.Z
			local d = math.sqrt(dx * dx + dz * dz)
			local above = me.Y - wp.Y
			if d < 20 and above > 3 and above < 26 and now > r.nextTalk then
				r.nextTalk = now + 30
				nextResidentTalk = now + 4
				task.spawn(residentPopOut, r.window, me)
				break
			end
		end
	end
end)
