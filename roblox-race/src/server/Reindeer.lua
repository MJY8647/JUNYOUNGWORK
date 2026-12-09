--!strict
-- 루돌프 하늘길 (서버)
--  - 지붕 위 "루돌프 방울"을 먹으면 HasReindeer = true
--  - 썰매 발판에 닿으면 클라이언트가 "FlyStart"를 보내고, 서버가 루돌프를 캐릭터 밑에 붙여요 (모두에게 보여요)
--  - 하늘에서 썰매를 먹으면 "Sleigh": 루돌프가 앞에서 썰매를 끌어요 (더 빨라요)
--  - 착지하면 "FlyEnd": 탈것을 떼요
-- 레이스 중인 사람만 (RaceServer가 Racing 속성을 켜고 꺼요)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reindeer = {}

local BROWN = Color3.fromRGB(120, 78, 48)
local DARK = Color3.fromRGB(80, 52, 32)
local RED = Color3.fromRGB(200, 36, 40)
local GOLD = Color3.fromRGB(255, 205, 90)

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	return model and Players:GetPlayerFromCharacter(model) or nil
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function clearMount(player: Player)
	local character = player.Character
	local old = character and character:FindFirstChild("Mount")
	if old then
		old:Destroy()
	end
end

-- 탈것 부품 하나 붙이기 (root 기준 offset)
local function attach(model: Model, root: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = root.CFrame * offset
	p.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = p
	weld.Parent = p
	return p
end

-- 루돌프 한 마리 (base = 몸통 가운데 기준, k = 크기 배율)
local function buildDeer(model: Model, root: BasePart, base: CFrame, k: number?)
	local scale = k or 1
	local function at(name: string, size: Vector3, rel: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
		local cf = base * CFrame.new(rel.Position * scale) * rel.Rotation
		return attach(model, root, name, size * scale, cf, color, material, shape)
	end
	at("DeerBody", Vector3.new(2.6, 2.6, 5.6), CFrame.new(), BROWN)
	at("DeerNeck", Vector3.new(1.2, 2.4, 1.2), CFrame.new(0, 1.4, -2.6) * CFrame.Angles(math.rad(25), 0, 0), BROWN)
	at("DeerHead", Vector3.new(1.6, 1.6, 2.4), CFrame.new(0, 2.6, -3.6), BROWN)
	local nose = at("DeerNose", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 2.4, -4.9), RED, Enum.Material.Neon, Enum.PartType.Ball)
	local glow = Instance.new("PointLight")
	glow.Color = RED
	glow.Range = 12
	glow.Parent = nose
	for _, sx in { -1, 1 } do
		at("DeerAntler", Vector3.new(0.3, 2.2, 0.3), CFrame.new(sx * 0.6, 4, -3.4) * CFrame.Angles(0, 0, math.rad(-sx * 25)), DARK)
		at("DeerAntlerTip", Vector3.new(0.3, 1.2, 0.3), CFrame.new(sx * 1.2, 4.6, -3.2) * CFrame.Angles(math.rad(30), 0, math.rad(-sx * 50)), DARK)
		-- 날아가는 자세: 다리를 앞뒤로 뻗어요
		at("DeerLegFront", Vector3.new(0.6, 2.6, 0.6), CFrame.new(sx * 0.8, -1.4, -2.4) * CFrame.Angles(math.rad(60), 0, 0), BROWN)
		at("DeerLegBack", Vector3.new(0.6, 2.6, 0.6), CFrame.new(sx * 0.8, -1.4, 2.2) * CFrame.Angles(math.rad(-60), 0, 0), BROWN)
	end
	-- 반짝이 꼬리
	local body = model:FindFirstChild("DeerBody")
	if body then
		local att = Instance.new("Attachment")
		att.Parent = body
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(GOLD)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new(0.5 * scale, 0)
		sparkle.Lifetime = NumberRange.new(0.6, 1)
		sparkle.Rate = 40
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(40, 40)
		sparkle.Parent = att
	end
end

-- 방울을 먹으면 작은 루돌프가 어깨 옆에서 같이 날아요 (이륙할 때까지, 다른 사람에게도 보여요)
local function clearBuddy(player: Player)
	local character = player.Character
	local old = character and character:FindFirstChild("DeerBuddy")
	if old then
		old:Destroy()
	end
end

local function addBuddy(player: Player)
	local root = getRoot(player)
	if not root then
		return
	end
	clearBuddy(player)
	local model = Instance.new("Model")
	model.Name = "DeerBuddy"
	buildDeer(model, root, CFrame.new(3.4, 2.2, 0.6), 0.42)
	model.Parent = player.Character
end

local function mountReindeer(player: Player)
	local root = getRoot(player)
	if not root then
		return
	end
	clearMount(player)
	local model = Instance.new("Model")
	model.Name = "Mount"
	-- 캐릭터가 등에 올라탄 모습: 몸통이 캐릭터 엉덩이 아래
	buildDeer(model, root, CFrame.new(0, -2.6, -0.4))
	model.Parent = player.Character
end

local function mountSleigh(player: Player)
	local root = getRoot(player)
	if not root then
		return
	end
	clearMount(player)
	local model = Instance.new("Model")
	model.Name = "Mount"
	-- 썰매: 캐릭터가 앉아 있고, 루돌프가 앞에서 끌어요
	attach(model, root, "SleighBody", Vector3.new(4.4, 2.2, 6.4), CFrame.new(0, -3, 0.4), RED)
	attach(model, root, "SleighBack", Vector3.new(4.4, 3, 1), CFrame.new(0, -1.4, 3.2), RED)
	attach(model, root, "SleighFront", Vector3.new(4.4, 1.6, 1), CFrame.new(0, -1.8, -2.6) * CFrame.Angles(math.rad(-20), 0, 0), RED)
	for _, sx in { -1, 1 } do
		attach(model, root, "SleighRunner", Vector3.new(0.4, 0.4, 8), CFrame.new(sx * 1.8, -4.4, 0), GOLD, Enum.Material.Neon)
		attach(model, root, "SleighRein", Vector3.new(0.15, 0.15, 7), CFrame.new(sx * 0.7, -2.2, -6.2), GOLD, Enum.Material.Neon)
	end
	attach(model, root, "SleighGift", Vector3.new(1.6, 1.6, 1.6), CFrame.new(1, -1.2, 2.4), Color3.fromRGB(30, 110, 64))
	buildDeer(model, root, CFrame.new(0, -2.2, -11))
	model.Parent = player.Character
end

function Reindeer.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local action = Instance.new("RemoteEvent")
	action.Name = "RaceAction"
	action.Parent = remotes

	local function onBell(_bell: BasePart, hit: BasePart)
		local player = playerFromHit(hit)
		if player and player:GetAttribute("Racing") == true and player:GetAttribute("HasReindeer") ~= true then
			player:SetAttribute("HasReindeer", true)
			addBuddy(player)
		end
	end
	local function hook(inst: Instance)
		if inst:IsA("BasePart") then
			inst.Touched:Connect(function(hit)
				onBell(inst, hit)
			end)
		end
	end
	for _, b in CollectionService:GetTagged("ReindeerPickup") do
		hook(b)
	end
	CollectionService:GetInstanceAddedSignal("ReindeerPickup"):Connect(hook)

	action.OnServerEvent:Connect(function(player: Player, what: any)
		if what == "FlyStart" then
			if player:GetAttribute("Racing") == true and player:GetAttribute("HasReindeer") == true and player:GetAttribute("Flying") ~= true then
				player:SetAttribute("Flying", true)
				clearBuddy(player)
				mountReindeer(player)
			end
		elseif what == "Sleigh" then
			if player:GetAttribute("Flying") == true and player:GetAttribute("HasSleigh") ~= true then
				player:SetAttribute("HasSleigh", true)
				mountSleigh(player)
			end
		elseif what == "FlyEnd" then
			Reindeer.Reset(player)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			player:SetAttribute("Flying", false)
			player:SetAttribute("HasSleigh", false)
		end)
	end)
end

-- 레이스 시작·끝, 착지 때 상태와 탈것을 지워요
function Reindeer.Reset(player: Player)
	player:SetAttribute("HasReindeer", false)
	player:SetAttribute("HasSleigh", false)
	player:SetAttribute("Flying", false)
	clearMount(player)
	clearBuddy(player)
end

return Reindeer
