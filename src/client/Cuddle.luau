--!strict
-- Игрок гладит питомца: общий ход сцены. Что делает каждый зверь, написано в Cuddles (своя сцена на вид), здесь только счёт.
-- Всё задано ключами во времени: таз зверя и игрока, спины, взгляды. Лапы, стопы и ладони живут по точкам: стоят на снегу или лежат на шерсти,
-- поэтому не скользят и не висят. Сцена это чистая функция времени: у всех игроков она одна и та же.
local Double = require(script.Parent.Double)
local Man = require(script.Parent.Man)
local Props = require(script.Parent.cuddles.Props)
local Puppet = require(script.Parent.Puppet)
local Rig = require(script.Parent.Rig)

local Cuddle = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, sin, cos, pi, max, min, abs, exp = math.clamp, math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.exp

-- Место: { секунда, система, x, y, z, hold = сколько стоит, lift = подъём дуги по пути сюда, n = нормаль, turn = ложится ли ладонь, yaw, pitch, snap }.
-- Система: "w" сцена (0 под зверем, он смотрит в -z), имя кости зверя (точка в мерках модели), "l" и "r" плечи игрока, "s" стойка зверя (x, z, yaw).
export type Key = { [any]: any }
export type Species = {
	soft: { [string]: { any } }, legs: { string }, toe: number, poles: { [string]: Vector3 }, rest: { [string]: Vector3 }?, -- rest: поза покоя костей, от неё идут ключи
	hull: { [string]: { Vector3 } }, spine: { string }, head: { Vector3 }?, paw: number, -- paw: толщина лапы в мерках модели, ниже неё поднятая лапа в снег не уходит; hull: точки, на которых тело лежит
	drag: { { any } }?, -- хвосты и уши { кость, конец }: сквозь снег не проходят, ложатся на него
}
export type Way = {
	id: string, long: number, of: Species, spot: Vector3, -- spot: где стоит игрок, когда начинается (x, z, поворот)
	body: { Key }, turn: { Key }, low: { Key }?, bones: { [string]: { Key } }, feet: { [string]: { Key } }, look: { Key }?, lookK: { Key }?, eyes: { Key }?,
	man: { at: { Key }, turn: { Key }, chest: { Key }, nod: { Key }, gaze: { Key }, L: { Key }, R: { Key }, seat: { Key }?, air: { { number } }? }, -- seat: 1 на коленях, -1 сидит на снегу; air: { с, по, подъём } летит, ног под собой не чует
	leave: { { any } }?, -- игрок ушёл посреди сцены: { с, по, куда перескочить, где зверь снова стоит сам }
	quick: { { number } }?, -- испуг и прыжок: здесь суставам можно быстрее
	come: number?, after: ((Scene, any, number) -> ())?, -- come: за сколько игрок встаёт на своё место; after: правка игрока, когда зверь уже поставлен
	fit: { { number } }?, show: { number }?, cam: { { any } }?, warp: { Key }?, live: ((Scene, any, number) -> ())?, cues: { { any } },
	idle: ((Scene, any, number) -> ())?, -- гость на месте, а зверь ещё поворачивается
	begin: ((Scene) -> ())?, also: ((Scene, number) -> ())?, room: { Vector3 }?, firm: boolean?, stiff: boolean?, far: boolean?, -- stiff: то же для ног гостя, и когда падает на колени; far: бежит далеко, с горки не начинать; firm: лапа у самого снега сгибается быстрее, иначе на посадке ныряет в него; вещи сцены: достать, вести после позы (гость мог уйти: c.man); room: где ещё должно быть пусто (x, радиус, z)
}
export type Scene = {
	way: Way, rig: Rig.Rig, doll: Puppet.Doll, man: Man.Man?, base: CFrame, t: number, real: number, dt: number, S: number, cue: number, done: boolean,
	from: { [string]: CFrame }?, at: CFrame?, home: { [string]: Vector3 }, mark: { [string]: any }, touch: { [string]: any }, first: CFrame?, off: Vector3, feet: { [string]: { Key } }, -- feet: шаги игрока, считает steps
	wait: boolean, left: number, idle: number, see: Vector3?, -- wait: зверя ещё ведёт двор; left: сколько ему осталось, idle: сколько гость уже ждёт, see: на что зверь смотрит
	soft: number, lead: number, stop: number?, guest: Vector3?, sink: number?, show: number?, lens: Vector3?, bent: { [string]: CFrame }, quick: boolean?, double: Double.Double?, props: { Props.Prop }, bits: any, own: { [string]: any }, -- own: память вещей. lead: сколько игрок ещё идёт к месту, stop: после ухода игрока сцена кончается здесь, guest: где его голова
}

function Cuddle.ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local ease = Cuddle.ease
function Cuddle.hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end

-- hold разворачивается во второй такой же ключ: между равными ключами точка стоит как вкопанная.
local function spread(keys: { Key }): { Key }
	local out = {}
	for _, k in keys do
		table.insert(out, k)
		if k.hold then
			local same = table.clone(k)
			same[1], same.hold, same.lift, same.snap, same.stay = k[1] + k.hold, nil, nil, nil, true
			table.insert(out, same)
		end
	end
	return out
end
-- Шаги игрока: ступни сами идут за тазом. Стопа стоит, пока таз не ушёл от неё, и ставится туда, где он окажется.
local HIP = 0.42 -- стопы стоят чуть шире бёдер
-- off: откуда игрок пришёл на самом деле, мимо места по сценарию: x, z и поворот. Лишнее сходит за COME секунд.
local COME = 1.5
local STRIDE = 0.85 -- дальше от таза стоящая стопа не тянется
local SIT = 1.5 -- на сколько стопы вперёд, когда сидит на снегу
-- На коленях: таз между «сел на пятки» и «выпрямился», колени на снегу впереди, голени лежат под бёдрами. Отсюда же, где стоят носки.
local LOW, HIGH, THIGH, SHIN = -1.0, -0.58, 1, 1.1
local function heels(y: number): number
	return SHIN - math.sqrt(THIGH ^ 2 - (1.58 + clamp(y, LOW, HIGH)) ^ 2 * 0.99)
end
-- Поправка, чтобы тела не проходили друг в друга: сдвиг игрока и локти (cuddles/Fit).
local function aside(way: Way, t: number): (Vector3, number, number)
	if not way.fit then
		return Vector3.zero, 0, 0
	end
	local x, y, z = Puppet.at(way.fit, t)
	local k = Puppet.find(way.fit, t)
	local a, b = way.fit[k], way.fit[k + 1] or way.fit[k]
	local u = if b[1] > a[1] then clamp((t - a[1]) / (b[1] - a[1]), 0, 1) else 0
	return V3(x, y, z), a[5] + (b[5] - a[5]) * u, a[6] + (b[6] - a[6]) * u
end
local function stray(way: Way, off: Vector3, t: number, lead: number): Vector3
	return off * (1 - Cuddle.ease((t + lead) / ((way.come or COME) + lead)))
end
local function steps(way: Way, off: Vector3, lead: number): { [string]: { Key } }
	local m = way.man
	local function home(t: number, s: number): (Vector3, number, number)
		local x, y, z = Puppet.at(m.at, t)
		local _, yaw = Puppet.at(m.turn, t)
		local more = stray(way, off, t, lead) + (aside(way, t))
		x, z, yaw = x + more.X, z + more.Z, yaw + more.Y
		local seat = if m.seat then (Puppet.at(m.seat, t - 0.07 * (s + 1))) else 0 -- левая нога раньше правой
		return V3(x, 0, z) + A(0, yaw, 0) * V3(s * (HIP + 0.08 * abs(seat)), 0, if seat > 0 then heels(y) * seat else SIT * seat), yaw, seat
	end
	local foot: { [number]: any } = {}
	for s = -1, 1, 2 do
		local at, yaw = home(-lead, s)
		foot[s] = { at = at, yaw = yaw, seat = 0, free = 0, keys = { { -lead, "f", at.X, at.Z, yaw } } }
	end
	local dt = 1 / 60
	for i = 1, math.ceil((way.long + lead) / dt) do
		local t = i * dt - lead
		for s = -1, 1, 2 do
			local f, other = foot[s], foot[-s]
			local air: any = nil
			for _, a in m.air or {} do
				air = if t >= a[1] and t < a[2] - 0.05 then a else air
			end
			-- Бежит быстро: стопа отстала на весь шаг, ждать вторую некогда, обе на миг в воздухе.
			local left = (home(t, s) - f.at).Magnitude > STRIDE
			if t < f.free or not air and not left and t < other.free - 0.06 then
				continue
			end
			local at, yaw, seat = home(t + 0.1, s)
			local late = (at - f.at).Magnitude + abs(yaw - f.yaw) * 0.8 + abs(seat - f.seat) -- на колени встают обе ноги
			local rival = (home(t + 0.1, -s) - other.at).Magnitude + abs(yaw - other.yaw) * 0.8 + abs(seat - other.seat)
			if air then
				local goal, turn, seat = home(air[2], s)
				table.insert(f.keys, { t, "f", f.at.X, f.at.Z, f.yaw, f.seat, stay = true })
				table.insert(f.keys, { air[2], "f", goal.X, goal.Z, turn, seat, lift = air[3] * (1 + 0.15 * s) })
				f.at, f.yaw, f.seat, f.free = goal, turn, seat, air[2]
			elseif late > 0.34 and (left or late >= rival or t < other.free) then
				local speed = (home(t + 0.25, s) - home(t, s)).Magnitude / 0.25
				local _, soon = home(t + 0.25, s)
				local time = clamp(0.42 - 0.025 * speed - 0.05 * abs(soon - yaw), 0.23, 0.4)
				local goal, turn, seat = home(min(way.long, t + time + min(0.4 * time, STRIDE / max(speed, 1))), s)
				table.insert(f.keys, { t, "f", f.at.X, f.at.Z, f.yaw, f.seat, stay = true })
				table.insert(f.keys, { t + time, "f", goal.X, goal.Z, turn, seat, step = true, lift = clamp(0.1 + 0.16 * (goal - f.at).Magnitude, 0.14, 0.36) })
				f.at, f.yaw, f.seat, f.free = goal, turn, seat, t + time
			end
		end
	end
	for s = -1, 1, 2 do
		table.insert(foot[s].keys, { way.long + 1, "f", foot[s].at.X, foot[s].at.Z, foot[s].yaw, foot[s].seat, stay = true })
	end
	return { L = foot[-1].keys, R = foot[1].keys }
end
-- Прыжок двуногого: лапы отталкиваются, поджимаются под телом и выходят к земле.
function Cuddle.hop(legs: { [string]: { Key } }, tuck: Vector3, from: number, to: number, a: Vector3, b: Vector3) -- a, b: стойка x, поворот, z
	for name, keys in legs do
		local s = if string.sub(name, -1) == "L" then -1 else 1
		local late = if s > 0 then 0.03 else 0
		table.insert(keys, { from + late, "s", a.X, a.Z, a.Y, stay = true })
		table.insert(keys, { from + (to - from) * 0.34 + late, "Body", tuck.X * s, tuck.Y, tuck.Z, pitch = -0.5 })
		table.insert(keys, { to + late, "s", b.X, b.Z, b.Y })
	end
end
local ready: { [Way]: boolean } = {}
local function prepare(way: Way)
	if ready[way] then
		return
	end
	ready[way] = true
	for name, keys in way.feet do
		way.feet[name] = spread(keys)
	end
	for _, name in { "L", "R", "gaze" } do
		(way.man :: any)[name] = spread((way.man :: any)[name])
	end
	if way.look then
		way.look = spread(way.look)
	end
	table.sort(way.cues, function(a: any, b: any): boolean
		return a[1] < b[1]
	end)
end

-- Та же сцена для зверя крупнее мерок: игрок стоит дальше ровно на столько, на сколько зверь вырос. К мелкому он тянется сам (human).
local grown: { [Way]: { [number]: Way } } = {}
function Cuddle.sized(way: Way, k: number): Way
	if k <= 1.01 then
		return way
	end
	prepare(way)
	local list = grown[way] or {}
	grown[way] = list
	local big = list[k]
	if not big then
		local function out(x: number, z: number): (number, number)
			local far = math.sqrt(x * x + z * z)
			local more = if far > 1.6 then 1 + (k - 1) * (far - 1.6) / far else 1
			return x * more, z * more
		end
		big = table.clone(way)
		big.man = table.clone(way.man)
		big.man.at = {}
		for i, key in way.man.at do
			local new = table.clone(key)
			new[2], new[4] = out(key[2], key[4])
			big.man.at[i] = new
		end
		local x, z = out(way.spot.X, way.spot.Y)
		big.spot = V3(x, z, way.spot.Z)
		ready[big], list[k] = true, big
	end
	big.fit = way.fit
	return big
end

-- Между ключами точка идёт одной кривой: у промежуточных не тормозит, у крайних встаёт. Все четыре точки берутся там, где они сейчас.
local function along(t: number, keys: { Key }, place: (Key) -> Vector3, early: number?): (Vector3, Key, Key, number) -- early: из воздуха лапа приходит на снег раньше срока, сустав успевает доехать
	local n = #keys
	if t <= keys[1][1] then
		return place(keys[1]), keys[1], keys[1], 0
	elseif t >= keys[n][1] then
		return place(keys[n]), keys[n], keys[n], 1
	end
	local i = Puppet.find(keys, t)
	local b, c = keys[i], keys[i + 1]
	local pb = place(b)
	if early and c[2] == "s" and b[2] ~= "s" and c[1] - b[1] > 3 * early then
		t = min(b[1] + (t - b[1]) * (c[1] - b[1]) / (c[1] - b[1] - early), c[1])
	end
	if c.stay then
		return pb, b, c, 1
	end
	local a, d = keys[i - 1], keys[i + 2]
	local pa, pc, pd = if a then place(a) else nil, place(c), if d then place(d) else nil
	local function one(k: number, p: Vector3?, key: Key?): any
		return key and p and { key[1], p.X, p.Y, p.Z, snap = key.snap }
	end
	local ka, kb, kc, kd = one(1, pa, a), one(2, pb, b), one(3, pc, c), one(4, pd, d)
	local u = (t - b[1]) / (c[1] - b[1])
	local at = V3(Puppet.curve(t, ka, kb, kc, kd, 2), Puppet.curve(t, ka, kb, kc, kd, 3), Puppet.curve(t, ka, kb, kc, kd, 4))
	if c.lift then
		at += V3(0, c.lift * sin(pi * (if c.snap then u ^ 1.4 else u)) ^ (if c.step then 2 else 1.4), 0)
	end
	return at, b, c, u
end
local function three(keys: { Key }?, t: number): Vector3
	return if keys then V3(Puppet.at(keys, t)) else Vector3.zero
end

-- Сцена берёт зверя. С какой позы начинает: первые мгновения перетекает из неё.
function Cuddle.take(c: Scene, wait: boolean?)
	c.wait = wait == true
	if c.rig.root and not wait then
		local from: { [string]: CFrame }, slow = {}, c.doll.slow :: any
		for _, node in c.rig.nodes :: any do
			from[node.name], slow[node.name] = node.rot, node.rot
		end
		c.from, c.first = from, c.base:ToObjectSpace(c.rig:node(c.doll.root))
	end
end

-- rig: живой питомец, base: где он стоит (смотрит в -z этой системы). double: дублёр игрока, nil: игрок далеко, видно только зверя.
-- from: где игрок стоял, в системе сцены. wait: зверь ещё поворачивается сам, гость пока занят своим (way.idle); возьмёт его Cuddle.take.
function Cuddle.new(way: Way, rig: Rig.Rig, base: CFrame, double: Double.Double?, from: CFrame?, wait: boolean?): Scene
	prepare(way)
	local off, lead = Vector3.zero, 0
	if from then
		local look = from.LookVector
		local at, turn = three(way.man.at, 0), three(way.man.turn, 0)
		off = V3(from.X - at.X, (math.atan2(-look.X, -look.Z) - turn.Y + pi) % (2 * pi) - pi, from.Z - at.Z)
		lead = max(0, (V3(off.X, 0, off.Z).Magnitude - 3) / 8) -- издалека сначала добегает
	end
	local doll = Puppet.new(rig, way.of.soft, way.of.legs)
	local home: { [string]: Vector3 }, slow: { [string]: CFrame } = {}, {}
	for _, node in rig.nodes :: any do
		slow[node.name] = if rig.root then node.rot else CFrame.identity
		home[node.name] = if node.parent then Vector3.zero else node.offset.Position
	end
	-- Место каждой кости в покое, в мерках модели: точки на шерсти заданы в них же.
	for _, node in rig.nodes :: any do
		if node.parent then
			home[node.name] = home[(rig.nodes :: any)[node.parent].name] + node.offset.Position
		end
	end
	doll.slow = slow
	for _, leg in way.of.legs do
		local low = home[leg .. "2"]
		home[leg .. "3"] = home[leg .. "3"] or V3(low.X, Puppet.SOLE * rig.scale, low.Z)
	end
	local c: Scene = { way = way, rig = rig, doll = doll, man = if double then Man.new(double) else nil, base = base, t = -lead, real = -lead, lead = lead, wait = false, left = 1, idle = 0, soft = 0, bent = {}, dt = 0, S = rig.scale, cue = 1, done = false, off = off, feet = steps(way, off, lead), home = home, mark = {}, touch = {}, double = double, props = {}, bits = nil, own = {} }
	Cuddle.take(c, wait)
	if way.begin then
		way.begin(c)
	end
	return c
end

-- Куда игроку подойти самому, пока зверь поворачивается: ближайшее к нему место на пути, которым сцена поведёт его к зверю. Точка и поворот в системе сцены.
function Cuddle.door(way: Way, me: Vector3): (Vector3, number)
	local a, b = three(way.man.at, 0) * V3(1, 0, 1), three(way.man.at, 0.5 * (way.come or COME)) * V3(1, 0, 1)
	local go = b - a
	return a + go * clamp((me - a):Dot(go) / max(0.01, go:Dot(go)), 0, 1), (three(way.man.turn, 0)).Y
end

-- Точка на звере: v в мерках модели.
function Cuddle.on(c: Scene, bone: string, v: Vector3): Vector3
	return (c.doll.at[bone] or c.base * CF(c.home[bone])) * (v * c.S - c.home[bone])
end
local function stance(c: Scene, k: Key): CFrame
	return CF(k[3], 0, k[4]) * A(0, k[5] or 0, 0)
end

local BLEND = 0.3
-- Зверь: тело, взгляд, лапы. v: каналы кадра.
local function beast(c: Scene, v: any, dt: number)
	local way, rig, d = c.way, c.rig, c.doll
	local t, S, base = c.t, c.S, c.base
	local of = way.of
	local function euler(r: Vector3): CFrame
		return CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
	end
	-- Тело: таз и цепь до головы. Лежащее тело само находит, какой точкой касается снега.
	local seat = c.home[d.root]
	local level = CFrame.identity
	local function chain(y: number)
		Puppet.start(d, base * CF(V3(v.body.X, y, v.body.Z) + seat) * level * euler(v.turn), dt)
		for _, name in of.spine do
			Puppet.put(d, name, euler(v.rot[name] or Vector3.zero))
		end
	end
	chain(v.body.Y)
	if v.low > 0 then
		-- Нижняя точка зада и нижняя точка груди: тело ложится на обе, а не висит на одной.
		local function lowest(): (Vector3, Vector3)
			local back, front = V3(0, 1e9, 0), V3(0, 1e9, 0)
			for name, list in of.hull do
				local at = base:ToObjectSpace(d.at[name])
				for _, p in list do
					local q = at * (p * S - c.home[name])
					if name == d.root then
						back = if q.Y < back.Y then q else back
					else
						front = if q.Y < front.Y then q else front
					end
				end
			end
			return back, front
		end
		for _ = 1, 3 do
			local back, front = lowest()
			local way1 = V3(front.X - back.X, 0, front.Z - back.Z)
			if way1.Magnitude > 0.5 * S then
				level = CFrame.fromAxisAngle(way1.Unit:Cross(Vector3.yAxis), -math.atan2(front.Y - back.Y, way1.Magnitude) * v.low) * level
				chain(v.body.Y)
			end
		end
		local back, front = lowest()
		chain(v.body.Y - (min(back.Y, front.Y) + 0.12) * v.low)
	end
	-- Стоящая лапа не достаёт до снега: тело опускается к ней, а не лапа висит.
	if v.low <= 0 then
		local need = 0
		for name, keys in way.feet do
			local h1, h2, h3 = c.home[name .. "1"], c.home[name .. "2"], c.home[name .. "3"]
			local _, b, e = along(t, keys, function(key: Key): Vector3
				return if key[2] == "s" then V3(key[3], 0, key[4]) else Vector3.yAxis
			end)
			if h1 and h2 and h3 and b[2] == "s" and e[2] == "s" and b[3] == e[3] and b[4] == e[4] then
				local up = d.at[(rig.nodes :: any)[(rig.nodes :: any)[rig.index[name .. "1"]].parent].name]
				local hip = base:PointToObjectSpace((up * (rig.nodes :: any)[rig.index[name .. "1"]].offset).Position)
				local to = stance(c, b) * V3(h3.X + (b.dx or 0), h3.Y, h3.Z + (b.dz or 0)) + (if typeof(v.feet[name]) == "Vector3" then v.feet[name] else Vector3.zero)
				local long, far = 0.99 * ((h1 - h2).Magnitude + (h2 - h3).Magnitude), V3(hip.X - to.X, 0, hip.Z - to.Z).Magnitude
				need = max(need, hip.Y - to.Y - math.sqrt(max(long * long - far * far, 0)))
			end
		end
		local was = c.sink or 0
		c.sink = clamp(min(need, 1.2), was - 5 * c.dt, was + 14 * c.dt)
		if (c.sink :: number) > 0.01 then
			chain(v.body.Y - (c.sink :: number))
		end
	end
	-- Взгляд: голова сама доворачивает к точке, шея берёт треть.
	local k = if way.lookK then (Puppet.at(way.lookK, t)) else 0
	if way.look and k > 0.001 then
		local goal = along(t, way.look, function(key: Key): Vector3
			return Cuddle.where(c, key)
		end)
		for pass, name in { "Neck", "Head" } do
			local i = rig.index[name]
			if i then
				local node = (rig.nodes :: any)[i]
				local up = d.at[(rig.nodes :: any)[node.parent].name]
				local at = d.at[name]
				local head = d.at.Head
				local now, want = head.LookVector, (goal - head.Position).Unit
				local axis = now:Cross(want)
				local angle = math.atan2(axis.Magnitude, now:Dot(want))
				if axis.Magnitude > 1e-4 then
					local turn = CFrame.fromAxisAngle(axis.Unit, min(angle, if pass == 1 then 0.6 else 1.1) * k * (if pass == 1 then 0.4 else 1))
					local rot = up.Rotation:Inverse() * (turn * at.Rotation)
					Puppet.put(d, name, rot)
					if name == "Neck" then
						Puppet.put(d, "Head", euler(v.rot.Head or Vector3.zero))
					end
				end
			end
		end
	end
	-- Остальное, чему заданы ключи: челюсть, уши, хвосты, крылья. Родители раньше детей: так они лежат в модели.
	local function put(node: any)
		if not d.at[node.name] then
			put((rig.nodes :: any)[node.parent])
			Puppet.put(d, node.name, euler(v.rot[node.name] or Vector3.zero))
		end
	end
	for _, node in rig.nodes :: any do
		if v.rot[node.name] then
			put(node)
		end
	end

	local function raise(bone: string, tip: Vector3, gap: number)
		local at = d.at[bone]
		local high = base:PointToObjectSpace(at.Position + tip).Y - gap
		if high < 0 then
			local flat = V3(tip.X, 0, tip.Z)
			local axis = if flat.Magnitude > 0.05 then flat.Unit:Cross(Vector3.yAxis) else at.RightVector
			local level = tip.Y - high
			local angle = math.asin(clamp(level / tip.Magnitude, -1, 1)) - math.asin(clamp(tip.Y / tip.Magnitude, -1, 1))
			local up = d.at[(rig.nodes :: any)[(rig.nodes :: any)[rig.index[bone]].parent].name]
			Puppet.put(d, bone, up.Rotation:Inverse() * CFrame.fromAxisAngle(axis, angle) * at.Rotation)
			for _, node in rig.nodes :: any do -- кости дальше по хвосту стоят уже от новой
				local mine = node.parent and (rig.nodes :: any)[node.parent].name == bone
				if mine and d.rot[node.name] then
					Puppet.put(d, node.name, d.rot[node.name])
				end
			end
		end
	end
	-- Голова лежит на снегу, а не в нём: шею поднимает самая низкая точка головы.
	if of.head and (v.low > 0 or c.mark.rise) then
		local free = d.rot.Neck or CFrame.identity
		for _ = 1, if v.low > 0 then 4 else 0 do -- подняли одну точку, ниже может оказаться другая
			local deep, tip = 1e9, Vector3.zero
			for _, p in of.head do
				local q = Cuddle.on(c, "Head", p)
				if q.Y < deep then
					deep, tip = q.Y, q
				end
			end
			raise("Neck", tip - d.at.Neck.Position, -0.1)
		end
		-- Опорой стала другая точка головы: шея переходит к ней плавно.
		local rise = free:Inverse() * (d.rot.Neck or CFrame.identity)
		local last: CFrame = c.mark.rise or rise
		rise = last:Lerp(rise, 1 - exp(-c.dt * 14))
		c.mark.rise = if v.low > 0 or rise.LookVector.Z > -0.9999 then rise else nil
		Puppet.put(d, "Neck", free * rise)
		if d.rot.Head then
			Puppet.put(d, "Head", d.rot.Head)
		end
	end
	for _, x in of.drag or {} do
		local bone = d.at[x[1]]
		if bone then -- кость, которую сцена не трогала, ещё без места
			raise(x[1], bone:VectorToWorldSpace(x[2] * S), x[3] or 0.3)
		end
	end

	-- Лапы.
	for name, keys in way.feet do
		local l = d.limbs[name]
		if not l then
			continue
		end
		local three3 = name .. "3"
		local ankle = c.home[three3]
		local function spot(key: Key): Vector3
			if key[2] == "s" then
				return base * (stance(c, key) * V3(ankle.X + (key.dx or 0), ankle.Y, ankle.Z + (key.dz or 0)))
			end
			return Cuddle.where(c, key)
		end
		local function facing(key: Key): CFrame
			if key[2] == "s" then
				return base.Rotation * A(0, key[5] or 0, 0) * A(key.pitch or 0, 0, 0)
			elseif key[2] == "w" then
				return base.Rotation * CFrame.fromEulerAnglesYXZ(key.pitch or 0, key.yaw or 0, key.roll or 0)
			end
			local man = c.man -- сидит на игроке
			local on = d.at[key[2]] or (if man then (if key[2] == "h" then man.head else man.chest) else base)
			return on.Rotation * CFrame.fromEulerAnglesYXZ(key.pitch or 0, key.yaw or 0, key.roll or 0)
		end
		local at, b, e, u = along(t, keys, spot, 0.07)
		local face = if b == e or e.stay then facing(b) else facing(b):Lerp(facing(e), ease(u))
		local more = v.feet[name]
		if more then
			at += (if more.frame then d.at[more.frame].Rotation else base.Rotation) * (more.move or Vector3.zero)
			face *= more.turn or CFrame.identity
		end
		-- Лапа не уходит в снег ни пяткой, ни вытянутым носком.
		local nose = 0
		for _, x in { -0.5, 0.5 } do
			nose = min(nose, (face * V3(x * S, -ankle.Y, -of.toe * S)).Y, (face * V3(x * S, -ankle.Y, 0.45 * S)).Y)
		end
		at = V3(at.X, max(at.Y, base.Y + of.paw * S * (1 + 0.7 * v.low), base.Y - nose), at.Z)
		local onFoot = b[2] == "s" and (b == e or e.stay)
		c.touch[name] = onFoot and not (more and more.move and more.move.Y > 0.02)
		local flat = b[2] == "s" and e[2] == "s"
		if way.firm then
			c.mark[name] = e[2] == "s" and b[2] ~= "s" or at.Y - base.Y - ankle.Y < 0.9
		end
		l.post = clamp((l.post or (if flat then 1 else 0)) + (if flat then 1 else -1) * c.dt * 7, 0, 1)
		-- Стоящая лапа не тянется дальше своей длины: отрывает пятку и катится на пальцы.
		if onFoot then
			local from = (d.at[l.up] * l.joint).Position
			local toe = V3(0, -ankle.Y, -of.toe * S)
			local pivot = at + face * toe
			local full = (l.l1 + l.l2) * 0.985
			if (at - from).Magnitude > full then
				local function far(tip: number): number
					return (pivot - (face * A(-tip, 0, 0)) * toe - from).Magnitude
				end
				-- Насколько приподнять пятку. Высокой пясти это не помогает: тогда нога просто остаётся прямой.
				local least, most = 0, 0.84
				for i = 1, 14 do
					if far(0.06 * i) <= full then
						most = 0.06 * i
						break
					end
				end
				if far(most) > full then
					most = 0
				end
				for _ = 1, 8 do
					local mid = (least + most) / 2
					if far(mid) > full then
						least = mid
					else
						most = mid
					end
				end
				face *= A(-most, 0, 0)
				at = pivot - face * toe
				local over = (at - from).Magnitude - full
				if over > 0.02 then -- и пальцами не достаёт: переступает, а не скользит
					local flat = (from - at) * V3(1, 0, 1)
					at += flat.Unit * min(1.4 * over, flat.Magnitude) + V3(0, min(0.4 * S, 1.6 * over), 0)
					c.touch[name] = c.touch[name] and over < 0.05
				end
			end
		end
		Puppet.reach(d, name, face.Rotation + at, (if onFoot or b[2] == "s" and e[2] == "s" then base.Rotation * A(0, v.turn.Y, 0) else d.at[l.up].Rotation):VectorToWorldSpace(of.poles[name]), 0)
	end
	-- Начало: перетекает из той позы, в которой его застали.
	if c.from and c.soft < BLEND then
		local w = 1 - ease(c.soft / BLEND)
		for _, node in rig.nodes :: any do
			local from = c.from[node.name]
			if from and node.parent then
				local now = d.rot[node.name] or CFrame.identity
				d.rot[node.name] = now:Lerp(from, w)
				local _, far = (now:Inverse() * from):ToAxisAngle()
				if w * abs(far) > 0.04 then -- лапа ещё опускается из прежней позы
					local leg = string.gsub(node.name, "%d$", "")
					c.touch[leg] = c.touch[leg] and false
				end
			end
		end
		d.at[d.root] = d.at[d.root]:Lerp(base * (c.first :: CFrame), w)
	end
	-- Лапа не щёлкает: быстрее предела сустав не гнётся, в прыжке предел выше.
	local quick = false
	for _, q in way.quick or {} do
		quick = quick or t > q[1] and t < q[2]
	end
	c.quick = quick
	d.fast = if way.firm then d.fast or {} else nil
	if dt > 0 then
		local cap = (if quick then 16 else 12) * dt
		for name in way.feet do
			local cap = if c.touch[name] then 60 * dt elseif c.mark[name] then 26 * dt else cap -- стоит: держит точку
			for i = 1, 3 do
				local bone = name .. i
				local was, now = c.bent[bone], d.rot[bone]
				if was and now then
					local _, angle = (was:Inverse() * now):ToAxisAngle()
					if abs(angle) > cap then
						d.rot[bone] = was:Lerp(now, cap / abs(angle))
					end
				end
				c.bent[bone] = d.rot[bone]
				if d.fast then
					d.fast[bone] = c.mark[name]
				end
			end
		end
	end
	Puppet.finish(d, dt)
end
function Cuddle.step(c: Scene, dt: number)
	local way, rig, d = c.way, c.rig, c.doll
	if c.wait then
		c.idle += dt
		c.left = max(0, c.left - dt)
	else
		c.real += dt
		c.soft += dt
	end
	c.t = if way.warp and c.real > 0 then (Puppet.at(way.warp, c.real)) else c.real
	c.dt = dt
	local t, S, base = c.t, c.S, c.base
	local of = way.of

	-- Каналы кадра. live правит их поверх ключей: дрожь, взмахи, отбивание лапой.
	local v: any = { body = three(way.body, t), turn = three(way.turn, t), low = if way.low then (Puppet.at(way.low, t)) else 0, rot = {}, feet = {}, hands = {}, man = {} }
	for name, keys in way.bones do
		v.rot[name] = three(keys, t)
	end
	d.floor = base.Y + 0.25 + 1.3 * v.low
	local rest = of.rest
	if rest then
		for name, r in rest do
			v.rot[name] = (v.rot[name] or Vector3.zero) + r
		end
	end
	local function add(name: string, x: number, y: number, z: number)
		v.rot[name] = (v.rot[name] or Vector3.zero) + V3(x, y, z)
	end
	v.add = add
	-- Живое тело: дыхание и мелкий сдвиг веса, у каждой кости свой ритм.
	local calm = sin(t * 2.3)
	add("Chest", 0.014 * calm, 0.012 * sin(t * 1.31 + 1), 0.01 * sin(t * 1.7))
	add("Neck", -0.012 * sin(t * 2.3 - 0.5), 0.02 * sin(t * 0.93 + 2), 0)
	add("Head", 0.02 * sin(t * 2.9 + 1.1), 0.024 * sin(t * 1.13), 0.02 * sin(t * 1.47 + 0.4))
	local m: any = way.man
	v.man = { at = three(m.at, t), turn = three(m.turn, t), chest = three(m.chest, t), nod = three(m.nod, t) }
	if way.live then
		way.live(c, v, t)
	end
	if c.wait and way.idle then
		way.idle(c, v, c.idle)
	end
	-- Под конец оба вполоборота к зрителю: видны оба лица.
	local show = way.show or { way.long - 1.7, way.long + 1 }
	local open = Cuddle.hill(t, show[1], show[1] + 0.35, show[2], show[2] + 0.3)
	c.show = open
	if open > 0 and c.man then
		local lens = (Cuddle.camera(c)).Position
		c.lens = lens
		local turn = base.Rotation * CFrame.fromEulerAnglesYXZ(v.turn.X, v.turn.Y, v.turn.Z)
		local side = turn:VectorToObjectSpace(lens - (base * v.body))
		local yaw = math.atan2(-side.X, -side.Z) - v.rot.Head.Y - (if v.rot.Neck then v.rot.Neck.Y else 0)
		yaw = clamp(yaw, -0.36, 0.36) * clamp(2.8 - math.abs(yaw), 0, 1) * open -- на кружении не дёргается
		add("Head", 0, 0.7 * yaw, 0)
		add("Neck", 0, 0.3 * yaw, 0)
		local he = CFrame.fromEulerAnglesYXZ(0, v.man.turn.Y, 0):VectorToObjectSpace(base:PointToObjectSpace(lens) - v.man.at)
		local twist = math.atan2(-he.X, -he.Z)
		v.man.chest += V3(0, clamp(0.5 * twist, -0.32, 0.32) * clamp(2.8 - math.abs(twist), 0, 1) * open, 0)
	end
	local come = stray(way, c.off, t, c.lead)
	v.man.at += V3(come.X, 0, come.Z)
	v.man.turn += V3(0, come.Y, 0)

	if c.wait then
		for _, node in rig.nodes :: any do -- зверя ведёт двор: сцена только знает, где он
			d.at[node.name] = rig:node(node.name)
		end
	else
		beast(c, v, dt)
	end

	-- Веки.
	local shut = (if way.eyes then (Puppet.at(way.eyes, t)) else 0) > 0.5 or (t * 0.37 + 0.2) % 1 < 0.035
	if shut ~= c.mark.shut then
		c.mark.shut = shut
		for _, p in rig.model:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "GlowEye" then
				p.Transparency = if shut then 1 else 0
			end
		end
	end

	if c.man then
		if way.after then
			way.after(c, v, t)
		end
		Cuddle.human(c, c.man, v, t)
	end
	while way.cues[c.cue] and t >= way.cues[c.cue][1] do
		local cue = way.cues[c.cue]
		c.cue += 1
		if t - cue[1] < 0.5 then
			cue[2](c)
		end
	end
	if c.wait then -- зверь смотрит на то, что в руке
		local hand = Props.palm(c, "Right")
		c.see = if hand then hand.Position else c.see
	end
	if way.also then
		way.also(c, t)
	end
	if c.bits then
		Props.snow(c, t)
	end
	c.done = t >= (c.stop or way.long)
end

-- Где сейчас точка ключа.
function Cuddle.where(c: Scene, k: Key): Vector3
	local frame = k[2]
	if frame == "w" then
		return c.base * V3(k[3], k[4], k[5])
	elseif frame == "l" or frame == "r" then
		local man = c.man
		if not man then
			return c.guest or c.base * V3(0, 4, -8)
		end
		local side = if frame == "l" then "L" else "R"
		return Man.shoulder(man, side) + man.chest:VectorToWorldSpace(V3(k[3] * (if frame == "l" then -1 else 1), k[4], k[5]))
	elseif frame == "h" then -- голова игрока
		return if c.man then c.man.head * V3(k[3], k[4], k[5]) else c.guest or c.base * V3(0, 4.5, -8)
	end
	local at = Cuddle.on(c, frame, V3(k[3], k[4], k[5]))
	local n: Vector3? = k.n
	return if n and k.up then at + c.doll.at[frame]:VectorToWorldSpace(n.Unit) * (k.up :: number) else at
end

-- Игрок ушёл: дублёра дальше ведёт не сцена, а зверь доигрывает своё без него. Лежащий сначала встаёт.
function Cuddle.leave(c: Scene)
	local t, way = c.t, c.way
	if c.stop then
		return
	end
	c.man, c.stop = nil, t
	for _, e in way.leave or {} do
		if t >= e[1] and t < e[2] then
			c.stop = e[4]
			if e[3] then
				local from: { [string]: CFrame } = {}
				for _, node in c.rig.nodes :: any do
					from[node.name] = c.doll.rot[node.name] or CFrame.identity
				end
				c.from, c.first, c.soft = from, c.base:ToObjectSpace(c.doll.at[c.doll.root]), 0
				local to = e[3] :: number
				if way.warp then
					for i, k in way.warp do
						local n = way.warp[i + 1]
						if n and k[2] <= to and to <= n[2] then
							c.real = k[1] + (n[1] - k[1]) * (to - k[2]) / (n[2] - k[2])
						end
					end
				else
					c.real = to
				end
				while way.cues[c.cue] and way.cues[c.cue][1] < to do
					c.cue += 1
				end
			end
		end
	end
end

-- Где зверь остался стоять: отсюда он живёт дальше.
function Cuddle.last(c: Scene): CFrame
	local at, turn = three(c.way.body, c.t), three(c.way.turn, c.t)
	-- Сцена вертит зверя вокруг таза, а живёт он от середины под собой.
	local seat = c.home[c.doll.root] * V3(1, 0, 1)
	return c.base * CF(V3(at.X, 0, at.Z) + seat) * A(0, turn.Y, 0) * CF(-seat)
end

-- Камера игрока: { секунда, откуда x y z, куда x y z, угол }. Едет одной кривой, без стыков.
function Cuddle.camera(c: Scene): (CFrame, number)
	local keys = c.way.cam :: any
	local a, b, f = {}, {}, {}
	for i, k in keys do
		a[i], b[i], f[i] = { k[1], k[2], k[3], k[4] }, { k[1], k[5], k[6], k[7] }, { k[1], k[8] }
	end
	local from, to = V3(Puppet.at(a, c.t)), V3(Puppet.at(b, c.t))
	return c.base * CFrame.lookAt(from, to), (Puppet.at(f, c.t))
end

function Cuddle.human(c: Scene, man: Man.Man, v: any, t: number)
	local base, way = c.base, c.way.man :: any
	local a, r = v.man.at, v.man.turn
	-- На бегу таз ниже, шаг длиннее.
	local knee, sat, low = 0, 0, 0
	for _, side in { "L", "R" } do
		local _, b, e, u = along(t, c.feet[side], function(): Vector3
			return Vector3.zero
		end)
		local down = (b[6] or 0) + ((e[6] or 0) - (b[6] or 0)) * ease(u)
		knee += 0.5 * max(0, down)
		sat += 0.5 * max(0, -down)
	end
	if not v.hang then
		local go = (three(way.at, t + 0.05) - three(way.at, t - 0.05) + stray(c.way, c.off, t + 0.05, c.lead) - stray(c.way, c.off, t - 0.05, c.lead)) * V3(10, 0, 10)
		low = 0.16 * ease((go.Magnitude - 3) / 9) * (1 - ease(abs(a.Y) / 0.4))
	end
	local fit, elbowL, elbowR = aside(c.way, t)
	a = V3(a.X, a.Y + (clamp(a.Y, LOW, HIGH) - a.Y) * knee - low, a.Z) + fit
	if c.way.firm and knee + sat < 0.01 or c.way.stiff and sat < 0.01 then -- короткая голень ложится раньше: ниже присесть нельзя, стопа поехала бы
		local l, root = man.limbs.LF, man.root
		local hip = (if root then root.base * root.own * l.a.at else l.a.at).Y + man.stand
		a = V3(a.X, max(a.Y, 0.3 * l.l2 + math.sqrt(max(0, l.l1 ^ 2 - 0.91 * l.l2 ^ 2)) - l.edge.Y - hip - 1.6 * knee), a.Z)
	end
	local pelvis = base * CF(a.X, man.stand - 0.09 + a.Y, a.Z) * CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
	-- Стопы. Шагающая нога идёт дугой, руки качаются против ног.
	local feet: any, swing = {}, {}
	for _, side in { "L", "R" } do
		local keys = c.feet[side]
		local function spot(k: Key): Vector3
			return base * V3(k[3], 0, k[4])
		end
		local at, b, e, u = along(t, keys, spot)
		local yaw = (b[5] or 0) + ((e[5] or 0) - (b[5] or 0)) * ease(u)
		local _, turn = base:ToEulerAnglesYXZ()
		local moving = b ~= e and not e.stay
		local seat = (b[6] or 0) + ((e[6] or 0) - (b[6] or 0)) * ease(u)
		c.touch[side .. "F"] = not moving
		local hang: Vector3? = v.hang and v.hang[side] -- висит на звере: стопа идёт за тазом, v.hang.k: насколько оторвался
		if hang then
			at = at:Lerp(pelvis * hang, v.hang.k)
			c.touch[side .. "F"] = c.touch[side .. "F"] and v.hang.k < 0.02
		end
		if not hang then -- тело оторвалось выше, чем достают ноги: стопы летят с ним
			local l = man.limbs[side .. "F"]
			local hip = (if man.root then pelvis * man.root.base * man.root.own else pelvis) * l.a.at
			local k = max(ease(((hip - at - V3(0, 0.3, 0)).Magnitude - (l.l1 + l.l2) - 0.3) / 0.3), ease((a.Y - 0.1) / 0.16) * (1 - knee)) -- или подпрыгнуло
			if k > 0 then
				at = at:Lerp(pelvis * V3(if side == "L" then -HIP else HIP, 0.15 - man.stand, 0.2), k)
				c.touch[side .. "F"] = false
			end
		end
		local more = v.feet[side .. "F"]
		if more and more.Y > 0.02 then
			c.touch[side .. "F"] = false
		end
		feet[side] = { at = if more then at + more else at, yaw = turn + yaw, roll = if moving then (0.34 * sin(pi * min(1, u / 0.7)) ^ 2 - 0.16 * sin(pi * clamp((u - 0.6) / 0.4, 0, 1)) ^ 2) * (e.soft or 1) else 0, seat = seat, stay = not moving }
		swing[side] = -pelvis:PointToObjectSpace(at).Z
	end
	-- Грудь нужна раньше рук: их точки считаются от плеч.
	local chest = CFrame.fromEulerAnglesYXZ(v.man.chest.X + 0.012 * sin(t * 2.1), v.man.chest.Y, v.man.chest.Z)
	local waist = man.waist
	local function torso()
		local low = if man.root then pelvis * man.root.base * man.root.own else pelvis
		man.chest = if waist then low * CF(waist.at) * chest * waist.base.Rotation * waist.own else pelvis
	end
	torso()
	-- Рука не достаёт до шерсти: к ней подаётся всё тело. Отпускает плавно, иначе после касания тело отскакивало бы.
	local high, was, lean = 0, 0, Vector3.zero
	local left: Vector3 = c.mark.lean or Vector3.zero
	left *= exp(-c.dt * 7 * min(1, 0.8 / max(left.Magnitude, 0.01))) -- не быстрее 5.6 в секунду
	-- Тело трогается к касанию заранее, за 0.35 с: иначе весь наклон приходился на последний кадр.
	local aim: { [string]: { any } } = {}
	for _, side in { "L", "R" } do
		for _, k in way[side] do
			if k[1] >= t and k.n then
				aim[side] = { k, 1 - (1 - ease(1 - (k[1] - t) / 0.35)) ^ 0.25 } -- корень: за четыре прохода набирается ровно вес
				break
			end
		end
	end
	for _ = 1, 4 do
		local push, many = Vector3.zero, 0
		for _, side in { "L", "R" } do
			local l = man.limbs[side .. "H"]
			local at, b, e = along(t, way[side], function(k: Key): Vector3
				return Cuddle.where(c, k)
			end)
			local w = if b.n and e.n and not e.lift then 1 else 0 -- рука в воздухе: тело за ней не тянется
			if w == 0 and aim[side] and aim[side][2] > 0 then
				at, w = Cuddle.where(c, aim[side][1]), aim[side][2]
			end
			local to = at - Man.shoulder(man, side)
			local over = to.Magnitude - (l.l1 + l.l2 + 0.12)
			if over > 0 and w > 0 then
				push += to.Unit * min(over, 1) * w
				many += w
			end
		end
		if push.Magnitude < 0.01 then
			break
		end
		push /= max(1, many)
		high = min(high + max(push.Y, 0) * 0.5, 0.14) -- вверх только на носках
		local move = V3(push.X, high - was + min(push.Y, 0) * 0.5, push.Z)
		if knee > 0 then -- колени на снегу: тянется спиной, а не съезжает тазом
			local far = (lean + move) * V3(1, 0, 1)
			move -= far * (1 - min(1, 0.3 / max(far.Magnitude, 0.01))) * knee
		end
		lean += move
		pelvis += move
		was = high
		torso()
	end
	-- Шерсть отдёрнулась: тело не прыгает за ней, дотягивается рука.
	local last: Vector3 = c.mark.lean or Vector3.zero
	local step = (if lean.Magnitude < left.Magnitude then left else lean) - last
	step *= min(1, 10 * c.dt / max(step.Magnitude, 0.001))
	local goal = last + V3(step.X, min(step.Y, 3 * c.dt), step.Z) -- на носки встаёт мягко, иначе рвёт стопу
	if goal ~= lean then
		pelvis += goal - lean
		lean = goal
		torso()
	end
	-- Тело ушло дальше шага, само или за руками: стопа не волочится, а перебирает следом.
	if knee + sat < 0.1 and not v.hang then
		for side, foot in feet do
			local l = man.limbs[side .. "F"]
			local way = (if man.root then pelvis * man.root.base * man.root.own else pelvis) * l.a.at - foot.at - V3(0, 0.3, 0)
			local over = way.Magnitude - (l.l1 + l.l2) * 0.995
			if over > 0 then
				local flat = way * V3(1, 0, 1)
				foot.at += flat.Unit * min(1.4 * over, flat.Magnitude) + V3(0, min(0.3, 1.6 * over), 0)
				c.touch[side .. "F"] = c.touch[side .. "F"] and over < 0.03
			end
		end
	end
	c.mark.lean, c.mark.fit = lean, { fit.X, fit.Y, fit.Z, elbowL, elbowR }
	local hands: any = {}
	for _, side in { "L", "R" } do
		local at, b, e, u = along(t, way[side], function(k: Key): Vector3
			return Cuddle.where(c, k)
		end)
		local w = if b == e then 1 else ease(u)
		c.touch[side .. "H"] = b.n and e.n and b[2] == e[2] and b[2] ~= "l" and b[2] ~= "r" and b[2]
		local function normal(k: Key): Vector3?
			local n: Vector3?, own = k.n, c.doll.at[k[2]]
			return n and (if own then own elseif k[2] == "w" then base else man.chest):VectorToWorldSpace(n)
		end
		local n0, n1 = normal(b), normal(e)
		local n: Vector3? = if n0 and n1 then n0:Lerp(n1, w) else n1 or n0
		local turn = (if b.n then 1 - w else 0) + (if e.n then w else 0)
		-- Свободная рука качается против своей ноги.
		local free: number = (if b[2] == "l" or b[2] == "r" then 1 - w else 0) + (if e[2] == "l" or e[2] == "r" then w else 0)
		local gone: number = swing[if side == "L" then "R" else "L"] - swing[side]
		at += pelvis:VectorToWorldSpace(V3(0, 0.12 * abs(gone), -clamp(gone, -1.6, 1.6) * 0.42) * free)
		local more = v.hands[side]
		hands[side] = { at = if more then at + more else at, n = n, turn = turn, pole = e.pole or b.pole, swing = if side == "L" then elbowL else elbowR }
	end
	local gaze = if way.gaze[1] then along(t, way.gaze, function(k: Key): Vector3
		return Cuddle.where(c, k)
	end) else nil
	gaze = v.gaze or gaze
	local lens, open = c.lens, c.show or 0
	if gaze and lens and open > 0 then
		local eye = man.chest * V3(0, 1.8, 0)
		local to, see = (gaze - eye).Unit, (lens - eye).Unit
		gaze = eye + to:Lerp(see, 0.6 * open * clamp(1.6 + 2 * to:Dot(see), 0, 1)) * 6
	end
	Man.pose(man, { pelvis = pelvis, chest = chest, gaze = gaze, nod = v.man.nod.X, tilt = v.man.nod.Z, hands = hands, feet = feet, quick = c.quick, stiff = c.way.stiff, behind = true }, c.dt)
end

return Cuddle
