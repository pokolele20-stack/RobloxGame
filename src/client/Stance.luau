--!strict
-- Поза игрока числами: таз, спина, взгляд, кисти, стопы. Позы складываются и перетекают друг в друга, а кости считает Man.
-- Нужна местам лагеря: там игрок двигается сам, а поза зависит от скорости, наклона и секунды.
local Double = require(script.Parent.Double)
local Man = require(script.Parent.Man)

local Stance = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, pi = math.clamp, math.pi

-- hip: таз от спокойной стойки (x вправо, y вверх, z назад). lean: наклон всего тела вперёд, поворот влево, завал вправо. back: то же одной спиной.
-- lh, rh: кисть от плеча в осях груди, x наружу. lf, rf: стопа на земле, x наружу. lt, rt: носок наружу, пятка вверх, колено (Man.seat).
-- look: поворот влево, вверх, наклон головы. tilt: крен вокруг стоп (вираж), стопы при этом остаются на земле.
export type Spec = { hip: Vector3, lean: Vector3, back: Vector3, look: Vector3, lh: Vector3, rh: Vector3, lf: Vector3, rf: Vector3, lt: Vector3, rt: Vector3, tilt: Vector3 }
local FIELDS = { "hip", "lean", "back", "look", "lh", "rh", "lf", "rf", "lt", "rt", "tilt" }
Stance.REST = { hip = Vector3.zero, lean = Vector3.zero, back = Vector3.zero, look = Vector3.zero, lh = V3(0.35, -1.95, 0), rh = V3(0.35, -1.95, 0), lf = V3(0.5, 0, 0), rf = V3(0.5, 0, 0), lt = Vector3.zero, rt = Vector3.zero, tilt = Vector3.zero } :: Spec

function Stance.of(o: any): Spec
	local s: any = table.clone(Stance.REST)
	for k, v in o do
		s[k] = v
	end
	return s
end
function Stance.mix(a: Spec, b: Spec, w: number): Spec
	if w <= 0 then
		return a
	elseif w >= 1 then
		return b
	end
	local s: any = {}
	for _, k in FIELDS do
		s[k] = (a :: any)[k]:Lerp((b :: any)[k], w)
	end
	return s
end
-- Зеркало: левая сторона становится правой.
function Stance.flip(s: Spec): Spec
	local m = V3(1, -1, -1)
	return { hip = s.hip * V3(-1, 1, 1), lean = s.lean * m, back = s.back * m, look = s.look * V3(-1, 1, -1), lh = s.rh, rh = s.lh, lf = s.rf, rf = s.lf, lt = s.rt, rt = s.lt, tilt = s.tilt * V3(-1, 1, 1) }
end

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Stance.ease = ease
-- x не меньше low, подходит к нему плавно.
local function spread(x: number, low: number): number
	return if x > low + 0.15 then x else low + 0.15 * math.exp((x - low - 0.15) / 0.15)
end
-- Ключи { секунда, значение }: проходит через каждый без остановки, на краях стоит. hold: остановиться на ключе.
function Stance.at(keys: { any }, t: number): any
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while keys[i + 1][1] <= t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local long = b[1] - a[1]
	local u = (t - a[1]) / long
	local zero = a[2] * 0
	local function slope(k: number): any
		local p, q, r = keys[k - 1], keys[k], keys[k + 1]
		if not p or not r or q.hold then
			return zero
		end
		return (r[2] - p[2]) / (r[1] - p[1])
	end
	local m0, m1 = slope(i) * long, slope(i + 1) * long
	local u2, u3 = u * u, u * u * u
	return a[2] * (2 * u3 - 3 * u2 + 1) + m0 * (u3 - 2 * u2 + u) + b[2] * (-2 * u3 + 3 * u2) + m1 * (u3 - u2)
end
-- Поза по ключам: tracks.hip = { { 0, V3 }, … }. Чего нет, берётся из base.
function Stance.play(tracks: { [string]: { any } }, t: number, base: Spec?): Spec
	local s: any = table.clone(base or Stance.REST)
	for k, keys in tracks do
		s[k] = Stance.at(keys, t)
	end
	return s
end

---------------------------------------------------------------------------
-- Тело. held: кисть держит точку мира, n: куда смотрит поверхность под ладонью.
---------------------------------------------------------------------------
export type Grip = { at: Vector3, n: Vector3?, w: number, pole: Vector3? }
export type Doll = { man: Man.Man, d: Double.Double, k: number, arm: number, last: CFrame?, spec: Spec?, was: Spec?, w: number, name: string, eye: Vector3?, held: number? }
function Stance.doll(d: Double.Double): Doll
	local man = Man.new(d)
	local l = man.limbs.RH
	local arm = if l then l.l1 + l.l2 + (if l.c then l.edge.Magnitude else 0) else 2
	return { man = man, d = d, k = d.leg / 2, arm = arm / 2.05, last = nil, spec = nil, was = nil, w = 1, name = "", eye = nil }
end

-- Смена позы: новая перетекает из той, что стояла. fast: за сколько секунд.
function Stance.turnTo(p: Doll, name: string, spec: Spec, dt: number, fast: number?): Spec
	if p.name ~= name then
		p.was, p.w, p.name = p.spec, if p.spec then 0 else 1, name
	end
	p.w = math.min(1, p.w + dt / (fast or 0.24))
	local out = if p.was and p.w < 1 then Stance.mix(p.was, spec, ease(p.w)) else spec
	p.spec = out
	return out
end

-- at: точка на земле под телом, смотрит вперёд (-Z). from: где будет корень живого персонажа в этом кадре.
-- Низ стопы, какой она вышла на самом деле: сустав мог не успеть за тазом.
local function tip(from: CFrame, l: any): (CFrame, any) -- последняя деталь руки или ноги и где она в мире
	local at, last = from, nil :: any
	for _, b in { l.a, l.b or false, l.c or false } :: { any } do
		if b then
			at = at * CF(b.at) * (b.was or CFrame.identity) * b.base.Rotation * b.own
			last = b
		end
	end
	local motor = last.motor
	return at, if motor:IsA("Motor6D") then motor.Part1 else motor.Attachment1 and motor.Attachment1.Parent
end
-- Низ кисти, как она встала в этом кадре: сюда ложатся вещи в руке.
function Stance.hand(p: Doll, side: string): CFrame?
	local l = p.man.limbs[side .. "H"]
	if not l then
		return nil
	end
	local at, part = tip(p.man.chest, l)
	return if part then at * CF(0, -part.Size.Y * 0.32, 0) else nil
end
local function sole(man: Man.Man, l: any): number
	local at, part = tip(man.pelvis, l)
	if not part then
		return math.huge
	end
	local half = part.Size / 2
	return at.Y - math.abs(at.RightVector.Y) * half.X - math.abs(at.UpVector.Y) * half.Y - math.abs(at.LookVector.Y) * half.Z
end
function Stance.put(p: Doll, at: CFrame, s: Spec, dt: number, o: { from: CFrame?, lh: Grip?, rh: Grip?, gaze: Vector3?, quick: boolean?, sunk: boolean?, ground: number?, step: boolean?, air: number? }?) -- step: стопы стоят на ступенях или на бочке, хоть и высоко, air: насколько висят, хоть и низко
	local man, k = p.man, p.k
	local opt: any = o or {}
	local tilted = at * A(0, 0, -s.tilt.X) * A(-s.tilt.Y, 0, 0)
	local pelvis = tilted * CF(s.hip * k) * CF(0, p.d.stand, 0) * A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z)
	if p.last then
		Man.carry(man, pelvis.Rotation * p.last.Rotation:Inverse())
	end
	-- У R6 нога палкой: таз поднимается, чтобы стопа стояла на земле, а не под ней.
	local lift = 0
	for side, f in { L = s.lf, R = s.rf } :: { [string]: Vector3 } do
		local l = man.limbs[side .. "F"]
		if l and not l.b and f.Y < 0.7 then
			local x = if side == "L" then -1 else 1
			local from = (if man.root then pelvis * man.root.base * man.root.own else pelvis) * l.a.at
			local to = at * (V3(f.X * x, f.Y, f.Z) * k)
			local flat = ((to - from) * V3(1, 0, 1)).Magnitude
			local high = math.sqrt(math.max(0, l.l1 * l.l1 - flat * flat)) + 0.35 * math.min(1, flat / l.l1)
			lift = math.max(lift, (to.Y - f.Y * k + high - from.Y) * math.clamp((0.7 - f.Y) / 0.6, 0, 1))
		end
	end
	pelvis += V3(0, math.min(lift, 1.4), 0)
	-- Колено складывается не дальше, чем пускают толстые бёдра: на земле выше держится таз, в воздухе дальше уходит стопа.
	-- Опорная стопа стоит плашмя: короткая нога не достаёт, значит таз садится ниже, а не пятка идёт вверх.
	local legs: any, rise, drop = {}, 0, 0
	for side, f in { L = { s.lf, s.lt }, R = { s.rf, s.rt } } :: { [string]: { Vector3 } } do
		local l = man.limbs[side .. "F"]
		local p = at * (V3(f[1].X * (if side == "L" then -1 else 1), f[1].Y, f[1].Z) * k)
		local air = if opt.step then 0 else math.max(opt.air or 0, ease((f[1].Y - 0.2) / 0.4))
		legs[side] = { at = p, free = if f[2].Z ~= 0 then 0 else air }
		if l and l.b and f[2].Z == 0 then
			local from = (if man.root then pelvis * man.root.base * man.root.own else pelvis) * l.a.at
			local up = V3(0, l.toe * math.sin(clamp(f[2].Y, 0, 1.2)) - l.edge.Y, 0)
			local way = from - p - up
			local least = math.sqrt(l.l1 ^ 2 + l.l2 ^ 2 - l.l1 * l.l2)
			if air < 1 and not opt.sunk then
				local low = math.sqrt(math.max(0, least * least - way.X ^ 2 - way.Z ^ 2))
				rise = math.max(rise, (spread(way.Y, low) - way.Y) * (1 - air))
				local full = (l.l1 + l.l2) * 0.985
				local high = math.sqrt(math.max(0, full * full - way.X ^ 2 - way.Z ^ 2))
				drop = math.max(drop, (way.Y - high) * (1 - air) * clamp(1 - f[2].Y / 0.12, 0, 1))
			end
			legs[side].way, legs[side].least = way, least
		end
	end
	rise -= math.min(drop, 0.35)
	pelvis += V3(0, math.min(rise, 0.9), 0)
	for _, f in legs do
		if f.way and f.free > 0 then
			local way = f.way + V3(0, math.min(rise, 0.9), 0)
			local far = way.Magnitude
			local dir = if far > 0.05 then (way / far + pelvis.UpVector * 0.35 * clamp(1.4 - far / f.least, 0, 1)).Unit else pelvis.UpVector
			f.at -= (dir * spread(far, f.least) - way) * f.free
		end
	end
	p.last = pelvis
	local chest = A(0, s.back.Y, 0) * A(-s.back.X, 0, -s.back.Z)
	-- Где грудь окажется: от неё считаются кисти.
	local high = pelvis
	if man.root then
		high = pelvis * man.root.base * man.root.own
	end
	local waist = man.waist
	if waist then
		high = high * CF(waist.at) * chest * waist.base.Rotation * waist.own
	end
	local hands: any = {}
	for side, v in { L = s.lh, R = s.rh } :: { [string]: Vector3 } do
		local l = man.limbs[side .. "H"]
		local x = if side == "L" then -1 else 1
		local free = high * ((if l then l.a.at else V3(x, 0.5, 0)) + V3(v.X * x, v.Y, v.Z) * p.arm)
		local g: Grip? = if side == "L" then opt.lh else opt.rh
		hands[side] = if g and g.w > 0 then { at = free:Lerp(g.at, g.w), n = g.n, turn = if g.n then g.w else 0, pole = g.pole } else { at = free, turn = 0 }
	end
	local feet: any = {}
	local _, yaw = at:ToOrientation()
	for side, f in { L = { s.lf, s.lt }, R = { s.rf, s.rt } } :: { [string]: { Vector3 } } do
		local x = if side == "L" then -1 else 1
		feet[side] = { at = legs[side].at, free = legs[side].free, yaw = yaw - x * f[2].X, roll = f[2].Y, seat = if f[2].Z ~= 0 then f[2].Z else nil }
	end
	local gaze: Vector3? = opt.gaze
	if not gaze then
		local head = at * CF(0, 0, 0)
		local base = (tilted * CF(s.hip * k)).Position + V3(0, p.d.stand + 1.5, 0)
		gaze = base + (head.Rotation * A(0, s.look.X, 0) * A(s.look.Y, 0, 0)) * V3(0, 0, -8)
	end
	-- Голова поворачивается, а не щёлкает: взгляд помнится от тела, поэтому во вращении едет с ним.
	local crown = high.Position + V3(0, 1.2 * k, 0)
	local way = at:VectorToObjectSpace((gaze :: Vector3) - crown)
	if way.Magnitude > 0.1 then
		way = way.Unit
		local was = p.eye or way
		local turn = was:Cross(way)
		local angle = math.atan2(turn.Magnitude, was:Dot(way))
		if turn.Magnitude > 1e-4 then
			way = CFrame.fromAxisAngle(turn.Unit, math.min(angle * (1 - math.exp(-dt * 16)), 11 * dt)) * was
		end
		p.eye = way
		gaze = crown + at:VectorToWorldSpace(way * 8)
	end
	Man.pose(man, { pelvis = pelvis, chest = chest, gaze = gaze, tilt = -s.look.Z, nod = 0, hands = hands, feet = feet, quick = opt.quick ~= false, from = opt.from, behind = true }, dt)
	-- Таз уже осел, а колено ещё сгибается: тело держится выше, пока нога догоняет, иначе стопа проваливается под лёд.
	local root = man.root
	if root and root.live and not opt.sunk then
		local want = 0
		for _, side in { "LF", "RF" } do
			local l = man.limbs[side]
			if l then
				want = math.max(want, (opt.ground or at.Y) - 0.03 - sole(man, l))
			end
		end
		local held = math.max(math.min(want, 0.8), (p.held or 0) * math.exp(-dt * 22))
		p.held = held
		if held > 0.005 then
			local from = opt.from or man.d.root.CFrame
			root.motor.Transform = (from * root.base):Inverse() * (pelvis + V3(0, held, 0)) * root.base
		end
	else
		p.held = 0
	end
end

return Stance
