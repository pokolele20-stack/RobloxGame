-- Замена классов Roblox для прогона src/client/Beast.luau на месте, без облака.
local Vector3 = {} Vector3.__index = function(v, k) if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) elseif k == "Unit" then return v / v.Magnitude end return Vector3[k] end
function Vector3.new(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3) end
local V = Vector3.new
Vector3.__add = function(a, b) return V(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
Vector3.__sub = function(a, b) return V(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
Vector3.__unm = function(a) return V(-a.X, -a.Y, -a.Z) end
Vector3.__mul = function(a, b) if type(a) == "number" then a, b = b, a end if type(b) == "table" then return V(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end return V(a.X * b, a.Y * b, a.Z * b) end
Vector3.__div = function(a, b) if type(b) == "table" then return V(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end return V(a.X / b, a.Y / b, a.Z / b) end
function Vector3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function Vector3.Cross(a, b) return V(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function Vector3.Lerp(a, b, k) return a + (b - a) * k end
Vector3.one = V(1, 1, 1)
local vector = { dot = Vector3.Dot, clamp = function(v, a, b) return V(math.clamp(v.X, a.X, b.X), math.clamp(v.Y, a.Y, b.Y), math.clamp(v.Z, a.Z, b.Z)) end }
Vector3.zero, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis = V(), V(1), V(0, 1), V(0, 0, 1)
Vector3.one = V(1, 1, 1)
local function by(f) return function(a, b) return V(f(a.X, b.X), f(a.Y, b.Y), f(a.Z, b.Z)) end end
Vector3.Min, Vector3.Max = by(math.min), by(math.max)
local vector = { clamp = function(v, a, b) return v:Max(a):Min(b) end, dot = Vector3.Dot, cross = Vector3.Cross, magnitude = function(v) return v.Magnitude end, create = V }
local Vector2 = { new = function(x, y) return { X = x, Y = y, Magnitude = math.sqrt(x * x + y * y) } end }
Vector2.zero = Vector2.new(0, 0)
local CFrame = {} CFrame.__index = function(c, k)
	if k == "X" then return c[1] elseif k == "Y" then return c[2] elseif k == "Z" then return c[3] elseif k == "UpVector" or k == "YVector" then return V(c[5], c[8], c[11]) elseif k == "RightVector" or k == "XVector" then return V(c[4], c[7], c[10]) elseif k == "ZVector" then return V(c[6], c[9], c[12]) elseif k == "Position" then return V(c[1], c[2], c[3]) elseif k == "Rotation" then local o = table.clone(c) o[1], o[2], o[3] = 0, 0, 0 return setmetatable(o, CFrame) elseif k == "LookVector" then return V(-c[6], -c[9], -c[12]) end return CFrame[k] end
local function C(...) return setmetatable({ ... }, CFrame) end
function CFrame.new(x, y, z) if type(x) == "table" then x, y, z = x.X, x.Y, x.Z end return C(x or 0, y or 0, z or 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
CFrame.identity = CFrame.new()
CFrame.__mul = function(a, b)
	if getmetatable(b) == Vector3 then return V(a[4] * b.X + a[5] * b.Y + a[6] * b.Z + a[1], a[7] * b.X + a[8] * b.Y + a[9] * b.Z + a[2], a[10] * b.X + a[11] * b.Y + a[12] * b.Z + a[3]) end
	local o = {}
	for r = 0, 2 do
		local x, y, z = a[4 + r * 3], a[5 + r * 3], a[6 + r * 3]
		o[1 + r] = x * b[1] + y * b[2] + z * b[3] + a[1 + r]
		for k = 0, 2 do o[4 + r * 3 + k] = x * b[4 + k] + y * b[7 + k] + z * b[10 + k] end
	end
	return setmetatable(o, CFrame)
end
local function slide(c, x, y, z) local o = table.clone(c) o[1] += x o[2] += y o[3] += z return setmetatable(o, CFrame) end
if not CFrame.__add then CFrame.__add = function(c, v) return slide(c, v.X, v.Y, v.Z) end CFrame.__sub = function(c, v) return slide(c, -v.X, -v.Y, -v.Z) end end
function CFrame.Inverse(c)
	local x, y, z = c[1], c[2], c[3]
	return C(-(c[4] * x + c[7] * y + c[10] * z), -(c[5] * x + c[8] * y + c[11] * z), -(c[6] * x + c[9] * y + c[12] * z), c[4], c[7], c[10], c[5], c[8], c[11], c[6], c[9], c[12])
end
local function axis(i, a) local s, c = math.sin(a), math.cos(a)
	if i == 1 then return C(0, 0, 0, 1, 0, 0, 0, c, -s, 0, s, c) elseif i == 2 then return C(0, 0, 0, c, 0, s, 0, 1, 0, -s, 0, c) end return C(0, 0, 0, c, -s, 0, s, c, 0, 0, 0, 1) end
function CFrame.Angles(x, y, z) return axis(1, x) * axis(2, y) * axis(3, z) end
function CFrame.fromEulerAnglesYXZ(x, y, z) return axis(2, y) * axis(1, x) * axis(3, z) end
function CFrame.ToOrientation(c) return math.asin(math.clamp(-c[9], -1, 1)), math.atan2(c[6], c[12]), math.atan2(c[7], c[8]) end
if not CFrame.ToEulerAnglesYXZ then CFrame.ToEulerAnglesYXZ = CFrame.ToOrientation end
function CFrame.VectorToWorldSpace(c, v) return V(c[4] * v.X + c[5] * v.Y + c[6] * v.Z, c[7] * v.X + c[8] * v.Y + c[9] * v.Z, c[10] * v.X + c[11] * v.Y + c[12] * v.Z) end
function CFrame.ToObjectSpace(c, o) return c:Inverse() * o end
function CFrame.PointToObjectSpace(c, v) return c:Inverse() * v end
function CFrame.VectorToObjectSpace(c, v) return V(c[4] * v.X + c[7] * v.Y + c[10] * v.Z, c[5] * v.X + c[8] * v.Y + c[11] * v.Z, c[6] * v.X + c[9] * v.Y + c[12] * v.Z) end

function CFrame.fromMatrix(p, x, y, z) return C(p.X, p.Y, p.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z) end
function CFrame.fromAxisAngle(v, a)
	local u, s, c = v / v.Magnitude, math.sin(a), math.cos(a) local t, x, y, z = 1 - c, u.X, u.Y, u.Z
	return C(0, 0, 0, t * x * x + c, t * x * y - s * z, t * x * z + s * y, t * x * y + s * z, t * y * y + c, t * y * z - s * x, t * x * z - s * y, t * y * z + s * x, t * z * z + c)
end
function CFrame.ToAxisAngle(c)
	local v = V(c[11] - c[9], c[6] - c[10], c[7] - c[5]) local s, k = v.Magnitude / 2, (c[4] + c[8] + c[12] - 1) / 2
	if s < 1e-7 then return Vector3.xAxis, 0 end
	return v / v.Magnitude, math.atan2(s, k)
end
function CFrame.Lerp(a, b, k) -- как в Roblox: поворот по кратчайшей дуге
	local axis, angle = (a:Inverse() * b):ToAxisAngle()
	local o = a * CFrame.fromAxisAngle(axis, angle * k)
	for i = 1, 3 do o[i] = a[i] + (b[i] - a[i]) * k end
	return o
end
local function makeRig(d, height)
	local core = d.core or d.size
	local k = height / core[2]
	local rig = { id = d.id, nodes = {}, index = {}, height = height, gait = d.gait, ground = { feet = d.feet or {}, low = d.low or {}, wing = d.wing or {} }, scale = k, anim = {}, skin = true, model = { GetDescendants = function() return { { Name = "GlowEye", IsA = function() return true end } } end } }
	rig.eye = rig.model:GetDescendants()[1]
	rig.model.GetDescendants = function() return { rig.eye } end
	local function add(name) if rig.index[name] then return rig.index[name] end
		local n = d.nodes[name]
		local up = n.parent and add(n.parent)
		local home = V(n.pivot[1], n.pivot[2], n.pivot[3]) * k
		table.insert(rig.nodes, { name = name, parent = up, home = home, offset = CFrame.new(home - (up and rig.nodes[up].home or Vector3.zero)), rot = CFrame.identity })
		rig.index[name] = #rig.nodes return #rig.nodes end
	for _, name in d.order do add(name) end
	function rig:set(name, x, y, z) self.nodes[self.index[name]].rot = CFrame.fromEulerAnglesYXZ(x, y or 0, z or 0) end
	function rig:place(root) for _, n in self.nodes do n.world = (n.parent and self.nodes[n.parent].world or root) * n.offset * n.rot end end
	return rig
end
