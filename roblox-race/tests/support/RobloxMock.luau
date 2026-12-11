-- 테스트용 최소 Roblox API 모형: CourseBuilder를 Roblox 없이 돌려서 만들어진 부품을 검사해요
local Vector3 = {}
Vector3.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X ^ 2 + t.Y ^ 2 + t.Z ^ 2) end
	if k == "Unit" then local m = math.sqrt(t.X ^ 2 + t.Y ^ 2 + t.Z ^ 2); return Vector3.new(t.X / m, t.Y / m, t.Z / m) end
	return rawget(Vector3, k)
end
function Vector3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function Vector3.Lerp(a, b, t) return Vector3.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t) end
local function v3(x, y, z) return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, Vector3) end
Vector3.new = v3
Vector3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
Vector3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
Vector3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
Vector3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
Vector3.__div = function(a, b) return v3(a.X / b, a.Y / b, a.Z / b) end
Vector3.zero = v3(0, 0, 0)
Vector3.xAxis = v3(1, 0, 0)
Vector3.yAxis = v3(0, 1, 0)
local function cross(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
local function unit(a) local m = math.sqrt(a.X^2 + a.Y^2 + a.Z^2); return v3(a.X / m, a.Y / m, a.Z / m) end

local CF = {}
CF.__index = function(t, k)
	if k == "Position" then return t.p end
	if k == "LookVector" then return v3(-t.R[1][3], -t.R[2][3], -t.R[3][3]) end
	if k == "Rotation" then return setmetatable({p = v3(0, 0, 0), R = t.R}, CF) end
	if k == "RightVector" then return v3(t.R[1][1], t.R[2][1], t.R[3][1]) end
	if k == "UpVector" then return v3(t.R[1][2], t.R[2][2], t.R[3][2]) end
	return CF[k]
end
-- R = {{r00,r01,r02},{r10,...}} columns are right, up, back
local function cf(p, R) return setmetatable({p = p, R = R or {{1,0,0},{0,1,0},{0,0,1}}}, CF) end
local function mm(A, B)
	local C = {{0,0,0},{0,0,0},{0,0,0}}
	for i = 1, 3 do for j = 1, 3 do local s = 0; for k = 1, 3 do s += A[i][k] * B[k][j] end; C[i][j] = s end end
	return C
end
local function mv(A, v) return v3(A[1][1]*v.X + A[1][2]*v.Y + A[1][3]*v.Z, A[2][1]*v.X + A[2][2]*v.Y + A[2][3]*v.Z, A[3][1]*v.X + A[3][2]*v.Y + A[3][3]*v.Z) end
local CFrame = {}
CFrame.new = function(x, y, z)
	if type(x) == "table" then return cf(x) end
	return cf(v3(x or 0, y or 0, z or 0))
end
CFrame.Angles = function(rx, ry, rz)
	local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
	local Rx = {{1,0,0},{0,cx,-sx},{0,sx,cx}}
	local Ry = {{cy,0,sy},{0,1,0},{-sy,0,cy}}
	local Rz = {{cz,-sz,0},{sz,cz,0},{0,0,1}}
	return cf(v3(0,0,0), mm(mm(Rx, Ry), Rz))
end
local function fromCols(p, a, b, c) return cf(p, {{a.X,b.X,c.X},{a.Y,b.Y,c.Y},{a.Z,b.Z,c.Z}}) end
CFrame.lookAt = function(a, b)
	local look = unit(b - a)
	local right = unit(cross(look, v3(0,1,0)))
	local up = cross(right, look)
	return fromCols(a, right, up, -look)
end
CFrame.fromMatrix = function(p, vx, vy) return fromCols(p, vx, vy, cross(vx, vy)) end
CF.__mul = function(a, b)
	if getmetatable(b) == Vector3 then return a.p + mv(a.R, b) end
	return cf(a.p + mv(a.R, b.p), mm(a.R, b.R))
end
CF.__add = function(a, b) return cf(a.p + b, a.R) end

local Color3 = {
	fromRGB = function(r, g, b) return {r = r / 255, g = g / 255, b = b / 255} end,
	new = function(r, g, b) return {r = r, g = g, b = b} end,
}
local BrickColor = { new = function(n) return {name = n} end }
local function enumProxy(path)
	return setmetatable({}, {__index = function(_, k) return enumProxy(path == "" and k or (path .. "." .. k)) end, __tostring = function() return path end})
end
local Enum = enumProxy("")
local UDim2 = {
	new = function(sx, ox, sy, oy) return {kind = "UDim2", sx = sx, ox = ox, sy = sy, oy = oy} end,
	fromScale = function(sx, sy) return {kind = "UDim2", sx = sx, ox = 0, sy = sy, oy = 0} end,
	fromOffset = function(ox, oy) return {kind = "UDim2", sx = 0, ox = ox, sy = 0, oy = oy} end,
}
local UDim = { new = function(s, o) return {kind = "UDim", s = s, o = o} end }

local allParts = {}
local allInstances = {}
local Inst = {}
Inst.__index = function(t, k)
	local raw = rawget(t, "_p")
	if k == "Position" then return raw.CFrame and raw.CFrame.p end
	if raw[k] ~= nil then return raw[k] end
	return Inst[k]
end
Inst.__newindex = function(t, k, v)
	local raw = rawget(t, "_p")
	if k == "Position" then
		local old = raw.CFrame or cf(v3())
		raw.CFrame = cf(v, old.R)
	else
		raw[k] = v
	end
end
function Inst:SetAttribute(k, v) local raw = rawget(self, "_p"); raw.Attributes = raw.Attributes or {}; raw.Attributes[k] = v end
function Inst:SetNetworkOwner() end
function Inst:FindFirstChildOfClass() return nil end
function Inst:FindFirstChild() return nil end
function Inst:IsA(c)
	local cls = rawget(self, "_p").ClassName
	if c == "BasePart" then return cls == "Part" or cls == "WedgePart" or cls == "SpawnLocation" end
	return cls == c
end
local Instance = {
	new = function(cls)
		local o = setmetatable({_p = {ClassName = cls, CFrame = cf(v3())}}, Inst)
		table.insert(allInstances, o)
		if cls == "Part" or cls == "WedgePart" or cls == "SpawnLocation" then table.insert(allParts, o) end
		if cls == "TextLabel" or cls == "PointLight" then table.insert(allParts, o) end
		return o
	end,
}
local Lighting = Instance.new("Lighting")
local services = {
	CollectionService = {
		AddTag = function(_, inst, tag) local raw = rawget(inst, "_p"); raw.Tags = raw.Tags or {}; raw.Tags[tag] = true end,
		GetTagged = function() return {} end,
		GetInstanceAddedSignal = function() return {Connect = function() end} end,
	},
	Lighting = Lighting,
	ReplicatedStorage = {},
}
local game = { GetService = function(_, n) return services[n] end }
local workspace = { FindFirstChild = function() return nil end, SetAttribute = function() end }

local function num(n) return string.format("%.3f", n) end
local function dump()
	local out = {}
	for _, o in allParts do
		local p = rawget(o, "_p")
		if p.ClassName == "TextLabel" then
			-- label -> gui -> board
			local gui = p.Parent
			local board = gui and rawget(gui, "_p").Parent
			if board then rawget(board, "_p").SignText = p.Text end
		elseif p.ClassName == "PointLight" then
			local par = p.Parent
			if par then rawget(par, "_p").HasLight = true end
		end
	end
	for _, o in allParts do
		local p = rawget(o, "_p")
		if p.ClassName ~= "TextLabel" and p.ClassName ~= "PointLight" then
			local R = p.CFrame.R
			local c = p.Color or {r = 0.6, g = 0.8, b = 0.7}
			table.insert(out, string.format('{"cls":"%s","name":"%s","shape":"%s","mat":"%s","size":[%s,%s,%s],"pos":[%s,%s,%s],"rot":[%s,%s,%s,%s,%s,%s,%s,%s,%s],"color":[%s,%s,%s],"tr":%s,"light":%s,"text":%s}',
				p.ClassName, p.Name or "", tostring(p.Shape or "Block"), tostring(p.Material or "Plastic"),
				num(p.Size.X), num(p.Size.Y), num(p.Size.Z), num(p.CFrame.p.X), num(p.CFrame.p.Y), num(p.CFrame.p.Z),
				num(R[1][1]), num(R[1][2]), num(R[1][3]), num(R[2][1]), num(R[2][2]), num(R[2][3]), num(R[3][1]), num(R[3][2]), num(R[3][3]),
				num(c.r), num(c.g), num(c.b), num(p.Transparency or 0), tostring(p.HasLight == true),
				p.SignText and ('"' .. string.gsub(p.SignText, "\n", "\\n") .. '"') or "null"))
		end
	end
	print("[" .. table.concat(out, ",\n") .. "]")
end


-- 맵 굽기용: 인스턴스 트리를 JSON으로 출력
local SKIP = { Parent = true, ClassName = true, Name = true, Tags = true, Attributes = true, HasLight = true, SignText = true }
local function jstr(x) return '"' .. string.gsub(string.gsub(x, "\\", "\\\\"), '"', '\\"'):gsub("\n", "\\n") .. '"' end
local function jval(v)
	local t = type(v)
	if t == "number" then
		if v == math.huge then return '{"huge":true}' end
		return string.format("%.6g", v)
	elseif t == "boolean" then return tostring(v)
	elseif t == "string" then return jstr(v)
	elseif t == "table" then
		local mt = getmetatable(v)
		if mt and rawget(mt, "__tostring") then return '{"enum":' .. jstr(tostring(v)) .. '}' end
		if mt == Vector3 then return string.format('{"v3":[%.4f,%.4f,%.4f]}', v.X, v.Y, v.Z) end
		if mt == CF then
			local R = v.R
			return string.format('{"cf":[%.4f,%.4f,%.4f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f]}', v.p.X, v.p.Y, v.p.Z,
				R[1][1], R[1][2], R[1][3], R[2][1], R[2][2], R[2][3], R[3][1], R[3][2], R[3][3])
		end
		if v.r and v.g and v.b then return string.format('{"c3":[%.4f,%.4f,%.4f]}', v.r, v.g, v.b) end
		if v.kind == "UDim2" then return string.format('{"udim2":[%g,%g,%g,%g]}', v.sx, v.ox, v.sy, v.oy) end
		if v.kind == "UDim" then return string.format('{"udim":[%g,%g]}', v.s, v.o) end
		if v.name then return '{"brick":' .. jstr(v.name) .. '}' end
		local ok, str = pcall(tostring, v)
		if ok and str and string.sub(str, 1, 6) ~= "table:" then return '{"enum":' .. jstr(str) .. '}' end
	end
	return "null"
end
local function serialize(node)
	local p = rawget(node, "_p")
	local props = {}
	for k, v in p do
		if not SKIP[k] and not (k == "CFrame" and not (p.ClassName == "Part" or p.ClassName == "WedgePart" or p.ClassName == "SpawnLocation")) then
			local ok, res = pcall(jval, v)
			if not ok then error(tostring(p.ClassName) .. "." .. k .. ": " .. res) end
			table.insert(props, jstr(k) .. ":" .. res)
		end
	end
	table.sort(props)
	local attrs = {}
	for k, v in (p.Attributes or {}) do table.insert(attrs, jstr(k) .. ":" .. jval(v)) end
	local tags = {}
	for k in (p.Tags or {}) do table.insert(tags, jstr(k)) end
	table.sort(tags)
	local children = {}
	for _, c in allInstances do
		if rawget(c, "_p").Parent == node then table.insert(children, serialize(c)) end
	end
	return string.format('{"class":%s,"name":%s,"props":{%s},"attrs":{%s},"tags":[%s],"children":[%s]}',
		jstr(p.ClassName), jstr(p.Name or p.ClassName), table.concat(props, ","), table.concat(attrs, ","), table.concat(tags, ","), table.concat(children, ","))
end

-- Random (같은 씨앗이면 늘 같은 값: 결정적 LCG)
Random = {}
Random.__index = Random
function Random.new(seed: number?)
	local self = setmetatable({ _s = (seed or 1) % 2147483647 }, Random)
	if self._s <= 0 then self._s += 2147483646 end
	return self
end
function Random:_next(): number
	self._s = (self._s * 48271) % 2147483647
	return self._s / 2147483647
end
function Random:NextNumber(a: number?, b: number?): number
	local r = self:_next()
	if a and b then return a + (b - a) * r end
	return r
end
function Random:NextInteger(a: number, b: number): number
	return a + math.floor(self:_next() * (b - a + 1))
end
