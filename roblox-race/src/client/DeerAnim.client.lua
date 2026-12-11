--!strict
-- 루돌프 다리 움직이기 + 루돌프를 탄 동안 내 캐릭터는 앉은 자세
-- (다리는 서버가 Motor6D "Gallop"으로 붙여요. 움직임은 각자 화면에서 계산해요)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- 화면에 있는 모든 루돌프 다리 찾기 (캐릭터에 Mount 모델이 붙었을 때만)
local motors: { Motor6D } = {}
local function rescan()
	table.clear(motors)
	for _, p in Players:GetPlayers() do
		local mount = p.Character and p.Character:FindFirstChild("Mount")
		if mount then
			for _, d in mount:GetDescendants() do
				if d:IsA("Motor6D") and d.Name == "Gallop" then
					table.insert(motors, d)
				end
			end
		end
	end
end

local scanAt = 0
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if t - scanAt > 0.5 then
		scanAt = t
		rescan()
	end
	for _, m in motors do
		if m.Parent then
			local model = m:FindFirstAncestorOfClass("Model")
			local pose = model and model:GetAttribute("Pose")
			local phase = m:GetAttribute("Phase")
			local ph = if typeof(phase) == "number" then phase else 0
			if pose == "run" then
				-- 달리기: 빠르게 앞뒤로 크게
				m.Transform = CFrame.Angles(math.sin(t * 15 + ph) * 0.75, 0, 0)
			else
				-- 날기: 천천히 살랑살랑
				m.Transform = CFrame.Angles(math.sin(t * 5 + ph) * 0.25, 0, 0)
			end
		end
	end
end)

-- 루돌프를 타면 앉은 자세 (캐릭터 기본 앉기 동작을 빌려 써요)
local sitTrack: AnimationTrack? = nil
local function updateSit()
	local riding = player:GetAttribute("Riding") == true or player:GetAttribute("Flying") == true
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if riding and humanoid and not sitTrack then
		local animate = character and character:FindFirstChild("Animate")
		local sit = animate and animate:FindFirstChild("sit")
		local anim = sit and sit:FindFirstChildOfClass("Animation")
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if anim and animator then
			local track = animator:LoadAnimation(anim)
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = true
			track:Play(0.15)
			sitTrack = track
		end
	elseif not riding and sitTrack then
		sitTrack:Stop(0.2)
		sitTrack = nil
	end
end
player:GetAttributeChangedSignal("Riding"):Connect(updateSit)
player:GetAttributeChangedSignal("Flying"):Connect(updateSit)
player.CharacterAdded:Connect(function()
	sitTrack = nil
end)
