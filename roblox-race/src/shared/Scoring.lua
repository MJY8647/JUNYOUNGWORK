--!strict
-- 순위표와 팀 점수 계산 (Roblox API 없이 동작해서 자동 테스트할 수 있어요)

export type Entry = {
	name: string,
	finished: boolean,
	rank: number?,
	time: number?,
	team: string?,
}

export type Row = {
	name: string,
	rank: number?,
	time: number?,
	team: string?,
	points: number,
}

export type Result = {
	rows: { Row },
	teamScores: { [string]: number },
	winnerTeam: string?, -- 동점이면 nil
	winnerName: string?, -- 개인전 1등 (아무도 못 들어오면 nil)
}

local Scoring = {}

function Scoring.Compute(entries: { Entry }, pointsByRank: { number }, teamNames: { string }): Result
	local finished: { Entry } = {}
	local dnf: { Entry } = {}
	for _, e in entries do
		if e.finished and e.rank then
			table.insert(finished, e)
		else
			table.insert(dnf, e)
		end
	end
	table.sort(finished, function(a, b)
		return (a.rank :: number) < (b.rank :: number)
	end)
	table.sort(dnf, function(a, b)
		return a.name < b.name
	end)

	local rows: { Row } = {}
	for _, e in finished do
		table.insert(rows, {
			name = e.name,
			rank = e.rank,
			time = e.time,
			team = e.team,
			points = pointsByRank[e.rank :: number] or 0,
		})
	end
	for _, e in dnf do
		table.insert(rows, { name = e.name, rank = nil, time = nil, team = e.team, points = 0 })
	end

	local teamScores: { [string]: number } = {}
	for _, t in teamNames do
		teamScores[t] = 0
	end
	for _, row in rows do
		local t = row.team
		if t and teamScores[t] ~= nil then
			teamScores[t] += row.points
		end
	end

	local winnerTeam: string? = nil
	local top = -1
	local tie = false
	for _, t in teamNames do
		local score = teamScores[t]
		if score > top then
			top, winnerTeam, tie = score, t, false
		elseif score == top then
			tie = true
		end
	end

	return {
		rows = rows,
		teamScores = teamScores,
		winnerTeam = if tie then nil else winnerTeam,
		winnerName = if finished[1] then finished[1].name else nil,
	}
end

return Scoring
