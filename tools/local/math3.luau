--!native
local VM, CM = {}, {}
local function V(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, VM) end
local sqrt, sin, cos, atan2, asin = math.sqrt, math.sin, math.cos, math.atan2, math.asin
local vf = {}
function vf.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function vf.Cross(a, b) return V(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function vf.Lerp(a, b, u) return V(a.X + (b.X - a.X) * u, a.Y + (b.Y - a.Y) * u, a.Z + (b.Z - a.Z) * u) end
function vf.Max(a, b) return V(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end
function vf.Min(a, b) return V(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
function vf.Abs(a) return V(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end
function vf.Angle(a, b) return math.acos(math.clamp(vf.Dot(a, b) / a.Magnitude / b.Magnitude, -1, 1)) end
function vf.FuzzyEq(a, b, e) return (a - b).Magnitude < (e or 1e-5) end
VM.__index = function(a, k) if k == "Magnitude" then return sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z) elseif k == "Unit" then local m = sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z) return V(a.X / m, a.Y / m, a.Z / m) end return vf[k] end
VM.__add = function(a, b) return V(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
VM.__sub = function(a, b) return V(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
VM.__mul = function(a, b) if type(a) == "number" then return V(a * b.X, a * b.Y, a * b.Z) elseif type(b) == "number" then return V(a.X * b, a.Y * b, a.Z * b) end return V(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
VM.__div = function(a, b) if type(b) == "number" then return V(a.X / b, a.Y / b, a.Z / b) elseif type(a) == "number" then return V(a / b.X, a / b.Y, a / b.Z) end return V(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
VM.__unm = function(a) return V(-a.X, -a.Y, -a.Z) end
VM.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
VM.__tostring = function(a) return string.format("%.4f, %.4f, %.4f", a.X, a.Y, a.Z) end
local Vector3 = { new = V, zero = V(0, 0, 0), one = V(1, 1, 1), xAxis = V(1, 0, 0), yAxis = V(0, 1, 0), zAxis = V(0, 0, 1) }
-- CFrame: p, r11..r33
local function C(x, y, z, a, b, c, d, e, f, g, h, i) return setmetatable({ x, y, z, a, b, c, d, e, f, g, h, i }, CM) end
local function mul(m, n)
	return C(m[4] * n[1] + m[5] * n[2] + m[6] * n[3] + m[1], m[7] * n[1] + m[8] * n[2] + m[9] * n[3] + m[2], m[10] * n[1] + m[11] * n[2] + m[12] * n[3] + m[3],
		m[4] * n[4] + m[5] * n[7] + m[6] * n[10], m[4] * n[5] + m[5] * n[8] + m[6] * n[11], m[4] * n[6] + m[5] * n[9] + m[6] * n[12],
		m[7] * n[4] + m[8] * n[7] + m[9] * n[10], m[7] * n[5] + m[8] * n[8] + m[9] * n[11], m[7] * n[6] + m[8] * n[9] + m[9] * n[12],
		m[10] * n[4] + m[11] * n[7] + m[12] * n[10], m[10] * n[5] + m[11] * n[8] + m[12] * n[11], m[10] * n[6] + m[11] * n[9] + m[12] * n[12])
end
local function axis(u, t) -- вокруг оси
	local c, s = cos(t), sin(t) local k, x, y, z = 1 - c, u.X, u.Y, u.Z
	return C(0, 0, 0, c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k)
end
local cf = {}
function cf.Inverse(m) local x, y, z = m[1], m[2], m[3] return C(-(m[4] * x + m[7] * y + m[10] * z), -(m[5] * x + m[8] * y + m[11] * z), -(m[6] * x + m[9] * y + m[12] * z), m[4], m[7], m[10], m[5], m[8], m[11], m[6], m[9], m[12]) end
function cf.ToAxisAngle(m)
	local w2 = m[4] + m[8] + m[12] local c = math.clamp((w2 - 1) / 2, -1, 1)
	local v = V(m[11] - m[9], m[6] - m[10], m[7] - m[5]) local s = v.Magnitude / 2 local t = atan2(s, c)
	if s > 1e-6 then return v.Unit, t end
	if c > 0 then return V(1, 0, 0), 0 end
	local x, y, z = sqrt(math.max(0, (m[4] + 1) / 2)), sqrt(math.max(0, (m[8] + 1) / 2)), sqrt(math.max(0, (m[12] + 1) / 2))
	if x >= y and x >= z then y = m[5] / (2 * x) z = m[6] / (2 * x) elseif y >= z then x = m[5] / (2 * y) z = m[9] / (2 * y) else x = m[6] / (2 * z) y = m[9] / (2 * z) end
	return V(x, y, z).Unit, math.pi
end
function cf.Lerp(a, b, u) local ra, rb = a.Rotation, b.Rotation local ax, t = cf.ToAxisAngle(mul(cf.Inverse(ra), rb)) local r = mul(ra, axis(ax, t * u)) r[1], r[2], r[3] = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u return r end
function cf.GetComponents(m) return m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12] end
cf.components = cf.GetComponents
function cf.VectorToWorldSpace(m, v) return V(m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z, m[10] * v.X + m[11] * v.Y + m[12] * v.Z) end
function cf.VectorToObjectSpace(m, v) return V(m[4] * v.X + m[7] * v.Y + m[10] * v.Z, m[5] * v.X + m[8] * v.Y + m[11] * v.Z, m[6] * v.X + m[9] * v.Y + m[12] * v.Z) end
function cf.PointToWorldSpace(m, v) return m * v end
function cf.PointToObjectSpace(m, v) return cf.VectorToObjectSpace(m, v - m.Position) end
function cf.ToObjectSpace(m, n) return mul(cf.Inverse(m), n) end
function cf.ToWorldSpace(m, n) return mul(m, n) end
function cf.Orthonormalize(m) return m end
function cf.ToEulerAnglesXYZ(m) return atan2(-m[9], m[12]), asin(math.clamp(m[6], -1, 1)), atan2(-m[5], m[4]) end
cf.ToEulerAngles = cf.ToEulerAnglesXYZ
function cf.ToEulerAnglesYXZ(m) return asin(math.clamp(-m[9], -1, 1)), atan2(m[6], m[12]), atan2(m[7], m[8]) end
cf.ToOrientation = cf.ToEulerAnglesYXZ
CM.__index = function(m, k)
	if k == "Position" or k == "p" then return V(m[1], m[2], m[3]) elseif k == "X" then return m[1] elseif k == "Y" then return m[2] elseif k == "Z" then return m[3]
	elseif k == "Rotation" then return C(0, 0, 0, m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12])
	elseif k == "LookVector" then return V(-m[6], -m[9], -m[12]) elseif k == "RightVector" or k == "XVector" then return V(m[4], m[7], m[10]) elseif k == "UpVector" or k == "YVector" then return V(m[5], m[8], m[11]) elseif k == "ZVector" then return V(m[6], m[9], m[12]) end
	return cf[k]
end
CM.__mul = function(m, n) if getmetatable(n) == VM then return V(m[4] * n.X + m[5] * n.Y + m[6] * n.Z + m[1], m[7] * n.X + m[8] * n.Y + m[9] * n.Z + m[2], m[10] * n.X + m[11] * n.Y + m[12] * n.Z + m[3]) end return mul(m, n) end
CM.__add = function(m, v) return C(m[1] + v.X, m[2] + v.Y, m[3] + v.Z, m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12]) end
CM.__sub = function(m, v) return m + -v end
CM.__eq = function(a, b) for i = 1, 12 do if a[i] ~= b[i] then return false end end return true end
CM.__tostring = function(m) return string.format("%.3f %.3f %.3f", m[1], m[2], m[3]) end
local X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
local CFrame = {}
function CFrame.fromMatrix(p, x, y, z) z = z or x:Cross(y).Unit return C(p.X, p.Y, p.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z) end
function CFrame.lookAt(a, b, up) local z = (a - b).Unit local x = (up or Y):Cross(z) x = if x.Magnitude < 1e-5 then X else x.Unit return CFrame.fromMatrix(a, x, z:Cross(x), z) end
function CFrame.lookAlong(a, d, up) return CFrame.lookAt(a, a + d, up) end
function CFrame.new(x, y, z, a, b, c, d, e, f, g, h, i)
	if x == nil then return C(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if type(x) == "table" then if y then return CFrame.lookAt(x, y) end return C(x.X, x.Y, x.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if a then return C(x, y, z, a, b, c, d, e, f, g, h, i) end
	return C(x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end
function CFrame.Angles(x, y, z) return mul(mul(axis(X, x or 0), axis(Y, y or 0)), axis(Z, z or 0)) end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromEulerAnglesYXZ(x, y, z) return mul(mul(axis(Y, y), axis(X, x)), axis(Z, z)) end
CFrame.fromOrientation = CFrame.fromEulerAnglesYXZ
function CFrame.fromEulerAngles(x, y, z, o) o = tostring(o) if o:find("ZXY") then return mul(mul(axis(Z, z), axis(X, x)), axis(Y, y)) elseif o:find("YXZ") then return CFrame.fromEulerAnglesYXZ(x, y, z) end return CFrame.Angles(x, y, z) end
function CFrame.fromAxisAngle(u, t) return axis(u.Unit, t) end
CFrame.identity = CFrame.new()
return { Vector3 = Vector3, CFrame = CFrame, isV = function(x) return getmetatable(x) == VM end, isC = function(x) return getmetatable(x) == CM end }
