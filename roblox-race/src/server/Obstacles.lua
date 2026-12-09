--!strict
-- 서버에서 돌아가는 장애물: 고드름 발판(밟으면 빨개졌다 떨어짐), 회전 막대(힌지 모터)
-- 점프대와 부스터는 캐릭터를 직접 움직여야 해서 클라이언트(ObstaclesClient)에서 처리해요.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Obstacles = {}

local WARN_TIME = 0.6
local GONE_TIME = 3

local function setupFallingTile(tile: BasePart)
	local busy = false
	local originalColor = tile.Color
	tile.Touched:Connect(function(hit)
		if busy then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		if not character or not Players:GetPlayerFromCharacter(character) then
			return
		end
		busy = true
		tile.Color = Config.Colors.Danger
		task.wait(WARN_TIME)
		tile.Transparency = 0.8
		tile.CanCollide = false
		task.wait(GONE_TIME)
		tile.Transparency = 0
		tile.CanCollide = true
		tile.Color = originalColor
		busy = false
	end)
end

-- 회전 막대: 보이지 않는 고정 축에 힌지 모터로 연결하고 물리로 돌려요
local function setupSpinner(bar: BasePart)
	if bar:FindFirstChildOfClass("HingeConstraint") then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "SpinnerAxis"
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.CFrame = CFrame.new(bar.Position)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Parent = bar.Parent

	-- 힌지는 Attachment의 X축을 중심으로 돌아요. X축을 위(세로)로 맞춰요.
	local pivot = CFrame.fromMatrix(bar.Position, Vector3.yAxis, Vector3.xAxis)
	local a0 = Instance.new("Attachment")
	a0.Parent = anchor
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
	local speed = bar:GetAttribute("SpinSpeed")
	hinge.AngularVelocity = if typeof(speed) == "number" then speed else 1.4
	hinge.Parent = bar

	bar.Anchored = false
	bar:SetNetworkOwner(nil)
end

function Obstacles.Start()
	for _, bar in CollectionService:GetTagged(Config.Tags.Spinner) do
		if bar:IsA("BasePart") then
			setupSpinner(bar)
		end
	end
	for _, tile in CollectionService:GetTagged(Config.Tags.FallingTile) do
		if tile:IsA("BasePart") then
			setupFallingTile(tile)
		end
	end
	CollectionService:GetInstanceAddedSignal(Config.Tags.FallingTile):Connect(function(tile)
		if tile:IsA("BasePart") then
			setupFallingTile(tile)
		end
	end)
end

return Obstacles
