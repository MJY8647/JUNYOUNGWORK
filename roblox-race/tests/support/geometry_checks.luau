-- CourseBuilder.Build() 실행 후 붙는 검사
CourseBuilder.Build()
local passed, failed = 0, 0
local function check(name, cond)
	if cond then passed += 1 else failed += 1; print("FAIL: " .. name) end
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
		if pos.X > 150 and pos.Y > 0 and (math.abs(pos.X - c.X) > s.X / 2 or math.abs(pos.Z - c.Z) > s.Z / 2) then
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

-- 자동 달리기 시뮬레이션: 평면에서 길 따라가기만 계산해서 코스 밖으로 벗어나지 않는지 확인
do
	local pts = {}
	for _, p in pathPoints do
		table.insert(pts, { x = p.pos.X, z = p.pos.Z, split = p.split, narrow = p.narrow })
	end
	local cum = PathFollow.Cumulative(pts)
	local total = cum[#cum]
	local function simulate(laneSeq)
		local x, z = pts[1].x, pts[1].z
		local hint, maxOff, splitMin, splitMax, narrowMax = 1, 0, math.huge, 0, 0
		local dt, speed = 1 / 30, 22
		local reached = false
		for step = 1, 30 * 300 do
			local lane = laneSeq(step)
			local r = PathFollow.Steer(pts, cum, x, z, hint, lane, 8, 9, 6)
			hint = r.segment
			x += r.dx * speed * dt
			z += r.dz * speed * dt
			local seg = pts[r.segment + 1]
			if seg.narrow then
				narrowMax = math.max(narrowMax, r.offPath)
			elseif seg.split then
				splitMin = math.min(splitMin, r.offPath)
				splitMax = math.max(splitMax, r.offPath)
			else
				maxOff = math.max(maxOff, r.offPath)
			end
			if r.distance >= total - 1 then
				reached = true
				break
			end
		end
		return reached, maxOff, splitMin, splitMax, narrowMax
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
	-- 계속 줄을 바꿔도 코스 안에 머무는지
	local reached, maxOff = simulate(function(step) return ({ -1, 0, 1, 0 })[math.floor(step / 20) % 4 + 1] end)
	check(string.format("lane switching every 0.7s stays on roofs (max %.1f)", maxOff), reached and maxOff <= 11)
	print(string.format("  path: %d points, %.0f studs (pure running %.0f s at speed 22)", #pts, total, total / 22))
end
print(string.format("Geometry tests (%s): %d passed, %d failed", SHORT_LABEL, passed, failed))
if failed > 0 then error("geometry tests failed") end
