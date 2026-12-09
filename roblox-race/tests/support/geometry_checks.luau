local VERBOSE = false
-- CourseBuilder.Build() 실행 후 붙는 검사
CourseBuilder.Build()
local passed, failed = 0, 0
local function check(name, cond)
	if cond then passed += 1; if VERBOSE then print("ok: " .. name) end else failed += 1; print("FAIL: " .. name) end
end
local cps, finishes, fallZones, all = {}, 0, {}, {}
for _, o in allParts do
	local p = rawget(o, "_p")
	if type(p.Size) == "table" and p.Size.Y ~= nil and p.CFrame then
		table.insert(all, p)
		local tags = p.Tags or {}
		if tags.Checkpoint then table.insert(cps, p.Attributes and p.Attributes.Index) end
		if tags.Finish then finishes += 1 end
		if tags.FallZone and p.Size.X > 100 then table.insert(fallZones, p) end
	end
end
table.sort(cps)
local sequential = #cps > 0
for i, idx in cps do if idx ~= i - 1 then sequential = false end end
check("checkpoints are 0.." .. (#cps - 1) .. " in order", sequential)
check("exactly one finish line", finishes == 1)
check("one big fall zone", #fallZones == 1)
local fz = fallZones[1]
if fz then
	local c, s = fz.CFrame.p, fz.Size
	local inside = true
	for _, p in all do
		local pos = p.CFrame.p
		-- 밟을 수 있는 부품만 (로비와 부딪히지 않는 풍경 장식은 빼고)
		local inLobby = math.abs(pos.X) < 60 and math.abs(pos.Z) < 60
		if not inLobby and p.CanCollide ~= false and pos.Y > 0 and (math.abs(pos.X - c.X) > s.X / 2 or math.abs(pos.Z - c.Z) > s.Z / 2) then
			inside = false
			print("  outside fall zone: " .. tostring(p.Name))
		end
	end
	check("every course part is above the fall zone", inside)
	-- 코스 바닥 높이보다 낮은 곳에 갇힐 만한 넓은 지붕은 FallZone 태그가 있어야 해요
	local stuck = 0
	for _, p in all do
		local tags = p.Tags or {}
		if p.Name == "SideHouse" and not tags.FallZone then stuck += 1 end
	end
	check("side house roofs send players back", stuck == 0)
end
print(string.format("  %d parts, %d checkpoints", #all, #cps))

-- 풍경 장식은 절대 달리기를 막지 않아요
do
	local prefixes = { "Village", "StreetLamp", "Pine", "Bunting", "Wreath", "Church", "Stall", "Xmas", "FarPine", "RoofA", "RoofB" }
	local blocking, count = 0, 0
	for _, p in all do
		local name = tostring(p.Name)
		for _, pre in prefixes do
			if string.sub(name, 1, #pre) == pre then
				count += 1
				if p.CanCollide ~= false then
					blocking += 1
				end
				break
			end
		end
	end
	check(string.format("scenery (%d parts) never blocks runners (%d collidable)", count, blocking), count > 100 and blocking == 0)
end

-- 틈 검사: 길을 따라 걸어 보면서 발밑에 건물이 없는 구간의 길이를 재요.
-- 2.5칸 넘고 7칸 안 되는 틈은 점프 안 해도 그냥 넘어가지는 "가짜 틈"이라 없어야 해요.
do
	local groundTop = -10
	local CELL = 16
	local grid = {}
	local function key(cx, cz) return cx * 100000 + cz end
	local solid = 0
	for _, p in all do
		local tags = p.Tags or {}
		local c = p.CFrame.p
		local top = c.Y + p.Size.Y / 2
		if p.CanCollide ~= false and not tags.FallZone and top > groundTop + 4 then
			solid += 1
			local R = p.CFrame.R
			local hx, hz = p.Size.X / 2, p.Size.Z / 2
			local ex = math.abs(R[1][1]) * hx + math.abs(R[1][3]) * hz
			local ez = math.abs(R[3][1]) * hx + math.abs(R[3][3]) * hz
			for cx = math.floor((c.X - ex) / CELL), math.floor((c.X + ex) / CELL) do
				for cz = math.floor((c.Z - ez) / CELL), math.floor((c.Z + ez) / CELL) do
					local k = key(cx, cz)
					grid[k] = grid[k] or {}
					table.insert(grid[k], p)
				end
			end
		end
	end
	local function supported(x, z): boolean
		local list = grid[key(math.floor(x / CELL), math.floor(z / CELL))]
		if not list then return false end
		for _, p in list do
			local c, R = p.CFrame.p, p.CFrame.R
			local dx, dz = x - c.X, z - c.Z
			local lx = dx * R[1][1] + dz * R[3][1]
			local lz = dx * R[1][3] + dz * R[3][3]
			if math.abs(lx) <= p.Size.X / 2 + 0.3 and math.abs(lz) <= p.Size.Z / 2 + 0.3 then
				return true
			end
		end
		return false
	end
	local turns = {}
	for i = 2, #pathPoints - 1 do
		local a, b, c = pathPoints[i - 1].pos, pathPoints[i].pos, pathPoints[i + 1].pos
		local ux, uz = b.X - a.X, b.Z - a.Z
		local vx, vz = c.X - b.X, c.Z - b.Z
		local lu, lv = math.sqrt(ux * ux + uz * uz), math.sqrt(vx * vx + vz * vz)
		if lu > 0.1 and lv > 0.1 and (ux * vx + uz * vz) / (lu * lv) < 0.9 then
			table.insert(turns, b)
		end
	end
	local function nearTurn(x, z)
		for _, t in turns do
			if math.abs(x - t.X) < 13 and math.abs(z - t.Z) < 13 then return true end
		end
		return false
	end
	local fake, real = 0, 0
	for _, off in { -8, 0, 8, -9, 9 } do
		local run = 0
		local function close(x, z)
			if run > 2.5 and run < 6.5 then
				fake += 1
				print(string.format("  fake gap %.1f studs at lane %d near (%.0f, %.0f)", run, off, x, z))
			elseif run >= 6.5 then
				real += 1
			end
			run = 0
		end
		for i = 1, #pathPoints - 1 do
			local a, b = pathPoints[i].pos, pathPoints[i + 1].pos
			local fx, fz = b.X - a.X, b.Z - a.Z
			local len = math.sqrt(fx * fx + fz * fz)
			local seg = pathPoints[i + 1]
			local laneOk
			if seg.narrow then
				laneOk = off == 0
			elseif seg.split then
				laneOk = off == -9 or off == 9
			else
				laneOk = off == -8 or off == 0 or off == 8
			end
			if len > 0.1 and laneOk then
				fx, fz = fx / len, fz / len
				local d = 0
				while d < len do
					local x, z = a.X + fx * d - fz * off, a.Z + fz * d + fx * off
					if nearTurn(x, z) then
						run = 0
					elseif supported(x, z) then
						close(x, z)
					else
						run += 0.5
					end
					d += 0.5
				end
			else
				run = 0
			end
		end
	end
	check(string.format("no fake gaps you can run over (%d fake, %d real gaps, %d solid parts)", fake, real, solid), fake == 0 and real > (if SHORT_LABEL == "short" then 3 else 10))
end

-- 자동 달리기 시뮬레이션: 평면에서 길 따라가기만 계산해서 코스 밖으로 벗어나지 않는지 확인
do
	local pts = {}
	for _, p in pathPoints do
		table.insert(pts, { x = p.pos.X, z = p.pos.Z, split = p.split, narrow = p.narrow })
	end
	local cum = PathFollow.Cumulative(pts)
	local total = cum[#cum]
	-- 게임처럼 코너를 둥글게 만든 길로 달려요 (검사는 원래 길 기준)
	local rpts = PathFollow.Rounded(pts, 14)
	local rcum = PathFollow.Cumulative(rpts)
	local rtotal = rcum[#rcum]
	local simSpeed = 24
	local function simulate(laneSeq)
		local x, z = pts[1].x, pts[1].z
		local rawHint = 1
		local hint, maxOff, splitMin, splitMax, narrowMax = 1, 0, math.huge, 0, 0
		local dt, speed = 1 / 30, simSpeed
		local reached = false
		local pdx, pdz, flips, backs, lastS = 0, 0, 0, 0, 0
		local state = {}
		local lastTurnSign, lastTurnStep = 0, -100
		local lastLane, lastLaneChange = nil, -100
		for step = 1, 30 * 300 do
			local lane = laneSeq(step, rawHint)
			if lane ~= lastLane then
				lastLane, lastLaneChange = lane, step
			end
			local r = PathFollow.Steer(rpts, rcum, x, z, hint, lane, 8, 9, 6, state, dt)
			hint = r.segment
			-- 떨림 검사: 한 프레임에 방향이 60도 넘게 꺾이거나, 진행 거리가 뒤로 가면 셈
			if step > 1 then
				local dot = r.dx * pdx + r.dz * pdz
				local cross = pdx * r.dz - pdz * r.dx
				if dot < 0 then
					flips += 10 -- 완전히 뒤돌기
				elseif math.abs(cross) > 0.26 then -- 한 프레임에 15도 넘게 꺾임
					local sign = if cross > 0 then 1 else -1
					if lastTurnSign == -sign and step - lastTurnStep <= 15 and step - lastLaneChange > 15 then
						flips += 1 -- 반대로 꺾였다가 다시 꺾임 = 덜덜 떨림
					end
					lastTurnSign, lastTurnStep = sign, step
				end
			end
			if r.distance < lastS - 0.5 then
				backs += 1
			end
			pdx, pdz, lastS = r.dx, r.dz, math.max(lastS, r.distance)
			x += r.dx * speed * (r.scale or 1) * dt
			z += r.dz * speed * (r.scale or 1) * dt
			local rawSeg, rawT, rawOff = PathFollow.Nearest(pts, x, z, rawHint)
			rawHint = rawSeg
			local seg = pts[rawSeg + 1]
			-- 구간 시작 4칸 안(코너 정사각 지붕 위일 수 있음)은 갈림길/좁은 길 검사에서 빼요
			local into = rawT * (cum[rawSeg + 1] - cum[rawSeg])
			if (seg.narrow or seg.split) and into < 4 then
				-- 아직 코너 지붕 위
			elseif seg.narrow then
				narrowMax = math.max(narrowMax, rawOff)
			elseif seg.split then
				splitMin = math.min(splitMin, rawOff)
				splitMax = math.max(splitMax, rawOff)
			else
				maxOff = math.max(maxOff, rawOff)
			end
			if r.distance >= rtotal - 1 then
				reached = true
				break
			end
		end
		return reached, maxOff, splitMin, splitMax, narrowMax, flips, backs
	end
	for _, lane in { -1, 0, 1 } do
		local reached, maxOff, sMin, sMax, nMax = simulate(function() return lane end)
		check(string.format("auto-run lane %d stays on narrow paths (max %.1f of 3)", lane, nMax), nMax <= 2.5)
		check("auto-run lane " .. lane .. " reaches finish", reached)
		check(string.format("auto-run lane %d stays on roofs (max %.1f of 11.5)", lane, maxOff), maxOff <= 11.5)
		if sMin < math.huge then
			if lane == 0 then
				-- 가운데 줄은 갈림길에서 자동으로 길을 고르지 않아요 (가운데 굴뚝에 막혀요)
				check(string.format("auto-run lane 0 is NOT steered at splits (max %.1f)", sMax), sMax <= 2)
			else
				-- 갈림길 발판은 가운데에서 5~13칸 (나무다리/굴뚝 폭 8)
				check(string.format("auto-run lane %d stays on split paths (%.1f~%.1f)", lane, sMin, sMax), sMin >= 5 and sMax <= 13)
			end
		end
	end
	-- 루돌프를 타고 더 빠르게(32) 달려도 지붕·좁은 길·갈림길을 벗어나지 않는지
	simSpeed = 32
	for _, lane in { -1, 1 } do
		local reached, maxOff, sMin, sMax, nMax = simulate(function() return lane end)
		check(string.format("riding lane %d (speed 32) stays on roofs (max %.1f of 11.5), narrow (%.1f), split (%.1f~%.1f)", lane, maxOff, nMax, if sMin < math.huge then sMin else 0, sMax),
			reached and maxOff <= 11.5 and nMax <= 2.5 and (sMin == math.huge or (sMin >= 5 and sMax <= 13)))
	end
	simSpeed = 24
	-- 줄 바꾸기 반응 속도: 곧은 길에서 가운데 → 오른쪽 줄(8칸)까지 몇 초 걸리는지 (예전 방식은 약 0.8초)
	do
		local line = { { x = 0, z = 0, split = false }, { x = 0, z = 400, split = false } }
		local lcum = PathFollow.Cumulative(line)
		local x, z, st = 0, 0, {}
		local t, reachedAt = 0, nil
		for step = 1, 90 do
			local laneNow = if step > 15 then 1 else 0
			local r = PathFollow.Steer(line, lcum, x, z, 1, laneNow, 8, 9, 6, st, 1 / 60)
			x += r.dx * 24 * (r.scale or 1) / 60
			z += r.dz * 24 * (r.scale or 1) / 60
			if step > 15 then
				t += 1 / 60
				-- 오른쪽 = (-fz, fx) = (-1, 0) 이라 x가 -8 근처면 도착
				if not reachedAt and math.abs(-x - 8) < 1 then
					reachedAt = t
				end
			end
		end
		check(string.format("lane change 0 -> 1 takes %.2fs (needs <= 0.35s)", reachedAt or 99), (reachedAt or 99) <= 0.35)
	end
	-- 갈림길 늦게 고르기: 가운데 줄로 달리다 갈림길 10칸 전에 밀어도 가운데 마름모 굴뚝(반 대각선 4.24, 앞 4.5칸)을
	-- 캐릭터(반폭 1)가 피해 가는지. (예전 버그: 늦게 밀거나 옆줄에서 밀면 가운데로 가서 굴뚝에 막힘)
	do
		local splitStarts = {}
		for k = 1, #pts - 1 do
			if pts[k + 1].split and not pts[k].split then
				table.insert(splitStarts, cum[k])
			end
		end
		for _, pick in { -1, 1 } do
			local x, z = pts[1].x, pts[1].z
			local hint, rawHint, state = 1, 1, {}
			local dt, speed = 1 / 30, 24
			local worst = math.huge
			for _ = 1, 30 * 300 do
				local rawSeg, rawT, rawOff = PathFollow.Nearest(pts, x, z, rawHint)
				rawHint = rawSeg
				local rawS = cum[rawSeg] + rawT * (cum[rawSeg + 1] - cum[rawSeg])
				local lane = 0
				for _, s0 in splitStarts do
					if rawS >= s0 - 10 and rawS <= s0 + 30 then
						lane = pick
					end
					local f = rawS - s0
					if f >= 0.3 and f <= 8.7 then
						local half = 4.24 - math.abs(f - 4.5)
						worst = math.min(worst, rawOff - (half + 1))
					end
				end
				local r = PathFollow.Steer(rpts, rcum, x, z, hint, lane, 8, 9, 6, state, dt)
				hint = r.segment
				x += r.dx * speed * (r.scale or 1) * dt
				z += r.dz * speed * (r.scale or 1) * dt
				if r.distance >= rtotal - 1 then
					break
				end
			end
			if #splitStarts > 0 then
				check(string.format("late swipe %+d at split clears center chimney (margin %.1f)", pick, worst), worst >= 0)
			end
		end
	end
	-- 코너 바로 앞뒤에서 줄을 바꿔도 덜덜 떨지 않는지 (예전 버그: 코너에서 왔다갔다)
	local function nearCorner(h: number): boolean
		for k = math.max(2, h - 1), math.min(#pts - 1, h + 2) do
			local a, b, c = pts[k - 1], pts[k], pts[k + 1]
			local cross = (b.x - a.x) * (c.z - b.z) - (b.z - a.z) * (c.x - b.x)
			if math.abs(cross) > 1 then
				return true
			end
		end
		return false
	end
	for _, pattern in { { -1, 1 }, { 1, -1 }, { 0, 1 }, { 0, -1 } } do
		local flipLane = pattern[1]
		local counter = 0
		local reachedC, maxOffC, _, _, _, flips, backs = simulate(function(step, h)
			if nearCorner(h) then
				counter += 1
				if counter % 16 == 0 then
					flipLane = if flipLane == pattern[1] then pattern[2] else pattern[1]
				end
			end
			return flipLane
		end)
		check(string.format("lane changes at corners %d/%d: no jitter (back-and-forth %d, backward %d)", pattern[1], pattern[2], flips, backs), reachedC and flips == 0 and backs == 0)
		check(string.format("lane changes at corners %d/%d stay on roofs (max %.1f)", pattern[1], pattern[2], maxOffC), maxOffC <= 11.5)
	end
	-- 계속 줄을 바꿔도 코스 안에 머무는지
	local reached, maxOff = simulate(function(step) return ({ -1, 0, 1, 0 })[math.floor(step / 20) % 4 + 1] end)
	check(string.format("lane switching every 0.7s stays on roofs (max %.1f)", maxOff), reached and maxOff <= 11.5)
	print(string.format("  path: %d points, %.0f studs (pure running %.0f s at speed 24)", #pts, total, total / 24))
end
print(string.format("Geometry tests (%s): %d passed, %d failed", SHORT_LABEL, passed, failed))
if failed > 0 then error("geometry tests failed") end
