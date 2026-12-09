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
	scale: number, -- 옆으로 움직이는 동안 앞으로 가는 속도가 줄지 않게 곱할 배율 (1 이상)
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

-- 코너 꼭짓점을 둥근 호로 바꿔요.
-- 꺾인 선 그대로 쓰면 코너 안쪽 줄에서 "가장 가까운 점"이 꼭짓점에 붙어 버리거나
-- 한 번에 건너뛰어서 캐릭터가 코너에서 앞뒤로 덜덜 떨었어요.
-- 반지름이 옆줄 거리(최대 9칸)보다 크면 어느 줄에서든 가장 가까운 점이 매끄럽게 움직여요.
function PathFollow.Rounded(points: { Point }, radius: number): { Point }
	local n = #points
	if n < 3 then
		return points
	end
	local out: { Point } = { points[1] }
	for i = 2, n - 1 do
		local a, b, c = points[i - 1], points[i], points[i + 1]
		local l1 = segLength(a, b)
		local l2 = segLength(b, c)
		local ux, uz = (b.x - a.x) / math.max(l1, 1e-6), (b.z - a.z) / math.max(l1, 1e-6)
		local vx, vz = (c.x - b.x) / math.max(l2, 1e-6), (c.z - b.z) / math.max(l2, 1e-6)
		local cosA = math.clamp(ux * vx + uz * vz, -1, 1)
		local turn = math.acos(cosA) -- 꺾이는 각도
		if turn < math.rad(20) or l1 < 1e-3 or l2 < 1e-3 then
			table.insert(out, b)
		else
			-- 호가 시작/끝나는 점까지의 거리 = r * tan(turn/2)
			local r = radius
			local tanHalf = math.tan(turn / 2)
			-- 앞뒤 점도 꺾이는 점이면 반씩 나눠 쓰고, 아니면 구간 전체까지 써요
			local function turns(p0: Point?, p1: Point, p2: Point?): boolean
				if not p0 or not p2 then
					return false
				end
				local ax, az = p1.x - p0.x, p1.z - p0.z
				local bx, bz = p2.x - p1.x, p2.z - p1.z
				local la, lb = math.sqrt(ax * ax + az * az), math.sqrt(bx * bx + bz * bz)
				if la < 1e-3 or lb < 1e-3 then
					return false
				end
				return (ax * bx + az * bz) / (la * lb) < math.cos(math.rad(20))
			end
			local lim1 = if turns(points[i - 2], a, b) then l1 * 0.5 else l1
			local lim2 = if turns(b, c, points[i + 2]) then l2 * 0.5 else l2
			local cut = math.min(r * tanHalf, lim1, lim2)
			r = cut / tanHalf
			local sx, sz = b.x - ux * cut, b.z - uz * cut
			local cross = ux * vz - uz * vx
			local side = if cross > 0 then 1 else -1
			-- 호의 중심 = 시작점에서 안쪽으로 r
			local nx, nz = -uz * side, ux * side
			local cx, cz = sx + nx * r, sz + nz * r
			local a0 = math.atan2(sz - cz, sx - cx)
			local steps = math.max(3, math.ceil(turn * r / 2))
			for k = 0, steps do
				local ang = a0 + side * turn * (k / steps)
				table.insert(out, { x = cx + math.cos(ang) * r, z = cz + math.sin(ang) * r, split = b.split, narrow = b.narrow })
			end
		end
	end
	table.insert(out, points[n])
	return out
end

-- 매 프레임 이어서 쓰는 상태: 진행 거리와 지금 옆으로 비켜 선 정도
-- (코너에서 앞뒤로 떨지 않게 진행 거리는 뒤로 가지 않고, 줄 바꾸기는 부드럽게 옮겨가요)
export type SteerState = { s: number?, offset: number? }

-- v11 조작: 목표 줄은 거의 바로 바뀌고(LaneShiftSpeed), 캐릭터는 목표 줄과의 차이에 비례해서 옆으로 바로 움직여요.
-- 예전에는 "앞쪽 한 점"을 겨냥해 비스듬히 걸어가는 방식이라 한 줄 옮기는 데 0.8초 넘게 걸렸어요.
PathFollow.LaneShiftSpeed = 70 -- 목표 줄 이동 (초당 칸)
PathFollow.SplitShiftSpeed = 70
PathFollow.LateralGain = 0.45 -- 줄 차이 1칸당 옆으로 가는 비율
PathFollow.MaxLateral = 1.8 -- 옆으로 가는 속도 최대 = 앞으로 가는 속도의 1.8배 (한 줄 약 0.25초)

-- 코너에서 갑자기 꺾이지 않게, 앞뒤 두 점을 잇는 방향을 써요 (코너를 지나며 부드럽게 돌아가요)
local function smoothDir(points: { Point }, cum: { number }, s: number, w: number): (number, number)
	local ax, az, fx0, fz0 = PathFollow.PointAt(points, cum, math.max(0, s - w))
	local bx, bz = PathFollow.PointAt(points, cum, s + w)
	local fx, fz = bx - ax, bz - az
	local len = math.sqrt(fx * fx + fz * fz)
	if len < 1e-3 then
		return fx0, fz0
	end
	return fx / len, fz / len
end

-- 줄(lane): -1 왼쪽, 0 가운데, 1 오른쪽. 갈림길에서는 자동으로 길을 골라 주지 않아요.
-- state와 dt를 넘기면 매 프레임 이어서 계산해요(게임에서는 항상 넘겨요).
function PathFollow.Steer(
	points: { Point },
	cum: { number },
	px: number,
	pz: number,
	hint: number,
	lane: number,
	laneWidth: number,
	splitWidth: number,
	lookahead: number,
	state: SteerState?,
	dt: number?
): SteerResult
	local seg, t, offPath = PathFollow.Nearest(points, px, pz, hint)
	local s = cum[seg] + (cum[seg + 1] - cum[seg]) * t
	if state and state.s then
		local prev = state.s :: number
		-- 체크포인트로 되돌아간(순간이동) 게 아니면 진행 거리는 뒤로 가지 않아요
		if s > prev - 15 then
			s = math.max(s, prev)
		end
	end
	local _, _, _, _, split, narrow = PathFollow.PointAt(points, cum, s + lookahead)
	-- 갈림길은 앞 18칸, 좁은 길은 앞 30칸부터 미리 줄을 맞춰요
	local _, _, _, _, splitSoon = PathFollow.PointAt(points, cum, s + lookahead + 18)
	local _, _, _, _, _, narrowSoon = PathFollow.PointAt(points, cum, s + lookahead + 30)
	-- 끝날 때까지는 그 줄을 유지해요 (미리 빠지면 떨어져요)
	local _, _, _, _, splitHere, narrowHere = PathFollow.PointAt(points, cum, s)
	split = split or splitSoon or splitHere
	narrow = narrow or narrowSoon or narrowHere
	local want = lane * laneWidth
	-- 갈림길: 고른 쪽 길로 가요. 가운데 줄이면 아무 데도 안 가요(가운데 굴뚝에 막혀요) → 직접 골라야 해요
	if split and lane ~= 0 then
		want = lane * splitWidth
	end
	if narrow then
		want = 0
	end
	local offset = want
	if state and dt and state.offset then
		local cur = state.offset :: number
		local step = (if split then PathFollow.SplitShiftSpeed else PathFollow.LaneShiftSpeed) * dt
		offset = cur + math.clamp(want - cur, -step, step)
	end
	if state then
		state.s = s
		state.offset = offset
	end
	-- 진행 방향(접선)과, 지금 서 있는 곳이 가운데 선에서 옆으로 얼마나 떨어졌는지(부호 있음)
	local cx, cz = PathFollow.PointAt(points, cum, s)
	local fx, fz = smoothDir(points, cum, s + 2, 2)
	local rx, rz = -fz, fx -- 오른쪽
	local lateral = (px - cx) * rx + (pz - cz) * rz
	local err = offset - lateral
	local side = math.clamp(err * PathFollow.LateralGain, -PathFollow.MaxLateral, PathFollow.MaxLateral)
	-- 갈 방향 = 앞 + 옆. 옆으로 가는 동안에도 앞으로 가는 속도는 그대로 (scale)
	local dx, dz = fx + rx * side, fz + rz * side
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1e-6 then
		dx, dz, len = fx, fz, 1
	end
	return { dx = dx / len, dz = dz / len, segment = seg, distance = s, offPath = offPath, scale = len }
end

return PathFollow
