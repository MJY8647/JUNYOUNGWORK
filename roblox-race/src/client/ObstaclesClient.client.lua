--!strict
-- 내 캐릭터에만 적용되는 장애물: 점프대(위로 튕김), 부스터(잠깐 빨라짐)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local lastJump = 0

local function myParts(hit: BasePart): (Humanoid?, BasePart?)
	local character = player.Character
	if not character or not hit:IsDescendantOf(character) then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function onJumpPad(pad: BasePart, hit: BasePart)
	local humanoid, root = myParts(hit)
	if not humanoid or not root or humanoid.WalkSpeed == 0 then
		return
	end
	if os.clock() - lastJump < 0.5 then
		return
	end
	lastJump = os.clock()
	local v = root.AssemblyLinearVelocity
	local power = pad:GetAttribute("Power")
	root.AssemblyLinearVelocity = Vector3.new(v.X, if typeof(power) == "number" then power else Config.JumpPadPower, v.Z)
end

local function onBooster(_pad: BasePart, hit: BasePart)
	local humanoid = myParts(hit)
	if not humanoid or humanoid.WalkSpeed == 0 then
		return
	end
	-- 속도는 달리기 조종(RunnerController)이 매 프레임 정해요. 여기서는 "언제까지 부스터"만 알려줘요
	Players.LocalPlayer:SetAttribute("BoostUntil", os.clock() + Config.BoostDuration)
end

local function bind(tag: string, handler: (BasePart, BasePart) -> ())
	local function hook(inst: Instance)
		if inst:IsA("BasePart") then
			inst.Touched:Connect(function(hit)
				handler(inst, hit)
			end)
		end
	end
	for _, inst in CollectionService:GetTagged(tag) do
		hook(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(hook)
end

bind(Config.Tags.JumpPad, onJumpPad)
bind(Config.Tags.Booster, onBooster)
