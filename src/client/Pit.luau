--!strict
-- Воронка в дороге: сначала полотно вспухает бугром и трескается, потом лопается, глыбы разлетаются, рваный край остаётся стоять, а куски лежать.
-- new строит всё заранее, swell поднимает бугор, burst раскрывает, step зовут каждый кадр. Из неё выходят хранители, что живут под землёй.
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Alive = require(script.Parent.Alive)
local Fx = require(script.Parent.Fx)

local Pit = {}
Pit.__index = Pit

local SIDES = 11
local THICK, SOIL = 0.7, 1.5 -- корка дороги и земля под ней
local GRAVITY = 230
local V, sin, cos = Vector3.new, math.sin, math.cos

type Slab = { parts: { BasePart }, rel: { CFrame }, hinge: CFrame, axis: Vector3, tilt: number, v: number, to: number }
type Lump = { parts: { BasePart }, rel: { CFrame }, at: CFrame, v: Vector3, w: Vector3, r: number, flat: number, rest: boolean, slab: Slab?, home: CFrame }
export type Pit = any

-- Плоский треугольник из двух клиньев. Углы в плоскости y = 0, толщина уходит вниз.
local function tri(a: Vector3, b: Vector3, c: Vector3, thick: number, color: Color3, folder: Instance): ({ BasePart }, { CFrame })
	local ab, ac, bc = b - a, c - a, c - b
	if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then
		a, b, c = c, a, b
	elseif ac.Magnitude > bc.Magnitude then
		a, b, c = b, a, c
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	local high = math.abs(ab:Dot(up))
	local parts: { BasePart }, at: { CFrame } = {}, {}
	for i = 1, 2 do
		local edge, k = if i == 1 then ab else ac, if i == 1 then 1 else -1
		local rel = CFrame.fromMatrix((a + (if i == 1 then b else c)) / 2 - V(0, thick / 2, 0), right * k, up, back * k)
		parts[i] = Make.wedge(V(thick, high, math.abs(edge:Dot(back))), rel, color, folder)
		at[i] = rel
	end
	return parts, at
end

-- at: середина воронки на дороге, r: радиус, crust: цвет дороги, soil: цвет земли под ней.
function Pit.new(at: CFrame, r: number, crust: Color3): Pit
	local folder = Instance.new("Folder")
	folder.Name = "Pit"
	folder.Parent = Rig.root
	local black = Color3.new(0.05, 0.02, 0.05)
	local soil, deep = crust:Lerp(black, 0.5), crust:Lerp(black, 0.86)
	local self: any = setmetatable({ at = at, r = r, folder = folder, slabs = {}, lumps = {}, t = 0, open = -1, high = 0, clouds = {}, floor = {}, crust = crust }, Pit)
	local rand = math.random
	-- Дно: тёмное пятно под коркой. Видно только в трещинах и когда край раскрылся.
	for i, k in { 1, 0.72 } do
		local d = Make.part(V(0.1, 2 * r * 0.93 * k, 2 * r * 0.93 * k), CFrame.new(0, -400, 0), if i == 1 then deep:Lerp(soil, 0.35) else deep, folder, nil, Enum.PartType.Cylinder)
		d.CastShadow = false
		self.floor[d] = at * CFrame.new(0, 0.03 + 0.05 * i, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local rim: { [number]: Vector3 }, neck: { [number]: Vector3 } = {}, {}
	for i = 0, SIDES - 1 do
		local a = (i + 0.24 * (rand() - 0.5)) / SIDES * 2 * math.pi
		local far, near = r * (0.93 + 0.2 * rand()), r * (0.42 + 0.26 * rand())
		rim[i] = V(cos(a) * far, 0, sin(a) * far)
		neck[i] = V(cos(a + 0.1) * near, 0, sin(a + 0.1) * near)
	end
	for i = 0, SIDES - 1 do
		local k = (i + 1) % SIDES
		local o1, o2, m1, m2 = rim[i], rim[k], neck[i], neck[k]
		local mid = (o1 + o2) / 2
		-- Щель между глыбами: в неё видно темноту, это и есть трещины.
		local seam = (mid + (m1 + m2) / 2) / 2
		o1, o2, m1, m2 = o1:Lerp(seam, 0.035), o2:Lerp(seam, 0.035), m1:Lerp(seam, 0.05), m2:Lerp(seam, 0.05)
		-- Петля по внешней кромке: корка встаёт на ней, как льдина.
		local axis = (o1 - o2).Unit
		local slab: Slab = { parts = {}, rel = {}, hinge = CFrame.new(mid), axis = axis, tilt = 0, v = 0, to = 0 }
		local tint = crust:Lerp(Color3.new(1, 1, 1), 0.05 * (rand() - 0.3))
		-- Зубец: внутренняя кромка каждой глыбы ломается в своём месте.
		local tooth = m1:Lerp(m2, 0.35 + 0.3 * rand()) * (0.62 + 0.3 * rand())
		for layer = 1, 2 do
			local thick, color, drop = if layer == 1 then THICK else SOIL, if layer == 1 then tint else soil, if layer == 1 then V(0, 0, 0) else V(0, -THICK, 0)
			for _, corners in { { o1, o2, m1 }, { o2, m2, m1 }, { m1, m2, tooth } } do
				local parts, rel = tri(corners[1] + drop, corners[2] + drop, corners[3] + drop, thick, color, folder)
				for n, p in parts do
					table.insert(slab.parts, p)
					table.insert(slab.rel, (slab.hinge:ToObjectSpace(rel[n])))
				end
			end
		end
		table.insert(self.slabs, slab)
		-- Серединный кусок: в бугре он продолжает глыбу, при взрыве отлетает.
		local lump: Lump = { parts = {}, rel = {}, at = at, v = V(0, 0, 0), w = V(0, 0, 0), r = r * 0.16, flat = 0.75, rest = false, slab = slab, home = CFrame.identity }
		local heart = (m1 + m2) / 3
		lump.home = slab.hinge:ToObjectSpace(CFrame.new(heart))
		for layer = 1, 2 do
			local drop = if layer == 1 then V(0, 0, 0) else V(0, -THICK, 0)
			local parts, rel = tri(m1 * 0.95 + drop, m2 * 0.95 + drop, drop, if layer == 1 then THICK else SOIL * 0.8, if layer == 1 then tint else soil, folder)
			for n, p in parts do
				table.insert(lump.parts, p)
				table.insert(lump.rel, (CFrame.new(heart):ToObjectSpace(rel[n])))
			end
		end
		table.insert(self.lumps, lump)
	end
	-- Комья из глубины: до взрыва лежат под дорогой.
	for i = 1, 14 do
		local size = V(1.2 + 2.2 * rand(), 0.9 + 1.4 * rand(), 1.2 + 2 * rand())
		local p = if i % 3 == 0 then Make.wedge(size, CFrame.new(0, -400, 0), crust, folder) else Make.part(size, CFrame.new(0, -400, 0), if i % 3 == 1 then soil else soil:Lerp(crust, 0.4), folder)
		table.insert(self.lumps, { parts = { p }, rel = { CFrame.identity }, at = CFrame.new(0, -400, 0), v = V(0, 0, 0), w = V(0, 0, 0), r = size.Magnitude * 0.3, flat = size.Y / 2, rest = false, slab = nil, home = CFrame.identity })
	end
	-- Пыль сначала сочится из трещин, потом бьёт облаком.
	for i, d in { { size = 5, rate = 26, life = 0.7, up = 12, speed = 7 }, { size = 13, rate = 70, life = 1.15, up = 16, speed = 26 } } do
		local a = Make.anchor(at * CFrame.new(0, if i == 1 then 1 else 3, 0), folder)
		a.Size = V(r * (if i == 1 then 1.2 else 1.7), 1, r * (if i == 1 then 1.2 else 1.7))
		local e = Make.soft(a, { tex = "smoke", colors = { crust:Lerp(Color3.new(1, 1, 1), 0.55):ToHex(), crust:Lerp(Color3.new(1, 1, 1), 0.25):ToHex() }, size = d.size, rate = d.rate, life = d.life, speed = d.speed, up = d.up, spin = 40, alpha = 0.35, grow = 1.5 })
		e.Enabled = false
		self.clouds[i] = e
	end
	self:pose()
	return self
end

-- Бугор: u от 0 до 1, на сколько вспух.
function Pit.swell(self: any, u: number)
	self.high = u
	self.clouds[1].Enabled = u > 0.15 and self.open < 0
end

-- Лопнуло: край встаёт и пружинит, середина и комья летят.
function Pit.burst(self: any)
	if self.open >= 0 then
		return
	end
	self.open = 0
	self.clouds[1].Enabled, self.clouds[2].Enabled = false, true
	local rand = math.random
	for _, s: Slab in self.slabs do
		s.to = 0.34 + 0.5 * rand()
		s.v = 16 + 8 * rand()
	end
	for i, l: Lump in self.lumps do
		local a = i * 2.4 + rand()
		if l.slab then
			-- Глыбы тяжелее: летят ниже и ложатся вокруг воронки.
			local out = (l.at.Position - self.at.Position) * V(1, 0, 1)
			l.v = (if out.Magnitude > 0.1 then out.Unit else V(cos(a), 0, sin(a))) * (20 + 20 * rand()) + V(0, 74 + 34 * rand(), 0)
			l.w = V(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 9
		else
			l.at = self.at * CFrame.new(cos(a) * self.r * 0.5 * rand(), -1, sin(a) * self.r * 0.5 * rand()) * CFrame.Angles(a, a * 2, 0)
			l.v = V(cos(a), 0, sin(a)) * (14 + 30 * rand()) + V(0, 80 + 62 * rand(), 0)
			l.w = V(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 20
		end
	end
	Alive.chips(self.at * CFrame.new(0, 2, 0), V(0, 0, 0), 16)
	Fx.puff(self.at)
end

function Pit.step(self: any, dt: number)
	if self.done then
		return
	end
	self.t += dt
	if self.open >= 0 then
		self.open += dt
		if self.open > 0.42 then
			self.clouds[2].Enabled = false
		end
		local moving = self.open < 1.5
		for _, s: Slab in self.slabs do
			s.v += (420 * (s.to - s.tilt) - 17 * s.v) * dt
			s.tilt = math.clamp(s.tilt + s.v * dt, 0, 1.25)
		end
		for _, l: Lump in self.lumps do
			if not l.rest then
				moving = true
				l.v -= V(0, GRAVITY * dt, 0)
				local p = l.at.Position + l.v * dt
				local rot = CFrame.fromEulerAnglesXYZ(l.w.X * dt, l.w.Y * dt, l.w.Z * dt) * l.at.Rotation
				-- Дорога под куском. На глыбах края он не лежит: там сразу скатывается наружу.
				local q = self.at:PointToObjectSpace(p)
				local floor = l.flat + (l.r - l.flat) * math.sqrt(math.max(0, 1 - rot.UpVector.Y ^ 2))
				if q.Y < floor and l.v.Y < 0 then
					p += self.at.UpVector * (floor - q.Y)
					local flat = V(q.X, 0, q.Z)
					local inside = flat.Magnitude < self.r * 1.25
					if l.v.Y < -16 then
						l.v = V(l.v.X * 0.6, -0.32 * l.v.Y, l.v.Z * 0.6)
						l.w *= 0.5
					else
						l.v = V(l.v.X, 0, l.v.Z) * math.exp(-dt * 7)
						l.w = l.w * math.exp(-dt * 14)
						-- Ложится плашмя ближней стороной.
						local up = if rot.UpVector.Y < 0 then -rot.UpVector else rot.UpVector
						l.w += up:Cross(self.at.UpVector) * (75 * dt)
						if l.v.Magnitude < 1.5 and up.Y > 0.99 then
							l.rest = true
						end
					end
					if inside then
						l.v += self.at:VectorToWorldSpace(if flat.Magnitude > 0.1 then flat.Unit else V(1, 0, 0)) * (60 * dt)
					end
				end
				l.at = CFrame.new(p) * rot
			end
		end
		if self.open > 4 then
			self.done = true -- всё легло: дальше воронка просто стоит на дороге
		end
		if not moving then
			return
		end
	else
		-- Вспухает не ровно: глыбы ходят вразнобой, пока снизу толкают.
		for i, s: Slab in self.slabs do
			s.tilt = 0.42 * self.high * (1 + 0.16 * sin(self.t * 37 + i * 1.9) * self.high)
		end
	end
	self:pose()
end

function Pit.pose(self: any)
	local parts, frames = Rig.moveParts, Rig.moveFrames
	for p, at in self.floor do -- вместе с глыбами, а не кадром раньше
		table.insert(parts, p)
		table.insert(frames, at)
	end
	table.clear(self.floor)
	for _, s: Slab in self.slabs do
		local lift = 0.32 + (if self.open < 0 then 0.4 * self.high else 0)
		local at = self.at * CFrame.new(0, lift, 0) * s.hinge * CFrame.fromAxisAngle(s.axis, s.tilt)
		for i, p in s.parts do
			table.insert(parts, p)
			table.insert(frames, at * s.rel[i])
		end
	end
	for _, l: Lump in self.lumps do
		if self.open < 0 and l.slab then
			local s = l.slab :: Slab
			l.at = self.at * CFrame.new(0, 0.32 + 0.4 * self.high, 0) * s.hinge * CFrame.fromAxisAngle(s.axis, s.tilt) * l.home
		end
		for i, p in l.parts do
			table.insert(parts, p)
			table.insert(frames, l.at * l.rel[i])
		end
	end
end

function Pit.destroy(self: any)
	self.folder:Destroy()
	self.done = true
end

return Pit
