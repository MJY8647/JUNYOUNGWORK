-- 실행: luau tests/Scoring.test.luau  (roblox-race 폴더에서)
local Scoring = require("../src/shared/Scoring")

local POINTS = { 10, 8, 6, 5, 4, 3, 2, 1 }
local TEAMS = { "빨간목도리팀", "초록목도리팀" }
local RED, GREEN = TEAMS[1], TEAMS[2]

local passed, failed = 0, 0
local function check(name: string, cond: boolean)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL: " .. name)
	end
end

-- 1. 개인전: 순위대로 정렬, 못 들어온 사람은 맨 뒤
do
	local r = Scoring.Compute({
		{ name = "C", finished = false },
		{ name = "B", finished = true, rank = 2, time = 61.2 },
		{ name = "A", finished = true, rank = 1, time = 58.0 },
	}, POINTS, TEAMS)
	check("solo order 1", r.rows[1].name == "A" and r.rows[1].points == 10)
	check("solo order 2", r.rows[2].name == "B" and r.rows[2].points == 8)
	check("solo dnf last", r.rows[3].name == "C" and r.rows[3].rank == nil and r.rows[3].points == 0)
	check("solo winner", r.winnerName == "A")
end

-- 2. 팀전: 점수 합산 (빨강 10+6=16, 초록 8+5=13)
do
	local r = Scoring.Compute({
		{ name = "r1", finished = true, rank = 1, team = RED },
		{ name = "g1", finished = true, rank = 2, team = GREEN },
		{ name = "r2", finished = true, rank = 3, team = RED },
		{ name = "g2", finished = true, rank = 4, team = GREEN },
	}, POINTS, TEAMS)
	check("team red score", r.teamScores[RED] == 16)
	check("team green score", r.teamScores[GREEN] == 13)
	check("team winner red", r.winnerTeam == RED)
end

-- 3. 팀전: 완주 못 한 사람은 0점, 1점 차이 승패, 동점이면 무승부
do
	local r = Scoring.Compute({
		{ name = "r1", finished = true, rank = 1, team = RED },
		{ name = "g1", finished = true, rank = 2, team = GREEN },
		{ name = "g2", finished = true, rank = 3, team = GREEN },
		{ name = "r2", finished = true, rank = 4, team = RED },
		{ name = "g3", finished = false, team = GREEN },
	}, POINTS, TEAMS)
	check("dnf counts zero", r.teamScores[RED] == 15 and r.teamScores[GREEN] == 14)
	check("not tie -> red wins", r.winnerTeam == RED)
	local t = Scoring.Compute({
		{ name = "r1", finished = true, rank = 1, team = RED },
		{ name = "g1", finished = true, rank = 2, team = GREEN },
		{ name = "g2", finished = true, rank = 5, team = GREEN },
		{ name = "r2", finished = false, team = RED },
	}, POINTS, TEAMS)
	check("green 8+4=12 beats red 10", t.teamScores[GREEN] == 12 and t.winnerTeam == GREEN)
	local u = Scoring.Compute({
		{ name = "r1", finished = true, rank = 2, team = RED },
		{ name = "g1", finished = true, rank = 1, team = GREEN },
		{ name = "r2", finished = true, rank = 3, team = RED },
		{ name = "g2", finished = true, rank = 7, team = GREEN },
		{ name = "g3", finished = true, rank = 6, team = GREEN },
	}, POINTS, TEAMS)
	-- 빨강 8+6=14, 초록 10+2+3=15
	check("green 15", u.teamScores[GREEN] == 15 and u.winnerTeam == GREEN)
	local tie = Scoring.Compute({
		{ name = "r1", finished = true, rank = 1, team = RED },
		{ name = "g1", finished = true, rank = 2, team = GREEN },
		{ name = "g2", finished = true, rank = 8, team = GREEN },
		{ name = "g3", finished = true, rank = 9, team = GREEN },
		{ name = "r2", finished = false, team = RED },
	}, { 10, 8, 6, 5, 4, 3, 2, 1, 1 }, TEAMS)
	-- 빨강 10, 초록 8+1+1=10
	check("tie -> nil", tie.teamScores[RED] == 10 and tie.teamScores[GREEN] == 10 and tie.winnerTeam == nil)
end

-- 4. 아무도 못 들어옴
do
	local r = Scoring.Compute({
		{ name = "A", finished = false },
		{ name = "B", finished = false },
	}, POINTS, TEAMS)
	check("nobody finished winner nil", r.winnerName == nil)
	check("nobody finished rows", #r.rows == 2)
end

-- 5. 8등 밖은 0점
do
	local r = Scoring.Compute({ { name = "Z", finished = true, rank = 9 } }, POINTS, TEAMS)
	check("rank 9 zero points", r.rows[1].points == 0)
end

print(string.format("Scoring tests: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("tests failed")
end
