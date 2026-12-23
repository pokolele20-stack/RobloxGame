--!strict
-- Большой Бо целиком: великан, рябина на его левом плече и два снегиря. Дерево и птицы свои модели со своими костями, здесь они сидят на костях Бо.
-- Порядок в кадре: Animator.step(bo.rig, …), потом Bo.step(bo, dt). Лицо и птиц сцена ставит полями: stern, happy, open от 0 до 1 и fly.
local Rig = require(script.Parent.Rig)

local Bo = {}

local sin, cos, rad, exp, clamp, pi, TAU = math.sin, math.cos, math.rad, math.exp, math.clamp, math.pi, math.pi * 2
local V3 = Vector3.new

type Spring = { x: Vector3, v: Vector3, hz: number, damp: number, limit: number, wind: number }
type Bird = { rig: Rig.Rig, air: number, dip: number, yaw: number, want: number, next: number, was: boolean, guest: CFrame?, spread: number? }
export type Bo = {
	rig: Rig.Rig, tree: Rig.Rig, birds: { Bird },
	stern: number, happy: number, open: number, -- грозный, добрый, пасть открыта
	fly: boolean, -- птицы в воздухе: взлёт 0,35 с, посадка 0,8 с
	springs: { [string]: Spring }, kept: { [string]: { CFrame } }, t: number, pos: Vector3?, vel: Vector3, push: Vector3,
}

-- Лицо в градусах (x, y, z), для левой стороны; у правой y и z с обратным знаком.
local FACE: { [string]: { [string]: { number } } } = {
	stern = { LipL = { 0, 0, 30 }, BrowL = { -10, 0, -26 }, LidL = { -13, 0, 0 }, LowL = { 8, 0, 0 } },
	happy = { LipL = { 0, 0, -11 }, BrowL = { 8, 0, 8 }, LidL = { -7, 0, 0 }, LowL = { 25, 0, 0 } },
	open = { Jaw = { -24, 0, 0 }, Head = { 9, 0, 0 } },
	shut = { LidL = { -38, 0, 0 }, LowL = { 30, 0, 0 } },
}
-- Где сидят птицы, в координатах вылепленного Бо, и куда смотрят.
local PERCH = { { bone = "BranchB2", at = V3(-6.9, 23, 4), yaw = rad(20) }, { bone = "SnowR", at = V3(6.3, 18.1, -0.2), yaw = rad(-14) } }
local BUNCH: { [string]: string } = { BunchA = "BranchA2", BunchB = "BranchB2", BunchC = "Back" } -- гроздь и ветка, на которой она висит
local FOLD, FOLD2 = CFrame.fromEulerAnglesYXZ(rad(-48.9), rad(64.7), rad(36.1)), CFrame.Angles(0, rad(14), 0)

local function mirror(q: CFrame): CFrame
	local x, y, z = q:ToEulerAnglesYXZ()
	return CFrame.fromEulerAnglesYXZ(x, -y, -z)
end

-- Насколько узел отклонён от вертикали: поворот вокруг x и z, который вернул бы его прямо.
local function upright(at: CFrame): Vector3
	local u = at:VectorToObjectSpace(Vector3.yAxis)
	return V3(math.atan2(u.Z, u.Y), 0, math.atan2(-u.X, u.Y))
end

local function swing(s: Spring, want: Vector3, dt: number): Vector3
	local w = TAU * s.hz
	s.v += ((want - s.x) * w * w - s.v * 2 * s.damp * w) * dt
	s.x += s.v * dt
	if s.x.Magnitude > s.limit then
		s.x = s.x.Unit * s.limit
		s.v *= 0.5
	end
	return s.x
end

function Bo.new(height: number?): Bo
	local rig = Rig.new("big_bo", height or 48)
	local function part(id: string): Rig.Rig
		local other = Rig.new(id)
		other:resize(rig.scale / other.scale) -- вылеплены в тех же единицах
		return other
	end
	local function spring(hz: number, damp: number, limit: number, wind: number): Spring
		return { x = Vector3.zero, v = Vector3.zero, hz = hz, damp = damp, limit = rad(limit), wind = wind }
	end
	local birds: { Bird } = {}
	for i = 1, 2 do
		table.insert(birds, { rig = part("bo_finch"), air = 0, dip = 0, yaw = 0, want = 0, next = i * 0.7, was = false })
	end
	-- Ветки медленнее ствола, грозди быстрее и мягче всех: крона приходит за плечом и качается ещё три-четыре раза.
	return {
		rig = rig, tree = part("bo_rowan"), birds = birds, stern = 0, happy = 0, open = 0, fly = false, kept = {}, t = 0, vel = Vector3.zero, push = Vector3.zero,
		springs = {
			Trunk = spring(1.1, 0.35, 9, 0.006), BranchA = spring(0.8, 0.22, 16, 0.02), BranchB = spring(0.9, 0.22, 16, 0.02), Back = spring(0.84, 0.22, 16, 0.02),
			Snow = spring(2.2, 0.3, math.deg(0.8), 0), -- не угол, а высота подскока в studs
			BunchA = spring(1.6, 0.15, 30, 0.05), BunchB = spring(1.7, 0.15, 30, 0.05), BunchC = spring(1.5, 0.15, 30, 0.05),
		},
	}
end

-- Поворот поверх того, что кости уже дала походка. Если походка кость не трогала, прошлая добавка снимается, а не копится.
local function add(self: Bo, name: string, by: CFrame)
	local node = self.rig.nodes[self.rig.index[name]]
	local kept = self.kept[name]
	local base = if kept and node.rot == kept[2] then kept[1] else node.rot
	node.rot = base * by
	self.kept[name] = { base, node.rot }
end

local function face(self: Bo)
	local sum: { [string]: Vector3 } = {}
	for key, bones in FACE do
		local k = if key == "shut" then (if self.rig.anim.shut then 1 else 0) else (self :: any)[key]
		for name, r in bones do
			sum[name] = (sum[name] or Vector3.zero) + V3(r[1], r[2], r[3]) * k
		end
	end
	for name, r in sum do
		if name == "LidL" then
			r = V3(math.max(r.X, -40), 0, 0) -- дальше веко уходит под нижнее
		elseif name == "LowL" then
			r = V3(math.min(r.X, 31), 0, 0)
		end
		local by = CFrame.fromEulerAnglesYXZ(rad(r.X), rad(r.Y), rad(r.Z))
		add(self, name, by)
		if string.sub(name, -1) == "L" then
			add(self, string.sub(name, 1, -2) .. "R", mirror(by))
		end
	end
end

-- Борода висит вдоль груди, куда бы ни смотрела голова, и отходит вперёд, когда пасть открыта или голова опущена: иначе она тонет в груди.
-- Снег на плече немного отстаёт от поднятой руки и подпрыгивает на толчке.
local function drape(self: Bo, dt: number)
	local rig = self.rig
	local jaw = rig.nodes[rig.index.Jaw].rot:ToEulerAnglesYXZ()
	local head = (rig:node("Chest"):ToObjectSpace(rig:node("Head"))):ToEulerAnglesYXZ()
	add(self, "Beard", CFrame.Angles(clamp(-1.6 * math.min(jaw, 0) - head * (if head > 0 then 0.8 else 1.5), -0.6, 1.2), 0, 0))
	local hop = clamp(swing(self.springs.Snow, V3(0, -self.push.Y * 1.2e-3, 0), dt).Y, 0, 0.8) * rig.height / 48
	for _, side in { "L", "R" } do
		-- Отставание ограничено: снег вылеплен скорлупой, и если бы рука ушла из-под него совсем, он повис бы в воздухе крылом.
		local axis, turn = rig.nodes[rig.index["Arm" .. side .. "1"]].rot:ToAxisAngle()
		add(self, "Snow" .. side, CFrame.new(0, hop, 0) * CFrame.fromAxisAngle(axis, -math.min(turn * 0.5, 0.3)))
	end
	rig:place(rig.root :: CFrame)
end

local function sway(self: Bo, dt: number)
	local rig, tree, s, t = self.rig, self.tree, self.springs, self.t
	local chest = rig:node("Chest")
	local root = chest * CFrame.new(-(rig.nodes[rig.index.Chest].home :: Vector3))
	local top = (root * CFrame.new(V3(-7, 21, 4) * rig.scale)).Position
	if self.pos and dt > 0 then
		local vel = (top - self.pos) / dt
		if vel.Magnitude < 400 then -- быстрее бывает только перестановка сцены
			self.push += (chest:VectorToObjectSpace((vel - self.vel) / dt) - self.push) * (1 - exp(-dt * 18))
			self.vel = vel
		end
	end
	self.pos = top
	local a = self.push * (48 / rig.height)
	a = if a.Magnitude > 900 then a.Unit * 900 else a
	local function wind(key: string, phase: number): Vector3
		return V3(sin(t * 1.3 + phase), 0, sin(t * 1.7 + phase * 2)) * s[key].wind
	end
	-- Ствол растёт вверх сам: возвращает семь десятых наклона тела.
	local lean = upright(chest) * 0.7
	lean = if lean.Magnitude > 0.7 then lean.Unit * 0.7 else lean
	local trunk = lean + swing(s.Trunk, V3(-a.Z, 0, a.X) * 2e-4 + wind("Trunk", 0), dt)
	tree:set("Trunk1", trunk.X * 0.6, 0, trunk.Z * 0.6)
	tree:set("Trunk2", trunk.X * 0.4, 0, trunk.Z * 0.4)
	local boughs: { [string]: Vector3 } = { BranchA = V3(-a.Z * 0.6, 0, a.Y), BranchB = V3(-a.Z, 0, a.X), Back = V3(a.Y, 0, a.X * 0.6) }
	for key, want in boughs do
		local r = swing(s[key], want * 3e-4 + wind(key, #key), dt)
		if key == "Back" then
			tree:set(key, r.X, 0, r.Z)
		else
			tree:set(key .. "1", r.X * 0.5, 0, r.Z * 0.5)
			tree:set(key .. "2", r.X * 0.5, 0, r.Z * 0.5)
		end
	end
	tree:place(root)
	for key, bone in BUNCH do
		local hang = upright(tree:node(bone))
		local r = hang + swing(s[key], V3(a.Z, 0, -a.X) * 4e-4 + wind(key, string.byte(key, -1)), dt)
		tree:set(key, r.X, 0, r.Z)
	end
	tree:place(root)
end

local function flock(self: Bo, dt: number)
	local rig, t = self.rig, self.t
	local k = rig.scale
	local heart = rig:node("Head").Position + V3(0, 8.5 * k, 0) -- выше кроны и темени
	local front = (rig.root :: CFrame).Rotation
	for i, b in self.birds do
		local perch = PERCH[i]
		local host = if i == 1 then self.tree else rig
		local at = host:node(perch.bone) * CFrame.new(perch.at * k - (host.nodes[host.index[perch.bone]].home :: Vector3))
		b.air = clamp(b.air + (if self.fly then dt / 0.35 else -dt / 0.8), 0, 1)
		if b.was and b.air == 0 then
			b.dip = 1 -- села: присела и выпрямилась
		end
		b.was = b.air > 0
		b.dip *= exp(-dt * 7)
		if t > b.next then -- на ветке птица вертит головой рывками
			b.next, b.want = t + 0.6 + math.random() * 1.8, (math.random() - 0.5) * 1.8
		end
		b.yaw += (b.want - b.yaw) * (1 - exp(-dt * 22))
		local u = b.air * b.air * (3 - 2 * b.air)
		local turn = t * 2.4 + i * pi
		local ring = CFrame.new(heart + V3(cos(turn) * 6, sin(t * 2.1 + i) * 0.8, sin(turn) * 6) * k) * CFrame.Angles(0, pi - turn, 0) * CFrame.Angles(0, 0, 0.35)
		local sit = CFrame.new(at.Position) * front * CFrame.Angles(0, perch.yaw, 0)
		local to = sit:Lerp(ring, u) + V3(0, sin(pi * u) * 2 * k, 0)
		local flap = sin(t * TAU * 7 + i * 2)
		local open = clamp(b.air * 5, 0, 1)
		if b.guest then -- птицей распоряжается сцена: где она и насколько раскрыты крылья
			to, open = b.guest, b.spread or 0
		end
		local up, tip = CFrame.Angles(0, 0, -0.75 * flap - 0.15), CFrame.Angles(0, 0, 0.5 * cos(t * TAU * 7 + i * 2))
		local one, two = FOLD:Lerp(up, open), FOLD2:Lerp(tip, open)
		local bird = b.rig
		bird:shift("WingL1", one)
		bird:shift("WingL2", two)
		bird:shift("WingR1", mirror(one))
		bird:shift("WingR2", mirror(two))
		bird:set("Head", 0, b.yaw * (1 - open), 0)
		bird:set("Tail", 0.25 * b.dip + 0.2 * open * flap)
		bird:shift("Body", CFrame.new(0, (-0.35 * b.dip + 0.03 * sin(t * 3 + i)) * k, 0) * CFrame.Angles(-0.35 * b.dip, 0, 0))
		bird:place(to)
	end
end

function Bo.step(self: Bo, dt: number)
	dt = math.min(dt, 0.05)
	self.t += dt
	face(self)
	self.rig:place(self.rig.root :: CFrame)
	drape(self, dt)
	sway(self, dt)
	flock(self, dt)
end

function Bo.destroy(self: Bo)
	self.rig:destroy()
	self.tree:destroy()
	for _, b in self.birds do
		b.rig:destroy()
	end
end

return Bo
