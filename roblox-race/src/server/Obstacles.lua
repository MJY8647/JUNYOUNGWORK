--!strict
-- 서버에서 돌아가는 장애물: 쿠키 발판(밟으면 흔들리다 떨어짐)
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

function Obstacles.Start()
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
