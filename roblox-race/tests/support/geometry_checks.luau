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
	if p.Size then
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
	local function simulate(laneSeq)
		local x, z = pts[1].x, pts[1].z
		local rawHint = 1
		local hint, maxOff, splitMin, splitMax, narrowMax = 1, 0, math.huge, 0, 0
		local dt, speed = 1 / 30, 22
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
			x += r.dx * speed * dt
			z += r.dz * speed * dt
			local rawSeg, _, rawOff = PathFollow.Nearest(pts, x, z, rawHint)
			rawHint = rawSeg
			local seg = pts[rawSeg + 1]
			if seg.narrow then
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
		check(string.format("auto-run lane %d stays on roofs (max %.1f of 11)", lane, maxOff), maxOff <= 11)
		if sMin < math.huge then
			-- 갈림길 발판은 가운데에서 5~13칸 (나무다리/굴뚝 폭 8)
			check(string.format("auto-run lane %d stays on split paths (%.1f~%.1f)", lane, sMin, sMax), sMin >= 5 and sMax <= 13)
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
		check(string.format("lane changes at corners %d/%d stay on roofs (max %.1f)", pattern[1], pattern[2], maxOffC), maxOffC <= 11)
	end
	-- 계속 줄을 바꿔도 코스 안에 머무는지
	local reached, maxOff = simulate(function(step) return ({ -1, 0, 1, 0 })[math.floor(step / 20) % 4 + 1] end)
	check(string.format("lane switching every 0.7s stays on roofs (max %.1f)", maxOff), reached and maxOff <= 11)
	print(string.format("  path: %d points, %.0f studs (pure running %.0f s at speed 22)", #pts, total, total / 22))
end
print(string.format("Geometry tests (%s): %d passed, %d failed", SHORT_LABEL, passed, failed))
if failed > 0 then error("geometry tests failed") end
