-- Подмена классов Roblox для tools/preview/giant.py: ровно столько, сколько просит Giants.luau и файлы великанов.
local V = {}
V.__index = function(v, k)
	if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
	if k == "Unit" then local m = v.Magnitude return V.new(v.X / m, v.Y / m, v.Z / m) end
	return V[k]
end
function V.new(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V) end
V.__add = function(a, b) return V.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return V.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b) if type(a) == "number" then a, b = b, a end if type(b) == "number" then return V.new(a.X * b, a.Y * b, a.Z * b) end return V.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V.__div = function(a, b) return V.new(a.X / b, a.Y / b, a.Z / b) end
V.__unm = function(a) return V.new(-a.X, -a.Y, -a.Z) end
V.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function V:Dot(b) return self.X * b.X + self.Y * b.Y + self.Z * b.Z end
function V:Cross(b) return V.new(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X) end
function V:Lerp(b, t) return self + (b - self) * t end
local Vector3 = { new = V.new, zero = V.new(), one = V.new(1, 1, 1), xAxis = V.new(1), yAxis = V.new(0, 1), zAxis = V.new(0, 0, 1) }
local Vector2 = { new = function(x, y) return V.new(x, y, 0) end }
local C = {}
local function cf(p, r) return setmetatable({ p = p, r = r }, C) end
local I = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function mm(a, b)
	local o = {}
	for i = 0, 2 do for j = 0, 2 do o[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[j + 4] + a[i * 3 + 3] * b[j + 7] end end
	return o
end
local function mv(a, v) return V.new(a[1] * v.X + a[2] * v.Y + a[3] * v.Z, a[4] * v.X + a[5] * v.Y + a[6] * v.Z, a[7] * v.X + a[8] * v.Y + a[9] * v.Z) end
local function tr(a) return { a[1], a[4], a[7], a[2], a[5], a[8], a[3], a[6], a[9] } end
C.__index = function(c, k)
	if k == "Position" then return c.p end
	if k == "Rotation" then return cf(V.new(), c.r) end
	if k == "LookVector" then return V.new(-c.r[3], -c.r[6], -c.r[9]) end
	if k == "RightVector" then return V.new(c.r[1], c.r[4], c.r[7]) end
	if k == "UpVector" then return V.new(c.r[2], c.r[5], c.r[8]) end
	if k == "X" or k == "Y" or k == "Z" then return c.p[k] end
	return C[k]
end
C.__mul = function(a, b) if getmetatable(b) == V then return mv(a.r, b) + a.p end return cf(mv(a.r, b.p) + a.p, mm(a.r, b.r)) end
C.__add = function(a, b) return cf(a.p + b, a.r) end
C.__sub = function(a, b) return cf(a.p - b, a.r) end
C.__eq = function(a, b) return false end
function C:Inverse() local t = tr(self.r) return cf(-mv(t, self.p), t) end
function C:PointToObjectSpace(v) return mv(tr(self.r), v - self.p) end
function C:PointToWorldSpace(v) return self * v end
function C:VectorToObjectSpace(v) return mv(tr(self.r), v) end
function C:VectorToWorldSpace(v) return mv(self.r, v) end
function C:ToEulerAnglesYXZ() local r = self.r return math.asin(math.clamp(-r[6], -1, 1)), math.atan2(r[3], r[9]), math.atan2(r[4], r[5]) end
local function axis(v, a)
	local c, s, x, y, z = math.cos(a), math.sin(a), v.X, v.Y, v.Z
	local t = 1 - c
	return cf(V.new(), { t * x * x + c, t * x * y - s * z, t * x * z + s * y, t * x * y + s * z, t * y * y + c, t * y * z - s * x, t * x * z - s * y, t * y * z + s * x, t * z * z + c })
end
function C:Lerp(b, t)
	local d = mm(tr(self.r), b.r)
	local ang = math.acos(math.clamp((d[1] + d[5] + d[9] - 1) / 2, -1, 1))
	local p = self.p:Lerp(b.p, t)
	if ang < 1e-4 then return cf(p, self.r) end
	local v = V.new(d[8] - d[6], d[3] - d[7], d[4] - d[2])
	if v.Magnitude < 1e-6 then return cf(p, if t < 0.5 then self.r else b.r) end
	return cf(p, mm(self.r, axis(v.Unit, ang * t).r))
end
local CFrame = { identity = cf(V.new(), I) }
function CFrame.new(x, y, z) if type(x) == "table" then return cf(x, I) end return cf(V.new(x, y, z), I) end
function CFrame.fromAxisAngle(v, a) return axis(v, a) end
function CFrame.fromEulerAnglesYXZ(x, y, z) return axis(V.new(0, 1, 0), y) * axis(V.new(1, 0, 0), x) * axis(V.new(0, 0, 1), z) end
CFrame.fromOrientation = CFrame.fromEulerAnglesYXZ
function CFrame.Angles(x, y, z) return axis(V.new(1, 0, 0), x) * axis(V.new(0, 1, 0), y) * axis(V.new(0, 0, 1), z) end
function CFrame.lookAt(a, b, up)
	local z = (a - b).Unit
	local x = (up or V.new(0, 1, 0)):Cross(z).Unit
	local y = z:Cross(x)
	return cf(a, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
end
function CFrame.fromMatrix(p, x, y, z)
	z = z or x:Cross(y).Unit
	return cf(p, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
end
local K = {}
K.__index = K
K.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
local Color3 = {}
function Color3.new(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, K) end
function Color3.fromHex(h) h = string.gsub(h, "#", "") local n = tonumber(h, 16) return Color3.new(bit32.extract(n, 16, 8) / 255, bit32.extract(n, 8, 8) / 255, bit32.extract(n, 0, 8) / 255) end
function Color3.fromHSV(h, s, v)
	local function f(n) local k = (n + h * 6) % 6 return v - v * s * math.max(0, math.min(k, 4 - k, 1)) end
	return Color3.new(f(5), f(3), f(1))
end
function K:ToHSV()
	local r, g, b = self.R, self.G, self.B
	local v = math.max(r, g, b)
	local c = v - math.min(r, g, b)
	local h = if c == 0 then 0 elseif v == r then ((g - b) / c) % 6 elseif v == g then (b - r) / c + 2 else (r - g) / c + 4
	return h / 6, if v == 0 then 0 else c / v, v
end
function K:Lerp(b, t) return Color3.new(self.R + (b.R - self.R) * t, self.G + (b.G - self.G) * t, self.B + (b.B - self.B) * t) end
function K:ToHex() return string.format("%02x%02x%02x", self.R * 255 + 0.5, self.G * 255 + 0.5, self.B * 255 + 0.5) end
local task = { spawn = function(f) end }
local warn = function(...) print("ВНИМАНИЕ", ...) end
local Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return k end }) end })
local Obj = {}
Obj.__index = Obj
function Obj:Destroy() end
local Instance = { new = function(kind) return setmetatable({ kind = kind }, Obj) end }
local proxy
proxy = function(name)
	return setmetatable({ Name = name }, { __index = function(_, k)
		if k == "WaitForChild" or k == "FindFirstChild" or k == "GetService" then return function(_, n) return if k == "FindFirstChild" and not __m[n] then nil else proxy(n) end end
		if k == "Parent" then return proxy("?") end
		return proxy(k)
	end })
end
local ColorSequence, NumberSequence = { new = function(...) return { ... } end }, { new = function(...) return { ... } end } -- ленты ветра и жижа здесь не рисуются, только считаются
local game, script = proxy("game"), proxy("script")
local plain = require
local function require(m) local n = if type(m) == "table" then m.Name else m if __c[n] == nil then __c[n] = __m[n]() end return __c[n] end

-- ---------- клиентские соседи ----------
local JSON_RIG = --RIG
local BARS = {}
local RIGS = {}
local Rig = { root = Instance.new("Folder") }
Rig.__index = Rig
function Rig.exists(id) return JSON_RIG[id] ~= nil end
function Rig.new(id)
	local d = JSON_RIG[id]
	if not d then -- вал моржа: восемь плашек там, где его куски
		local bits = {}
		for i = 1, 8 do bits[`Bit{i}`] = __c.Make.part(V.new(7.2, 1, 7.6), CFrame.new(0, -90, 0), Color3.fromHex("FFFFFF")) end
		return { model = Instance.new("Model"), shift = function(_, n, by) bits[n].by = by end, place = function(_, at) for i = 1, 8 do local b = bits[`Bit{i}`] b.CFrame = at * CFrame.new(29 - 7.25 * (i - 0.5), 4.3, 0) * b.by end end, destroy = function() end }
	end
	local self = setmetatable({ id = id, nodes = {}, index = {}, scale = 1, height = d.height, model = Instance.new("Model") }, Rig)
	for i, n in d.nodes do
		local home = V.new(n[3], n[4], n[5])
		local up = if n[2] > 0 then self.nodes[n[2]].home else V.new()
		self.nodes[i] = { name = n[1], parent = if n[2] > 0 then n[2] else nil, offset = CFrame.new(home - up), home = home, rot = CFrame.identity, world = CFrame.identity }
		self.index[n[1]] = i
	end
	table.insert(RIGS, self)
	return self
end
function Rig.resize(self, k)
	self.scale *= k self.height *= k
	for _, n in self.nodes do n.offset = CFrame.new(n.offset.Position * k) n.home *= k end
end
function Rig.place(self, root) self.root = root for _, n in self.nodes do n.world = (if n.parent then self.nodes[n.parent].world else root) * n.offset * n.rot end end
function Rig.shift(self, name, by) self.nodes[self.index[name]].rot = by end
function Rig.node(self, name) return self.nodes[self.index[name]].world end
function Rig.destroy() end
-- Предмет набора: на листе это столбик.
function Rig.static(id, height, at)
	local p = Instance.new("Part") p.Size, p.CFrame, p.Color, p.Transparency = V.new(16, 1, 16), at, Color3.fromHex("FF5CAE"), 0
	table.insert(BARS, p)
	function p.PivotTo(self, to) self.CFrame = to * CFrame.new(0, height or 6, 0) end
	return p
end
__c.Rig = Rig
local NEWS = {}
local function news(k) return function(a, b, c) table.insert(NEWS, k .. (if type(a) == "string" then ":" .. a .. ":" .. tostring(b) else "")) return {} end end
__c.Make = {
	part = function(size, at, color, _, mat, shape) local p = Instance.new("Part") p.Size, p.CFrame, p.Color, p.Transparency, p.Shape, p.Material = size, at, color, 0, shape or "Block", mat or "SmoothPlastic" table.insert(BARS, p) return p end,
	shard = function(size, at, color, _, neon) local p = Instance.new("Part") p.Size, p.CFrame, p.Color, p.Transparency, p.Shape, p.Material = size, at, color, 0, "Shard", if neon then "Neon" else "SmoothPlastic" table.insert(BARS, p) return p end,
	anchor = function(at) local p = Instance.new("Part") p.CFrame = at return p end,
	soft = function(p, d) local e = Instance.new("ParticleEmitter") e.soft, e.at = d, p return e end,
}
__c.Fx = setmetatable({}, { __index = function(_, k) return news(k) end })
__c.Sound = { play = news("sound"), voice = news("voice") }
__c.Alive = { push = news("push") }
__c.TrackView = { sweep = function(...) return {} end, clearing = function() end }
__c.Path = { START_Z = -190, frame = function(d, x, y) return CFrame.new(x or 0, y or 0, -d) end }

-- ---------- встреча ----------
local Giants, Sim, Strike, Track, Zones, Balance = require("Giants"), require("Sim"), require("Strike"), require("Track"), require("Zones"), require("Balance")
local ZONE, MODE, SPEED, FPS = --ARGS
for i, z in Zones.list do if z.id == ZONE then ZONE = i end end
Strike.AWAKE[ZONE] = true
local seed, spot
local SIDE, ACT = --SIDE
for n = 1, 300 do
	for _, s in Track.giantsOf(n * 70 + 13) do
		if s.zone == ZONE and s.act == ACT and (s.dice[1] < 0.5) == (SIDE ~= "right") then seed, spot = n * 70 + 13, s break end
	end
	if spot then break end
end
local s = Sim.new(seed, { speed = 0, force = SPEED, cruise = SPEED, shields = 0, magnet = 0, nitro = 1, basket = 1, coins = 0 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, spot.zone)
s.d, s.v, s.lead, s.ghost, s.wildNext, s.x, s.giantNext = spot.d - SPEED * 5.4, SPEED, 200, 0, 999, if MODE == "hit" then 6 else -2, spot.id
Sim.clear(s, { 50, SPEED * 9 })
local function row(c, scale) return { c.p.X, c.p.Y, c.p.Z, unpack(c.r) } end
local function out(v) local t = {} for i, x in v do t[i] = string.format(if math.abs(x) > 100 then "%.3f" else "%.5g", x) end return table.concat(t, ",") end
print("ВСТРЕЧА", spot.d, seed)
local G
local struck, camPos, camLook = {}, nil, nil
for k = 1, 60 * 14 do
	s.v, s.lead, s.shield = if MODE == "hit" and s.giant and s.giant.hit then s.v else SPEED, 200, 0
	local g = s.giant
	local steer, jump, duck = 0, false, false
	if g and MODE == "hit" and g.t > 0.3 and not g.hit then
		steer = if g.how == "wind" then -1 else Sim.toward(s, g.blows[1].x) -- прямо в метку
	end
	if g and MODE == "dodge" then
		local to
		to, jump, duck = Strike.play(g, s.d, s.x, s.v, 0.6)
		if g.how == "wind" then to = 4 end
		steer = if to and g.t > 0.4 then Sim.toward(s, to) else 0
	end
	local events = Sim.step(s, 1 / 60, { steer = steer, jump = jump, duck = duck, nitro = false })
	for _, e in events do if Giants.event(e) then table.insert(NEWS, e.kind .. (if e.value then ":" .. e.value else "")) end end
	Giants.update(1 / 60, s)
	G = Giants.now()
	if not G or (G.track ~= "main" and G.since > (if G.look.gone then 3.2 else 4.6)) then if G then break end continue end
	-- Камера заезда: те же числа, что в RunView.camera для упряжки средних зверей, и поправка великана.
	local pos, look = { d = -34, x = s.x * 0.62, y = 30 + s.y * 0.35 }, { d = 43, x = s.x * 0.5, y = 1 + s.y * 0.6 }
	local fov = 60 + math.clamp((s.v - 60) / 140, 0, 1) * 8
	fov += Giants.camera(s.d, pos, look, fov)
	local function follow(a, b) if not a then return b end local w = 1 - math.exp(-14 / 60) return { d = a.d + (b.d - a.d) * w, x = a.x + (b.x - a.x) * w, y = a.y + (b.y - a.y) * w } end
	camPos, camLook = follow(camPos, pos), follow(camLook, look)
	-- В миг каждого удара: какая кость ближе всего к середине метки.
	for n, blow in if s.giant then s.giant.blows else {} do
		if not struck[n] and s.giant.t >= blow.at and blow.kind == "hit" then
			struck[n] = true
			local best, far = "", math.huge
			for _, node in G.rig.nodes do
				local p = node.world.Position
				local gap = Vector3.new(math.max(0, math.abs(p.X - blow.x) - (if blow.round then 0 else blow.r * 0.5)), p.Y, math.max(0, math.abs(-p.Z - (blow.a + blow.b) / 2) - (if blow.round then 0 else (blow.b - blow.a) * 0.4))).Magnitude
				if gap < far then best, far = node.name, gap end
			end
			print(string.format("удар %d в %.2f с: %s в %.1f studs от середины метки, метка %.0f на %.0f", n, G.t, best, far, blow.r * 2, blow.b - blow.a))
		end
	end
	if G.t < -5 then continue end
	local rows = {}
	for i, n in G.rig.nodes do rows[i] = out(row(n.world)) end
	local bars = {}
	for _, b in BARS do if b.Transparency < 0.97 and b.CFrame.Y > -200 then table.insert(bars, out({ b.Size.X, b.Size.Y, b.Size.Z }) .. "," .. out(row(b.CFrame)) .. "," .. b.Color:ToHex() .. "," .. string.format("%.2f,%s,%s", b.Transparency, b.Shape or "Block", b.Material or "Neon")) end end
	local puffs = {}
	for n, d in G.dust do if d[2].Enabled then local a = d[1].CFrame table.insert(puffs, n .. "," .. out({ a.X, a.Y, a.Z, d[2].soft.size }) .. "," .. d[2].soft.colors[1]) end end
	print("К", string.format("%.3f %s %.3f %.2f %.2f %.2f %.3f %.2f", G.t, G.track, G.since, s.d, s.x + (Giants.shove(1 / 60)), s.y, G.rig.scale, s.v) .. string.format(" %.1f %d", G.at - spot.d, G.side) .. string.format(" %.2f %.2f %.2f %.2f %.2f %.2f %.2f", s.d + camPos.d, camPos.x, camPos.y, s.d + camLook.d, camLook.x, camLook.y, fov), table.concat(rows, ";"), table.concat(bars, ";"), table.concat(puffs, ";"), table.concat(NEWS, " "), (function()
		local t = {}
		for _, r in RIGS do
			if r ~= G.rig and r.root and r.root.Y > -200 then
				local q = {}
				for i, n in r.nodes do q[i] = out(row(n.world)) end
				table.insert(t, r.id .. "|" .. r.scale .. "|" .. table.concat(q, ";"))
			end
		end
		return table.concat(t, "#")
	end)())
	table.clear(NEWS)
end
