--!strict
-- 로비 (서버)
--  - 준비 완료: 로비에 있는 사람이 모두 준비하면 출발 (자동 출발 없음)
--  - 파티: 같은 서버에서 파티를 만들고 친구들이 참가 → 파티장이 "우리끼리 출발"을 누르면
--    파티원만 들어가는 전용 서버(예약 서버)로 함께 이동해요. 그 서버에는 다른 사람이 못 들어와요.
--    (예약 서버는 게임을 게시한 뒤 실제 Roblox에서만 돼요. Studio 테스트에서는 안내 문구만 나와요)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)

local Lobby = {}

-- 예약 서버(파티 전용 방)인지: 주인 없는 비공개 서버 = ReserveServer로 만든 서버
Lobby.IsPartyServer = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0

type Party = { id: number, leader: Player, members: { Player } }
local parties: { [number]: Party } = {}
local partyOf: { [Player]: number } = {}
local nextId = 1
local board: Folder
local event: RemoteEvent

local function notice(player: Player, text: string)
	event:FireClient(player, "Notice", text)
end

-- 파티 목록을 모두에게 보여 주는 게시판 (ReplicatedStorage.PartyBoard 속성, 값은 JSON)
local function publish(party: Party?, id: number)
	if not party then
		board:SetAttribute("P" .. id, nil)
		return
	end
	local names, ids = {}, {}
	for _, m in party.members do
		table.insert(names, m.DisplayName)
		table.insert(ids, m.UserId)
	end
	board:SetAttribute("P" .. id, HttpService:JSONEncode({
		id = id,
		leader = party.leader.DisplayName,
		leaderId = party.leader.UserId,
		names = names,
		ids = ids,
	}))
end

local function leaveParty(player: Player)
	local id = partyOf[player]
	if not id then
		return
	end
	partyOf[player] = nil
	player:SetAttribute("PartyId", nil)
	local party = parties[id]
	if not party then
		return
	end
	local idx = table.find(party.members, player)
	if idx then
		table.remove(party.members, idx)
	end
	if #party.members == 0 then
		parties[id] = nil
		publish(nil, id)
		return
	end
	if party.leader == player then
		party.leader = party.members[1]
		notice(party.leader, "파티장이 되었어요!")
	end
	publish(party, id)
end

local function joinParty(player: Player, id: number)
	local party = parties[id]
	if not party then
		notice(player, "없어진 파티예요")
		return
	end
	if #party.members >= Config.PartyMax then
		notice(player, "파티가 꽉 찼어요")
		return
	end
	leaveParty(player)
	table.insert(party.members, player)
	partyOf[player] = id
	player:SetAttribute("PartyId", id)
	publish(party, id)
end

local function createParty(player: Player)
	leaveParty(player)
	local id = nextId
	nextId += 1
	local party: Party = { id = id, leader = player, members = { player } }
	parties[id] = party
	partyOf[player] = id
	player:SetAttribute("PartyId", id)
	publish(party, id)
end

local function goPrivate(player: Player)
	local id = partyOf[player]
	local party = id and parties[id]
	if not party or party.leader ~= player then
		notice(player, "파티장만 출발할 수 있어요")
		return
	end
	local members = {}
	for _, m in party.members do
		if m.Parent and m:GetAttribute("Racing") ~= true then
			table.insert(members, m)
		end
	end
	if game.PlaceId == 0 or game:GetService("RunService"):IsStudio() then
		notice(player, "Studio(게시 전)에서는 전용 서버 이동이 안 돼요. 게임을 게시한 뒤 실제 Roblox에서 해 보세요")
		return
	end
	for _, m in members do
		notice(m, "파티 전용 방으로 이동 중...")
	end
	local ok, err = pcall(function()
		-- ShouldReserveServer: 새 전용 서버를 만들어 파티원 전원을 함께 보내요
		local options: any = Instance.new("TeleportOptions")
		options.ShouldReserveServer = true
		TeleportService:TeleportAsync(game.PlaceId, members, options)
	end)
	if not ok then
		warn("[스노우 루프 레이스] 파티 이동 실패: " .. tostring(err))
		for _, m in members do
			notice(m, "이동에 실패했어요. 잠시 뒤 다시 눌러 주세요")
		end
	end
end

function Lobby.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	event = Instance.new("RemoteEvent")
	event.Name = "LobbyAction"
	event.Parent = remotes

	board = Instance.new("Folder")
	board.Name = "PartyBoard"
	board:SetAttribute("PartyServer", Lobby.IsPartyServer)
	board.Parent = ReplicatedStorage

	event.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
		if action == "Ready" then
			if player:GetAttribute("Racing") ~= true then
				player:SetAttribute("Ready", arg == true)
			end
		elseif Lobby.IsPartyServer then
			-- 이미 우리끼리 방이에요: 파티 기능은 쓰지 않아요
			return
		elseif action == "PartyCreate" then
			createParty(player)
		elseif action == "PartyJoin" and typeof(arg) == "number" then
			joinParty(player, arg)
		elseif action == "PartyLeave" then
			leaveParty(player)
		elseif action == "PartyGo" then
			goPrivate(player)
		end
	end)

	Players.PlayerRemoving:Connect(leaveParty)
end

---------------------------------------------------------------------
-- 출발 대기: 준비한 사람 목록을 돌려줘요
---------------------------------------------------------------------
local function lobbyPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and player:GetAttribute("Racing") ~= true then
			table.insert(list, player)
		end
	end
	return list
end

local function readyOf(list: { Player }): { Player }
	local ready = {}
	for _, player in list do
		if player:GetAttribute("Ready") == true then
			table.insert(ready, player)
		end
	end
	return ready
end

-- broadcast(state, data): RaceServer의 방송 함수
function Lobby.WaitForStart(broadcast: (string, { [string]: any }?) -> (), modeFor: (number) -> string): { Player }
	local majoritySince: number? = nil
	while true do
		local all = lobbyPlayers()
		local ready = readyOf(all)
		local everyone = #ready > 0 and #ready == #all
		local majority = #ready >= 2 and #ready * 2 >= #all
		if majority and not everyone then
			majoritySince = majoritySince or os.clock()
		else
			majoritySince = nil
		end
		local timedOut = majoritySince ~= nil and os.clock() - (majoritySince :: number) >= Config.ReadyTimeout

		if everyone or timedOut then
			-- 출발 카운트다운. 그 사이 누가 준비를 취소하면 다시 기다려요
			local endsAt = workspace:GetServerTimeNow() + Config.ReadyCountdown
			broadcast(Config.States.Intermission, { endsAt = endsAt, mode = modeFor(#ready) })
			local cancelled = false
			local deadline = os.clock() + Config.ReadyCountdown
			while os.clock() < deadline do
				task.wait(0.25)
				local nowReady = readyOf(lobbyPlayers())
				if #nowReady == 0 or (#nowReady < #ready and not timedOut) then
					cancelled = true
					break
				end
			end
			if not cancelled then
				local final = readyOf(lobbyPlayers())
				if #final > 0 then
					return final
				end
			end
			majoritySince = nil
		else
			local text: string
			if #all == 0 then
				text = "친구를 기다리는 중..."
			elseif #ready == 0 then
				text = "'준비 완료'를 누르면 출발해요"
			else
				text = string.format("준비 %d/%d명 · 모두 준비하면 출발!", #ready, #all)
				if majoritySince then
					local left = math.max(0, math.ceil(Config.ReadyTimeout - (os.clock() - (majoritySince :: number))))
					text = string.format("준비 %d/%d명 · %d초 뒤 준비한 사람끼리 출발", #ready, #all, left)
				end
			end
			if Lobby.IsPartyServer then
				text = "🎄 우리끼리 방 · " .. text
			end
			broadcast(Config.States.Waiting, { text = text, ready = #ready, total = #all })
			task.wait(0.5)
		end
	end
end

-- 경기가 끝나면 다시 준비를 눌러야 해요
function Lobby.ClearReady(player: Player)
	player:SetAttribute("Ready", false)
end

return Lobby
