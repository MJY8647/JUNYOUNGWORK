--!strict
-- 화면 UI: 상단 안내, 카운트다운, 타이머, 결과표. 폰에서도 잘 보이게 큰 글씨로 만들어요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local States = Config.States
local C = Config.Colors

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local raceState = remotes:WaitForChild("RaceState") :: RemoteEvent

---------------------------------------------------------------------
-- UI 만들기
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "RaceUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(parent: Instance, name: string): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.TextColor3 = C.Text
	l.Text = ""
	l.Parent = parent
	return l
end

local function maxSize(parent: Instance, w: number, h: number)
	local s = Instance.new("UISizeConstraint")
	s.MaxSize = Vector2.new(w, h)
	s.Parent = parent
end

-- 상단 안내 배너
local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.fromScale(0.5, 0.02)
banner.Size = UDim2.fromScale(0.8, 0.09)
banner.BackgroundColor3 = C.Panel
banner.BackgroundTransparency = 0.1
banner.Parent = gui
corner(banner, 14)
maxSize(banner, 640, 64)
local bannerText = label(banner, "Text")
bannerText.Size = UDim2.new(1, -20, 1, -12)
bannerText.Position = UDim2.fromOffset(10, 6)
bannerText.Text = Config.GameName

-- 타이머
local timer = label(gui, "Timer")
timer.AnchorPoint = Vector2.new(0.5, 0)
timer.Position = UDim2.fromScale(0.5, 0.12)
timer.Size = UDim2.fromScale(0.4, 0.07)
timer.TextColor3 = Color3.new(1, 1, 1)
timer.TextStrokeTransparency = 0.3
maxSize(timer, 320, 52)

-- 가운데 큰 글씨 (카운트다운, 출발, 내 순위)
local big = label(gui, "Big")
big.AnchorPoint = Vector2.new(0.5, 0.5)
big.Position = UDim2.fromScale(0.5, 0.4)
big.Size = UDim2.fromScale(0.7, 0.22)
big.TextColor3 = C.Gold
big.TextStrokeTransparency = 0
big.TextStrokeColor3 = C.Panel
maxSize(big, 700, 180)

-- 잠깐 뜨는 알림 (체크포인트 등)
local toast = label(gui, "Toast")
toast.AnchorPoint = Vector2.new(0.5, 0.5)
toast.Position = UDim2.fromScale(0.5, 0.6)
toast.Size = UDim2.fromScale(0.9, 0.07)
toast.TextColor3 = C.Accent
toast.TextStrokeTransparency = 0.2
maxSize(toast, 720, 50)

-- 결과 패널
local results = Instance.new("Frame")
results.Name = "Results"
results.AnchorPoint = Vector2.new(0.5, 0.5)
results.Position = UDim2.fromScale(0.5, 0.55)
results.Size = UDim2.fromScale(0.85, 0.7)
results.BackgroundColor3 = C.Text
results.Visible = false
results.Parent = gui
corner(results, 18)
maxSize(results, 520, 460)

local resultsTitle = label(results, "Title")
resultsTitle.Size = UDim2.new(1, -20, 0.16, 0)
resultsTitle.Position = UDim2.new(0, 10, 0.02, 0)
resultsTitle.TextColor3 = C.Panel

local resultsSub = label(results, "Sub")
resultsSub.Size = UDim2.new(1, -20, 0.09, 0)
resultsSub.Position = UDim2.new(0, 10, 0.18, 0)
resultsSub.TextColor3 = C.Wood

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Size = UDim2.new(1, -20, 0.7, 0)
list.Position = UDim2.new(0, 10, 0.28, 0)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = results
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

-- 기록창 닫기 버튼 (로비로 돌아가면 저절로도 닫혀요)
local closeResults = Instance.new("TextButton")
closeResults.Name = "Close"
closeResults.AnchorPoint = Vector2.new(1, 0)
closeResults.Position = UDim2.new(1, -8, 0, 8)
closeResults.Size = UDim2.fromOffset(44, 44)
closeResults.BackgroundColor3 = C.Danger
closeResults.TextColor3 = C.Text
closeResults.Font = Enum.Font.GothamBlack
closeResults.TextScaled = true
closeResults.Text = "X"
closeResults.ZIndex = 5
closeResults.Parent = results
corner(closeResults, 22)
closeResults.Activated:Connect(function()
	results.Visible = false
end)

---------------------------------------------------------------------
-- 도우미
---------------------------------------------------------------------
local function formatTime(seconds: number?): string
	if not seconds then
		return "--:--"
	end
	local m = math.floor(seconds / 60)
	local s = seconds - m * 60
	return string.format("%d:%05.2f", m, s)
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function modeLabel(mode: string?): string
	return (mode and (Config.ModeLabels :: any)[mode]) or ""
end

local bigToken = 0
local function showBig(text: string, seconds: number?)
	bigToken += 1
	local token = bigToken
	big.Text = text
	big.TextTransparency = 0
	big.TextStrokeTransparency = 0
	big.Size = UDim2.fromScale(0.5, 0.16)
	TweenService:Create(big, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromScale(0.7, 0.22) }):Play()
	if seconds then
		task.delay(seconds, function()
			if token == bigToken then
				big.Text = ""
			end
		end)
	end
end

local toastToken = 0
local function showToast(text: string, seconds: number?)
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.TextTransparency = 0
	task.delay(seconds or 1.5, function()
		if token == toastToken then
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		end
	end)
end

local function addRow(order: number, left: string, right: string, highlight: boolean, color: Color3?)
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -8, 0, 40)
	row.BackgroundColor3 = if highlight then C.Gold else (color or Color3.fromRGB(255, 255, 255))
	row.Parent = list
	corner(row, 10)
	local l = label(row, "Left")
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = C.Panel
	l.Size = UDim2.new(0.68, -10, 1, -10)
	l.Position = UDim2.fromOffset(10, 5)
	l.Text = left
	local r = label(row, "Right")
	r.TextXAlignment = Enum.TextXAlignment.Right
	r.TextColor3 = C.Panel
	r.Size = UDim2.new(0.32, -10, 1, -10)
	r.Position = UDim2.new(0.68, 0, 0, 5)
	r.Text = right
end

local function clearRows()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

---------------------------------------------------------------------
-- 상태 처리
---------------------------------------------------------------------
local intermissionEndsAt: number? = nil
local intermissionMode: string? = nil
local raceStartedAt: number? = nil
local hurryEndsAt: number? = nil
local myFinishTime: number? = nil
local resultsShownAt = 0

local function resetTimers()
	intermissionEndsAt = nil
	raceStartedAt = nil
	hurryEndsAt = nil
end

local handlers: { [string]: (any) -> () } = {}

handlers[States.Waiting] = function(data)
	resetTimers()
	results.Visible = false
	bannerText.Text = if data and data.text then data.text else "친구를 기다리는 중..."
	timer.Text = ""
end

handlers[States.Intermission] = function(data)
	resetTimers()
	results.Visible = false
	intermissionEndsAt = data.endsAt
	intermissionMode = data.mode
	timer.Text = ""
	big.Text = ""
end

handlers[States.Countdown] = function(data)
	resetTimers()
	results.Visible = false
	myFinishTime = nil
	local myTeam = data.teams and data.teams[tostring(player.UserId)]
	if myTeam then
		bannerText.Text = modeLabel(data.mode) .. " · 나는 " .. myTeam
	else
		bannerText.Text = modeLabel(data.mode) .. " 준비!"
	end
	showBig(tostring(data.count))
	if data.count == Config.CountdownTime then
		local touch = game:GetService("UserInputService").TouchEnabled
		showToast(if touch
			then "살짝 좌우로 밀기 = 줄 바꾸기 (계속 밀면 두 줄) · 탭 또는 위로 밀기 = 점프"
			else "스페이스 = 점프 (한 번 더 = 2단 점프) · A/D = 줄 바꾸기", Config.CountdownTime + 2)
	end
end

handlers[States.Racing] = function(data)
	resetTimers()
	raceStartedAt = data.startedAt
	bannerText.Text = modeLabel(data.mode) .. " · 결승선까지 달려요!"
	showBig("출발!", 1)
end

handlers.Hurry = function(data)
	hurryEndsAt = data.endsAt
end

handlers.Checkpoint = function(data)
	showToast("체크포인트 " .. tostring(data.index) .. " 저장!")
end

handlers[States.PlayerFinished] = function(data)
	if data.userId == player.UserId then
		myFinishTime = data.time
		showBig(tostring(data.rank) .. "등 도착!", 3)
	else
		showToast(data.name .. " " .. tostring(data.rank) .. "등 도착!")
	end
end

handlers[States.Results] = function(data)
	resetTimers()
	timer.Text = ""
	big.Text = ""
	clearRows()
	results.Visible = true
	resultsShownAt = os.clock()
	task.delay(Config.ResultsTime + 1, function()
		if os.clock() - resultsShownAt >= Config.ResultsTime then
			results.Visible = false
		end
	end)

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	if data.mode == Config.Modes.Team and data.teamScores then
		resultsTitle.Text = if data.winnerTeam then data.winnerTeam .. " 승리!" else "무승부!"
		local parts = {}
		for name, score in data.teamScores do
			table.insert(parts, name .. " " .. tostring(score) .. "점")
		end
		table.sort(parts)
		resultsSub.Text = table.concat(parts, "  vs  ")
	elseif data.mode == Config.Modes.TimeTrial then
		resultsTitle.Text = if data.newBest then "새 최고 기록!" else "타임어택 결과"
		resultsSub.Text = "내 최고 기록 " .. formatTime(data.best)
	else
		local first = data.rows[1]
		resultsTitle.Text = if first and first.rank then first.name .. " 우승!" else "아무도 도착 못 했어요"
		resultsSub.Text = "개인전 결과"
	end

	for _, row in data.rows do
		local rankText = if row.rank then tostring(row.rank) .. "등  " else "완주 못함  "
		local teamText = if row.team then " (" .. row.team .. ")" else ""
		local right = formatTime(row.time)
		if data.mode == Config.Modes.Team then
			right = tostring(row.points) .. "점"
		end
		addRow(nextOrder(), rankText .. row.name .. teamText, right, row.name == player.DisplayName, nil)
	end

	bannerText.Text = "결과 발표"
end

raceState.OnClientEvent:Connect(function(state: string, data: any)
	local handler = handlers[state]
	if handler then
		handler(data or {})
	end
end)

-- 매 프레임 타이머 갱신
RunService.RenderStepped:Connect(function()
	local t = now()
	if intermissionEndsAt then
		local left = math.max(0, math.ceil(intermissionEndsAt - t))
		bannerText.Text = "모두 준비! " .. modeLabel(intermissionMode) .. " " .. left .. "초 뒤 출발"
	end
	if raceStartedAt then
		if myFinishTime then
			timer.Text = formatTime(myFinishTime)
		else
			timer.Text = formatTime(t - raceStartedAt)
		end
		if hurryEndsAt and not myFinishTime then
			local left = math.max(0, math.ceil(hurryEndsAt - t))
			bannerText.Text = "1등 도착! 남은 시간 " .. left .. "초"
		end
	end
end)
