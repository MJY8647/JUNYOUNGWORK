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
print(string.format("Geometry tests (%s): %d passed, %d failed, %d parts, %d checkpoints", SHORT_LABEL, passed, failed, #all, #cps))
if failed > 0 then error("geometry tests failed") end
