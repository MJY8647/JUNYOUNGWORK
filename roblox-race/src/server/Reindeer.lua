--!strict
-- 루돌프 하늘길 (서버)
--  - 지붕 위 "루돌프 방울"을 먹으면 루돌프 등에 올라타요 (HasReindeer, Riding): 더 빠르고 더 높이 뛰어요
--  - 루돌프를 탄 채로 썰매 정류장에 닿으면 클라이언트가 "FlyStart"를 보내고,
--    서버가 썰매 + 앞에서 끄는 루돌프를 붙여요 (모두에게 보여요). 그때부터 하늘길을 날아요
--  - 착지하면 "FlyEnd": 탈것을 떼고 원래 속도로 돌아가요
-- 레이스 중인 사람만 (RaceServer가 Racing 속성을 켜고 꺼요)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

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
local function attach(model: Model, root: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, noWeld: boolean?): Part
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
	if not noWeld then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
	end
	return p
end

-- 루돌프 한 마리 (base = 몸통 가운데 기준, k = 크기 배율)
-- pose: "run" = 다리를 세워 달리는 자세(다리가 앞뒤로 움직여요), "fly" = 다리를 앞뒤로 뻗은 자세
local function buildDeer(model: Model, root: BasePart, base: CFrame, k: number?, pose: string?)
	local scale = k or 1
	local flying = pose ~= "run"
	-- 다리는 Motor6D로 붙여서 클라이언트(DeerAnim)가 흔들 수 있어요
	local function leg(name: string, hip: Vector3, angle: number, phase: number)
		local len = 2.6 * scale
		local hipCF = base * CFrame.new(hip * scale) * CFrame.Angles(angle, 0, 0)
		local p = attach(model, root, name, Vector3.new(0.6, 2.6, 0.6) * scale, hipCF * CFrame.new(0, -len / 2, 0), BROWN, nil, nil, true)
		local motor = Instance.new("Motor6D")
		motor.Name = "Gallop"
		motor.Part0 = root
		motor.Part1 = p
		motor.C0 = hipCF
		motor.C1 = CFrame.new(0, len / 2, 0)
		motor:SetAttribute("Phase", phase)
		motor.Parent = p
	end
	local function at(name: string, size: Vector3, rel: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
		local cf = base * CFrame.new(rel.Position * scale) * rel.Rotation
		return attach(model, root, name, size * scale, cf, color, material, shape)
	end
	at("DeerBody", Vector3.new(2.6, 2.6, 5.6), CFrame.new(), BROWN)
	model:SetAttribute("Pose", if flying then "fly" else "run")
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
		local front = if flying then math.rad(60) else 0
		local back = if flying then math.rad(-60) else 0
		-- 앞다리 둘, 뒷다리 둘이 엇갈려 움직여요 (말처럼 달리는 느낌)
		leg("DeerLegFront", Vector3.new(sx * 0.8, -1, -2.2), front, if sx < 0 then 0 else 0.5)
		leg("DeerLegBack", Vector3.new(sx * 0.8, -1, 2.1), back, if sx < 0 then 3.14 else 3.64)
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

local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

-- 루돌프 등에서 내릴 때 원래 키·속도로
local function restoreRider(player: Player)
	local humanoid = getHumanoid(player)
	local baseHip = player:GetAttribute("BaseHipHeight")
	if humanoid and typeof(baseHip) == "number" then
		humanoid.HipHeight = baseHip
	end
	player:SetAttribute("BaseHipHeight", nil)
	player:SetAttribute("Riding", false)
	if humanoid and humanoid.WalkSpeed > 0 then
		humanoid.WalkSpeed = Config.WalkSpeed
		humanoid.JumpPower = Config.JumpPower
	end
end

-- 루돌프 등에 올라타 달리기: 루돌프가 캐릭터 밑에 붙고, 캐릭터가 그만큼 높아져요
local function mountRide(player: Player)
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid then
		return
	end
	clearMount(player)
	if player:GetAttribute("BaseHipHeight") == nil then
		player:SetAttribute("BaseHipHeight", humanoid.HipHeight)
	end
	local baseHip = player:GetAttribute("BaseHipHeight") :: number
	humanoid.HipHeight = baseHip + Config.RideHipLift
	local model = Instance.new("Model")
	model.Name = "Mount"
	buildDeer(model, root, CFrame.new(0, -1.5, -0.4), 1, "run")
	model.Parent = player.Character
	player:SetAttribute("Riding", true)
	if humanoid.WalkSpeed > 0 then
		humanoid.UseJumpPower = true
		humanoid.WalkSpeed = Config.RideSpeed
		humanoid.JumpPower = Config.RideJumpPower
	end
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
	buildDeer(model, root, CFrame.new(0, -2.2, -11), 1, "fly")
	model.Parent = player.Character
end

function Reindeer.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local action = Instance.new("RemoteEvent")
	action.Name = "RaceAction"
	action.Parent = remotes

	local function onBell(_bell: BasePart, hit: BasePart)
		local player = playerFromHit(hit)
		if player and player:GetAttribute("Racing") == true and player:GetAttribute("HasReindeer") ~= true and player:GetAttribute("Flying") ~= true then
			player:SetAttribute("HasReindeer", true)
			mountRide(player)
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
			-- 루돌프를 탄 채로 썰매 정류장에 왔을 때만: 썰매에 올라타 하늘로
			if player:GetAttribute("Racing") == true and player:GetAttribute("HasReindeer") == true and player:GetAttribute("Flying") ~= true then
				restoreRider(player)
				player:SetAttribute("Flying", true)
				player:SetAttribute("HasSleigh", true)
				mountSleigh(player)
			end
		elseif what == "FlyEnd" then
			Reindeer.Reset(player)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			-- 새 캐릭터에는 루돌프가 없어요
			player:SetAttribute("Flying", false)
			player:SetAttribute("HasSleigh", false)
			player:SetAttribute("HasReindeer", false)
			player:SetAttribute("Riding", false)
			player:SetAttribute("BaseHipHeight", nil :: any)
		end)
	end)
end

-- 레이스 시작·끝, 착지 때 상태와 탈것을 지워요
function Reindeer.Reset(player: Player)
	player:SetAttribute("HasReindeer", false)
	player:SetAttribute("HasSleigh", false)
	player:SetAttribute("Flying", false)
	clearMount(player)
	restoreRider(player)
end

return Reindeer
