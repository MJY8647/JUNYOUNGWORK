--!strict
-- Studio에서 테스트할 때만 왼쪽 아래에 상태를 보여줘요 (실제 게임에서는 안 보여요)
-- 화면이 이상하면 이 글자를 캡처해서 보내 주면 원인을 찾기 쉬워요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "StudioStatus"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0, 1)
label.Position = UDim2.new(0, 8, 1, -8)
label.Size = UDim2.fromOffset(330, 74)
label.BackgroundColor3 = Color3.new(0, 0, 0)
label.BackgroundTransparency = 0.4
label.TextColor3 = Color3.new(1, 1, 1)
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Font = Enum.Font.Code
label.TextSize = 14
label.Parent = gui

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.5 then
		return
	end
	elapsed = 0
	local server = if ReplicatedStorage:FindFirstChild("Remotes") then "O" else "X (서버 스크립트 확인)"
	local map = if workspace:FindFirstChild("Course") then "O" else "X"
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local where = "없음"
	if root and root:IsA("BasePart") then
		local p = root.Position
		where = string.format("있음 (%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
	end
	local cam = workspace.CurrentCamera
	label.Text = string.format(" 서버: %s  맵: %s\n 캐릭터: %s\n 카메라: %s", server, map, where, if cam then cam.CameraType.Name else "?")
end)
