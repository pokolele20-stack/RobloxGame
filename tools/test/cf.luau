-- Vector3 и CFrame для проверок без Roblox: ровно то, что нужно походке.
local V = {}
local function vec(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V) end
local function num(v, k) return if type(v) == "number" then v else v[k] end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
V.__mul = function(a, b) return vec(num(a, "X") * num(b, "X"), num(a, "Y") * num(b, "Y"), num(a, "Z") * num(b, "Z")) end
V.__div = function(a, b) return vec(a.X / num(b, "X"), a.Y / num(b, "Y"), a.Z / num(b, "Z")) end
V.__index = function(a, k)
	if k == "Magnitude" then return math.sqrt(a.X ^ 2 + a.Y ^ 2 + a.Z ^ 2) elseif k == "Unit" then return a / a.Magnitude end
	return V[k]
end
function V.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V.Cross(a, b) return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V.Lerp(a, b, t) return a + (b - a) * t end
Vector3 = { new = vec, zero = vec() }
local C = {}
local function make(p, m) return setmetatable({ Position = p, m = m }, C) end -- m: строки поворота
C.__mul = function(a, b)
	local m = a.m
	local function turn(v) return vec(m[1] * v.X + m[2] * v.Y + m[3] * v.Z, m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z) end
	if getmetatable(b) == V then return turn(b) + a.Position end
	local n, r = b.m, {}
	for i = 0, 2 do for j = 1, 3 do r[i * 3 + j] = m[i * 3 + 1] * n[j] + m[i * 3 + 2] * n[j + 3] + m[i * 3 + 3] * n[j + 6] end end
	return make(turn(b.Position) + a.Position, r)
end
C.__index = function(a, k)
	if k == "LookVector" then return vec(-a.m[3], -a.m[6], -a.m[9]) elseif k == "UpVector" then return vec(a.m[2], a.m[5], a.m[8]) elseif k == "RightVector" then return vec(a.m[1], a.m[4], a.m[7]) elseif k == "Rotation" then return make(vec(), a.m) end
	return C[k]
end
function C.Inverse(a)
	local m = a.m
	local r = make(vec(), { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] })
	return make(r * -a.Position, r.m)
end
function C.PointToObjectSpace(a, p) return a:Inverse() * p end
function C.PointToWorldSpace(a, p) return a * p end
function C.VectorToObjectSpace(a, p) return a.Rotation:Inverse() * p end
function C.VectorToWorldSpace(a, p) return a.Rotation * p end
-- Ось и угол между поворотами: доля угла.
function C.Lerp(a, b, t)
	local d = (a:Inverse() * b).m
	local ang = math.acos(math.clamp((d[1] + d[5] + d[9] - 1) / 2, -1, 1))
	local p = a.Position:Lerp(b.Position, t)
	if ang < 1e-5 then return make(p, b.m) end
	local ax = vec(d[8] - d[6], d[3] - d[7], d[4] - d[2])
	ax = if ax.Magnitude > 1e-6 then ax.Unit else vec(1, 0, 0)
	local c, s = math.cos(ang * t), math.sin(ang * t)
	local x, y, z, o = ax.X, ax.Y, ax.Z, 1 - c
	local r = make(vec(), a.m) * make(vec(), { c + x * x * o, x * y * o - z * s, x * z * o + y * s, y * x * o + z * s, c + y * y * o, y * z * o - x * s, z * x * o - y * s, z * y * o + x * s, c + z * z * o })
	return make(p, r.m)
end
local ONE = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
CFrame = { identity = make(vec(), ONE) }
function CFrame.new(x, y, z) return make(if type(x) == "table" then x else vec(x, y, z), ONE) end
function CFrame.fromMatrix(p, x, y, z) return make(p, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z }) end
function CFrame.lookAt(p, to)
	local z = (p - to).Unit
	local x = vec(0, 1, 0):Cross(z)
	x = if x.Magnitude > 1e-4 then x.Unit else vec(1, 0, 0)
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end
function CFrame.fromAxisAngle(a, ang)
	local c, s, o = math.cos(ang), math.sin(ang), 1 - math.cos(ang)
	local x, y, z = a.X, a.Y, a.Z
	return make(vec(), { c + x * x * o, x * y * o - z * s, x * z * o + y * s, y * x * o + z * s, c + y * y * o, y * z * o - x * s, z * x * o - y * s, z * y * o + x * s, c + z * z * o })
end
function CFrame.Angles(x, y, z)
	local a, b, c, d, e, f = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	return make(vec(), { c * e, -c * f, d, a * f + b * d * e, a * e - b * d * f, -b * c, b * f - a * d * e, b * e + a * d * f, a * c })
end
return true
