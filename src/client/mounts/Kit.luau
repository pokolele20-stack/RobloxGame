--!strict
-- Тело зверя под седлом: лапы стоят в мире и переступают, спина гнётся, хвосты и уши догоняют. Каким оно идёт, решает файл вида (StormWolf и другие): там только числа.
-- Размеры в файле вида в studs модели, как в assets/models: рост умножается здесь. Как писать новый вид, сказано в docs/mount.md.
-- Кадр в два шага: Kit.move решает позу и шаги от места, где тело будет, Kit.place ставит кости туда, где оно стало.
local Kit = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, clamp, exp, sqrt, atan2, asin = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp, math.exp, math.sqrt, math.atan2, math.asin
local TAU = pi * 2

-- Поза: числа и углы. x y z сдвиг тела (вправо, вверх, назад), pitch нос вверх, roll, yaw; arch горб спины, bend изгиб влево; neck, nose (морда от горизонта), look влево, tilt; jaw раскрыта, ears прижаты.
-- FL FR BL BR: куда сдвинута лапа от своего места, x наружу; с точкой f (fFL) сколько лапа держится тела, а не земли, с c (cFL) подогнута, с t (tFL) повёрнута относительно тела. Имя кости: свой поворот поверх (хвост, крыло, хобот).
export type Pose = { [string]: any }
-- Походка: rate шагов в секунду от скорости, duty доля на земле, high подъём лапы, curl насколько подгибается, off когда касается каждая.
export type Gait = { from: number, rate: (number) -> number, duty: number, high: { [string]: number }, curl: { [string]: number }, off: { [string]: number }, hit: number }
export type Info = { speed: number, turn: number, vy: number, up: number, t: number, accel: number, dir: number, own: { [string]: number } }
export type Look = {
	height: number, run: number, seat: Vector3, grip: { Vector3 }, wide: number, hang: Vector3, -- рост, скорость, седло, за что держатся (правая рука: обычная и короткая), куда свисает стопа от седла
	legs: { [string]: { tip: number, heel: number, y: number?, z: number? } }, -- края подошвы от щиколотки, вперёд и назад
	gaits: { { name: string, gait: Gait } }, poses: { [string]: (Pose, number, Info) -> () },
	soft: { [string]: { number } }, -- мягкие кости: частота, затухание, сила инерции
	fold: number?, -- двуногий на бегу: ближе этой доли длины ноги щиколотка к бедру не подходит (иначе у короткого бедра колено у груди)
	reins: boolean?, pad: { { number } }?, thigh: { { any } }?, -- pad: верх спины под седоком (tools/preview/mountpad.py)
	 -- держатся за шею, а не за холку
	[string]: any,
}
type Leg = {
	name: string, key: string, front: boolean, side: number, b: { number }, h: Vector3, k: Vector3, a: Vector3, up: Vector3, v1: Vector3, v2: Vector3, bend: number, gap: number, l1: number, l2: number, full: number, tip: number, heel: number,
	off: number, drop: boolean?, idle: boolean?, late: number, mode: string, p: Vector3, yaw: number, from: Vector3, fromYaw: number, to: Vector3, toYaw: number, u: number, dur: number, lift: number, high0: number, roll: number, roll0: number, curl: number, ankle: Vector3, was: CFrame?, sole: CFrame?, hip: Vector3?, clear: number, blend: number, rel: CFrame, wait: number, lost: boolean, tear: boolean?, soil: number, heel0: number?, off0: number, way: any, q: number, left: Vector3, rise: Vector3?, tilt0: number, air: boolean?, fresh: number?, fell: boolean?, stuck: number?, lie: number, -- soil: высота земли под лапой, даже если сама лапа до неё не достала; lost: не дотягивается, off0: доля шага, на которой оторвалась,
}
type Soft = { i: number, dir: Vector3, w: number, z: number, g: number, x: Vector3, v: Vector3, name: string }
export type Body = {
	rig: any, look: Look, s: number, legs: { Leg }, soft: { Soft }, w: { [string]: number }, o: Pose, phase: number, gait: string, duty: number, t: number, base: CFrame?, vel: Vector3, turn: number, yaw: number, spin: { number },
	bob: number, bobV: number, kick: number, state: string, body: CFrame, loose: CFrame?, chest: CFrame, neck: CFrame, homes: { [string]: Vector3 }, index: { [string]: number }, info: Info, onFoot: ((string, Vector3, number, number) -> ())?, ground: ((Vector3) -> number)?, still: number, tilt: number, dt: number, near: boolean, own: { [string]: number },
}

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Kit.ease = ease
-- Холм: подъём от a до b, стоит, спад от c до d.
function Kit.hill(u: number, a: number, b: number, c: number, d: number): number
	return ease((u - a) / (b - a)) * (1 - ease((u - c) / (d - c)))
end
-- Волна от фазы: 1 в миг at.
function Kit.wave(p: number, at: number, times: number?): number
	return cos(TAU * (p - at) * (times or 1))
end
local function near(a: number): number
	return (a + pi) % TAU - pi
end
Kit.near = near
-- Ключи { доля, значение }: плавно через каждый.
function Kit.keys(list: { any }, u: number): any
	local n = #list
	if u <= list[1][1] then
		return list[1][2]
	elseif u >= list[n][1] then
		return list[n][2]
	end
	local i = 1
	while list[i + 1][1] <= u do
		i += 1
	end
	local a, b = list[i], list[i + 1]
	local long = b[1] - a[1]
	local function slope(k: number): any
		local p, q = list[k - 1], list[k + 1]
		return if p and q and not list[k].hold then (q[2] - p[2]) / (q[1] - p[1]) * long else a[2] * 0
	end
	local v = (u - a[1]) / long
	local v2, v3 = v * v, v * v * v
	return a[2] * (2 * v3 - 3 * v2 + 1) + slope(i) * (v3 - 2 * v2 + v) + b[2] * (3 * v2 - 2 * v3) + slope(i + 1) * (v3 - v2)
end

-- То же, но у ключа свой наклон: { доля, значение, наклон }.
function Kit.herm(list: { any }, u: number): any
	local i = 1
	while i < #list - 1 and list[i + 1][1] <= u do
		i += 1
	end
	local a, b = list[i], list[i + 1]
	local long = b[1] - a[1]
	local v = (u - a[1]) / long
	local v2, v3 = v * v, v * v * v
	return a[2] * (2 * v3 - 3 * v2 + 1) + a[3] * long * (v3 - 2 * v2 + v) + b[2] * (3 * v2 - 2 * v3) + b[3] * long * (v3 - v2)
end

local function angle(v: Vector3): number
	return atan2(v.Z, v.Y)
end

-- Поворот копится от кадра к кадру: оси выравниваются, иначе ошибка растёт; у полного разворота оси нет (NaN), тогда сразу новое место.
function Kit.turn(was: CFrame, now: CFrame, w: number): CFrame
	local r = was:Lerp(now, w):Orthonormalize()
	return if r.LookVector.X ~= r.LookVector.X then now else r
end

-- Зверь стоял во дворе: его поза за MELT секунд перетекает в позу под седлом, иначе в первый кадр он щёлкает.
local MELT = 0.34
function Kit.morph(b: any, from: any, time: number?)
	local rots: { [string]: CFrame } = {}
	for _, node in from.nodes do
		rots[node.name] = node.rot
	end
	b.own.morph = { t = 0, long = time or MELT, rots = rots, at = from.root }
end
local function melt(b: any, full: any): CFrame
	local m = b.own.morph
	m.t += b.dt
	local w = Kit.ease(m.t / m.long)
	if w >= 1 then
		b.own.morph = nil
		return full
	end
	for _, node in b.rig.nodes do
		local was = m.rots[node.name]
		if was then
			node.rot = Kit.turn(was, node.rot, w)
		end
	end
	return if m.at then m.at:Lerp(full, w) else full
end

-- Рука, на которую зверь встаёт: плечо шаровое, локоть смотрит куда велено (pole в осях земли), ладонь ложится на снег. В файле вида { bone, at, pole, palm }:
-- bone чьи кости, at где стоит запястье, palm поворот кисти из позы модели в лежащую на снегу. Всё для левой, правая зеркалит.
local function frame(lead: Vector3, side: Vector3): CFrame
	lead = lead.Unit
	local n = (side - lead * side:Dot(lead)).Unit
	return CFrame.fromMatrix(Vector3.zero, lead, n:Cross(lead), n)
end
local function arm(l: any, f: any, s: number)
	local m: number = -l.side
	local palm: CFrame = f.palm
	if m < 0 then
		local _, _, _, a, b, d, e, g, h, i, j, k = palm:GetComponents()
		palm = CF(0, 0, 0, a, -b, -d, -e, g, h, -i, j, k)
	end
	local way: Vector3 = l.v1 + l.v2
	local n = way:Cross(l.v1 - way * (l.v1:Dot(way) / way:Dot(way)))
	l.ball = { b1 = frame(l.v1, n):Inverse(), b2 = frame(l.v2, n):Inverse(), pole = f.pole * V3(m, 1, 1) }
	l.palm, l.a = palm, f.at * V3(m, 1, 1) * s
	l.l1, l.l2 = l.v1.Magnitude, l.v2.Magnitude
	l.full = l.l1 + l.l2
end
local function grasp(l: any, goal: Vector3, pole: Vector3): (CFrame, CFrame)
	local far = clamp(goal.Magnitude, abs(l.l1 - l.l2) + 0.12 * l.l1, l.full * 0.999)
	local dir = goal.Unit
	local along = (far * far + l.l1 * l.l1 - l.l2 * l.l2) / (2 * far)
	local out = (pole - dir * pole:Dot(dir)).Unit
	local elbow = dir * along + out * sqrt(max(0, l.l1 * l.l1 - along * along))
	local n = dir:Cross(out)
	local r1 = frame(elbow, n) * l.ball.b1
	return r1, r1:Inverse() * (frame(dir * far - elbow, n) * l.ball.b2)
end

-- Кто сейчас под седлом: им передаётся дрожь земли.
local herd: { [Body]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Kit.new(rig: any, look: Look): Body
	local s, homes, index = rig.scale, {}, {}
	for i, node in rig.nodes do
		homes[node.name], index[node.name] = node.home, i
	end
	homes.Chest = homes.Chest or homes.Body -- у кракена и наутилуса груди отдельно нет
	local legs: { Leg } = {}
	for name, foot in look.legs do
		local f: any = foot
		local bone: string = f.bone or name -- рука вместо передней лапы: кости зовутся иначе
		local h, k = homes[bone .. "1"], homes[bone .. "2"]
		local a = homes[bone .. "3"] or V3(k.X, (foot.y or 0.4) * s, (foot.z or k.Z / s) * s) -- нога из двух костей: щиколотка это низ голени
		local v1, v2 = k - h, a - k
		local gap = near(angle(v2) - angle(v1))
		local front = string.sub(name, 4, 4) == "F"
		table.insert(legs, {
			name = name, key = string.sub(name, 4), front = front, side = if h.X < 0 then -1 else 1, b = { index[bone .. "1"], index[bone .. "2"], index[bone .. "3"] },
			h = h, k = k, a = a, up = homes[if front then "Chest" else "Body"], v1 = v1, v2 = v2, bend = math.sign(gap), gap = gap, l1 = V3(0, v1.Y, v1.Z).Magnitude, l2 = V3(0, v2.Y, v2.Z).Magnitude, full = 0, tip = foot.tip * s, heel = foot.heel * s,
			off = 0, mode = "", p = Vector3.zero, yaw = 0, from = Vector3.zero, fromYaw = 0, to = Vector3.zero, toYaw = 0, u = 1, dur = 0.2, lift = 0, high0 = 0, roll = 0, roll0 = 0, curl = 0, ankle = Vector3.zero, was = nil, hip = nil :: Vector3?, clear = 0, blend = 0, rel = CFrame.identity, wait = 0, lost = false, soil = 0, off0 = 0.5, way = nil, q = 0, left = Vector3.zero, rise = nil, tilt0 = 0, late = 0, air = false, lie = 0,
		})
		local l = legs[#legs]
		l.full = sqrt((l.l1 + l.l2) ^ 2 + (v1.X + v2.X) ^ 2)
		if f.at then
			arm(l, f, s)
		end
	end
	table.sort(legs, function(x: Leg, y: Leg): boolean
		return x.name < y.name
	end)
	local soft: { Soft } = {}
	for _, node in rig.nodes do -- родители раньше детей
		local q = look.soft[node.name]
		if q then
			local tip: Vector3? = nil
			for _, other in rig.nodes do
				if other.parent == index[node.name] then
					tip = other.home - node.home
				end
			end
			local up = rig.nodes[node.parent or 1].home
			table.insert(soft, { i = index[node.name], name = node.name, dir = (tip or (node.home - up)).Unit, w = q[1] * TAU, z = q[2], g = q[3], x = Vector3.zero, v = Vector3.zero })
		end
	end
	local made: any = {
		rig = rig, look = look, s = s, legs = legs, soft = soft, w = {}, o = {}, phase = 0, gait = "", duty = 0.5, t = math.random() * 30, base = nil, vel = Vector3.zero, turn = 0, yaw = 0, spin = { 0, 0, 0, 0 },
		bob = 0, bobV = 0, kick = 0, state = "", body = CFrame.identity, chest = CFrame.identity, neck = CFrame.identity, homes = homes, index = index, info = { speed = 0, turn = 0, vy = 0, up = 0, t = 0, accel = 0, dir = 0, own = {} }, onFoot = nil, ground = nil, still = 0, tilt = 0, dt = 0, near = false, own = {},
	}
	herd[made] = true
	return made
end

-- Удар о землю или толчок: тело проседает на пружине. Толчок расходится на несколько кадров, иначе спина дёргает седока.
function Kit.hit(b: Body, power: number)
	b.kick += power
end
-- Земля дрогнула: всех, кто стоит рядом под седлом, подбрасывает, ближних сильнее.
function Kit.quake(from: Body, far: number, power: number)
	local at = from.base
	for b in herd do
		if b ~= from and b.base and at and b.rig.model.Parent then
			local near = 1 - (b.base.Position - at.Position).Magnitude / far
			if near > 0 then
				Kit.hit(b, power * near * b.s)
			end
		end
	end
end

-- Щиколотка и поворот лапы, когда её край стоит в точке p. roll больше нуля: пятка вверх, катится через носок.
local function sole(l: Leg, p: Vector3, yaw: number, roll: number, lie: boolean?): (Vector3, CFrame)
	local edge = if lie then (l.heel - l.tip) / 2 elseif roll >= 0 then -l.tip else l.heel
	local turn = A(0, yaw, 0)
	local rot = turn * A(-roll, 0, 0)
	return p + turn * V3(0, 0, edge) + rot * V3(0, l.a.Y, -edge), rot
end

-- Лапа в воздухе не уходит под снег: её край стоит на земле, нога поджимается.
local function above(l: Leg, ankle: Vector3, rot: CFrame, floor: number): Vector3
	local low = min((rot * V3(0, -l.a.Y, -l.tip)).Y, (rot * V3(0, -l.a.Y, l.heel)).Y)
	return ankle + V3(0, max(0, floor - ankle.Y - low), 0)
end

-- Присел или сел: таз ниже пятки не бывает, стопа ложится на снег, носок стоит.
local function settle(l: Leg, p: Vector3, hip: Vector3, ankle: Vector3, rot: CFrame, dt: number): (Vector3, CFrame)
	local want = if l.way and l.q > l.way.from then 1e9 else hip.Y - 0.1 * l.full -- толкает: пятка вверху, так и надо
	if l.front or not l.b[3] then
		return ankle, rot
	end
	local most = min(0, l.lie + 6 * dt) -- поднимается плавно
	if (if most < 0 then (sole(l, p, l.yaw, most, true)) else ankle).Y <= want then
		l.lie = most
		if most < 0 then
			return sole(l, p, l.yaw, most, true)
		end
		return ankle, rot
	end
	local a0, a1 = -0.75, l.roll
	for _ = 1, 8 do
		local mid = (a0 + a1) / 2
		if (sole(l, p, l.yaw, mid, true)).Y > want then
			a1 = mid
		else
			a0 = mid
		end
	end
	l.lie = a0
	return sole(l, p, l.yaw, a0, true)
end

-- Нога до щиколотки: углы бедра и колена. glide: лопатка едет за лапой.
local function reach(l: Leg, goal: Vector3): (CFrame, CFrame)
	local ux = l.v1.X + l.v2.X
	local far = clamp(goal.Magnitude, abs(l.l1 - l.l2) + 0.12 * l.l1, l.full * 0.999)
	goal = goal.Unit * far
	local r = sqrt(max(0.01, far * far - ux * ux))
	local gamma = math.acos(clamp((r * r - l.l1 * l.l1 - l.l2 * l.l2) / (2 * l.l1 * l.l2), -1, 1))
	local a2 = l.bend * gamma - l.gap
	local low = A(a2, 0, 0)
	local u = l.v1 + low * l.v2
	local flat = V3(0, u.Y, u.Z).Magnitude
	local z = clamp(goal.Z, -flat * 0.999, flat * 0.999)
	local y = -sqrt(flat * flat - z * z)
	local swing = near(atan2(z, y) - angle(u))
	local out = near(atan2(goal.Y, goal.X) - atan2(y, u.X))
	return A(0, 0, out) * A(swing, 0, 0), low
end

-- Нога-столб, стопы отдельно нет: подошва перекатывается через свой край вместе с голенью. lean(щиколотка): как голень встанет на самом деле, с согнутым коленом.
local function stump(l: Leg, p: Vector3, yaw: number, lean: (Vector3) -> number): (Vector3, number)
	local turn, roll, at = A(0, yaw, 0), clamp(l.roll, -0.6, 1), p
	for _ = 1, 6 do
		local edge = if roll >= 0 then -l.tip else l.heel
		at = p + turn * (V3(0, 0, edge) + A(-roll, 0, 0) * V3(0, l.a.Y, -edge))
		roll = clamp((roll + lean(at)) / 2, -0.6, 1)
	end
	return at, roll
end

-- Живой шаг: look.stride[походка][F или B] описывает, что делает нога, числа снимает tools/preview/gait.py. В опоре { roll0, flat, from, sl, ext }: коснулась с пяткой на roll0,
-- к доле flat легла, с доли from толкает: пятка идёт вверх ровно настолько, чтобы нога распрямилась до ext своей длины. В выносе swing = { { доля, V3(0, y, z) щиколотки от бедра, поворот } }.
local function straight(l: Leg, yaw: number, hip: Vector3): number -- дальше пятку не поднять: стопа уже на одной линии с ногой
	local toe = l.p + A(0, yaw, 0) * V3(0, 0, -l.tip)
	local line = A(0, yaw, 0):Inverse() * (hip - toe)
	return max(0, pi - atan2(l.a.Y, l.tip) - atan2(line.Y, -line.Z))
end
local function shove(l: Leg, w: any, hip: Vector3, yaw: number, q: number): number
	local flat = (l.heel0 or w.roll0) * (1 - ease(q / w.flat))
	local function long(roll: number): number
		return ((sole(l, l.p, yaw, roll)) - hip).Magnitude / l.full
	end
	local at = long(flat)
	if q < w.from or l.tilt0 == 0 then -- 0: стояла, шаг застал её посреди опоры
		l.late = max(q, w.from)
		l.tilt0 = min(at, 0.985) -- уже не достаёт: пятка поднимается сразу, а не ждёт толчка
	end
	local want = if q < w.from then 0.985 else Kit.herm({ { 0, l.tilt0, w.sl * (1 - l.late) / (1 - w.from) }, { 1, w.ext, 0 } }, (q - l.late) / max(0.01, 1 - l.late))
	if at <= want then
		return flat
	end
	local a0, a1 = flat, max(flat, straight(l, yaw, hip))
	if long(a1) >= at then -- лапа ещё впереди таза: пятка вверх её только отдалила бы
		return flat
	end
	for _ = 1, 9 do
		local mid = (a0 + a1) / 2
		if long(mid) > want then
			a0 = mid
		else
			a1 = mid
		end
	end
	return a1
end

local function step(l: Leg, to: Vector3, yaw: number, dur: number, lift: number)
	l.from, l.fromYaw, l.to, l.toYaw, l.u, l.dur, l.lift, l.roll0 = l.p, l.yaw, to, yaw, 0, dur, lift, l.roll
	l.clear, l.drop, l.idle = 0, false, false
	l.rise = nil -- вынос начинается оттуда, где лапа сейчас, а не с прошлого раза
	if l.mode == "free" then -- из воздуха: лапа идёт к земле оттуда, где была
		l.high0 = max(0, l.ankle.Y - (sole(l, to, yaw, l.roll)).Y)
	else
		l.high0 = 0
	end
	l.mode = "step"
end

-- base: земля под телом, смотрит вперёд. want: имя позы сверх походки ("air", "lie"…), nil: стоит или идёт. soft: за сколько секунд поза сменяется.
function Kit.move(b: Body, dt: number, base: CFrame, want: string?, soft: number?, vy: number?, up: number?)
	local look, s, info = b.look, b.s, b.info
	dt = min(dt, 0.1)
	b.t += dt
	b.dt, b.near = dt, up ~= nil -- near: высота над землёй известна
	local _, yaw = base:ToEulerAnglesYXZ()
	if base.UpVector.Y < 0 then -- вниз головой: углы Эйлера развернули бы его задом наперёд
		yaw = math.atan2(-base.RightVector.Z, base.RightVector.X)
	end
	local vel, turn = Vector3.zero, 0
	if b.base and dt > 0 then
		vel = (base.Position - b.base.Position) / dt * V3(1, 0, 1)
		turn = near(yaw - b.yaw) / dt
		if vel.Magnitude > 160 then -- переставили: лапы встают на новом месте
			vel, turn = Vector3.zero, 0
			for _, l in b.legs do
				l.mode = ""
			end
		end
	end
	b.base, b.yaw = base, yaw
	local k = 1 - exp(-dt * 18)
	local old = b.vel
	b.vel = b.vel:Lerp(vel, k)
	b.turn += (clamp(turn, -7, 7) - b.turn) * k
	-- Поворот доходит до тела по очереди: голова, шея, корпус, хвост.
	local from = b.turn
	for i, tau in { 0.05, 0.08, 0.11, 0.16 } do
		b.spin[i] += (from - b.spin[i]) * (1 - exp(-dt / tau))
		from = b.spin[i]
	end
	local accel = if dt > 0 then base:VectorToObjectSpace((b.vel - old) / dt) else Vector3.zero
	local speed = b.vel.Magnitude
	local ahead = b.vel:Dot(base.LookVector)
	info.speed, info.turn, info.vy, info.up, info.t, info.dir, info.own = speed, b.turn, vy or 0, up or 0, b.t, ahead, b.own
	info.accel += (clamp(-accel.Z, -90, 90) - info.accel) * (1 - exp(-dt * 9))
	b.still = if speed > 0.6 or abs(b.turn) > 0.25 then 0 else b.still + dt

	-- Походка: по скорости, с запасом, чтобы не мигала на границе.
	local pick, high = nil :: Gait?, ""
	for _, g in look.gaits do
		if speed > max(1.6, g.gait.from * s ^ 0.5) * (if b.gait == g.name then 0.82 else 1) then
			pick, high = g.gait, g.name
		end
	end
	local going = pick ~= nil and want == nil
	if going and b.gait == "" then -- с места: первой идёт та, что отстала
		b.phase = look.start or 0
		b.own.warm = if #b.legs == 2 then 0.2 else 0 -- четвероногим рано: у волка и мамонта лапа от этого не доставала
		if look.stride then
			for _, l in b.legs do
				l.off = (pick :: Gait).off[l.name]
			end
		end
	end
	b.gait = if pick then high else ""
	b.own.warm = max(0, (b.own.warm or 0) - dt) -- двуногий только что стоял: пятка поднимается за несколько кадров, а не за один
	b.state = want or (if pick then high else "idle")
	local rate = 0
	if pick then
		rate = pick.rate(speed / s ^ 0.5) / s ^ 0.5
		if look.upright then -- на двух ногах крутой поворот только частыми шагами: иначе ноги перекрещивались
			rate = max(rate, 0.42 * abs(b.turn))
		end
		if look.stride then -- доворачивает почти на месте: переступает чаще, а не выкручивает стоящие ноги
			rate = max(rate, 0.5 * abs(b.turn) / s ^ 0.5)
		end
		b.duty += (pick.duty - b.duty) * (1 - exp(-dt * 8))
	end
	b.phase = (b.phase + rate * dt) % 1

	-- Поза: старые гаснут, новая набирает.
	local sum = 0
	b.w[b.state] = b.w[b.state] or 0
	for name, w in b.w do
		local to = if name == b.state then 1 else 0
		w += clamp(to - w, -dt / (soft or 0.22), dt / (soft or 0.22))
		b.w[name] = if w <= 0 and to == 0 then nil :: any else w
		sum += ease(w)
	end
	if sum < 1e-3 then
		b.w[b.state], sum = 1, 1
	end
	local o: Pose = {}
	for name, w in b.w do
		local part: Pose = {}
		look.poses[name](part, b.phase, info)
		w = ease(w) / sum
		for key, v in part do
			o[key] = (o[key] or v * 0) + v * w
		end
	end
	if (b.own.watched or 0) > 0.01 then -- провожает взглядом того, кто слез (Mount.watch)
		o.look = (o.look or 0) + (b.own.watch - (o.look or 0)) * b.own.watched
	end
	if look.finish then -- поза сложена: файл вида дописывает кости, которые считаются из общих чисел (воротник, крылья)
		(look.finish :: any)(o, b, dt)
	end
	b.o = o
	local function get(key: string): number
		return o[key] or 0
	end
	-- Отскок тела.
	local bw = (look.bounce or 17) / s ^ 0.5
	local parts = max(1, math.ceil(dt / 0.009))
	for _ = 1, parts do
		local h = dt / parts
		local give = b.kick * (1 - exp(-h / 0.035))
		b.kick -= give
		b.bobV += (-bw * bw * b.bob - bw * b.bobV) * h - give
		b.bob = clamp(b.bob + b.bobV * h, -1.5 * s, 0.35 * s)
	end

	-- Тело: крен внутрь поворота, корпус гнётся по дуге.
	local fast = clamp(speed / look.run, 0, 1)
	local spin = b.spin
	local roll = get("roll") + clamp(spin[3] * 0.085 * fast, -0.24, 0.24)
	local bend = get("bend") + clamp(spin[3] * (0.05 + 0.03 * fast), -0.22, 0.22)
	local hinge = (look.hinge or b.homes.Chest / s) * s
	local arch = get("arch")
	local tilt = 0 -- склон под лапами
	if b.ground and #b.legs > 2 and not want then
		local f, r, zf, zr = 0, 0, 0, 0
		for _, l in b.legs do
			if l.front then
				f += l.soil / 2
				zf = l.a.Z
			else
				r += l.soil / 2
				zr = l.a.Z
			end
		end
		tilt = clamp(atan2(f - r, zr - zf), -0.45, 0.45)
	end
	b.tilt += (tilt - b.tilt) * (1 - exp(-dt * 7))
	-- spin: закрутка всего тела вокруг отвеса. yaw идёт после наклона, и у лежащего корпуса (pitch) крутил бы вокруг спины.
	b.body = CF(get("x") * s, get("y") * s + b.bob, get("z") * s) * CF(hinge) * A(0, get("spin"), 0) * A(b.tilt, 0, 0) * A(get("pitch") + arch / 2 - b.bob * 0.04, get("yaw") - bend * 0.4, roll) * CF(-hinge)
	if (look :: any).level then
		b.loose = CF(get("x") * s, get("y") * s + b.bob, get("z") * s) * CF(hinge) * A(0, get("spin") + get("yaw"), 0) * CF(-hinge)
	end
	local nodes = b.rig.nodes
	local chest = A(-arch + get("chest"), bend, get("twist") - roll * 0.25)
	b.chest = b.body * CF(b.homes.Chest + V3(0, 1, -0.6) * get("swell") * s) * chest
	if b.index.Chest then
		nodes[b.index.Chest].rot = CF(0, get("swell") * s, -0.6 * get("swell") * s) * chest -- swell: набрал воздуха
	else
		b.chest = b.body * CF(b.homes.Body)
	end
	-- Шея ведёт, голова держит горизонт.
	local bx = select(1, b.chest:ToEulerAnglesYXZ())
	local side = get("look") * (1 - abs(b.own.shy or 0)) + 0.9 * (b.own.shy or 0) + clamp(spin[1] * 0.16, -0.5, 0.5) -- shy: отворачивается от стены
	local neck = get("neck") - 0.35 * (bx - b.tilt)
	b.neck = b.chest
	local spare = 0 -- шеи нет: её наклон и поворот берёт голова
	if b.index.Neck then
		local turned = A(0, 0.42 * side + clamp(spin[2] * 0.03, -0.1, 0.1), 0) * A(neck, 0, 0)
		nodes[b.index.Neck].rot = turned
		b.neck = b.chest * CF(b.homes.Neck - b.homes.Chest) * turned
	end
	if not b.index.Neck then
		spare, neck = neck, 0
	end
	if b.index.Head then
		local turned = A(0, 0.58 * side, 0) * A(get("nose") + spare - 0.85 * (bx + neck - b.tilt * 0.6), 0, get("tilt") - roll * 0.6)
		nodes[b.index.Head].rot = turned
		if not b.index.Neck then
			b.neck = b.chest * CF(b.homes.Head - b.homes.Chest) * turned
		end
	end
	if b.index.Jaw then
		nodes[b.index.Jaw].rot = A(-get("jaw"), 0, 0)
	end

	-- Мягкие кости: пружина тянет к позе, рывок тела отгоняет.
	local jolt = V3(clamp(accel.X, -120, 120), clamp(-b.bob * bw * bw, -90, 90) + clamp(info.vy, -40, 40) * 0.35, clamp(accel.Z, -120, 120))
	local n = max(1, math.ceil(dt / 0.012))
	local wag = clamp(spin[4] * 0.12, -0.5, 0.5)
	for _, q in b.soft do
		local goal = (o[q.name] or Vector3.zero) :: Vector3
		if string.sub(q.name, 1, 4) == "Tail" then
			goal += V3(0, -wag, 0)
		end
		local force = q.dir:Cross(-jolt) * q.g
		for _ = 1, n do
			local acc = q.w * q.w * (goal - q.x) - 2 * q.z * q.w * q.v + force
			q.v += acc * dt / n
			q.x += q.v * dt / n
		end
		nodes[q.i].rot = A(q.x.X, q.x.Y, q.x.Z)
	end
	for name, v in o do
		if b.index[name] and not look.soft[name] then
			nodes[b.index[name]].rot = A(v.X, v.Y, v.Z)
		end
	end

	-- Лапы ---------------------------------------------------------------------
	local full = base * b.body
	local gimbal = if b.loose then base * b.loose else full -- level: поднятая лапа описана от отвеса, а не от лежащего корпуса
	local chestAt = base * b.chest
	local function twirl(t: number): number -- насколько повернётся к тому мигу
		return if look.upright then clamp(b.turn * t, -0.55, 0.55) else b.turn * t
	end
	local function later(t: number): CFrame
		return CF(base.Position + b.vel * t) * A(0, yaw + twirl(t), 0)
	end
	local function spot(l: Leg, t: number): (Vector3, number)
		local at = later(t)
		local off = (o[l.key] or Vector3.zero) :: Vector3
		local p = at * (V3(l.a.X, 0, l.a.Z) + V3(off.X * l.side, 0, off.Z) * s)
		if b.ground then
			local y = b.ground(p)
			if abs(y - base.Y) < 2.4 then
				p = V3(p.X, y, p.Z)
			end
		end
		local rel, more = near(yaw - (if l.mode == "step" then l.fromYaw else l.yaw)), twirl(t)
		return p, yaw + clamp(more, min(0, -3 - rel), max(0, 3 - rel)) -- на быстром развороте забегает вперёд не дальше полуоборота: иначе стопа шла бы вокруг с другой стороны
	end
	local late, pair = nil :: Leg?, 0.3 * s
	local push: number = ((look.push :: any) or 0) * s
	local busy: Leg? = nil
	for _, l in b.legs do
		if l.mode == "step" and not going and l.u < 0.55 then
			busy = l
		end
	end
	local ways = if going and pick and look.stride then (look.stride :: any)[high] else nil
	for _, l in b.legs do
		local w = if ways and not (l.idle and l.mode == "step") then ways[if l.front then "F" else "B"] else nil -- idle: стоял с поднятой лапой и пошёл, ставит её перед собой, а не заводит назад к началу шага
		local leapt = look.strut and want == "air" and l.mode == "step" and l.dur >= 1 and not going -- прыгнул посреди шага: лапа уходит в позу полёта сразу, а не ставится на снег, которого уже нет
		if l.way and not w and l.mode == "step" and l.was and not leapt then -- живой шаг оборвался в воздухе: дальше обычный, оттуда, где лапа сейчас
			local down = (sole(l, Vector3.zero, l.yaw, l.roll))
			local at = l.ankle - down
			l.p = V3(at.X, l.to.Y, at.Z)
			step(l, l.to, l.toYaw, 0.2, 0)
			l.high0 = max(0, at.Y - l.to.Y)
			l.q = 0 -- доносит к себе: запас высоты от бега ей не нужен, иначе колено уходит к груди
			if look.upright then
				l.curl = min(l.curl, 0.32)
			elseif look.level then -- приседает низко: пятка с беговой высоты ушла бы выше таза
				l.curl = min(l.curl, look.peel)
			end
		end
		if w and l.way and l.way ~= w and l.mode == "step" then -- походка сменилась, пока лапа в воздухе: доносит по той дуге, с которой оторвалась
			w = l.way
		end
		if l.way ~= w and w and l.mode ~= "on" then
			l.rise = nil
		end
		if not (w and l.way and l.mode == "on") then -- походка сменилась, пока лапа стоит: шаг дотолкнёт по-старому
			if l.way ~= w and l.mode == "on" then
				l.tilt0, l.heel0 = 0, l.roll -- стояла: опора идёт от того, как стопа лежит, а не от касания
			end
			l.way = w
		end
		if l.mode == "" then
			l.p, l.yaw = spot(l, 0)
			l.mode, l.roll, l.soil = "on", 0, l.p.Y
		end
		local torn = false
		if l.tear then -- нога кончилась: лапа уже в воздухе и доходит до своего места
			l.tear = false
			torn = true
			if l.mode == "on" and not (going and pick) then
				step(l, l.p, l.yaw, 0.15, 0.3 * s)
				l.curl = 0.4
			end
		end
		local free = get("f" .. l.key)
		if look.stride and going and pick and info.up < 0.1 then -- приземлился на бегу: лапа, которой по шагу пора стоять, встаёт там, где коснулась, а не догоняет лишним шагом
			free = 0
			if l.mode == "free" and l.was and (b.phase - pick.off[l.name]) % 1 < pick.duty then
				local roll = if l.b[3] then 0 else -asin(clamp(b.rig.nodes[l.b[2]].world.LookVector.Y, -1, 1)) -- столб касается краем, как наклонён
				local at = l.ankle - (sole(l, Vector3.zero, l.yaw, roll))
				l.p, l.mode, l.roll, l.wait, l.soil, l.off, l.tilt0 = V3(at.X, base.Y - info.up, at.Z), "on", roll, 0, base.Y - info.up, pick.off[l.name], 0 -- 0: толкает от той длины, с какой приземлилась
				l.fresh = 0.12
			end
		end
		if leapt or look.strut and want == "air" and l.mode == "free" then -- и остаётся в ней, пока поза полёта набирает силу
			free = 1
		end
		if free > 0.5 then -- держит тело: прыжок, поднятая лапа
			local hold = l.mode == "on" and want == "air" and not l.front and info.up < push and info.vy > 0
			if l.mode ~= "free" and not hold then
				l.rel, l.blend, l.mode = gimbal:Inverse() * (l.was or full), 1, "free"
			end
			if l.mode == "free" then
				l.blend = max(0, l.blend - dt / 0.13)
			end
		elseif going and pick then
			local off = pick.off[l.name]
			local shift = near((off - l.off) * TAU) / TAU * (1 - exp(-dt * 9))
			if look.stride then -- походка сменилась: лапа в воздухе дойдёт, а не повиснет, стоящая оттолкнётся в срок, а не останется позади
				shift = clamp(shift, -rate * dt, rate * dt * 0.5)
			end
			l.off += shift
			local u = (b.phase - l.off) % 1
			if l.mode == "on" then
				l.q = if u > 0.5 + 0.5 * b.duty then 0 else max(if ways and l.fresh == 0 then l.q else 0, clamp(u / b.duty, 0, 1)) -- коснулась чуть раньше срока: это начало опоры, а не конец
			end
			if look.firm then -- походка сменилась посреди опоры: стопа дотолкивает, а не возвращается к её началу
				local leg: any = l
				if l.mode == "on" then
					l.q = max(l.q, leg.keep or 0)
					leg.keep = l.q
				else
					leg.keep = nil
				end
			end
			local stuck: number = if l.mode == "on" and u >= 0.96 then (l.stuck or 0) + dt else 0
			l.stuck = stuck -- походка сменилась, и своя доля всё не наступает: не ждёт позади, а переступает
			if l.mode == "on" and (u > b.duty and u < 0.96 or l.lost and u > 0.08 or torn or stuck > 0.05) then -- оторванная на бегу идёт дальше, а не висит
				l.off0 = min(u, b.duty)
				step(l, l.p, l.yaw, if stuck > 0.05 then 0.9 else 1, pick.high[if l.front then "F" else "B"] * s)
				if look.strut and look.upright then -- шаг из-под себя ниже, чем шаг с вынесенной назад ногой: иначе колено уходит к груди
					l.lift *= 0.35 + 0.65 * clamp((base:PointToObjectSpace(l.p).Z - l.a.Z) / (0.45 * l.full), 0, 1)
				end
			elseif l.mode == "free" then
				step(l, l.p, l.yaw, 1, 0.2 * s)
				l.off0 = b.duty
				l.idle = look.stride ~= nil and speed < 8 -- стоял с поднятой лапой и пошёл: несёт её спокойно
				if l.idle and l.was then
					local at = l.ankle - (sole(l, Vector3.zero, l.yaw, l.roll))
					l.from, l.p, l.high0, l.way = V3(at.X, base.Y, at.Z), V3(at.X, base.Y, at.Z), max(0, at.Y - base.Y), nil
				end
				l.drop = look.strut ~= nil and u < b.duty -- по шагу ей стоять: доносит до снега, а не повисает у груди, дожидаясь своей доли
			end
			if l.mode == "step" then
				local v = (u - l.off0) / (1 - l.off0)
				if l.drop or u < l.off0 or v < l.u - 0.3 or #b.legs == 2 and u <= b.duty and l.u >= 0.5 then -- её доля уже началась заново или ей пора стоять: донести
					v = 1
				end
				local left = max(0, 1 - v) * (1 - l.off0) / rate
				local slow = (look.upright or look.strut or look.stride) and l.dur < 1 -- шаг начат стоя: на двух ногах лапа доносится, а не перескакивает за два кадра
				if not (slow and l.u > 0.7) then -- уже опускается: ставится туда, куда шла, а не дальше по новому ходу
					l.to, l.toYaw = spot(l, if look.stride then min(0.45, left + 0.5 * b.duty / rate) else left + 0.5 * b.duty / rate) -- встаёт, поворачиваясь: дальше полусекунды не загадывает
					local near2 = look.near or look.strut and 0.94
					if near2 and l.hip then -- касание не дальше, чем достаёт нога: иначе лапа стоит, отрывается и снова тянется, дрожа в воздухе
						local at = later(left)
						local rel, hy = at:PointToObjectSpace(l.to), l.hip.Y - (if look.strut then get("fall") * s else 0) - l.a.Y - (l.to.Y - base.Y)
						local far = l.hip.Z - sqrt(max(0.01, (near2 * l.full) ^ 2 - hy * hy - (rel.X - l.hip.X) ^ 2))
						if rel.Z < far then
							l.to = at * V3(rel.X, rel.Y, far)
						end
					end
				end
				l.left = b.vel * left
				local was = l.u
				l.u = clamp(max(v, was), 0, if slow or l.idle then was + dt / (if l.idle then 0.3 else 0.22) elseif l.high0 > 0 or v >= 1 then was + dt / 0.09 else 1) -- сел с прыжка: лапа доходит, а не перескакивает
				l.curl = pick.curl[if l.front then "F" else "B"] * (if slow then 0.45 else 1)
			end
		else
			local p, face = spot(l, 0)
			if l.mode == "free" then
				step(l, p, face, if want == "land" then (if l.front then 0.05 else 0.1) else 0.16, 0)
				l.q = 0 -- опускается из воздуха, а не толкнулась: поднимать её над снегом не надо
				l.curl = 0
			elseif l.mode == "step" then
				if l.dur >= 1 then -- шаг начат в беге: доносит
					l.dur = 0.2
				end
				local left = (1 - l.u) * l.dur
				l.to, l.toYaw = spot(l, left)
				l.u = min(1, l.u + dt / l.dur)
			else
				local miss = (V3(p.X, l.p.Y, p.Z) - l.p).Magnitude + 0.55 * abs(near(face - l.yaw)) * l.full
				l.wait = if miss > 0.05 * s then l.wait + dt else 0
				if l.lost and l.wait > 0.1 then
					miss += 9
				end
				if miss > (if b.still > 0.25 or want then 0.12 else 0.4) * s and miss > pair then
					late, pair = l, miss
				end
			end
		end
	end
	if late and not going then
		local mate: Leg? = nil
		for _, l in b.legs do
			if l ~= late and l.front ~= late.front and l.side ~= late.side then
				mate = l
			end
		end
		if not busy then
			local brisk = if want then look.tread or 0.24 else clamp(1.1 / max(1, abs(b.turn)), look.quick or 0.13, 0.24)
			for _, l in { late, mate or late } :: { Leg } do
				if l.mode == "on" then
					local p, face = spot(l, brisk)
					if (p - l.p).Magnitude > 0.05 * s or abs(near(face - l.yaw)) > 0.05 then
						step(l, p, face, brisk, (look.toe or 0.45) * s)
						l.curl = look.peel or (if look.upright and look.strut then 0.32 else 0.5) -- у длинной стопы меньше: пятка поднимает колено выше бедра
					end
				end
			end
		end
	end
	for _, l in b.legs do
		if l.mode == "step" then
			local e = ease(l.u)
			l.p = l.from:Lerp(l.to, e)
			if look.strut and not l.front and #b.legs > 2 then -- задняя проходит снаружи передней, а не сквозь неё
				local want2 = 0
				for _, f in b.legs do
					if f.front and f.side == l.side then
						local gap = base:VectorToObjectSpace(f.p - l.p) / s
						want2 = 1.7 * ease((3.7 - abs(gap.Z)) / 2) * ease((3 - abs(gap.X)) / 1.5)
					end
				end
				l.clear += (want2 - l.clear) * (1 - exp(-dt * 16))
				local out = base.RightVector * l.side * l.clear * s
				l.p += V3(out.X, 0, out.Z)
				if l.hip then -- и не дальше, чем достаёт
					local top = base * l.hip
					local d = l.p - top
					local far = sqrt(max(0.01, (0.955 * l.full) ^ 2 - (d.Y + l.a.Y) ^ 2))
					local flat = V3(d.X, 0, d.Z)
					if flat.Magnitude > far then
						flat = flat.Unit * far
						l.p = V3(top.X + flat.X, l.p.Y, top.Z + flat.Z)
					end
				end
				if l.u >= 1 then
					l.to = V3(l.p.X, l.to.Y, l.p.Z)
				end
			end
			l.yaw = l.fromYaw + near(l.toYaw - l.fromYaw) * e
			if not l.way then
				l.roll = l.roll0 * (1 - ease(l.u / 0.35)) + l.curl * (if look.upright and look.strut then Kit.hill(l.u, 0, 0.2, 0.28, 0.66) else Kit.hill(l.u, 0, 0.35, 0.45, 0.95)) -- на двух ногах стопа длинная: пятка поднята, пока нога сзади, а под телом проходит ровно
			end
			if l.u >= 1 then
				l.p, l.yaw, l.mode, l.roll, l.wait, l.soil, l.q = l.to, l.toYaw, "on", 0, 0, l.to.Y, 0
				l.fell = l.way ~= nil -- шагом встала: при разгоне её не переставлять
				l.heel0 = nil
				local w = if ways and l.way then ways[if l.front then "F" else "B"] else nil
				if w and l.way ~= w then -- встала: опора и следующий вынос уже по нынешней походке, иначе на бегу остаётся нога от шага
					l.heel0 = (l.way :: any).roll0 -- опускается с того угла, с каким коснулась
					l.way = w
				end
				local power = if going and pick then pick.hit else 0.25
				Kit.hit(b, power * 2.2 * s)
				if b.onFoot then
					b.onFoot(l.name, l.p, l.yaw, power)
				end
			end
		end
	end
	b.info.own = b.own
	local _ = chestAt
end

local TAILS = { "Tail", "Tail2", "Tail3", "Tail4", "Tail5" }
-- Уходит туда, где свободно и не в камеру: q.turn это сколько ещё повернуть. rate: не быстрее, радиан в секунду.
function Kit.veer(q: any, dt: number, rate: number, soft: number): number
	local w = clamp(q.turn * 5, -rate, rate) * ease(soft)
	q.turn -= w * dt
	return w
end

-- Ставит зверя: base это земля под ним в этом кадре. gone: насколько ушёл под снег.
function Kit.place(b: Body, base: CFrame)
	local nodes, look = b.rig.nodes, b.look
	local full = base * b.body
	local gimbal = if b.loose then base * b.loose else full -- level: поднятая лапа описана от отвеса, а не от лежащего корпуса
	local chest = base * b.chest
	local s, o = b.s, b.o :: { [string]: any }
	for _, l in b.legs do
		local up = if l.front then chest else full * CF(l.up)
		local hip0 = l.h - l.up
		local hip = up * hip0
		l.hip = base:PointToObjectSpace(hip)
		local ankle: Vector3, rot: CFrame
		local function lean(at: Vector3): number
			local goal = up:PointToObjectSpace(at) - hip0
			local glide = if l.front and not (l :: any).ball then clamp(goal.Z * 0.16, -0.3 * s, 0.3 * s) else 0
			local r1, r2 = reach(l, goal - V3(0, 0, glide))
			return -asin(clamp((up.Rotation * r1 * r2).LookVector.Y, -1, 1))
		end
		if l.mode == "free" then
			local off = (o[l.key] or Vector3.zero) :: Vector3
			local curl: number = o["c" .. l.key] or 0
			local to = gimbal * CF(l.a + V3(off.X * l.side, off.Y, off.Z) * s) * A(0, o["t" .. l.key] or 0, 0) * A(-curl, 0, 0) :: CFrame
			local wrist: Vector3? = o["s" .. l.key] -- кисть руки: наклон, разворот наружу, ладонь внутрь
			if wrist then
				to *= A(wrist.X, wrist.Y * l.side, -wrist.Z * l.side)
			end
			if l.blend > 0 then
				to = to:Lerp(gimbal * l.rel, ease(l.blend))
			end
			local _, face = base:ToEulerAnglesYXZ()
			ankle, rot = to.Position, to.Rotation
			if b.near and not o.dug then
				ankle = above(l, ankle, if l.b[3] then rot else A(0, face, 0) * A(-lean(ankle), 0, 0), base.Y - b.info.up)
			end
			l.p, l.yaw, l.roll = V3(ankle.X, base.Y, ankle.Z), face, clamp(curl, 0, 0.8)
		elseif l.way and l.mode == "step" then -- живой вынос: догнал тело, сложился под ним, раскрылся к земле
			local w = l.way
			local face = A(0, l.yaw, 0)
			local q: Vector3 = Kit.keys(w.swing, l.u) -- X поворот стопы, Y и Z щиколотка от бедра
			local down, _ = sole(l, l.to - l.left, l.toYaw, w.roll0)
			local near2 = ease((l.u - 0.6) / 0.4)
			local off = (o[l.key] or Vector3.zero) :: Vector3
			local at = (hip + face * V3(l.a.X - l.h.X + off.X * l.side * s, q.Y * s, q.Z * s)):Lerp(down + V3(0, (o.fall or 0) * s, 0), near2) -- fall: тело ещё летит вниз, и лапа идёт к снегу вместе с ним, а не тянется прямой
			local roll = q.X + (w.roll0 - q.X) * near2
			if not l.rise then -- начинает оттуда, где лапа сейчас
				l.rise, l.tilt0, l.q = l.ankle - at, l.roll - roll, l.u
			end
			local left = 1 - ease((l.u - l.q) / max(0.01, min(0.3, 1 - l.q)))
			local flat = max(0, -l.tilt0 - 0.5) -- лежала на снегу плашмя (походка сменилась посреди опоры): пятка поднимается дольше, а не рывком
			local left2 = if flat > 0 then 1 - ease((l.u - l.q) / max(0.01, min(0.3 + 0.35 * flat, 1 - l.q))) else left
			ankle, l.roll = at + (l.rise :: Vector3) * left, roll + l.tilt0 * left2
			rot = face * A(-l.roll, 0, 0)
			if not l.b[3] then
				l.roll = lean(ankle)
				rot = face * A(-l.roll, 0, 0)
			end
			ankle = above(l, ankle, rot, l.to.Y)
		elseif (l.way or not l.b[3] and look.stride) and l.mode == "on" then
			if l.b[3] then
				if l.fell and l.way then -- метила дальше, чем достаёт нога (крутой поворот): ставится туда, докуда дотянулась, а не тянется и не дёргается следом
					local d = (sole(l, l.p, l.yaw, l.way.roll0)) - hip
					local flat = V3(d.X, 0, d.Z)
					local far = flat.Magnitude - sqrt(max(0, (0.97 * l.full) ^ 2 - d.Y * d.Y))
					if far > 0 then
						l.p -= flat.Unit * far
					end
				end
				l.fell = false
				local rolled = l.roll
				l.roll = shove(l, l.way, hip, l.yaw, l.q)
				local fresh: number = max(0, (l.fresh or 0) - b.dt)
				l.fresh = fresh
				if (b.own.warm or 0) > 0 or fresh > 0 then -- только что приземлилась посреди опоры: пятка поднимается, а не перескакивает
					local quick = 9 * b.dt * (1 - 0.9 * fresh / 0.12)
					l.roll = rolled + clamp(l.roll - rolled, -quick, quick)
				else
					l.roll = max(l.roll, rolled - 8 * b.dt) -- пятка ложится на снег, а не падает за кадр
				end
				ankle, rot = sole(l, l.p, l.yaw, l.roll)
			else
				ankle, l.roll = stump(l, l.p, l.yaw, lean)
				rot = A(0, l.yaw, 0) * A(-l.roll, 0, 0)
			end
			ankle, rot = settle(l, l.p, hip, ankle, rot, b.dt)
			l.lost = (ankle - hip).Magnitude > l.full or look.level == true and l.q > 0.2 and b.info.speed < 0.6 * look.run and not l.front and hip.Y - ankle.Y < 0.16 * l.full -- level: корпус уже низко, дальше нога не тянется, а переступает
			l.rise = nil
		else
			local high = 0
			if l.mode == "step" then
				high = l.lift * sin(pi * l.u ^ 0.85) + l.high0 * (1 - ease(l.u))
			end
			local p, rolled = l.p + V3(0, high, 0), l.roll
			if look.strut and l.mode == "on" then -- толчок: пятка уходит вверх, лапа катится через пальцы
				l.roll = if b.gait ~= "" and b.state == b.gait then look.strut * ease((l.q - 0.45) / 0.55) else 0
			elseif l.mode == "on" then -- пятка после толчка опускается, а не падает
				l.roll = max(if look.stride then max(0, l.roll - b.dt * 7) else 0, o["r" .. l.key] or 0)
			end
			ankle, rot = sole(l, p, l.yaw, l.roll)
			local top = hip.Y - (look.fold or 0.36) * l.full
			if look.strut and look.upright and l.mode == "step" and ankle.Y > top then -- пятка не поднимается выше таза: стопа ложится, потом вся идёт ниже
				local a0, a1 = min(0, l.roll), l.roll
				for _ = 1, 6 do
					local mid = (a0 + a1) / 2
					if sole(l, p, l.yaw, mid).Y > (if look.fold then top + 0.35 * max(0, p.Y - base.Y) else top) then -- fold: пальцы висят, пока есть куда
						a1 = mid
					else
						a0 = mid
					end
				end
				ankle, rot = sole(l, p, l.yaw, a0)
				ankle = V3(ankle.X, min(ankle.Y, max(top, l.a.Y + base.Y)), ankle.Z)
			end
			-- Не достаёт: пятка поднимается, носок стоит.
			local most = l.full * (if look.strut and l.q > 0.3 and b.state == b.gait then 0.95 else 0.985) -- у самой прямой ноги колено щёлкает: последний запас добирает пятка
			if l.mode == "on" and (ankle - hip).Magnitude > most then
				local a0, a1 = l.roll, if look.upright then 0.75 elseif look.stride then 1.35 else 1.15
				if not look.strut then
					a1 = max(a0, min(a1, straight(l, l.yaw, hip)))
				end
				if look.strut and b.state == b.gait then -- пятка поднимается не быстрее мышцы: не успела, значит лапа уже отрывается
					a1 = max(a0, min(a1, rolled + (if look.upright then 16 else 9) * b.dt))
				end
				local top2 = a1
				for _ = 1, 7 do
					local mid = (a0 + a1) / 2
					if (sole(l, p, l.yaw, mid) - hip).Magnitude > most then
						a0 = mid
					else
						a1 = mid
					end
				end
				ankle, rot = sole(l, p, l.yaw, a1)
				l.roll, l.lost = a1, if look.strut then a1 > (if look.upright then 0.7 elseif look.stride then 1.3 else 1.1) or a1 >= top2 - 0.01 else (ankle - hip).Magnitude > l.full
			elseif l.mode == "on" then
				l.lost = false
			end
			ankle, rot = settle(l, p, hip, ankle, rot, b.dt)
			if look.strut and l.mode == "step" then -- длинные пальцы на повороте не чертят под снегом
				ankle = above(l, ankle, rot, min(l.p.Y, l.to.Y) + 0.55 * s * l.q * Kit.hill(l.u, 0.12, 0.34, 0.56, 0.84)) -- на бегу с запасом: стопа доворачивается не сразу
			end
		end
		local goal = up:PointToObjectSpace(ankle) - hip0
		local glide = if l.front and not (l :: any).ball then clamp(goal.Z * 0.16, -0.3 * s, 0.3 * s) else 0 -- лопатка едет за лапой
		goal -= V3(0, 0, glide)
		if l.lost and l.mode == "on" and goal.Magnitude > l.full then -- совсем не достаёт: лапа отрывается там, докуда дотянулась
			local got = up * (hip0 + V3(0, 0, glide) + goal.Unit * l.full * 0.999)
			l.p += got - ankle
			ankle = got
			l.tear = true
		end
		local level = if look.upright then A(-asin(clamp(base:VectorToObjectSpace(up.LookVector).Y, -1, 1)), 0, 0) else CFrame.identity -- корпус лежит, а ноги под ним стоят: углы бедра считаются от отвеса, иначе вынесенная вперёд нога оказалась бы выше бедра
		local palm: CFrame = (l :: any).palm or CFrame.identity
		local unpalm = palm:Inverse()
		local pole: Vector3? = nil
		if (l :: any).ball then -- локоть от земли: туда же, куда развёрнуто тело, но без его наклона
			local ahead = base:VectorToObjectSpace(full.LookVector)
			local aim = (l :: any).ball.pole + ((o["e" .. l.key] or Vector3.zero) :: Vector3) * V3(l.side, 1, 1)
			pole = up:VectorToObjectSpace(base:VectorToWorldSpace(A(0, atan2(-ahead.X, -ahead.Z), 0) * aim))
		end
		local function bend(to: Vector3): (any, any)
			if pole then
				return grasp(l, to, pole)
			end
			local r1, r2 = reach(l, level:Inverse() * to)
			return level * r1, r2
		end
		-- Сустав не быстрее мышцы: рывок, которого не было в шаге, растягивается на несколько кадров.
		local most = 25.5 * b.dt
		local function calm(was: CFrame, now: CFrame): any
			local _, turn = (was.Rotation:Inverse() * now):ToAxisAngle()
			return if abs(turn) > most then Kit.turn(was.Rotation, now, most / abs(turn)) else now
		end
		local w1, w2 = nodes[l.b[1]].rot :: CFrame, nodes[l.b[2]].rot :: CFrame
		local held = l.was and most > 0
		local function limb(to: Vector3): (any, any)
			local r1, r2 = bend(to)
			if held and (look.strut or look.stride) then -- не успевает: стопа проходит к цели столько, сколько может, по прямой, а не провисает под снег
				local function fast(a: CFrame, c: CFrame): boolean
					local _, t1 = (w1.Rotation:Inverse() * a.Rotation):ToAxisAngle()
					local _, t2 = (w2.Rotation:Inverse() * c.Rotation):ToAxisAngle()
					return max(abs(t1), abs(t2)) > most
				end
				if fast(r1, r2) then
					local old: Vector3 = (w1.Rotation :: any) * (l.v1 + (w2.Rotation :: any) * l.v2)
					local a0, a1 = 0, 1
					for _ = 1, 6 do
						local mid = (a0 + a1) / 2
						if fast(bend(old:Lerp(to, mid))) then
							a1 = mid
						else
							a0 = mid
						end
					end
					r1, r2 = bend(old:Lerp(to, a0))
				end
			end
			if held then
				r1, r2 = calm(w1, r1), calm(w2, r2)
			end
			return r1, r2
		end
		local r1, r2 = limb(goal)
		if held and l.way and l.b[3] and l.mode == "on" and l.q > 0.3 then -- колено не успевает распрямиться за телом: остаток добирает пятка, носок стоит
			local function miss(c1: any, c2: any, at: Vector3): number
				return (up * (hip0 + V3(0, 0, glide) + c1 * (l.v1 + c2 * l.v2)) - at).Magnitude
			end
			if miss(r1, r2, ankle) > 0.03 * s then
				local a0, a1 = l.roll, max(l.roll, min(straight(l, l.yaw, hip), l.roll + 0.4))
				for n = 1, 5 do
					local mid = if n == 1 then a1 else (a0 + a1) / 2
					local at, face = sole(l, l.p, l.yaw, mid)
					local c1, c2 = limb(up:PointToObjectSpace(at) - hip0 - V3(0, 0, glide))
					if miss(c1, c2, at) > 0.03 * s then
						if n == 1 then -- и пятка не спасает: лапа отрывается
							break
						end
						a0 = mid
					else
						a1, r1, r2, ankle, rot, l.roll = mid, c1, c2, at, face, mid
					end
				end
			end
		end
		if l.sole and look.stride and most > 0 then -- и сама стопа в мире поворачивается не рывком
			local _, turn = ((l.sole :: CFrame):Inverse() * rot.Rotation):ToAxisAngle()
			if abs(turn) > 1.1 * most then
				rot = (l.sole :: CFrame):Lerp(rot.Rotation, 1.1 * most / abs(turn)):Orthonormalize()
			end
		end
		local r3 = (up.Rotation * r1 * r2):Inverse() * rot * palm
		if held and l.b[3] then
			r3 = calm(nodes[l.b[3]].rot :: CFrame, r3)
		end
		if look.pin and held and l.b[3] and l.mode == "on" and l.lie > -0.01 then -- плюсна длинная, как у копытных: она не успела довернуться, и носок уехал бы. Носок стоит, за ней идёт щиколотка
			local root = hip0 + V3(0, 0, glide)
			local toe = l.p + A(0, l.yaw, 0) * V3(0, 0, -l.tip)
			local face: CFrame = (up.Rotation * (r1 :: any) * (r2 :: any) * (r3 :: any)).Rotation
			for n = 1, 8 do
				ankle = toe + face * V3(0, l.a.Y, l.tip)
				r1, r2 = limb(up:PointToObjectSpace(ankle) - root)
				r3 = calm(nodes[l.b[3]].rot :: CFrame, (up.Rotation * r1 * r2):Inverse() * (if n < 8 then rot else face))
				if n < 8 then
					face = face:Lerp((up.Rotation * (r1 :: any) * (r2 :: any) * (r3 :: any)).Rotation, 0.5):Orthonormalize()
				end
			end
		end
		if (look.strut or look.stride) and b.near and not o.dug and l.lie > -0.01 then -- стопа не успела довернуться, и пальцы ушли под снег: нога поджимается ровно на столько
			local root = hip0 + V3(0, 0, glide)
			local foot: Vector3 = up * (root + (r1 :: any) * (l.v1 + (r2 :: any) * l.v2))
			local face = up.Rotation * (r1 :: any) * (r2 :: any) * (r3 :: any).Rotation * unpalm
			local sunk = above(l, foot, face, base.Y - b.info.up).Y - foot.Y
			if sunk > 0.02 then
				r1, r2 = limb(up:PointToObjectSpace(foot + V3(0, sunk, 0)) - root)
				r3 = (up.Rotation * r1 * r2):Inverse() * face * palm
				if held and l.b[3] then
					r3 = calm(nodes[l.b[3]].rot :: CFrame, r3)
				end
			end
		end
		if (look.strut or look.firm or look.k < 0.9) and l.mode == "on" and l.was and (b.state == "air" or look.strut and l.q > 0.7 and b.info.speed > 4 * s) then -- тело ушло вверх быстрее, чем нога разгибается: лапа отрывается, а не тянется за снегом. Малыш (k < 0.9) взлетает той же силой, что и взрослый
			local foot: Vector3 = up * (hip0 + V3(0, 0, glide) + (r1 :: any) * (l.v1 + (r2 :: any) * l.v2))
			if b.state ~= "air" and (foot - ankle).Magnitude > 0.1 * s then -- конец опоры на бегу: следующий кадр уже шаг
				l.p += foot - ankle
				ankle, l.tear = foot, true
			elseif (foot - ankle).Magnitude > 0.1 * s then
				local now: CFrame = CF(foot) * (up.Rotation * (r1 :: any) * (r2 :: any) * r3.Rotation * unpalm)
				ankle, rot, l.mode, l.rel, l.blend = foot, now.Rotation, "free", gimbal:Inverse() * now, 1
			end
		end
		if l.mode == "on" and (l.q == 0 or not (look.strut and look.upright)) and l.was and b.state ~= "air" then
			local foot: Vector3 = up * (hip0 + V3(0, 0, glide) + (r1 :: any) * (l.v1 + (r2 :: any) * l.v2))
			local to = foot - ankle
			if look.pin and l.b[3] and l.lie > -0.01 then -- след там, где встал носок
				to = foot + (up.Rotation * (r1 :: any) * (r2 :: any) * (r3 :: any)).Rotation * V3(0, -l.a.Y, -l.tip) - l.p - A(0, l.yaw, 0) * V3(0, 0, -l.tip)
			end
			local off = to.Magnitude
			l.fell = l.fell and not look.pin -- уже стоит: следующий кадр её не подтягивает
			if off > 0.1 * s then -- суставы не довели до следа
				l.p += V3(to.X, 0, to.Z)
				ankle = foot
				if l.q > (if look.pin and off < 0.12 * b.s then 0.9 else 0.5) or l.lost then -- конец опоры: нога кончилась, носок отрывается сейчас, а не тянется к следу; следующий кадр уже шаг
					l.tear = true
				end
			end
		end
		nodes[l.b[1]].rot, nodes[l.b[2]].rot = CF(0, 0, glide) * r1, r2
		if l.b[3] then
			nodes[l.b[3]].rot = r3
		end
		l.ankle, l.was = ankle, CF(ankle) * rot
		l.sole = (up.Rotation * (r1 :: any) * (r2 :: any) * (r3 :: any)).Rotation * unpalm
	end
	if look.thick then -- хвост лежит на снегу, а не уходит в него: сустав, что ниже своей толщины, поднимает кость перед ним
		for i, name in TAILS do
			local at, child = b.index[name], b.index[TAILS[i + 1] or ""]
			if at and child then
				local bone = base * Kit.bone(b, name)
				local arm = nodes[child].home - nodes[at].home
				local low = base.Y + look.thick[i] * s - (bone * arm).Y
				if low > 0 then
					local long, tip = arm.Magnitude, bone:VectorToWorldSpace(arm).Y
					local a = asin(clamp((tip + low) / long, -1, 0.9)) - asin(clamp(tip / long, -1, 1))
					local axis = bone:VectorToObjectSpace(base.RightVector)
					nodes[at].rot *= CFrame.fromAxisAngle(axis, -a)
				end
			end
		end
	end
	for _, part in (if base.UpVector.Y < 0.7 then {} else look.lay or {}) :: any do -- на боку и в перевороте хвост не ложится; то же по крайним точкам меха: { кость, следующая, её толщина, -1 если тянется вперёд (хобот) }. Ушедшая в снег поднимается ровно до него и ложится
		local name: string, child: string?, way: number = part[1], part[2], part[4] or 1
		local low = b.rig.ground and b.rig.ground.low[name]
		if low then
			local bone = base * Kit.bone(b, name)
			local at, lift = bone.Y - base.Y, 0
			local function raise(to: Vector3, over: number)
				local far, out = sqrt(to.Y * to.Y + to.Z * to.Z), to.Z * way
				if at + to.Y < over then
					lift = max(lift, min(1, asin(clamp((over - at) / far, -1, 0.95)) - atan2(to.Y, out)) * clamp((if way < 0 then 0.9 else 0) + (if way < 0 then 1.2 else 2) * out / far, 0, 1))
				end
			end
			for _, q in low do
				raise(base:VectorToObjectSpace((bone.Rotation :: any) * V3(q[1], q[2], q[3])) * s, 0.12)
			end
			if child then
				raise(base:VectorToObjectSpace((bone.Rotation :: any) * (b.homes[child] - b.homes[name])), (part[3] :: any) * s)
			end
			local was: number = b.own["lift" .. name] or 0
			lift = clamp(lift, was - 14 * b.dt, was + 14 * b.dt) -- не дёргается, когда кость чиркнула по снегу
			b.own["lift" .. name] = lift
			if lift > 0 then
				nodes[b.index[name]].rot *= CFrame.fromAxisAngle(bone:VectorToObjectSpace(base.RightVector), -lift * way)
			end
		end
	end
	if look.plant then -- у кого вместо лап щупальца: держатся за снег там, где тело стоит в этом кадре
		(look.plant :: any)(b, full)
	end
	if b.own.morph then
		full = melt(b, full)
	end
	b.rig:place(full)
	if look.dress then -- что на звере надето: ставится по спине этого же кадра
		(look.dress :: any)(b, chest)
	end
end

-- Путь стоявшего рядом зверя к месту посадки, u от 0 до 1. Издалека сперва идёт лицом вперёд, у игрока доворачивает и подходит к нему боком.
-- Как доворачивать, выбирает один раз: в какую сторону, раньше или позже шага, с обходом или без, лишь бы не провести морду и бок сквозь игрока.
local NEAR = 10 -- ближе уже доворачивает
type Way = { p: Vector3, y: number, q: Vector3, turn: number, late: number, out: number, flank: Vector3, walk: number }
local function sidle(w: Way, q: Vector3, u: number): (Vector3, number)
	local go, turn = ease((u - 0.3 + 0.3 * w.late) / (0.7 - 0.15 * w.late)), ease((u - 0.3 * w.late) / 0.7)
	return w.p:Lerp(q, go) + w.flank * (w.out * sin(pi * go)), w.y + w.turn * turn
end
local function plan(one: any, p: Vector3, y0: number, q: Vector3, y1: number): Way
	local front = one.look.nose * one.body.s
	local b: Vector3 = one.spot.Position
	local a: Vector3 = (one.spot * CF(0, 0, 1.9)).Position -- откуда игрок шагнёт
	local flank = one.goal.RightVector * -one.side -- прочь от игрока
	local function gap(at: Vector3, yaw: number, u: number, rear: number): number -- от хребта до игрока
		local man = a:Lerp(b, ease((u - 0.45) / 0.55)) - at
		local z = man.X * sin(yaw) + man.Z * cos(yaw)
		return V3(man.X * cos(yaw) - man.Z * sin(yaw), 0, z - clamp(z, -front, rear)).Magnitude
	end
	local body, tail = front * 0.65, front * 1.3
	local wide = min(one.look.wide + 0.9, gap(p, y0, 0, body), gap(q, y1, 1, body)) -- 0.9: полплеча игрока; ближе, чем стоит сам, не требует
	local best: Way, least = nil :: any, 1e9
	for _, side in { 0, 1 } do
		local turn = near(y1 - y0)
		if side == 1 then
			turn -= TAU * (if turn > 0 then 1 else -1)
		end
		for late = 0, 1, 0.5 do
			for out = 0, 6, 1.5 do
				local w: Way = { p = p, y = y0, q = q, turn = turn, late = late, out = out, flank = flank, walk = 0 }
				local cost = 1.5 * abs(turn) + 0.5 * out + 0.2 * late
				for i = 1, 14 do
					local at, yaw = sidle(w, q, i / 14)
					cost += 5 * max(0, wide - gap(at, yaw, i / 14, body)) + max(0, wide - gap(at, yaw, i / 14, tail)) -- хвост мягкий, задеть им не так страшно
				end
				if cost < least then
					best, least = w, cost
				end
			end
		end
	end
	return best
end
function Kit.way(one: any, u: number): CFrame
	local p: Vector3, q: Vector3 = one.start.Position, one.goal.Position
	local gap = (q - p) * V3(1, 0, 1)
	local far = gap.Magnitude
	local _, y0 = one.start:ToEulerAnglesYXZ()
	local _, y1 = one.goal:ToEulerAnglesYXZ()
	local w: Way = one.way
	if not w then
		if far > NEAR then
			local flat = gap / far
			local d = y0 + near(atan2(-flat.X, -flat.Z) - y0)
			w = plan(one, q - flat * 0.7 * NEAR, d, q, y1)
			w.walk = 1 - 0.7 * NEAR / far * 0.8
			w.walk = clamp(w.walk, 0.4, 0.55)
		else
			w = plan(one, p, y0, q, y1)
		end
		one.way = w
	end
	if u < w.walk then
		local k = u / w.walk
		local e = ease(k) * 0.4 + 0.6 * k
		return CF(p:Lerp(w.p, e)) * A(0, y0 + (w.y - y0) * ease(k / clamp(abs(w.y - y0) * 0.35 / (w.walk * one.gap), 0.5, 1)), 0)
	end
	local v = (u - w.walk) / (1 - w.walk)
	local at, yaw = sidle(w, q, v)
	return CF(at) * A(0, yaw + near(y1 - w.y - w.turn) * ease(v), 0) -- игрок довернулся иначе, чем ждали: зверь подстраивается по пути, а не в последнем кадре
end

-- Седло и загривок относительно земли под зверем.
function Kit.seat(b: Body): CFrame
	if b.look.chair then -- место и поворот седла считает файл вида
		return (b.look.chair :: any)(b)
	end
	local p = b.look.seat * b.s
	if b.look.on then -- сидит на кости: на темени, а не на спине
		return Kit.bone(b, b.look.on) * CF(p - b.homes[b.look.on])
	end
	local one, two = b.body * CF(p), b.chest * CF(p - b.homes.Chest)
	return one:Lerp(two, 0.5) * A(b.look.rake or 0, 0, 0) -- rake: спина под седлом положе всего корпуса
end
-- Спина под седоком: точки pad из файла вида там, где они сейчас. hip: место корня седока, turn: его поворот, low: от корня до низа таза, half: полутаза вперёд и назад.
-- Возвращает, насколько поднять корень, чтобы таз лёг на шерсть и не вошёл в неё: на вираже и на дыбах спина под ним другая.
function Kit.touch(b: Body, hip: Vector3, turn: CFrame, low: number, half: number): number
	local best = -9
	local back = turn:Inverse()
	local on = b.look.on
	local bone = if on then Kit.bone(b, on) else nil
	for _, q in b.look.pad or {} do
		local p = V3(q[1], q[2], q[3]) * b.s
		local at = if bone then bone * (p - b.homes[on]) else (b.body * p):Lerp(b.chest * (p - b.homes.Chest), q[4])
		local d = back * (at - hip)
		best = max(best, d.Y + low - 3.5 * max(0, abs(d.Z) - half) - 3.5 * max(0, abs(d.X) - 0.45))
	end
	for _, q in b.look.thigh or {} do -- бедро на махе поднимает мех под самый таз
		for _, side in { -1, 1 } do
			local p = V3(q[2] * side, q[3], q[4]) * b.s
			local limb = q[1] .. (if side < 0 then "L" else "R")
			local name, under = limb .. "1", b.body * p
			if q[6] then -- мех колена: остаток веса у голени
				under = Kit.bone(b, limb .. "2") * (p - b.homes[limb .. "2"])
			end
			local at = under:Lerp(Kit.bone(b, name) * (p - b.homes[name]), q[5])
			local d = back * (at - hip)
			best = max(best, d.Y + low - 3.5 * max(0, abs(d.Z) - half) - 3.5 * max(0, abs(d.X) - 0.45))
		end
	end
	return if best > -9 then best - 0.05 else 0
end
-- Кость сейчас, относительно земли под зверем: за хобот, рог или крыло берётся и на них встаёт седок.
function Kit.bone(b: Body, name: string): CFrame
	local node = b.rig.nodes[b.index[name]]
	local up = if node.parent then b.rig.nodes[node.parent] else nil
	return (if up then Kit.bone(b, up.name) * CF(node.home - up.home) else b.body * CF(node.home)) * node.rot
end
function Kit.grip(b: Body, side: number): Vector3
	if b.look.rest then
		return (b.look.rest :: any)(b, side)
	end
	local list = b.look.grip
	local g = list[1]:Lerp(list[2] or list[1], b.own.short or 0) * b.s
	if b.look.hold then -- держится за парную кость: уши
		local name = b.look.hold .. (if side < 0 then "L1" else "R1")
		return Kit.bone(b, name) * (V3(g.X * side, g.Y, g.Z) - b.homes[name])
	end
	return if b.look.reins then b.neck * (V3(g.X * side, g.Y, g.Z) - (b.homes.Neck or b.homes.Head)) else b.chest * (V3(g.X * side, g.Y, g.Z) - b.homes.Chest)
end

return Kit
