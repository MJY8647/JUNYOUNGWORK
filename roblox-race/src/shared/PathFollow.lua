--!strict
-- 자동 달리기용 길 따라가기 계산 (Roblox API 없이 숫자만 써서 자동 테스트할 수 있어요)
-- 경로는 코스 가운데 선을 잇는 점들이고, x/z(평면)만 써요.
-- Roblox 좌표에서 진행 방향 (fx, fz)의 오른쪽은 (-fz, fx) 예요.

export type Point = { x: number, z: number, split: boolean, narrow: boolean? }

export type SteerResult = {
	dx: number, -- 가야 할 방향 (단위 벡터)
	dz: number,
	segment: number, -- 다음 계산 때 힌트로 넘겨요
	distance: number, -- 출발점부터 지금까지 진행 거리
	offPath: number, -- 가운데 선에서 떨어진 거리
}

local PathFollow = {}

local function segLength(a: Point, b: Point): number
	return math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
end

-- 각 점까지의 누적 거리
function PathFollow.Cumulative(points: { Point }): { number }
	local cum = { 0 }
	for i = 2, #points do
		cum[i] = cum[i - 1] + segLength(points[i - 1], points[i])
	end
	return cum
end

local function project(a: Point, b: Point, px: number, pz: number): (number, number)
	local vx, vz = b.x - a.x, b.z - a.z
	local len2 = vx * vx + vz * vz
	local t = 0
	if len2 > 1e-6 then
		t = math.clamp(((px - a.x) * vx + (pz - a.z) * vz) / len2, 0, 1)
	end
	local qx, qz = a.x + vx * t, a.z + vz * t
	return t, math.sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
end

-- 지금 위치에서 가장 가까운 구간 찾기 (힌트 근처를 먼저, 멀면 전체 검색)
function PathFollow.Nearest(points: { Point }, px: number, pz: number, hint: number): (number, number, number)
	local n = #points
	local function search(from: number, to: number): (number, number, number)
		local bestI, bestT, bestD = from, 0, math.huge
		for i = math.max(1, from), math.min(n - 1, to) do
			local t, d = project(points[i], points[i + 1], px, pz)
			if d < bestD - 0.01 then
				bestI, bestT, bestD = i, t, d
			end
		end
		return bestI, bestT, bestD
	end
	local i, t, d = search(hint - 2, hint + 8)
	if d > 20 then
		i, t, d = search(1, n - 1)
	end
	return i, t, d
end

-- 경로 위 거리 s 지점의 위치와 그 구간 방향
function PathFollow.PointAt(points: { Point }, cum: { number }, s: number): (number, number, number, number, boolean, boolean)
	local n = #points
	if s >= cum[n] then
		local a, b = points[n - 1], points[n]
		local len = math.max(segLength(a, b), 1e-6)
		local fx, fz = (b.x - a.x) / len, (b.z - a.z) / len
		local extra = s - cum[n]
		return b.x + fx * extra, b.z + fz * extra, fx, fz, b.split, b.narrow == true
	end
	for i = 1, n - 1 do
		if s <= cum[i + 1] then
			local a, b = points[i], points[i + 1]
			local len = math.max(cum[i + 1] - cum[i], 1e-6)
			local t = (s - cum[i]) / len
			return a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t, (b.x - a.x) / len, (b.z - a.z) / len, b.split, b.narrow == true
		end
	end
	local a, b = points[1], points[2]
	local len = math.max(segLength(a, b), 1e-6)
	return a.x, a.z, (b.x - a.x) / len, (b.z - a.z) / len, b.split, b.narrow == true
end

-- 줄(lane): -1 왼쪽, 0 가운데, 1 오른쪽. 갈림길에서 가운데는 낭떠러지라 왼쪽(쉬운 길)으로 가요.
function PathFollow.Steer(
	points: { Point },
	cum: { number },
	px: number,
	pz: number,
	hint: number,
	lane: number,
	laneWidth: number,
	splitWidth: number,
	lookahead: number
): SteerResult
	local seg, t, offPath = PathFollow.Nearest(points, px, pz, hint)
	local s = cum[seg] + (cum[seg + 1] - cum[seg]) * t
	local _, _, _, _, split, narrow = PathFollow.PointAt(points, cum, s + lookahead)
	-- 갈림길은 앞 12칸, 좁은 길은 앞 24칸부터 미리 줄을 맞춰요
	local _, _, _, _, splitSoon = PathFollow.PointAt(points, cum, s + lookahead + 12)
	local _, _, _, _, _, narrowSoon = PathFollow.PointAt(points, cum, s + lookahead + 24)
	-- 끝날 때까지는 그 줄을 유지해요 (미리 빠지면 떨어져요)
	split = split or splitSoon or points[seg + 1].split
	narrow = narrow or narrowSoon or points[seg + 1].narrow == true
	local offset = lane * laneWidth
	if split then
		local side = if lane == 0 then -1 else lane
		offset = side * splitWidth
	end
	if narrow then
		offset = 0
	end
	-- 옆줄은 코너 안쪽에서 제자리걸음하지 않게 더 멀리 봐요
	local look = lookahead + 1.5 * math.abs(offset)
	local tx, tz, fx, fz = PathFollow.PointAt(points, cum, s + look)
	-- 오른쪽 = (-fz, fx)
	tx += -fz * offset
	tz += fx * offset
	local dx, dz = tx - px, tz - pz
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1e-6 then
		dx, dz, len = fx, fz, 1
	end
	return { dx = dx / len, dz = dz / len, segment = seg, distance = s, offPath = offPath }
end

return PathFollow
