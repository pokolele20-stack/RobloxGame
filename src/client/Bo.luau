--!strict
-- Большой Бо целиком: великан, рябина на его левом плече и два снегиря. Дерево и птицы свои модели со своими костями, здесь они сидят на костях Бо.
-- Порядок в кадре: Animator.step(bo.rig, …), потом Bo.step(bo, dt). Дальше всё ставится полями: лицо stern, happy, open от 0 до 1, птицы fly,
-- взгляд look (точка в мире), кисти hand.L и hand.R (palm, fist, pinch), своя поза act (roar, wave, throw, heave, run) поверх покоя: Animator.step в это время зовут с "idle".
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Toss = require(script.Parent.BoToss)

local Bo = {}

local sin, cos, rad, exp, clamp, pi, TAU = math.sin, math.cos, math.rad, math.exp, math.clamp, math.pi, math.pi * 2
local V3 = Vector3.new

type Spring = { x: Vector3, v: Vector3, hz: number, damp: number, limit: number, wind: number }
type Bird = { rig: Rig.Rig, air: number, dip: number, yaw: number, want: number, next: number, was: boolean, guest: CFrame?, spread: number? }
type Lump = { part: BasePart, v: Vector3, spin: Vector3, die: number }
type Pose = { [string]: { number } } -- градусы x, y, z, у корпуса ещё сдвиг в единицах лепки
export type Bo = {
	rig: Rig.Rig, tree: Rig.Rig, birds: { Bird },
	stern: number, happy: number, open: number, -- грозный, добрый, пасть открыта
	fly: boolean, -- птицы в воздухе: взлёт 0,35 с, посадка 0,8 с
	look: Vector3?, hand: { L: string?, R: string? }, act: string?, since: { [string]: number }, -- сколько идёт каждая поза
	jolt: number, -- секунд с попадания снежка в грудь
	pace: number?, -- скорость бега, studs/с: сцена задаёт сама, если Бо бежит на месте. Иначе берётся из движения
	springs: { [string]: Spring }, kept: { [string]: { CFrame } }, t: number, pos: Vector3?, vel: Vector3, push: Vector3,
	gaze: { number }, mix: { [string]: number }, grip: { [string]: { number } }, phase: number, run: number, last: Vector3?,
	lumps: { Lump }, shed: { [string]: number }, wind: { [string]: number },
	snow: { [string]: CFrame }, -- как лежал снег на плечах в прошлом кадре сцены
	stage: boolean?, -- тело ведёт сцена спасения по своим ключам: здесь остаются лицо, борода, снег, дерево и птицы
}

-- Лицо в градусах (x, y, z), для левой стороны; у правой y и z с обратным знаком. Четвёртое число: сдвиг вверх в единицах лепки.
local FACE: { [string]: { [string]: { number } } } = {
	stern = { LipL = { 0, 0, 18 }, BrowL = { -10, 0, -20, -0.8 }, LidL = { -13, 0, -16 }, LowL = { 8, 0, 0 } },
	happy = { LipL = { 0, 0, -6 }, BrowL = { 4, 0, 6, 0.15 }, LidL = { 6, 0, 0 }, LowL = { 22, 0, 0 } },
	open = { Jaw = { -26, 0, 0 } },
	shut = { LidL = { -38, 0, 0 }, LowL = { 30, 0, 0 } },
}
-- Кисть: первый сгиб пальцев, второй, большой палец. В кулаке большой ложится поперёк пальцев.
local HAND: { [string]: { number } } = {
	rest = { 0, 0, 0, 0, 0 }, palm = { -8, -6, 0, 0, 0 }, fist = { 60, 70, 0, -30, 80 }, cup = { 24, 30, 0, -16, 26 }, point = { 6, 8, 0, 0, 0 }, pinch = { 38, 48, 0, -20, 48 },
}
-- Где сидят птицы, в координатах вылепленного Бо, и куда смотрят.
local PERCH = { { bone = "BranchB2", at = V3(-6.9, 23, 4), yaw = rad(20) }, { bone = "Chest", at = V3(4.6, 18.8, 0.1), yaw = rad(-14) } } -- вторая у самой шеи: плечо под ней не уходит, когда рука поднята
local SNOW = Color3.fromHex("EEF2FA")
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
	local function part(id: string, k: number?): Rig.Rig
		local other = Rig.new(id)
		other:resize(rig.scale / other.scale * (k or 1)) -- вылеплены в тех же единицах
		return other
	end
	local function spring(hz: number, damp: number, limit: number, wind: number): Spring
		return { x = Vector3.zero, v = Vector3.zero, hz = hz, damp = damp, limit = rad(limit), wind = wind }
	end
	local birds: { Bird } = {}
	for i = 1, 2 do
		table.insert(birds, { rig = part("bo_finch", 0.72), air = 0, dip = 0, yaw = 0, want = 0, next = i * 0.7, was = false })
	end
	-- Ветки медленнее ствола, грозди быстрее и мягче всех: крона приходит за плечом и качается ещё три-четыре раза.
	return {
		rig = rig, tree = part("bo_rowan"), birds = birds, stern = 0, happy = 0, open = 0, fly = false, kept = {}, t = 0, vel = Vector3.zero, push = Vector3.zero,
		hand = {}, since = {}, jolt = 9, gaze = { 0, 0, 0, 0 }, mix = {}, grip = { L = { 0, 0, 0, 0, 0 }, R = { 0, 0, 0, 0, 0 } }, phase = 0, run = 0, lumps = {}, snow = {}, shed = { L = 0, R = 0 }, wind = {},
		springs = {
			Trunk = spring(1.1, 0.35, 9, 0.006), BranchA = spring(0.8, 0.22, 16, 0.02), BranchB = spring(0.9, 0.22, 16, 0.02), Back = spring(0.84, 0.22, 16, 0.02),
			Snow = spring(2.2, 0.3, math.deg(0.8), 0), -- не угол, а высота подскока в studs
			BunchA = spring(1.6, 0.15, 30, 0.05), BunchB = spring(1.7, 0.15, 30, 0.05), BunchC = spring(1.5, 0.15, 30, 0.05),
		},
	}
end

-- Поворот поверх того, что кости уже дала походка. Чего походка не трогала, в начале следующего кадра возвращается: добавка не копится.
local function add(self: Bo, name: string, by: CFrame)
	local node = self.rig.nodes[self.rig.index[name]]
	local kept = self.kept[name]
	if not kept then
		kept = { node.rot }
		self.kept[name] = kept
	end
	node.rot *= by
	kept[2] = node.rot
end

local function undo(self: Bo)
	for name, kept in self.kept do
		local node = self.rig.nodes[self.rig.index[name]]
		if node.rot == kept[2] then
			node.rot = kept[1]
		end
	end
	table.clear(self.kept)
end

-- Поза вместо походки, с весом w.
local function pose(self: Bo, name: string, want: CFrame, w: number)
	local now = self.rig.nodes[self.rig.index[name]].rot
	add(self, name, now:Inverse() * now:Lerp(want, w))
end

local function angles(r: { number }, k: number?): CFrame
	local at = CFrame.fromEulerAnglesYXZ(rad(r[1]), rad(r[2] or 0), rad(r[3] or 0))
	return if r[4] then CFrame.new(0, r[4] * (k or 1), 0) * at else at
end

-- Где кость сейчас, по поворотам: сетка с этого кадра ещё не переставлена.
local function world(rig: Rig.Rig, name: string): CFrame
	local node = rig.nodes[rig.index[name]]
	return (if node.parent then world(rig, rig.nodes[node.parent].name) else rig.root :: CFrame) * node.offset * node.rot
end

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Конечность из двух костей тянется концом в точку to, третья кость (кисть, стопа) встаёт как to. Локоть и колено гнутся туда же, куда вылеплены.
-- Кисть повёрнута далеко от покоя: разворот делят плечо, предплечье и запястье, иначе шерсть скручивается жгутом.
local function reach(self: Bo, name: string, to: CFrame, w: number, out: number)
	local rig = self.rig
	local nodes, index = rig.nodes, rig.index
	local one, two, three = nodes[index[name .. "1"]], nodes[index[name .. "2"]], nodes[index[name .. "3"]]
	local base = world(rig, nodes[one.parent :: number].name) * one.offset
	local a, b = two.offset.Position, three.offset.Position
	local rest = (a + b).Unit
	local goal = base:PointToObjectSpace(to.Position)
	if string.sub(name, 1, 3) == "Leg" then -- стопа у самого таза: направление ноги потерялось бы, и колено вывернуло
		goal = V3(goal.X, math.min(goal.Y, -1.8 * rig.scale), goal.Z)
	end
	local far = clamp(goal.Magnitude, math.abs(a.Magnitude - b.Magnitude) + 0.05, (a.Magnitude + b.Magnitude) * 0.998)
	local full = a.Magnitude + b.Magnitude
	if string.sub(name, 1, 3) == "Arm" and far > full * 0.9 then -- рука выпрямляется мягко: у самого предела локоть щёлкал
		far = full * (0.9 + 0.09 * (1 - exp((0.9 - goal.Magnitude / full) / 0.09)))
	end
	local dir = goal.Unit
	local pole = CFrame.Angles(0, 0, out):VectorToWorldSpace(a - rest * a:Dot(rest))
	local side = (pole - dir * pole:Dot(dir)).Unit
	local along = (a:Dot(a) + far * far - b:Dot(b)) / (2 * far)
	local knee = dir * along + side * math.max(0, a:Dot(a) - along * along) ^ 0.5
	local foot = dir * far
	local function frame(y: Vector3, n: Vector3): CFrame
		return CFrame.fromMatrix(Vector3.zero, y.Unit:Cross(n), y.Unit, n)
	end
	local was, now = a:Cross(b).Unit, knee:Cross(foot - knee).Unit
	local r1 = frame(knee, now) * frame(a, was):Inverse()
	local r2 = frame(foot - knee, now) * frame(b, was):Inverse()
	local r3 = base.Rotation:Inverse() * to.Rotation
	local axis, turn = (r2:Inverse() * r3):ToAxisAngle()
	local twist = 2 * math.atan2(axis:Dot(b.Unit) * sin(turn / 2), cos(turn / 2))
	local before = self.wind[name] or 0 -- тот же оборот, что в прошлом кадре: иначе у половины круга рука прокручивалась
	twist = before + (twist - before + pi) % TAU - pi
	self.wind[name] = twist
	if string.sub(name, 1, 3) == "Arm" then
		r1 *= CFrame.fromAxisAngle(a.Unit, twist * 0.3)
		r2 *= CFrame.fromAxisAngle(b.Unit, twist * 0.62)
	end
	pose(self, name .. "1", r1, w)
	pose(self, name .. "2", r1:Inverse() * r2, w)
	pose(self, name .. "3", r2:Inverse() * r3, w)
end

local function both(p: Pose): Pose
	for name, r in table.clone(p) do
		if string.sub(name, -2, -2) == "L" then
			p[string.sub(name, 1, -3) .. "R" .. string.sub(name, -1)] = { r[1], -(r[2] or 0), -(r[3] or 0) }
		end
	end
	return p
end

-- Свои позы. u: секунд с начала. Возвращают углы костей и лицо, ноги при этом стоят где стояли.
local ACT: { [string]: (Bo, number) -> (Pose, { [string]: number }) } = {
	-- Вдох: грудь вверх, руки собраны. Потом тело подаётся вперёд, колени гнутся, руки в стороны ладонями вперёд, голос дрожит в голове и пальцах.
	roar = function(self, u)
		local out = ease((u - 0.42) / 0.2)
		local shake = sin(self.t * 47) * 0.7 * out
		local over = exp(-math.max(0, u - 0.62) * 5) * sin(math.max(0, u - 0.62) * 13) * 4 * out -- проскочил и вернулся
		local function k(from: number, to: number): number
			return (from + (to - from) * out) * ease(u / 0.3)
		end
		return both({
			Body = { k(5, -10) - over, 0, 0, 0, k(0.1, -0.7), k(0.3, -0.5) }, Chest = { k(6, 4) + 0.3 * shake, 0, 0 }, Neck = { k(-5, 8), 0, 0 }, Head = { k(-6, 9) + over * 0.6 + shake, 0, 0 },
			ArmL1 = { k(-14, 20), 0, k(-16, -55) - over * 1.6 }, ArmL2 = { k(34, 25) + shake, 0, 0 }, ArmL3 = { k(10, -12) - shake * 1.5, 0, 0 },
		}), { stern = ease(u / 0.35), open = out }
	end,
	-- Приветствие правой: сначала вес на левую ногу, потом плечо, предплечье, кисть и пальцы, каждое позже предыдущего.
	wave = function(self, u)
		local up = ease(u / 0.75) * (1 - ease((u - 3.3) / 0.9))
		local fore = ease((u - 0.18) / 0.75) * (1 - ease((u - 3.15) / 0.9))
		local beat = ease((u - 0.8) / 0.4) * (1 - ease((u - 2.9) / 0.5))
		local a = (u - 0.8) * TAU * 0.95
		return {
			Body = { 0, 0, 2.5 * up, -0.25 * up, 0, 0 }, Chest = { 2 * up, -5 * up, 3 * up }, Neck = { 0, 0, -3 * up },
			ArmR1 = { 14 * up, 8 * up, 68 * up + 2 * beat * sin(a) }, ArmR2 = { 26 * fore, 0, 62 * fore + 13 * beat * sin(a - 0.35) },
			ArmR3 = { -14 * fore, 0, -6 * fore + 12 * beat * sin(a - 0.95) }, FingersR = { -4 * fore - 5 * beat * sin(a - 1.5), 0, 0 },
		}, { happy = up }
	end,
	throw = function(self, u)
		local f = Toss.frame("throw", u)
		return {}, { happy = f.happy, open = f.open }
	end,
	heave = function(self, u)
		local f = Toss.frame("heave", u)
		return {}, { happy = f.happy, open = f.open }
	end,
	run = function(self, u)
		local c = self.phase
		return both({
			-- На ладони приходит низко и с наклоном: иначе рука не достаёт до снега. Поднимается на толчке ног.
			Body = { -32 - 9 * cos(TAU * (c - 0.1)), 0, 0, 0, -1.6 - 0.6 * cos(TAU * (c - 0.1)), 0 }, Chest = { -4 - 3 * cos(TAU * (c - 0.14)), 0, 0 },
			Neck = { 13 + 4 * cos(TAU * (c - 0.18)), 0, 0 }, Head = { 12 + 5 * cos(TAU * (c - 0.24)), 0, 0 },
		}), {}
	end,
}

-- Скачок: ладони вместе, перенос ног наружу мимо рук, толчок ногами, полёт. Опора длится столько, чтобы лапа стояла на снегу, а не ехала по нему.
local STANCE = 6 -- самый длинный ход опоры в единицах лепки
local LIMB = {
	{ name = "ArmL", side = -1, at = 0, x = -7.6, z = -5.4, y = 1.45, lift = 3 }, { name = "ArmR", side = 1, at = 0.05, x = 7.6, z = -5.4, y = 1.45, lift = 3 },
	{ name = "LegL", side = -1, at = 0.44, x = -4.6, z = 0.4, y = 1.5, lift = 0.7 }, { name = "LegR", side = 1, at = 0.5, x = 4.6, z = 0.4, y = 1.5, lift = 0.7 },
}
local function beat(v: number): (number, number)
	local time = clamp(1.05 - v / 400, 0.6, 1)
	return time, clamp(STANCE / math.max(v * time, 1), 0.07, 0.34) -- v в единицах лепки
end
local PALM = CFrame.fromMatrix(Vector3.zero, V3(-0.08, -0.83, -0.55):Cross(V3(0, 0.55, -0.83)).Unit, V3(-0.08, -0.83, -0.55).Unit) -- пальцы и ладонь в покое
local function bound(self: Bo, w: number)
	local rig = self.rig
	local k, root = rig.scale, rig.root :: CFrame
	local v = self.run / k
	local time, duty = beat(v)
	for _, l in LIMB do
		local c = (self.phase - l.at) % 1
		local arm = l.lift == 3
		local step = v * time * duty / 2
		local z, y, down = 0, 0, 1
		if c < duty then
			z = -step + 2 * step * c / duty
		else
			local q = (c - duty) / (1 - duty)
			z, y = step - 2 * step * ease(q), l.lift * sin(pi * q)
			down = 1 - ease(q / 0.3) * (1 - ease((q - 0.7) / 0.3))
			y += (if arm then 3.4 else 2) * (1 - down) -- кисть свисает пальцами вниз, стопа встаёт на носок: поднимаю их, чтобы не рыли снег
		end
		local spot = CFrame.new(V3(l.x, l.y + y, l.z + z) * k)
		if arm then
			-- На снегу ладонь лежит пальцами вперёд и наружу, в воздухе кисть висит свободно.
			local f = V3(0.62 * l.side, 0.1, -0.78).Unit
			local flat = CFrame.fromMatrix(Vector3.zero, f:Cross(V3(0, -1, 0)).Unit, f)
			local hand = flat * (if l.side < 0 then PALM else mirror(PALM)):Inverse()
			local hang = CFrame.Angles(rad(-25 + 50 * (z / math.max(step, 1))), 0, 0) * CFrame.Angles(0, rad(70 * l.side), 0)
			reach(self, l.name, root * spot * hang:Lerp(hand, down), w, rad(-22 * l.side))
			add(self, "Fingers" .. (if l.side < 0 then "L" else "R"), CFrame.Angles(rad(-20) * down * w, 0, 0)) -- пальцы распластаны, а не роют снег
		else
			reach(self, l.name, root * spot * CFrame.Angles(rad(-20 * (1 - down)), 0, 0), w, 0)
		end
	end
end

-- Бросок целиком: корпус по ключам, ладони и стопы тянутся к своим местам.
local FACE_, WAY = V3(0, 0.55, -0.83).Unit, V3(-0.08, -0.83, -0.55).Unit -- куда в покое глядит ладонь и куда пальцы (левая)
local MID = WAY * 2.6 + FACE_ -- от запястья до середины ладони
local function toss(self: Bo, f: Toss.Frame, feet: { [string]: CFrame }, w: number)
	local rig = self.rig
	local k, root = rig.scale, rig.root :: CFrame
	pose(self, "Body", CFrame.new(f.lift * k) * angles({ f.body.X, f.body.Y, f.body.Z }), w)
	for name, r in { Chest = f.chest, Neck = f.neck, Head = f.head } :: { [string]: Vector3 } do
		pose(self, name, angles({ r.X, r.Y, r.Z }), w)
	end
	for side, hand in { L = f.L, R = f.R } :: { [string]: Toss.Limb } do
		local way = hand.way.Unit
		local palm = (hand.palm - way * hand.palm:Dot(way)).Unit
		local x = if side == "L" then 1 else -1
		local mine = CFrame.fromMatrix(Vector3.zero, WAY:Cross(FACE_).Unit, WAY)
		local turn = CFrame.fromMatrix(Vector3.zero, way:Cross(palm).Unit, way) * (if x > 0 then mine else mirror(mine)):Inverse()
		local mid = V3(MID.X * x, MID.Y, MID.Z)
		reach(self, "Arm" .. side, root * (CFrame.new((hand.at - turn * mid) * k) * turn), w, 0)
	end
	for side, at in { L = f.footL, R = f.footR } :: { [string]: Vector3 } do
		reach(self, "Leg" .. side, (feet[side] + root:VectorToWorldSpace(at * k * w)) * CFrame.Angles(rad(-(if side == "L" then f.toeL else f.toeR) * w), 0, 0), 1, 0)
	end
end
-- Середина правой ладони и куда она глядит, в мире. Обе: середина между ними.
function Bo.palm(self: Bo, two: boolean): (Vector3, Vector3)
	local k, right = self.rig.scale, self.rig:node("ArmR3")
	local at = right * (V3(-MID.X, MID.Y, MID.Z) * k)
	local spot = if two then (at + self.rig:node("ArmL3") * (MID * k)) / 2 else at
	return spot, (right:VectorToWorldSpace(FACE_))
end
-- Начать позу с начала, даже если такая же ещё не кончилась.
function Bo.play(self: Bo, name: string)
	self.act, self.since[name] = name, 0
end

local function act(self: Bo, dt: number): { [string]: number }
	local rig = self.rig
	local mood: { [string]: number } = { stern = self.stern, happy = self.happy, open = self.open, shut = if rig.anim.shut then 1 else 0 }
	local root = rig.root :: CFrame
	local v = if self.pace then self.pace elseif self.last and dt > 0 then (root.Position - self.last).Magnitude / dt else 0
	self.last = root.Position
	self.run += (math.min(v, 260) - self.run) * (1 - exp(-dt * 10))
	self.phase = (self.phase + dt / (beat(self.run / rig.scale))) % 1
	local feet: { [string]: CFrame } = { L = world(rig, "LegL3"), R = world(rig, "LegR3") } -- прошлая добавка уже снята: здесь ноги, какими их поставила походка
	for name, make in ACT do
		local throws = Toss.WIND[name] ~= nil
		local on = self.act == name
		if on and not self.mix[name] then
			self.mix[name], self.since[name] = 0, 0
		end
		local mix = self.mix[name]
		if not mix then
			continue
		end
		if (name == "run" or throws) and mix == 0 then
			table.clear(self.wind)
		end
		mix = clamp(mix + (if on then dt / 0.22 else -dt / 0.4), 0, 1)
		self.mix[name] = (if mix > 0 then mix else nil) :: any
		self.since[name] += dt
		local w = ease(mix)
		local bones, look: { [string]: number } = make(self, self.since[name])
		for bone, r in bones do
			local at = angles({ r[1], r[2], r[3] })
			pose(self, bone, if r[5] then CFrame.new(V3(r[4], r[5], r[6]) * rig.scale) * at else at, w)
		end
		for key, x in look do
			mood[key] = math.max(mood[key] :: number, x * w)
		end
		if throws then
			local f = Toss.frame(name, self.since[name])
			toss(self, f, feet, w)
			self.hand.L, self.hand.R = (if w > 0 then f.grip.L else nil) :: any, (if w > 0 then f.grip.R else nil) :: any
		elseif name == "run" then
			bound(self, w)
		else
			for side, to in feet do
				reach(self, "Leg" .. side, to, 1, 0)
			end
		end
	end
	-- Снежок в грудь: качнуло назад, живот дрогнул
	self.jolt += dt
	if self.jolt < 0.9 then
		local j = exp(-self.jolt * 5) * sin(self.jolt * 15)
		add(self, "Chest", CFrame.Angles(rad(5.5 * j), 0, 0))
		add(self, "Belly", CFrame.new(0, 0, 0.35 * rig.scale * j))
	end
	return mood
end

-- Взгляд: глаза успевают первыми, голова и шея подходят следом и мягко останавливаются. Дальше 60 градусов вбок и 34 вниз не вертит, за спину не смотрит.
local function gaze(self: Bo, dt: number)
	local rig, g = self.rig, self.gaze
	local yaw: number, pitch: number = 0, 0
	if self.look then
		local at = world(rig, "Chest"):PointToObjectSpace(self.look) - V3(0, 8.4, -4.6) * rig.scale -- от глаз
		local side = math.atan2(-at.X, -at.Z)
		yaw = if math.abs(side) > rad(125) then 0 else clamp(side, rad(-60), rad(60))
		pitch = clamp(math.atan2(at.Y, V3(at.X, 0, at.Z).Magnitude), rad(-34), rad(14))
	end
	local w = 4.2
	for i, want in { yaw, pitch } do
		g[i + 2] += ((want - g[i]) * w * w - g[i + 2] * 2 * 0.92 * w) * dt
		g[i] += g[i + 2] * dt
	end
	add(self, "Neck", CFrame.new(V3(0, 0.6, 0.5) * rig.scale)) -- шея из плеч вверх и назад: голова не висит перед грудью
	add(self, "Neck", CFrame.fromEulerAnglesYXZ(g[2] * 0.45, g[1] * 0.45, 0))
	add(self, "Head", CFrame.fromEulerAnglesYXZ(g[2] * 0.55, g[1] * 0.55, -g[1] * 0.06))
	local eye = CFrame.fromEulerAnglesYXZ(clamp(pitch - g[2], -0.2, 0.2), clamp(yaw - g[1], -0.3, 0.3), 0)
	add(self, "EyeL", eye)
	add(self, "EyeR", eye)
end

local function face(self: Bo, mood: { [string]: number })
	local sum: { [string]: { number } } = {}
	for key, bones in FACE do
		local k = mood[key]
		for name, r in bones do
			local s = sum[name] or { 0, 0, 0, 0 }
			for i = 1, 4 do
				s[i] += (r[i] or 0) * k
			end
			sum[name] = s
		end
	end
	for name, r in sum do
		if name == "LidL" then
			r[1] = math.max(r[1], -40) -- дальше веко уходит под нижнее
		elseif name == "LowL" then
			r[1] = math.min(r[1], 31)
		end
		local by = angles(r, self.rig.scale)
		add(self, name, by)
		if string.sub(name, -1) == "L" then
			add(self, string.sub(name, 1, -2) .. "R", mirror(by - by.Position) + by.Position)
		end
	end
end

-- Комья с плеча: снег на поднятой руке держаться не может.
local function shed(self: Bo, side: string)
	local rig = self.rig
	local at = rig:node("Snow" .. side)
	local out = (rig.root :: CFrame).RightVector * (if side == "L" then -1 else 1)
	for i = 1, 3 do
		local lump: Lump = if #self.lumps < 6
			then { part = Make.shard(V3(1.1 + 0.3 * i, 0.9 + 0.2 * i, 1.6 - 0.2 * i) * rig.scale, at, SNOW, Rig.root), v = Vector3.zero, spin = Vector3.zero, die = 0 }
			else table.remove(self.lumps, 1) :: Lump
		lump.part.CFrame = CFrame.new(at.Position + V3(0, 1.2, i * 1.6 - 3.2) * rig.scale + out * 1.5 * rig.scale)
		lump.v = out * (9 + 5 * i) + V3(0, 8 + 4 * i, 4 * i - 8)
		lump.spin = V3(math.random() * 5 - 2.5, 0, math.random() * 5 - 2.5)
		lump.die = self.t + 2.2
		table.insert(self.lumps, lump)
	end
end

local function fall(self: Bo, dt: number)
	local floor = (self.rig.root :: CFrame).Y
	for i = #self.lumps, 1, -1 do
		local l = self.lumps[i]
		if self.t > l.die then
			l.part:Destroy()
			table.remove(self.lumps, i)
			continue
		end
		l.v -= V3(0, 120 * dt, 0)
		l.part.CFrame = (l.part.CFrame + l.v * dt) * CFrame.Angles(l.spin.X * dt, 0, l.spin.Z * dt)
		if l.part.Position.Y < floor + 0.4 and l.v.Y < 0 then -- лёг в снег и оседает
			l.v, l.spin = V3(0, 120 * dt - 1.2, 0), Vector3.zero
		end
	end
end

-- Борода висит вдоль груди, куда бы ни смотрела голова, и отходит вперёд, когда пасть открыта или голова опущена: иначе она тонет в груди.
-- Снег на плече немного отстаёт от поднятой руки и подпрыгивает на толчке.
local function drape(self: Bo, dt: number)
	local rig = self.rig
	local chest = world(rig, "Chest")
	local head, turn = (chest:ToObjectSpace(world(rig, "Head"))):ToEulerAnglesYXZ()
	if head > 0.35 and not self.stage then -- запрокинь он голову сильнее, борода встала бы торчком
		add(self, "Head", CFrame.Angles(0.35 - head, 0, 0))
		head = 0.35
	end
	local jaw = rig.nodes[rig.index.Jaw].rot:ToEulerAnglesYXZ()
	if jaw < -rad(30) then
		add(self, "Jaw", CFrame.Angles(-rad(30) - jaw, 0, 0))
		jaw = -rad(30)
	end
	local side = ease((math.abs(turn) - rad(18)) / rad(20))
	local fore = 1.25 * side - 2.1 * jaw + math.max(0, -head) * 0.8 -- у открытой пасти и у повёрнутой головы корень бороды уже в груди: выношу его вперёд
	add(self, "Beard", CFrame.new(0, 0, -fore * rig.scale) * CFrame.Angles(clamp(-1.6 * math.min(jaw, 0) - head * (if head > 0 then 0.8 else 1.5) + 0.3 * side, -0.6, 1.2), 0, 0))
	add(self, "Mane", CFrame.Angles(clamp(-head * 0.9, -0.6, 0.6), 0, 0)) -- грива висит отвесно, а не торчит рогом за головой
	local hop = clamp(swing(self.springs.Snow, V3(0, -self.push.Y * 1.2e-3, 0), dt).Y, 0, 0.8)
	for _, s in { "L", "R" } do
		-- Отставание ограничено: снег вылеплен скорлупой, и если бы рука ушла из-под него совсем, он повис бы в воздухе крылом.
		local arm = rig.nodes[rig.index["Arm" .. s .. "1"]].rot
		local axis, bend = arm:ToAxisAngle()
		local along = rig.nodes[rig.index["Arm" .. s .. "2"]].offset.Position.Unit
		local up = ease((math.acos(clamp(along:Dot(arm * along), -1, 1)) - rad(52)) / rad(18))
		local inward = arm:VectorToObjectSpace(V3(if s == "L" then 1.1 else -1.1, 0, 0)) * up
		local lag = CFrame.fromAxisAngle(axis, -math.min(bend * 0.5, 0.3))
		if self.stage or self.mix.throw or self.mix.heave then
			-- В сцене и в броске рука уходит далеко вперёд и вниз: снег остаётся на плече и наклоняется за ней не больше чем на 25 градусов, иначе торчал бы шипом.
			local to = arm * along
			local over = along:Cross(to)
			local tip = if over.Magnitude > 1e-3 then CFrame.fromAxisAngle(over.Unit, math.min(math.acos(clamp(along:Dot(to), -1, 1)), rad(25))) else CFrame.identity
			local off = CFrame.new(rig.nodes[rig.index["Snow" .. s]].offset.Position)
			lag = tip:Lerp(arm * lag.Rotation, up)
			lag = (self.snow[s] or lag):Lerp(lag, 1 - exp(-dt * 16)) -- рука проносится быстро, снег за ней не дёргается
			self.snow[s] = lag
			lag = off:Inverse() * arm:Inverse() * lag * off
		end
		add(self, "Snow" .. s, CFrame.new((inward + V3(0, hop, 0)) * rig.scale) * lag)
		if (up > 0.5 or hop > 0.45) and self.t > self.shed[s] then
			shed(self, s)
			self.shed[s] = 1e9
		elseif up < 0.2 and hop < 0.1 and self.shed[s] > 1e8 then
			self.shed[s] = self.t + 1.5
		end
	end
	rig:place(rig.root :: CFrame)
end

local function grip(self: Bo, dt: number)
	for side, now in self.grip do
		local want = HAND[(self.hand :: any)[side] or "rest"]
		for i, x in want do
			now[i] += (x - now[i]) * (1 - exp(-dt * 14))
		end
		if math.abs(now[1]) + math.abs(now[5]) + math.abs(now[2]) > 0.1 then
			local s = if side == "L" then 1 else -1
			add(self, "Fingers" .. side, angles({ now[1], 0, 0 }))
			add(self, "Fingers" .. side .. "2", angles({ now[2], 0, 0 }))
			add(self, "Thumb" .. side, angles({ now[3], now[4] * s, now[5] * s }))
		end
	end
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
		-- Плечо встало набок или Бо побежал: держаться не за что.
		local up = self.fly or self.act == "run" or (i == 2 and at.UpVector.Y < 0.8)
		b.air = clamp(b.air + (if up then dt / 0.35 else -dt / 0.8), 0, 1)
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
	undo(self)
	local mood = act(self, dt)
	gaze(self, dt)
	grip(self, dt)
	face(self, mood)
	drape(self, dt)
	sway(self, dt)
	flock(self, dt)
	fall(self, dt)
end

function Bo.destroy(self: Bo)
	self.rig:destroy()
	self.tree:destroy()
	for _, b in self.birds do
		b.rig:destroy()
	end
	for _, l in self.lumps do
		l.part:Destroy()
	end
end

return Bo
