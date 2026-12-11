--!strict
-- 배경음악: 로비 / 레이스 / 루돌프 비행 중 세 곡을 상황에 맞게 부드럽게 바꿔 틀어요
-- 음악 번호는 Shared/Config.lua 의 Config.Music 에 넣어요 (비어 있으면 그 곡은 조용히 넘어가요)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local player = Players.LocalPlayer

local sounds: { [string]: Sound } = {}
local musicIds: { [string]: string } = Config.Music :: any
for key, id in musicIds do
	if typeof(id) == "string" and id ~= "" then
		local s = Instance.new("Sound")
		s.Name = "BGM_" .. key
		s.SoundId = id
		s.Looped = true
		s.Volume = 0
		s.Parent = SoundService
		sounds[key] = s
	end
end
if next(sounds) == nil then
	print("[스노우 루프 레이스] 배경음악 번호가 비어 있어요. Config.Music 에 음악 애셋 ID를 넣으면 나와요")
end

local current: string? = nil
local function play(key: string)
	if current == key then
		return
	end
	current = key
	for k, s in sounds do
		if k == key then
			if not s.IsPlaying then
				s:Play()
			end
			TweenService:Create(s, TweenInfo.new(1.2), { Volume = Config.MusicVolume }):Play()
		else
			local fade = TweenService:Create(s, TweenInfo.new(1.2), { Volume = 0 })
			fade.Completed:Connect(function()
				if current ~= k then
					s:Pause()
				end
			end)
			fade:Play()
		end
	end
end

local function update()
	if player:GetAttribute("Flying") == true and sounds.Sky then
		play("Sky")
	elseif player:GetAttribute("Racing") == true then
		play("Race")
	else
		play("Lobby")
	end
end

player:GetAttributeChangedSignal("Racing"):Connect(update)
player:GetAttributeChangedSignal("Flying"):Connect(update)
update()
