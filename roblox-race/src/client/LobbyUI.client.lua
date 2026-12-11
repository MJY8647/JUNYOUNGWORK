--!strict
-- 로비 화면: 오른쪽 아래 '준비 완료' 버튼, 왼쪽 아래 '파티' 버튼(우리끼리 방)
-- 레이스 중에는 숨겨요

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local lobbyAction = remotes:WaitForChild("LobbyAction") :: RemoteEvent
local board = ReplicatedStorage:WaitForChild("PartyBoard") :: Folder

local GREEN = Color3.fromRGB(38, 150, 82)
local RED = Color3.fromRGB(190, 40, 46)
local GRAY = Color3.fromRGB(110, 116, 130)
local NAVY = Color3.fromRGB(34, 44, 72)
local CREAM = Color3.fromRGB(255, 244, 222)

local gui = Instance.new("ScreenGui")
gui.Name = "LobbyUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function round(inst: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
end

local function button(parent: Instance, text: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.TextColor3 = CREAM
	b.Font = Enum.Font.GothamBlack
	b.TextScaled = true
	b.Text = text
	b.AutoButtonColor = true
	b.Parent = parent
	round(b, 14)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = b
	return b
end

local function maxSize(inst: Instance, w: number, h: number)
	local s = Instance.new("UISizeConstraint")
	s.MaxSize = Vector2.new(w, h)
	s.Parent = inst
end

-- 준비 완료 버튼
local readyBtn = button(gui, "준비 완료!", GREEN)
readyBtn.Name = "Ready"
readyBtn.AnchorPoint = Vector2.new(1, 1)
readyBtn.Position = UDim2.fromScale(0.97, 0.95)
readyBtn.Size = UDim2.fromScale(0.3, 0.13)
maxSize(readyBtn, 280, 90)

-- 친구랑 같이하기 버튼: 준비 버튼 바로 위, 크게 (왼쪽 아래는 폰 이동 조이스틱에 가려져요)
local partyBtn = button(gui, "👫 친구랑 같이하기", RED)
partyBtn.Name = "PartyOpen"
partyBtn.AnchorPoint = Vector2.new(1, 1)
partyBtn.Position = UDim2.fromScale(0.97, 0.8)
partyBtn.Size = UDim2.fromScale(0.3, 0.1)
maxSize(partyBtn, 280, 70)
local partyStroke = Instance.new("UIStroke")
partyStroke.Color = Color3.fromRGB(255, 220, 120)
partyStroke.Thickness = 3
partyStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
partyStroke.Parent = partyBtn
task.spawn(function()
	-- 눈에 띄게 테두리가 깜빡여요
	while partyBtn.Parent do
		partyStroke.Transparency = if partyStroke.Transparency < 0.5 then 0.85 else 0
		task.wait(0.6)
	end
end)

-- 알림
local notice = Instance.new("TextLabel")
notice.AnchorPoint = Vector2.new(0.5, 1)
notice.Position = UDim2.fromScale(0.5, 0.8)
notice.Size = UDim2.fromScale(0.8, 0.06)
notice.BackgroundTransparency = 1
notice.TextColor3 = Color3.fromRGB(255, 236, 140)
notice.TextStrokeTransparency = 0.2
notice.Font = Enum.Font.GothamBold
notice.TextScaled = true
notice.Text = ""
notice.Parent = gui
maxSize(notice, 700, 44)
local noticeToken = 0
local function showNotice(text: string)
	noticeToken += 1
	local token = noticeToken
	notice.Text = text
	task.delay(4, function()
		if noticeToken == token then
			notice.Text = ""
		end
	end)
end

-- 파티 창
local panel = Instance.new("Frame")
panel.Name = "PartyPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.62, 0.72)
panel.BackgroundColor3 = NAVY
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
round(panel, 16)
maxSize(panel, 420, 440)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 34)
title.Position = UDim2.fromOffset(8, 6)
title.BackgroundTransparency = 1
title.TextColor3 = CREAM
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.Text = "친구랑 같이하기"
title.Parent = panel

local howTo = Instance.new("TextLabel")
howTo.Size = UDim2.new(1, -16, 0, 34)
howTo.Position = UDim2.fromOffset(8, 40)
howTo.BackgroundTransparency = 1
howTo.TextColor3 = Color3.fromRGB(200, 214, 240)
howTo.Font = Enum.Font.Gotham
howTo.TextScaled = true
howTo.TextWrapped = true
howTo.Text = "① 파티 만들기 → ② 친구 초대 → ③ 친구가 '참가' → ④ 파티장이 '우리끼리 출발'\n다른 사람은 못 들어오는 우리끼리 방으로 같이 이동해요"
howTo.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(8, 80)
list.Size = UDim2.new(1, -16, 1, -146)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local actions = Instance.new("Frame")
actions.Position = UDim2.new(0, 8, 1, -60)
actions.Size = UDim2.new(1, -16, 0, 52)
actions.BackgroundTransparency = 1
actions.Parent = panel
local actionLayout = Instance.new("UIListLayout")
actionLayout.FillDirection = Enum.FillDirection.Horizontal
actionLayout.Padding = UDim.new(0, 6)
actionLayout.Parent = actions

---------------------------------------------------------------------
type PartyInfo = { id: number, leader: string, leaderId: number, names: { string }, ids: { number } }

local function readParties(): { PartyInfo }
	local out: { PartyInfo } = {}
	for _, value in board:GetAttributes() do
		if typeof(value) == "string" then
			local ok, data = pcall(function()
				return HttpService:JSONDecode(value)
			end)
			if ok and typeof(data) == "table" then
				table.insert(out, data :: any)
			end
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

local function clearChildren(parent: Instance)
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function row(text: string, order: number): Frame
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.Size = UDim2.new(1, -8, 0, 44)
	f.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	f.BackgroundTransparency = 0.88
	f.Parent = list
	round(f, 10)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0.66, -8, 1, -8)
	l.Position = UDim2.fromOffset(8, 4)
	l.BackgroundTransparency = 1
	l.TextColor3 = CREAM
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.Text = text
	l.Parent = f
	return f
end

local function actionButton(text: string, color: Color3, onClick: () -> ())
	local b = button(actions, text, color)
	b.Size = UDim2.new(0.32, -4, 1, 0)
	b.Activated:Connect(onClick)
end

local function invite()
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and can then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	else
		showNotice("지금은 초대 창을 열 수 없어요 (게시된 게임에서 돼요)")
	end
end

local function refresh()
	clearChildren(list)
	clearChildren(actions)
	local myId = player:GetAttribute("PartyId")
	local parties = readParties()
	if typeof(myId) == "number" then
		local mine: PartyInfo? = nil
		for _, p in parties do
			if p.id == myId then
				mine = p
			end
		end
		if mine then
			title.Text = mine.leader .. "님의 파티 (" .. #mine.names .. "명)"
			for i, name in mine.names do
				row((if mine.ids[i] == mine.leaderId then "👑 " else "• ") .. name, i)
			end
			if mine.leaderId == player.UserId then
				actionButton("우리끼리 출발", GREEN, function()
					lobbyAction:FireServer("PartyGo")
				end)
			end
			actionButton("친구 초대", RED, invite)
			actionButton("파티 나가기", GRAY, function()
				lobbyAction:FireServer("PartyLeave")
			end)
			return
		end
	end
	title.Text = "친구랑 같이하기"
	if #parties == 0 then
		row("아직 파티가 없어요. '파티 만들기'를 눌러 보세요!", 1)
	end
	for i, p in parties do
		local f = row(p.leader .. "님 파티 · " .. #p.names .. "명", i)
		local join = button(f, "참가", GREEN)
		join.AnchorPoint = Vector2.new(1, 0.5)
		join.Position = UDim2.new(1, -4, 0.5, 0)
		join.Size = UDim2.new(0.32, 0, 1, -8)
		local id = p.id
		join.Activated:Connect(function()
			lobbyAction:FireServer("PartyJoin", id)
		end)
	end
	actionButton("파티 만들기", GREEN, function()
		lobbyAction:FireServer("PartyCreate")
	end)
	actionButton("친구 초대", RED, invite)
	actionButton("닫기", GRAY, function()
		panel.Visible = false
	end)
end

-- 우리끼리 방에 들어와 있으면 위쪽에 표시
local partyChip = Instance.new("TextLabel")
partyChip.AnchorPoint = Vector2.new(1, 1)
partyChip.Position = UDim2.fromScale(0.97, 0.8)
partyChip.Size = UDim2.fromScale(0.3, 0.07)
partyChip.BackgroundColor3 = Color3.fromRGB(30, 110, 64)
partyChip.TextColor3 = CREAM
partyChip.Font = Enum.Font.GothamBold
partyChip.TextScaled = true
partyChip.Text = "🎄 우리끼리 방이에요"
partyChip.Visible = false
partyChip.Parent = gui
round(partyChip, 12)
maxSize(partyChip, 280, 50)

---------------------------------------------------------------------
local function updateReady()
	local ready = player:GetAttribute("Ready") == true
	readyBtn.Text = if ready then "준비 취소" else "준비 완료!"
	readyBtn.BackgroundColor3 = if ready then GRAY else GREEN
end

local function updateVisible()
	local racing = player:GetAttribute("Racing") == true
	local partyServer = board:GetAttribute("PartyServer") == true
	readyBtn.Visible = not racing
	partyBtn.Visible = not racing and not partyServer
	partyChip.Visible = not racing and partyServer
	if racing or partyServer then
		panel.Visible = false
	end
end

readyBtn.Activated:Connect(function()
	lobbyAction:FireServer("Ready", player:GetAttribute("Ready") ~= true)
end)
partyBtn.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		refresh()
	end
end)

lobbyAction.OnClientEvent:Connect(function(kind: string, text: any)
	if kind == "Notice" and typeof(text) == "string" then
		showNotice(text)
	end
end)

player:GetAttributeChangedSignal("Ready"):Connect(updateReady)
player:GetAttributeChangedSignal("Racing"):Connect(updateVisible)
player:GetAttributeChangedSignal("PartyId"):Connect(refresh)
board.AttributeChanged:Connect(function()
	if panel.Visible then
		refresh()
	end
	updateVisible()
end)
updateReady()
updateVisible()
