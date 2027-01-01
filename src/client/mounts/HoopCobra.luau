--!strict
-- Кобра-колесо. В покое лежит витком, шея наклонена вперёд, раскрытый капюшон держит седока, как кресло. Поехали: распрямляется пружиной, подбрасывает его и смыкается под ним в колесо, пасть держит погремушку, лепестки капюшона внутри стоят спицами.
-- На колесе седок перебирает ногами назад, руки в стороны. Прыжок с места: виток растягивается пружиной, кончик хвоста стоит на снегу. Трюк: заклинатель змей.
-- Ног у неё нет, поэтому Kit отдаёт только позу числами, а все кости считает finish: два вида тела, виток и колесо, и переход между ними.
-- Числа в мерках модели (assets/models/hoop_cobra.json).
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local Tween = game:GetService("TweenService")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, rad = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.rad
local hill, keys, ease = Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Hoop: any = {
	height = 13, run = 31, nose = 12.6, zoom = 25, close = 0.76, bounce = 15, turn = 0.95, room = 17, bye = true, print = 0, settle = 0.2, off = 11.2,
	hinge = Vector3.zero, on = "Neck2",
	seat = V3(0, 16.4, 0.5), grip = { V3(3, 16, 0) }, wide = 2.5, hang = V3(1.6, -1, 0),
	pad = { { 0, 14.6, 1.05, 1 }, { 0, 15.2, 1.05, 1 }, { 0, 16, 0.45, 1 }, { 0, 17, 0.4, 1 }, { 0.6, 14.5, 0.5, 1 }, { -0.6, 14.5, 0.5, 1 }, { 0.6, 15.5, 0.5, 1 }, { -0.6, 15.5, 0.5, 1 }, { 0.6, 16.7, 0.35, 1 }, { -0.6, 16.7, 0.35, 1 } },
	legs = {}, soft = {},
	gaits = { { name = "roll", gait = { from = 3.2, rate = function(v) return 0.05 * v end, duty = 0.5, high = {}, curl = {}, off = {}, hit = 0 } } },
	poses = {},
}
local P = Hoop.poses

---------------------------------------------------------------------------
-- Тело: виток и колесо
---------------------------------------------------------------------------
local SPINE, NECK = {}, { "Chest", "Neck", "Neck2", "Neck3", "Head" }
for i = 1, 10 do
	SPINE[i] = "Spine" .. i
end
local TIP, SNOUT = V3(-6, 14.5, 16.6), V3(0, 18.4, -10.4) -- концы погремушки и морды
-- Лепестки: куда смотрит в покое (правый), углом спицы в колесе, доля от переднего к заднему.
local PETAL: { { name: string, side: number, rest: Vector3, spoke: Vector3, k: number } } = {}
for _, q in {
	{ "HoodA", 0.467, 0.877, -0.118, 38, 0 }, { "HoodB", 0.809, 0.573, -0.13, 19, 0.25 }, { "HoodC", 0.972, 0.147, -0.182, 0, 0.5 }, { "HoodD", 0.917, -0.304, -0.258, -19, 0.75 }, { "HoodE", 0.649, -0.67, -0.36, -38, 1 },
	{ "VeilA", 0.396, 0.918, -0.014, 46, 0 }, { "VeilB", 0.727, 0.685, -0.039, 27, 0.25 }, { "VeilC", 0.937, 0.339, -0.087, 8, 0.5 }, { "VeilD", 0.985, -0.08, -0.152, -11, 0.75 }, { "VeilE", 0.837, -0.495, -0.233, -30, 1 },
} :: { { any } } do
	for _, side in { -1, 1 } do
		local al = rad(q[5])
		table.insert(PETAL, { name = q[1] .. (if side < 0 then "L" else "R"), side = side, rest = V3(q[2] * side, q[3], q[4]).Unit, spoke = V3(0.1 * side, sin(al), cos(al)).Unit, k = q[6] })
	end
end
-- От середины колеса до края, по десять градусов от Neck2 вперёд, чуть сглажено: по нему стоит на снегу и бегут стопы.
local RIM = { 11.6, 11.3, 11.3, 11.2, 11.1, 11.2, 11.5, 11.8, 12.0, 12.2, 12.2, 11.9, 11.8, 11.8, 11.9, 12.0, 12.1, 12.1, 12.1, 12.1, 12.1, 12.2, 12.2, 12.3, 12.3, 12.4, 12.4, 12.4, 12.4, 12.4, 12.3, 12.4, 12.4, 12.4, 12.2, 11.9 }
local PARK = rad(-55) -- каким боком колесо стоит, когда складывается и раскладывается: отсюда путь костей самый короткий
local ROUND, OUT = 9.6, 12.1 -- по какому кругу стоят суставы и по какому катится
local function rim(a: number): number
	local x = (a / TAU % 1) * 36
	local i = math.floor(x)
	return RIM[i % 36 + 1] + (RIM[(i + 1) % 36 + 1] - RIM[i % 36 + 1]) * (x - i)
end

local function frame(d: Vector3, up: Vector3): CFrame -- вбок, спина, вдоль тела
	d = d.Unit
	local s = up:Cross(d).Unit
	return CFrame.fromMatrix(Vector3.zero, s, d:Cross(s), d)
end
type Snake = { back: { [string]: CFrame }, axis: { [string]: Vector3 }, long: { [string]: number }, dir: { [string]: Vector3 }, nor: { [string]: Vector3 }, body: Vector3, spokes: { CFrame }, ph: number, spin: number, w: number, goal: number, roll: number, seen: number, flick: number, ring: number, sq: number, fall: number, hit: number, calm: number }
local function build(b: any): Snake
	local H = b.homes
	local s = b.s
	local function to(n: string): Vector3 -- куда тянется кость в покое
		local i = tonumber(string.match(n, "^Spine(%d+)$"))
		if i then
			return (if i == 10 then TIP * s else H[SPINE[i + 1]]) - H[n]
		elseif n == "Body" then
			return H.Spine1 - H.Chest
		elseif n == "Head" then
			return SNOUT * s - H.Head
		end
		return H[NECK[(table.find(NECK, n) :: number) + 1]] - H[n]
	end
	local e: Snake = { back = {}, axis = {}, long = {}, dir = {}, nor = {}, body = Vector3.zero, spokes = {}, ph = PARK, spin = 0, w = 0, goal = 0, roll = 0, seen = 0, flick = 0, ring = 0, sq = 0, fall = 0, hit = 1, calm = 0 }
	for _, n in { "Body", unpack(NECK) } do
		local up = if n == "Body" or n == "Neck3" then V3(0, 1, 1) elseif n == "Head" then V3(0, 1, 0) else V3(0, 0, 1)
		local f = frame(to(n), up)
		e.back[n], e.axis[n], e.long[n] = f:Inverse(), f.UpVector, to(n).Magnitude
	end
	for i, n in SPINE do
		local f = frame(to(n), if i == 10 then V3(0, 0, 1) else V3(0, 1, 0))
		e.back[n], e.axis[n], e.long[n] = f:Inverse(), f.UpVector, to(n).Magnitude
	end
	e.long.Rise, e.long.Fall = (H.Chest - H.Body).Magnitude, (H.Spine1 - H.Body).Magnitude
	-- Колесо: суставы на окружности, живот наружу, голова впереди вершины.
	local R = ROUND * s
	local a: { [string]: number } = { Neck2 = 0 }
	local function chord(l: number): number
		return 2 * math.asin(min(1, l / 2 / R))
	end
	a.Neck3 = chord(e.long.Neck2)
	a.Head = a.Neck3 + chord(e.long.Neck3)
	a.Neck = -chord(e.long.Neck)
	a.Chest = a.Neck - chord(e.long.Chest)
	a.Body = a.Chest - chord(e.long.Rise)
	a.Spine1 = a.Body - chord(e.long.Fall)
	for i = 1, 9 do
		a[SPINE[i + 1]] = a[SPINE[i]] - chord(e.long[SPINE[i]])
	end
	local function pos(t: number): Vector3
		return V3(0, R * cos(t), -R * sin(t))
	end
	local function put(n: string, d: Vector3, t: number)
		e.dir[n], e.nor[n] = d.Unit, -V3(0, cos(t), -sin(t))
	end
	for i = 1, 9 do
		local x, y = a[SPINE[i]], a[SPINE[i + 1]]
		put(SPINE[i], pos(y) - pos(x), (x + y) / 2)
	end
	put("Body", pos(a.Spine1) - pos(a.Chest), a.Body)
	for i = 1, 4 do
		local x, y = a[NECK[i]], a[NECK[i + 1]]
		put(NECK[i], pos(y) - pos(x), (x + y) / 2)
	end
	local h = a.Head + 0.22
	put("Head", V3(0, -sin(h), -cos(h)), h)
	local q = a.Spine10 - 0.1
	local tang = V3(0, -sin(q), -cos(q))
	e.dir.Spine10, e.nor.Spine10 = (-tang * 0.45 - V3(0, cos(q), -sin(q))).Unit, tang
	e.body = pos(a.Body)
	for i, p in PETAL do
		e.spokes[i] = frame(p.spoke, V3(p.side, 0, 0)) * frame(p.rest, V3(0, 0, 1)):Inverse()
	end
	return e
end

-- Виток. n1…n6: наклон вперёд от отвеса (градусы): тело, грудь, шея, капюшон, верх шеи, морда. yaw: шея поворачивает вокруг отвеса, sway: качается вбок, hy: голова смотрит вбок.
-- lift: на сколько тело поднято, виток под ним растянут пружиной; by: тело ниже или выше без пружины; rho: радиус витка; a0: виток отстал при повороте; rat: погремушка дрожит.
local DEFAULT: { [string]: number } = { n1 = -8, n2 = 5, n3 = 30, n4 = 82, n5 = 22, n6 = 95, yaw = 0, sway = 0, hy = 0, lift = 0, by = 0, bz = 5.4, rho = 5.4, a0 = 0, rat = 0, cup = 7, cb = 31, cf = -22, rip = 0, sun = 0, jaw = 0.05, wheel = 0, roll = 0 }
local function coil(e: Snake, o: any, s: number): ({ [string]: CFrame }, Vector3)
	local w: { [string]: CFrame } = {}
	local function way(a: number): (Vector3, Vector3)
		return V3(0, cos(a), -sin(a)), V3(0, sin(a), cos(a))
	end
	local d1 = way(rad(o.n1))
	local turn = A(0, o.yaw, 0)
	for i, n in NECK do
		local d, up = way(rad(o["n" .. (i + 1)]))
		w[n] = turn * frame(d, up) * e.back[n]
	end
	-- Хвост ложится кругом перед телом и под ним.
	local total = e.long.Fall
	for i = 1, 9 do
		total += e.long[SPINE[i]]
	end
	local down = clamp(o.lift * s / total, 0, 0.6)
	local flat = math.sqrt(1 - down * down)
	local th, r = o.a0, o.rho * s
	local first: Vector3 = Vector3.zero
	for i = 0, 9 do
		local l = if i == 0 then e.long.Fall else e.long[SPINE[i]]
		local d = l * flat / r
		local h = th + d / 2
		local v = V3(-cos(h) * flat, -down, -sin(h) * flat)
		if i == 0 then
			first = v * l
		else
			w[SPINE[i]] = frame(v, V3(0, 1, 0)) * e.back[SPINE[i]]
		end
		th += d
		r += 0.03 * l
	end
	local h = th + 0.2
	local hv = V3(-cos(h), 0, -sin(h))
	local shake = 0.3 * o.rat
	w.Spine10 = frame(hv * 0.35 + V3(0, 0.9, 0) + V3(sin(h), 0, cos(h)) * (0.5 + shake), -hv * 0.9 + V3(0, 0.3, 0)) * e.back.Spine10
	w.Body = frame(first - turn * d1 * e.long.Rise, turn * V3(0, 1, 0.6)) * e.back.Body
	return w, V3(0, (3.2 + o.by + o.lift) * s, o.bz * s)
end
local function wheel(e: Snake, s: number): ({ [string]: CFrame }, Vector3)
	local w: { [string]: CFrame } = {}
	local turn = A(-e.ph, 0, 0)
	local k = 1 + e.sq -- сплющено: больше единицы вытянуто вверх
	local tall, long = V3(1, k, 1 / k), V3(1, 1 / k, k)
	for n, d in e.dir do
		w[n] = frame((turn * d) * tall, (turn * e.nor[n]) * long) * e.back[n]
	end
	return w, (turn * e.body) * tall + V3(0, rim(pi - e.ph) * s * k, 0)
end

local function euler(c: CFrame): Vector3
	local x, y, z = c:ToEulerAnglesXYZ()
	return V3(x, y, z)
end
local track: any, shine: any, sunburst: any = nil, nil, nil
local function rel(list: { [string]: CFrame }, up: string, n: string): CFrame
	return list[up]:Inverse() * list[n]
end
function Hoop.finish(o: any, b: any, dt: number)
	local e: Snake = b.snake or build(b)
	local s, H, own = b.s, b.homes, b.own
	for k, v in DEFAULT do -- поза могла чего-то не назвать
		o[k] = o[k] or v
	end
	local want = own.fresh or own.hold or o.wheel > 0.5
	e.calm = if want then 0 else e.calm + dt
	-- Катилась и встала: раскрывается не сразу, иначе от дрожащей ручки мигала бы между витком и колесом.
	e.goal = if want or e.goal == 1 and not own.perch and b.state == "idle" and e.calm < 0.35 then 1 else 0
	if not b.snake then
		b.snake, e.w = e, if b.own.morph then 0 else e.goal -- из двора: лежала змейкой, сворачивается на ходу
	end
	own.rolling = e.goal
	own.peek = (own.peek or 0) + ((own.peeks or 0) - (own.peek or 0)) * (1 - exp(-dt * 9)) -- чесание оборвалось: голова отворачивается, а не щёлкает
	local was = e.w
	-- Передумала на полпути: меняет ход плавно, иначе седока дёргало. Прощается: сворачивается спокойнее, шея не щёлкает.
	local pace = if e.goal > 0 then 1 / (if own.nod then 0.8 else 0.5) else -1 / (if own.perch == 1 then 0.8 else 0.56)
	local rate: number = if e.w <= 0 or e.w >= 1 then pace else own.rate or pace
	own.rate = rate + clamp(pace - rate, -28 * dt, 28 * dt)
	e.w = clamp(e.w + own.rate * dt, 0, 1)
	if was == 0 and e.w > 0 then
		e.ph, e.spin = PARK, 0
	end
	own.w = e.w
	own.whole = if e.w < 1 then 0 else (own.whole or 1) + dt -- сколько уже целое колесо
	local W = ease(e.w)
	local step = b.info.dir * dt / (OUT * s)
	if own.left and own.fresh then -- подкатывает: останавливается нужным боком
		step = Kit.near(PARK - own.left / (OUT * s) - e.ph)
		step = clamp(step, -9 * dt, 9 * dt)
	elseif e.goal == 0 then
		-- Докатывается пружиной с той скорости, с какой катилась: с места не рвёт.
		local off, damp = -Kit.near(PARK - e.ph), exp(-dt * 14)
		local push = e.spin + 14 * off
		step, e.spin = (off + push * dt) * damp - off, (e.spin - 14 * push * dt) * damp
	else
		step *= ease(e.w * 2)
	end
	if e.goal ~= 0 then
		e.spin = step / max(dt, 1e-3)
	end
	e.ph = (e.ph + step) % TAU
	e.sq += ((o.sq or 0) - e.sq) * (1 - exp(-dt * 25))
	track(b, e, dt)

	-- Сел с прыжка: виток дожимается, как пружина, а не встаёт.
	if (b.info.up or 0) > 0.05 then
		e.fall, e.hit = clamp(-(b.info.vy or 0), 0, 12.5), 0
	elseif e.hit < 1 then
		e.hit += dt
		o.by -= e.fall / s * e.hit * exp(-e.hit / 0.1)
	end

	local coiled: { [string]: CFrame }, p1, round: { [string]: CFrame }, p2 = {}, Vector3.zero, {}, Vector3.zero
	if W < 1 then
		coiled, p1 = coil(e, o, s)
	end
	if W > 0 then
		round, p2 = wheel(e, s)
	end
	local at = p1:Lerp(p2, W)
	local rot: { [string]: CFrame } = {}
	local spot: { [string]: Vector3 } = { Body = at }
	rot.Body = if W <= 0 then coiled.Body elseif W >= 1 then round.Body else coiled.Body:Lerp(round.Body, W)
	o.Body = euler(rot.Body)
	local function bone(n: string, up: string, more: CFrame?)
		local own_: CFrame
		if W <= 0 then
			own_ = rel(coiled, up, n)
		elseif W >= 1 then
			own_ = rel(round, up, n)
		else
			own_ = rel(coiled, up, n):Lerp(rel(round, up, n), W)
		end
		if more then
			own_ *= more
		end
		rot[n] = rot[up] * own_
		spot[n] = spot[up] + rot[up] * (H[n] - H[up])
		o[n] = euler(own_)
	end
	local calm = 1 - W
	-- Прыжок застал её с повёрнутой головой: шея возвращается, а не щёлкает.
	local seen: number = own.seen or o.hy
	own.seen = seen + clamp(o.hy - seen, -7 * dt, 7 * dt)
	o.hy = own.seen
	local function side(n: string, a: number): CFrame? -- изгиб вбок вокруг спины этой кости
		a *= calm
		return if abs(a) > 1e-3 then CFrame.fromAxisAngle(e.axis[n], a) else nil
	end
	bone("Chest", "Body", side("Chest", 0.35 * o.sway))
	bone("Neck", "Chest", side("Neck", 0.4 * o.sway))
	bone("Neck2", "Neck", side("Neck2", 0.1 * o.sway))
	bone("Neck3", "Neck2", side("Neck3", -0.55 * o.sway + 0.42 * o.hy))
	bone("Head", "Neck3", side("Head", -0.5 * o.sway + 0.58 * o.hy))
	for i, n in SPINE do
		bone(n, if i == 1 then "Body" else SPINE[i - 1])
	end
	if W > 0 and W < 1 then -- пока одно тело становится другим, ни один сустав не уходит под снег
		local low = 9
		for n, p in spot do
			low = min(low, p.Y - (if n == "Spine10" or n == "Head" then 1.2 else 2.4) * s)
		end
		at += V3(0, max(0, -low - (b.info.up or 0)) * ease(min(e.w, 1 - e.w) / 0.14), 0) -- в прыжке виток растянут до земли под ней
	end
	-- Лепестки: чашей под седоком или спицами.
	local flap = o.rip
	for i, q in PETAL do
		local r: CFrame? = nil
		if W < 1 then
			local lift = rad(o.cup + o.cb * q.k + o.cf * (1 - q.k)) + flap * sin(b.t * 5.2 - 2.4 * q.k + (if q.side < 0 then 0.5 else 0)) + 0.035 * sin(b.t * 1.7 - 3 * q.k)
			if W > 0 then -- на переходе капюшон сложен зонтиком под шею: раскрытым он проходил сквозь седока
				lift -= 0.8 * sin(pi * W)
			end
			r = CFrame.fromAxisAngle(V3(q.rest.Y, -q.rest.X, 0).Unit, lift)
		end
		o[q.name] = euler(if r and W > 0 then r:Lerp(e.spokes[i], W) else r or e.spokes[i])
	end
	o.Dawn = V3(rad(75) * W + 0.5 * o.sun * calm, 0, 0)
	if own.halo and b.state ~= "trick" then
		own.halo = (own.halo + Kit.near(-own.halo) * (1 - exp(-dt * 6))) % TAU
	end
	o.Halo = V3(0, pi / 2 * W, (own.halo or 0) * calm)
	o.jaw = o.jaw * calm + 0.16 * W
	e.flick = if e.flick <= 0 then 1.6 + 2.2 * math.random() else e.flick - dt
	o.Tongue = V3(0.35 * sin(b.t * 34) * hill(e.flick, 0, 0.08, 0.35, 0.45) * calm + 1.2 * W, 0, 0) -- в колесе поджат: на каждом обороте он уходил под снег

	-- Наклон в поворот вокруг места, где стоит. Своё покачивание Kit здесь лишнее.
	local info = b.info
	local fast = clamp(info.speed / Hoop.run, 0, 1)
	local lean = clamp(info.speed * b.spin[2] * 0.0042, -0.3, 0.3) * W + o.roll * calm
	e.roll += (lean - e.roll) * (1 - exp(-dt * 12))
	o.roll = e.roll - clamp(b.spin[3] * 0.085 * fast, -0.24, 0.24)
	o.bend = -clamp(b.spin[3] * (0.05 + 0.03 * fast), -0.22, 0.22)
	o.yaw = 0
	local move = A(0, 0, e.roll) * at - H.Body
	-- Поворот Kit идёт вокруг начала, а кость Body стоит на своём месте: разница уходит в сдвиг.
	move += H.Body - A(0, 0, e.roll) * H.Body
	o.x, o.y, o.z = move.X / s, move.Y / s, move.Z / s
	shine(b, o, dt)
end

-- Капюшон-кресло: место и поворот. Во время перехода в колесо капюшон уходит из-под седока, поэтому там берётся место, где кресло будет.
local CHAIR = CF(0, 16.25, 1.2) * A(0.1, 0, 0)
function Hoop.chair(b: any): CFrame
	local s, w = b.s, b.own.w or 0
	local still = CF(CHAIR.Position * s) * CHAIR.Rotation
	if w >= 0.35 or not b.snake then
		return still
	end
	local bone = Kit.bone(b, "Neck2")
	local f, up = bone:VectorToWorldSpace(-b.snake.back.Neck2:Inverse().LookVector), bone:VectorToWorldSpace(b.snake.axis.Neck2)
	local go = V3(f.X, 0.4 * f.Y, f.Z).Unit
	local right = go:Cross(up).Unit
	local now = CFrame.fromMatrix(bone * (Hoop.seat * s - b.homes.Neck2), right, right:Cross(go))
	return if w > 0 then now:Lerp(still, ease(w / 0.35)) else now
end
-- Подлокотник: лепесток сбоку от седока.
local ARM = V3(0.917, -0.304, -0.258).Unit
function Hoop.rest(b: any, side: number): Vector3
	local short = b.own.short or 0
	local name = if side < 0 then "HoodDL" else "HoodDR"
	return Kit.bone(b, name) * (V3(ARM.X * side, ARM.Y, ARM.Z) * (4.6 - 1.1 * short) * b.s + V3(0, 0, 0.35 * b.s))
end
function Hoop.tall(one: any): number
	local s, w = one.body.s, ease(one.body.own.w or 0)
	return (16.4 + 9 * w) * s
end

---------------------------------------------------------------------------
-- Позы: числа витка
---------------------------------------------------------------------------
local function throne(o: Kit.Pose)
	for k, v in DEFAULT do
		o[k] = v
	end
end
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	throne(o)
	local t = i.t
	local breath = sin(t * 1.5)
	local bored = sin(t * 0.43) + 0.6 * sin(t * 1.07 + 2)
	o.sway = 0.13 * sin(t * 0.8)
	o.n1 += 2.5 * sin(t * 0.8 + 1)
	o.n3 += 3 * breath
	o.n4 -= 2 * breath
	o.n5 += 6 * sin(t * 0.61) - 5
	o.n6 += 7 * sin(t * 0.77 + 1) - 4 * breath
	o.hy = 0.5 * bored + (i.own.peek or 0) * 2.2 + (i.own.glance or 0)
	o.cup += 3 * breath
	o.rip = 0.025
	o.rat = sin(t * 46) * hill(t % 5.3, 0, 0.15, 0.9, 1.3)
	o.a0 = clamp(-i.turn * 0.16, -0.7, 0.7)
	o.yaw = clamp(i.turn * 0.05, -0.25, 0.25)
	o.roll = clamp(i.turn * 0.03, -0.1, 0.1)
end
function P.roll(o: Kit.Pose, _: number, _: Kit.Info)
	throne(o)
	o.wheel = 1
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	if i.own.rolling == 1 then
		P.roll(o, p, i)
		return
	end
	P.idle(o, p, i)
	o.by, o.cup, o.n3, o.n6 = -0.4, 24, 42, 98
end
-- Прыжок. Колесом: вытягивается на толчке, сжимается наверху. С места: виток растягивается, хвост стоит на снегу, пока достаёт.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	throne(o)
	local u = i.own.leap or 0.5
	if i.own.rolling ~= 0 or i.own.fresh then
		o.wheel = 1
		local sq: number = keys({ { 0, 0.02 }, { 0.12, 0.17 }, { 0.42, -0.06 }, { 0.7, -0.03 }, { 1, 0 } }, u)
		o.sq = sq * (if sq > 0 then 0.3 + 0.7 * ease((i.own.whole or 1) / 0.45) else 1) -- прыгнула, едва свернувшись: тянется меньше, иначе седока подбрасывает дважды
		return
	end
	local high = min((i.up or 0) / 0.45, 11)
	o.lift, o.by = high, -high
	o.rho = 5.4 - 0.06 * high -- у витка радиус почти не меняется: кончик хвоста иначе раскручивался у земли на полоборота
	o.n1, o.n2, o.n3, o.n4 = -8 + 8 * (1 - u), 0, 22, 80
	o.n5, o.n6 = 10 + 30 * u, 100 - 40 * u
	o.cup, o.cb = 9 + 22 * (1 - 2 * u), 31 + 8 * (1 - 2 * u)
	o.rat = sin(i.t * 50)
	o.sway = 0.18 * sin(u * TAU) * (1 - u)
end
-- Коврик: капюшон лежит на снегу перед витком.
local CARPET: { [string]: number } = { n1 = 60, n2 = 95, n3 = 100, n4 = 90, n5 = 60, n6 = 70, cup = 8, cb = 0, cf = 0, by = -0.7 }
function P.carpet(o: Kit.Pose, _: number, i: Kit.Info)
	throne(o)
	for k, v in CARPET do
		o[k] = v
	end
	o.hy = i.own.glance or 0
	o.n5 += 4 * sin(i.t * 2)
	o.rat = sin(i.t * 46) * 0.6
end
-- Поднимает: лепестки сомкнулись над седоком и раскрылись креслом.
function P.raise(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	local u = i.own.up or 1
	o.cup += 34 * hill(u, 0.05, 0.4, 0.5, 1)
	o.n1 -= 6 * hill(u, 0.4, 0.7, 0.75, 1.1)
	o.n4 -= 14 * hill(u, 0.3, 0.6, 0.7, 1.05)
	o.rat = sin(i.t * 46)
end
-- Сбрасывает седока вбок: отвела шею, хлестнула.
function P.flick(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	local t, side = i.own.off or 0, i.own.side or -1
	local back, whip = hill(t, 0, 0.22, 0.22, 0.42), hill(t, 0.22, 0.6, 0.62, 1.1) -- отпускает на самом ходу шеи, а не когда она уже встала
	o.sway = 0.4 * side * back - 0.8 * side * whip
	o.hy = o.hy * (1 - ease(t / 0.3)) + 0.8 * side * ease(t / 0.3) * (1 - ease((t - 0.8) / 0.3)) -- морду отводит с его дороги
	o.by = -1.2 * back
	o.n1, o.n3, o.n4 = o.n1 - 8 * back, o.n3 - 10 * back + 14 * whip, o.n4 - 20 * back
	o.cup += 18 * back - 30 * whip
	o.rip = 0.12 * whip
end
-- Кланяется тому, кого везла.
function P.bow(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	local w, side = i.own.nod or 0, i.own.side or -1
	o.yaw = -0.75 * side
	o.n2, o.n3, o.n4, o.n5, o.n6 = 5 + 22 * w, 30 + 28 * w, 75 + 25 * w, 25 + 65 * w, 95 + 25 * w
	o.cup, o.cb, o.cf = -25 - 20 * w, 10, 0
	o.hy = 0.15 * side
end

---------------------------------------------------------------------------
-- Трюк: заклинатель змей
---------------------------------------------------------------------------
-- Танец короче записанного на один качок: вырезан ровно период, поэтому стык не виден. На экране сцена идёт 5 секунд.
local LONG, BOOM, CUT, BEAT = 5.25, 3.95, 1.65, 0.95
Hoop.trick = { long = 5, sound = (BOOM - BEAT) / LONG, event = "big" }
local function clock(u: number): number
	local t = u * LONG
	return if t < CUT then t else t + BEAT
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	local t = clock(i.own.trick or 0)
	local dance = hill(t, 0.5, 1.0, 3.2, 3.5)
	local beat = (t - 0.7) * TAU / BEAT
	local press = hill(t, 3.4, 3.85, 3.9, 4.14)
	local x = clamp((t - BOOM + 0.05) / 0.53, 0, 1) -- выстрел: набрал скорость за пять кадров и держит её, а не рвёт посередине
	local shot = if x < 0.2 then 3.125 * x * x elseif x > 0.8 then 1 - 3.125 * (1 - x) ^ 2 else 0.125 + 1.25 * (x - 0.2)
	local up = shot * (1 - ease((t - 5.2) / 0.75))
	local ring = exp(-max(0, t - BOOM - 0.37) * 4.5) * sin(max(0, t - BOOM - 0.37) * 15) * up
	local glad = hill(t, BOOM, BOOM + 0.2, 4.95, 5.35)
	o.hy = o.hy * (1 - ease(t / 0.4) * (1 - ease((t - 5.4) / 0.6))) + 2.6 * hill(t, 0.15, 0.65, 3.3, 3.75) + 0.25 * dance * sin(beat)
	o.sway = 0.5 * dance * sin(beat) + 0.22 * glad * ease((t - BOOM - 0.3) / 0.4) * sin((t - BOOM - 0.3) * 6.5)
	o.n5 += -20 * dance + 25 * press - 10 * glad
	o.n6 += 20 * dance + 12 * dance * cos(beat * 2) + 25 * press - 22 * hill(t, BOOM + 0.5, BOOM + 0.75, 4.75, 5.1)
	o.n3 += 12 * press - 12 * glad
	o.n4 += 6 * press - 4 * glad
	o.n1 += 4 * dance * sin(beat * 2)
	o.by = -1.1 * press + 0.25 * dance * cos(beat * 2)
	o.lift = 6.8 * up + 1.4 * ring
	o.rho = 5.4 + 0.5 * press - 1.6 * up
	o.a0 = -1.1 * up + 0.2 * dance * sin(beat - 0.7)
	o.cup += 13 * press - 6 * glad + 8 * dance * sin(beat)
	o.cb += 4 * press - 16 * glad
	o.cf += 5 * press
	o.rip = 0.025 + 0.12 * glad
	o.rat = sin(t * 46) * max(0.7 * dance * max(0, sin(beat * 2)), glad)
	o.jaw = 0.05 + 0.55 * glad + 0.1 * dance
	o.sun = glad
	i.own.soar = 2 * up
	i.own.halo = TAU * ease((t - BOOM) / 1.5) -- ровно круг и мимо смешивания поз: иначе в конце солнце раскручивалось назад
end

local GOLD: Make.Burst = { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("28D8D0"), size = 0.8, life = 0.9, speed = 24, spread = 60, gravity = 22 }
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3, life = 0.8, speed = 15, smoke = true, spread = 60, gravity = 16 }
local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.7, life = 0.7, speed = 25, spread = 20, gravity = 70 }
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.55, life = 0.5, speed = 15, spread = 14, gravity = 55 }
local function ring(base: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(base * CF(sin(way) * far, 0.1, cos(way) * far) * A(0, way + pi, 0) * A(0.7, 0, 0), each, o)
	end
end
-- Мелодия: секунда, высота.
local TUNE = { { 0.7, 1 }, { 1.0, 1.12 }, { 1.17, 1.26 }, { 1.34, 1.12 }, { 2.6, 1.5 }, { 2.9, 1 }, { 3.07, 1.12 }, { 3.24, 1.5 } }
local GRAVITY = 44
-- За капюшоном встаёт солнце: лучи вырастают веером, по снегу от витка уходит золотое кольцо.
local RAYS, WEDGE = 15, 16
local SUN = { Color3.fromHex("FFD42A"), Color3.fromHex("28D8D0"), Color3.fromHex("FFB81F") }
function sunburst(one: any, base: CFrame, age: number, tools: any)
	local on = age > 0.1 and age < 1.55
	if not on then
		if one.props.ray1 then
			for n = 1, RAYS + WEDGE do
				tools.bare(one, `ray{n}`)
			end
		end
		return
	end
	local n = 0
	local function piece(size: Vector3, cf: CFrame, hue: Color3, show: number)
		n += 1
		local p = one.props[`ray{n}`]
		if not p then
			p = Make.part(size, cf, hue, Rig.root, Enum.Material.Neon)
			p.CastShadow = false
			one.props[`ray{n}`] = p
		end
		p.Size, p.CFrame, p.Transparency = size, cf, show
	end
	local q = Kit.seat(one.body)
	local hub = base * CF(q.Position + V3(0, 1.2, 0.2))
	local gone = ease((age - 0.95) / 0.6)
	for i = 1, RAYS do
		local a = ((i - 0.5) / RAYS - 0.5) * rad(250) + 0.25 * age
		local late = 0.1 + 0.014 * abs(i - (RAYS + 1) / 2) -- первым верхний, потом к краям
		local grow = ease((age - late) / 0.24)
		local long = (if i % 2 == 0 then 4.2 else 6.8) * grow * (1 + 0.06 * sin(age * 17 + i * 2.1))
		local from = 3.7 + 3.5 * gone
		piece(V3((if i % 2 == 0 then 0.34 else 0.5) * (1 - 0.6 * gone), max(0.05, long * (1 - 0.5 * gone)), 0.12), hub * A(0, 0, -a) * CF(0, from + long / 2, 0), SUN[i % 3 + 1], max(1 - grow, 0.08 + 0.92 * gone))
	end
	local x = clamp((age - 0.1) / 1.1, 0, 1)
	local R = 3 + 20 * (1 - (1 - x) ^ 2.4)
	for w = 0, WEDGE - 1 do
		local out = A(0, (w + 0.5) / WEDGE * TAU, 0)
		local deep = 0.5 + 2 * (1 - x)
		piece(V3(2 * math.tan(pi / WEDGE) * 1.02 * R, 0.14, deep), base * out * CF(0, 0.12, -R + deep / 2), SUN[w % 3 + 1], 0.05 + 0.95 * ease((x - 0.3) / 0.7))
	end
end
function Hoop.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local t, b, base = clock(u), one.body, one.at
	local k = one.doll.k
	local own = b.own
	local play = hill(t, 0.15, 0.55, 3.35, 3.6)
	local dance = hill(t, 0.5, 1.0, 3.2, 3.5)
	local beat = (t - 0.7) * TAU / BEAT
	local press, glad = hill(t, 3.45, 3.8, 3.88, 4.0), hill(t, BOOM + 0.02, BOOM + 0.25, 4.95, 5.25)
	local pat = hill(t, 5.2, 5.45, 5.95, 6.2)
	-- Играет на дудке, качается навстречу змее; пригнулся; выброшен вверх, руки в небо.
	s.back += V3(0.16 * play + 0.08 * dance * cos(beat * 2) + 0.3 * press - 0.22 * glad + 0.16 * pat, 0.14 * dance * sin(beat), -0.16 * dance * sin(beat))
	s.look += V3(-0.1 * dance * sin(beat), -0.05 * play + 0.12 * dance * cos(beat * 2) - 0.2 * press + 0.35 * glad - 0.3 * pat, 0.14 * dance * sin(beat))
	local pick = 0.09 * sin(t * 21) * dance
	s.lh = s.lh:Lerp(V3(-0.75, -0.35 + pick, -1.35), play):Lerp(V3(1.35, 1.35 + 0.12 * sin(t * 9), -0.2), glad)
	s.rh = s.rh:Lerp(V3(-0.6, -0.65 - pick, -1.6), play):Lerp(V3(1.35, 1.35 - 0.12 * sin(t * 9), -0.2), glad)
	hands.lh = { free = max(play, glad) }
	hands.rh = { free = max(play, glad, pat) }
	s.rh = s.rh:Lerp(V3(-0.15, -0.55 + 0.3 * abs(sin(t * 10)), -1.6), pat) -- хлопает по затылку
	for side = -1, 1, 2 do
		local w: any, key = s, if side < 0 then "lf" else "rf"
		w[key] += V3(0.25 * glad, 0.35 * glad + 0.1 * dance * max(0, sin(beat + side)), -0.2 * glad)
	end
	if u < 0.03 then
		own.lit = 0
	end
	-- Шея остановилась, а он нет: летит своей скоростью, пока капюшон не поймает.
	local seat = s.hip.Y * k
	if t < BOOM or t > 5.5 or not one.fly then
		one.fly = { y = seat, was = seat, v = 0, high = 0, top = 0 }
	else
		local f = one.fly
		local real = max(dt, 1e-3)
		if t > BOOM + 0.42 and not f.kick then -- на самом ходу шеи отталкивается сам
			f.kick, f.v = true, max(f.v, 20)
		end
		f.v -= GRAVITY * real
		f.y += f.v * real
		if f.y <= seat or f.done then
			if f.top > 0.3 then -- поймала: шея проседает с его скоростью
				b.snake.fall, b.snake.hit = clamp(0.9 * ((seat - f.was) / real - f.v), 0, 15), 0
				one.caught, f.done = t, true
				tools.hear(base.Position, "land", 1.2, 0.5)
			end
			f.y, f.v, f.high, f.top = seat, max(0, (seat - f.was) / real), 0, 0
		else
			f.high = f.y - seat
			f.top = max(f.top, f.high)
		end
		f.was = seat
		local star = ease(f.high / 1.1)
		local up = V3(0, f.high / k, 0)
		s.hip += up
		-- Звездой: руки и ноги в стороны, видно с любого места двора.
		s.lf = (s.lf + up):Lerp(V3(1.35, s.hip.Y + one.doll.d.stand / k - 1.75, 0.1), star)
		s.rf = (s.rf + up):Lerp(V3(1.35, s.hip.Y + one.doll.d.stand / k - 1.6, -0.25), star)
		s.lt, s.rt = s.lt:Lerp(V3(0.5, 0.7, 0), star), s.rt:Lerp(V3(0.5, 0.7, 0), star)
		s.lean = s.lean:Lerp(V3(-0.12, s.lean.Y, 0), star)
		s.back += V3(-0.16 * star, 0, 0)
		s.lh, s.rh = s.lh:Lerp(V3(1.55, 1.15, 0.1), star), s.rh:Lerp(V3(1.55, 1.15, 0.1), star)
		if one.caught and t > one.caught then
			s.back += V3(0.2 * hill(t, one.caught, one.caught + 0.1, one.caught + 0.13, one.caught + 0.42), 0, 0)
		end
	end
	sunburst(one, base, t - BOOM, tools)
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and own.lit == n - 1 then
			own.lit = n
			run()
		end
	end
	for _, q in TUNE do
		on(q[1], function()
			tools.hear(base.Position, "peep", 0.62 * q[2], 0.55)
		end)
	end
	on(BOOM, function()
		ring(base, 1.8, 8, 5, CLOD)
		ring(base, 2.6, 7, 2, CLOUD)
		tools.hear(base.Position, "boing", 0.8, 0.8)
		if one.own then
			Fx.shake(0.4)
		end
	end)
	on(BOOM + 0.24, function()
		local sun = base * Kit.bone(b, "Dawn")
		Fx.burst(CF(sun.Position), 26, GOLD)
		tools.hear(base.Position, "glass", 1.5, 0.35)
		tools.hear(base.Position, "win", 1.25, 0.3)
	end)
	for i = 1, 3 do
		on(BOOM + 0.12 * i, function()
			ring(base, 3 + 1.7 * i, 9 + 2 * i, 1, SPRAY)
		end)
	end
	on(5.72, function()
		ring(base, 2.4, 8, 2, SPRAY)
		tools.hear(base.Position, "land", 0.9, 0.4)
	end)
end
-- Дудка.
function Hoop.wear(one: any, u: number, tools: any)
	local t, man, k = clock(u), one.doll.man, one.doll.k
	local w = ease((t - 0.2) / 0.25) * (1 - ease((t - 3.4) / 0.2))
	if w > 0.02 then
		local at = man.head * CF(0, -0.28 * k, -0.62 * k) * A(-0.42, 0, 0)
		tools.prop(one, "pipe", V3(0.26, 0.26, 2.0 * w) * k, at * CF(0, 0, -0.95 * w * k), Color3.fromHex("FFB81F"))
		tools.prop(one, "bell", V3(0.55, 0.55, 0.4) * k * w, at * CF(0, 0, -1.85 * w * k), Color3.fromHex("E8641F"))
	else
		tools.bare(one, "pipe")
		tools.bare(one, "bell")
	end
end

---------------------------------------------------------------------------
-- Снег: колея, брызги
---------------------------------------------------------------------------
local LANE, CLICK = 26, OUT * TAU / 8 -- плиток в колее на всех, через сколько щёлкает чешуя
local lane: { BasePart } = {}
local melt: { Tween } = {}
local MELT = TweenInfo.new(1.6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 3.5)
local lane_ = 0
function track(b: any, e: Snake, dt: number)
	if not b.base or not b.onFoot or b.info.up > 0.3 then
		return
	end
	local base: CFrame, foot: any = b.base, b.onFoot
	local v = b.info.speed
	if e.goal ~= e.seen then
		e.seen = e.goal
		if not b.own.fresh then -- виток распрямился или колесо легло: снег в стороны
			ring(base, 2, 7, 3, SPRAY)
			foot("Turn", base.Position, 0, 0.8)
		end
	end
	if e.w < 0.6 then
		return
	end
	e.ring += abs(b.info.dir) * dt
	if e.ring > CLICK * b.s then
		e.ring = 0
		local _, yaw = base:ToEulerAnglesYXZ()
		foot("Hoop", base.Position, yaw, clamp(v / Hoop.run, 0.2, 1))
	end
end
function Hoop.footfall(b: any, name: string, at: Vector3, power: number, tools: any)
	if name == "Turn" then
		tools.hear(at, "snow_kick", 1.1, 0.5)
		return
	end
	local _, yaw = (b.base):ToEulerAnglesYXZ()
	local size = V3(1.15, 0.06, CLICK * b.s * 1.08)
	lane_ = lane_ % LANE + 1
	local p = lane[lane_]
	if not p or not p.Parent then
		p = Make.part(size, CF(at), Color3.fromHex("C9DCF2"), Rig.root)
		p.CastShadow = false
		lane[lane_] = p
		melt[lane_] = Tween:Create(p, MELT, { Transparency = 1 })
	end
	melt[lane_]:Cancel()
	p.Transparency = 0
	melt[lane_]:Play()
	p.Size, p.CFrame = size, CF(at + V3(0, 0.0, 0)) * A(0, yaw, 0) * CF(0, 0, size.Z / 2)
	if power > 0.6 then
		Fx.burst(CF(at) * A(0, yaw, 0) * CF(0, 0.2, 1) * A(-0.9, 0, 0) * A(0, pi, 0), 4, SPRAY)
	end
	tools.hear(at, "tok", 0.55 + 0.35 * power, 0.12 + 0.1 * power)
end
function Hoop.thud(one: any, power: number, _: any)
	ring(one.at, 1.4, 7, math.ceil(3 * power), CLOD)
end

-- Солнце на трюке вспыхивает светом.
function shine(b: any, o: any, _: number)
	local w = o.sun * clamp(if o.wheel < 0.5 then 1 else 0, 0, 1)
	local lamp = b.lamp
	if w > 0.02 then
		if not lamp then
			local part = Make.part(V3(0.2, 0.2, 0.2), CF(0, -500, 0), Color3.fromHex("FFD42A"), Rig.root)
			part.Transparency = 1
			lamp = Instance.new("PointLight")
			lamp.Color, lamp.Range = Color3.fromHex("FFD66B"), 22
			lamp.Parent = part
			b.lamp = lamp
			b.rig.model.Destroying:Connect(function()
				part:Destroy()
			end)
		end
		lamp.Brightness = 3.2 * w
		if b.base then
			lamp.Parent.CFrame = b.base * Kit.bone(b, "Dawn")
		end
	elseif lamp and lamp.Brightness > 0 then
		lamp.Brightness = 0
	end
end

---------------------------------------------------------------------------
-- Седок: в кресле и на колесе
---------------------------------------------------------------------------
-- Чем занят, пока его везут стоя: развалился, руки за голову; высматривает из-под руки; чешет кобру под капюшоном; кивает в такт.
local LOUNGE = { { "lazy", 4.2 }, { "scout", 2.6 }, { "scratch", 2.8 }, { "swing", 3 } }
local function chair(one: any, hands: any?): Stance.Spec
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local _, yaw, rz = q:ToEulerAnglesYXZ()
	local lean, drag = one.lean, one.drag
	local t = b.t
	local function foot(side: number): Vector3
		local f = q * V3(0.62 * side, 0.34 * k - 0.45, -1.55 * k + 0.05 * sin(t * 1.3 + side))
		return V3(f.X * side, f.Y, f.Z) / k
	end
	local s: Stance.Spec = {
		hip = (q.Position + q.UpVector * (one.low + 0.05) - V3(0, one.doll.d.stand, 0)) / k,
		lean = V3(-0.2 + 0.4 * lean.X, yaw, -rz * 0.8 + 0.5 * lean.Z),
		back = V3(-0.06 + 0.9 * drag.X + one.crouch, drag.Y, 0.75 * drag.Z),
		look = V3(yaw + one.gaze, 0.12, -0.5 * drag.Z),
		lh = V3(0.75, -1.1, -0.5), rh = V3(0.75, -1.1, -0.5), lf = foot(-1), rf = foot(1), lt = V3(0.25, -0.35, 0), rt = V3(0.25, -0.35, 0), tilt = Vector3.zero,
	}
	if (b.own.w or 0) > 0 then -- капюшон уже уходит из-под него: лежит там, где лежал, а не падает за ним
		s.hip += V3(0, one.laid or 0, 0)
	else
		local y = s.hip.Y
		Saddle.rest(one, s, 0)
		one.laid = s.hip.Y - y
	end
	if not hands then
		return s
	end
	-- Жизнь в кресле.
	local g = one.lounge
	if one.calm < 0.4 or one.trick then
		one.lounge, one.loungeAt = nil, t + 0.8
	elseif not g and t > (one.loungeAt or 0) then
		one.nth = (one.nth or 0) % #LOUNGE + 1
		one.lounge = { at = t, name = LOUNGE[one.nth][1], long = LOUNGE[one.nth][2] }
		g = one.lounge
	end
	b.own.peeks = 0
	if g then
		local u = (t - g.at) / g.long
		if u >= 1 then
			one.lounge, one.loungeAt = nil, t + 0.35
		else
			local on = hill(u, 0, 0.2, 0.8, 1)
			if g.name == "lazy" then
				s.lean += V3(-0.16, 0, 0) * on
				s.back += V3(-0.1, 0, 0.05 * sin(t * 1.6)) * on
				s.look += V3(0.2 * sin(t * 0.9), 0.22, 0) * on
				s.lh, s.rh = s.lh:Lerp(V3(0.75, 1.0, 0.15), on), s.rh:Lerp(V3(0.75, 1.0, 0.15), on)
				hands.lh, hands.rh = { free = on }, { free = on }
				s.rf = s.rf:Lerp(V3(-s.lf.X + 0.35, s.lf.Y + 0.5 + 0.1 * sin(t * 5), s.lf.Z + 0.15), on) -- нога на ногу
			elseif g.name == "scout" then
				local a = 0.85 * sin(u * TAU)
				s.lean += V3(0.12, 0, 0) * on
				s.back += V3(0.1, 0.35 * a, 0) * on
				s.look += V3(0.8 * a, 0.06, 0) * on
				s.rh = s.rh:Lerp(V3(-0.25, 0.75, -0.95), on)
				hands.rh = { free = on }
			elseif g.name == "scratch" then
				b.own.peeks = on
				s.back += V3(0.24, 0.1, 0) * on
				s.look += V3(0.1, -0.05 + 0.05 * sin(t * 12), 0.12) * on
				s.rh = s.rh:Lerp(V3(0.1 + 0.12 * sin(t * 13), 0.05 + 0.1 * cos(t * 13), -1.75), on)
				hands.rh = { free = on }
			else
				s.look += V3(0.15 * sin(t * 2.4), 0.1 * sin(t * 4.8), 0.16 * sin(t * 2.4)) * on
				s.back += V3(0.05 * sin(t * 4.8), 0, 0.1 * sin(t * 2.4)) * on
				s.lf += V3(0, 0.22 * max(0, sin(t * 4.8)), -0.1) * on
				s.rf += V3(0, 0.22 * max(0, -sin(t * 4.8)), -0.1) * on
			end
		end
	end
	s.back += V3(0.04 * sin(t * 2.1), 0.05 * sin(t * 0.9), 0.03 * sin(t * 0.83))
	s.look += V3(0.2 * sin(t * 0.62 + one.seed), 0.05 * sin(t * 0.77), 0)
	return s
end

local DUTY, REACH = 0.36, 2.0 -- доля шага на колесе и его длина
local function stand(one: any, dt: number): Stance.Spec
	local b, k, e = one.body, one.doll.k, one.body.snake
	local s, info = b.s, b.info
	local base = A(0, 0, b.snake.roll) -- колесо наклонено, седок стоит на его верхушке
	local tall = 1 + e.sq
	local hub = rim(pi - e.ph) * s * tall
	local function top(z: number): number
		local a = math.asin(clamp(-z / (OUT * s), -0.9, 0.9))
		return hub + rim(a - e.ph) * s * cos(a) * tall
	end
	local v = info.dir
	one.run = ((one.run or 0) + v * dt * (if one.air > 0 then 0.55 else 1) / (REACH * k / DUTY)) % 1
	local fast = clamp(info.speed / Hoop.run, 0, 1)
	local go = ease(info.speed / 5)
	local air = if one.air > 0 then hill(one.leap, 0, 0.5, 0.55, 0.98) else 0
	local fell = one.landed / 0.1
	local dip = 0.46 / max(1, k) * fell * exp(1 - fell)
	local t = b.t
	-- Высота: ровнее, чем край колеса, иначе его трясло бы на каждой чешуе.
	local mid = (top(0.5) + top(0) + top(-0.5)) / 3
	one.deck = if one.deck and (b.own.w or 0) > 0.02 then one.deck + (mid - one.deck) * (1 - exp(-dt * 16)) else mid
	local bounce = 0.09 * go * abs(sin(one.run * TAU)) * (1 - air)
	local hop = (0.7 + 0.55 * ease((b.own.whole or 1) / 0.6)) * air
	local wob = 0.5 + 0.5 * sin(t * 1.1)
	local tip = (0.09 * sin(t * 2.7) + 0.05 * sin(t * 4.3 + 1)) * (0.5 + 0.5 * wob) -- ловит равновесие
	local roll = b.snake.roll
	local crouch = 0.2 + 0.14 * go + dip + 0.12 * one.rush
	local hip = base * V3(0.1 * tip, one.deck + hop - crouch * k + bounce, 0.12 * one.rush)
	local function foot(side: number): (Vector3, number)
		local u = (one.run + (if side < 0 then 0 else 0.5)) % 1
		local z, y, heel = 0, 0, 0
		if u < DUTY then -- стоит на чешуе, она уносит стопу вперёд
			local w = u / DUTY
			z = REACH * k * (0.5 - w)
			heel = 0.35 * (1 - ease(w / 0.45))
		else -- вынес колено, ставит назад
			local w = (u - DUTY) / (1 - DUTY)
			z = REACH * k * (-0.5 + ease(w))
			y = (0.35 + 0.45 * fast) * sin(pi * w ^ 0.85) * k
			heel = -0.3 * sin(pi * w) + 0.35 * ease((w - 0.6) / 0.4)
		end
		z = z * go + 0.35 * side * (1 - go)
		y *= go
		local p = V3((0.42 + 0.06 * go) * k * side, top(z) + y, z)
		if air > 0 then -- в полёте поджал и развёл
			p = p:Lerp(V3(0.85 * k * side, one.deck + hop + (0.75 + 0.1 * side) * k, -0.35 * k * side), air)
		end
		p = base * p
		return V3(p.X * side, p.Y, p.Z) / k, heel * go * (1 - air) + 0.5 * air
	end
	local lf, l1 = foot(-1)
	local rf, r1 = foot(1)
	local wind = one.rush * sin(t * 13) -- на разгоне машет руками мельницей
	local arm = 0.16 * sin(t * 2.7 + 0.4) + 0.9 * tip
	return Stance.of({
		hip = hip / k,
		lean = V3(0.1 * fast + 0.16 * one.rush + 0.5 * one.lean.X - 0.15 * air, 0, 0.55 * roll * 0 + tip),
		back = V3(0.1 * go + 0.9 * one.drag.X + 0.5 * dip - 0.12 * air, 0.1 * go * sin(one.run * TAU), -0.6 * tip + 0.7 * roll),
		look = V3(0.8 * one.gaze, -0.08 * go + 0.2 * air - 0.35 * hill(t % 4.7, 0, 0.25, 0.8, 1.2), -0.4 * roll),
		lh = V3(1.72, 0.35 + arm - 1.2 * roll + 0.7 * wind + 0.7 * air, -0.15 + 0.5 * one.rush * cos(t * 13)),
		rh = V3(1.72, 0.35 - arm + 1.2 * roll - 0.7 * wind + 0.7 * air, -0.15 - 0.5 * one.rush * cos(t * 13)),
		lf = lf, rf = rf, lt = V3(0.12, l1, 0), rt = V3(0.12, r1, 0),
	})
end

function Hoop.sit(one: any, hands: any?, dt: number?): Stance.Spec
	local w = one.body.own.w or 0
	one.next = one.body.t + 1 -- общие жесты не для него
	if w <= 0 or not one.body.snake then
		return chair(one, hands)
	end
	local on = stand(one, dt or 0)
	if hands then
		hands.lh, hands.rh = { free = ease(w * 2.5) }, { free = ease(w * 2.5) }
	end
	if w >= 1 then
		return on
	end
	local s = Stance.mix(chair(one, nil), on, ease(w))
	-- Перелёт: виток подбросил, под ним сложилось колесо; обратно спрыгивает в раскрытый капюшон.
	local fold = one.body.snake.goal > 0
	local fly = sin(pi * w)
	s.hip += V3(0, (if fold then 0.72 / one.doll.k ^ 2 else 0.8) * fly * ease(w / 0.15), 0)
	s.lh, s.rh = s.lh:Lerp(V3(1.1, 1.3, -0.2), 0.8 * fly), s.rh:Lerp(V3(1.1, 1.3, -0.2), 0.8 * fly)
	s.lf += V3(0.15, 0.9, 0) * fly
	s.rf += V3(0.15, 0.7, 0.3) * fly
	return s
end

---------------------------------------------------------------------------
-- Приход, посадка, сход, уход
---------------------------------------------------------------------------
local BESIDE, AHEAD = 5.7, -3.6 -- где стоит игрок: сбоку от коврика
function Hoop.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * BESIDE, 0, -AHEAD)
end
function Hoop.enter(one: any, _: CFrame)
	one.body.own.fresh = 1
	one.gap = max(one.gap, 1.5)
end
-- Свистнул; катится прямо на него, отскочил, потом понял и потянулся.
function Hoop.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, min(t, 0.7), 9, at)
	local start = hill(one.gap - left, one.gap - 0.75, one.gap - 0.5, one.gap - 0.25, one.gap)
	s.back += V3(-0.2 * start, 0, 0)
	s.look += V3(0, -0.12 * start, 0)
	s.lh, s.rh = s.lh:Lerp(V3(0.9, -0.1, -0.7), start), s.rh:Lerp(V3(0.9, -0.1, -0.7), start)
	how.reach = 0
	one.body.own.left = (one.goal.Position - at).Magnitude
	return s, how
end

local UP = 1.1 -- сел, и капюшон пошёл вверх
Hoop.board = { long = 2.0, root = 0.5, free = 1.3, sat = 1.02, weight = 5, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.fresh, own.left = nil, nil
	own.glance = 0.9 * one.side * hill(t, 0.3, 0.6, 1.0, 1.4)
	own.up = clamp((t - UP) / 0.75, 0, 1)
	return if t < UP then "carpet" else "raise", if t < UP then 0.2 else 0.55
end }
-- Шагнул на лепесток, второй ногой на середину, развернулся по ходу и сел; дальше его поднимает.
function Hoop.climb(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = chair(one, nil)
	local q = Kit.seat(b)
	local deck = min(q.Y - 0.55, 2.35) -- высота ковра
	local z = AHEAD
	local X = -BESIDE
	local function v(x: number, y: number, zz: number): Vector3
		return V3(x, y, zz) / k
	end
	local yaw = -pi / 2
	local S: { [string]: { any } } = {
		hip = { { 0, v(X, 0, z) }, { 0.24, v(X + 0.1, -0.3, z) }, { 0.46, v(0.79 * X, 0.35, z) }, { 0.66, v(0.44 * X, deck + 0.25, z + 0.1) }, { 0.84, v(-0.25, deck + 0.12, z + 0.2) } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.24, V3(0.22, yaw, 0) }, { 0.46, V3(0.25, yaw, 0) }, { 0.64, V3(0.12, yaw * 0.85, 0) }, { 0.86, V3(0.1, 0, 0) } },
		back = { { 0, Vector3.zero }, { 0.24, V3(0.25, 0, 0) }, { 0.5, V3(0.1, -0.2, 0) }, { 0.7, V3(0, 0.25, 0) }, { 0.86, V3(0.2, 0, 0) } },
		look = { { 0, V3(yaw, -0.1, 0) }, { 0.24, V3(yaw, -0.45, 0) }, { 0.55, V3(yaw, -0.3, 0) }, { 0.86, V3(0, 0, 0) } },
		-- лицом к ковру: левая нога ближе к голове змеи, правая к витку
		lf = { { 0, v(-X, 0, z - 0.5) }, { 0.28, v(-X, 0, z - 0.5), hold = true }, { 0.4, v(-0.77 * X, 0.95, z - 0.45) }, { 0.5, v(-0.56 * X, deck * 0.8, z - 0.4), hold = true }, { 0.68, v(-0.56 * X, deck * 0.8, z - 0.4), hold = true }, { 0.78, v(1.2, deck + 0.6, z - 0.3) }, { 0.9, v(0.6, deck, z - 0.5) } },
		rf = { { 0, v(X, 0, z + 0.5) }, { 0.46, v(X, 0, z + 0.5), hold = true }, { 0.57, v(0.58 * X, deck + 0.7, z + 0.5) }, { 0.7, v(-0.2, deck, z + 0.35), hold = true }, { 0.84, v(0.5, deck + 0.05, z) }, { 0.92, v(0.55, deck, z - 0.3) } },
		lt = { { 0, V3(-yaw * -1, 0, 0) }, { 0.55, V3(yaw, 0, 0) }, { 0.86, V3(0.2, 0, 0) } },
		rt = { { 0, V3(-yaw, 0, 0) }, { 0.44, V3(-yaw, 0.5, 0) }, { 0.6, V3(-yaw, 0.1, 0) }, { 0.86, V3(0.2, 0, 0) } },
	}
	local s = Stance.play(S :: any, t, Stance.of({}))
	local wing = hill(t, 0.25, 0.45, 0.8, 1.0)
	s.lh = V3(0.35, -1.9, 0):Lerp(V3(1.2, -0.5 + 0.3 * sin(t * 17), -0.3), wing)
	s.rh = V3(0.35, -1.9, 0):Lerp(V3(1.2, -0.5 - 0.3 * sin(t * 17), -0.3), wing)
	s = Stance.mix(s, ride, ease((t - 0.84) / 0.24))
	local o: any = { step = t < 0.9 }
	local grab = ease((t - 0.98) / 0.2)
	if grab > 0 then
		o.lh, o.rh = { at = Hoop.rest(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Hoop.rest(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
	end
	-- Рывок вверх вдавливает в кресло, наверху чуть подбрасывает.
	local push, toss = hill(t, UP + 0.05, UP + 0.25, UP + 0.4, UP + 0.6), hill(t, UP + 0.5, UP + 0.65, UP + 0.68, UP + 0.86)
	s.back += V3(0.22 * push - 0.12 * toss, 0, 0)
	s.look += V3(0, -0.2 * push + 0.2 * toss, 0)
	s.hip += V3(0, 0.12 * toss, 0)
	return s, o
end

local HIGH, FLY, LAND = 0.28, 0.44, 0.98 -- с высокого колеса отталкивается раньше: падать дольше, и снег не бьёт
Hoop.leave = { long = 1.2, off = 0.5, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.off, own.side = t, one.side
	if not own.perch then -- слезает прямо с колеса: оно ждёт, пока он оттолкнётся, и разворачивается уже под пустым местом
		own.perch = if (own.w or 0) > 0.5 then 1 else 0
	end
	own.hold = if own.perch == 1 and t < HIGH + 0.12 then 1 else nil
	own.bend = clamp((t - 1.0) / 0.35, 0, 1) -- поклон дальше ведёт depart с того же места
	own.nod = ease(own.bend)
	return if t < 0.9 then "flick" else "bow", if t < 0.9 then 0.1 else 0.4
end }
local SPOT = V3(10.2, 0, -0.5) -- два-три шага от змеи: капюшон и виток его не накрывают
local function aside(one: any): number -- у стены ближе
	return clamp((one.free or 99) - 1, 6.6, SPOT.X)
end
function Hoop.spot(one: any): CFrame
	return CF(aside(one) * one.side, 0, SPOT.Z) * A(0, one.side * pi / 2, 0)
end
-- Шея хлестнула, он летит вбок сальто назад и приземляется лицом к змее: руки вверх.
function Hoop.slide(one: any, t: number): (Stance.Spec, any)
	local k = one.doll.k
	local perch = one.body.own.perch == 1
	local off = if perch then HIGH else FLY
	local ride: Stance.Spec = if t < off or not one.perched then Hoop.sit(one, nil, t - (one.slid or t)) else one.perched
	one.perched, one.slid = ride, t
	local s = table.clone(ride)
	local to = V3(-aside(one), 0, SPOT.Z)
	local yaw = -pi / 2
	if t < off or not one.off0 then
		one.off0 = ride.hip * k
		local w = ease(t / 0.25)
		s.back += V3(0.18 * w, 0, 0)
		s.lean += V3(0.1 * w, 0, 0)
		if perch then
			s.hip -= V3(0, 0.75 * hill(t, 0.03, 0.18, 0.19, off), 0)
		end
	end
	local o: any = { step = true }
	if t < off and perch then
		return s, o
	elseif t < off then
		local w = 1 - ease((t - off + 0.1) / 0.1)
		o.lh, o.rh = { at = Hoop.rest(one.body, -1), n = V3(-0.45, 0.85, 0.1), w = w }, { at = Hoop.rest(one.body, 1), n = V3(0.45, 0.85, 0.1), w = w }
		return s, o
	end
	local u = clamp((t - off) / (LAND - off), 0, 1)
	local from: Vector3 = one.off0
	local push = (u - 0.1 * (1 - exp(-u / 0.1))) / 0.9
	local p = from:Lerp(to, if perch then push else u) -- с колеса вбок разгоняется за три кадра, а с шеи его уже несёт взмах
	local arc = if perch then 1.7 else 5.4
	p = V3(p.X, from.Y + (to.Y - from.Y) * u * u + arc * ((if perch then u else push) - u * u), p.Z) -- и вверх с шеи толкается тоже не одним кадром
	local fell = max(0, t - LAND) / 0.095
	local dip = if fell < 0.736 then fell * exp(1) * (1 - fell / 2 / 0.736) else 1.0 * ease(1 - (fell - 0.736) / 3.2) -- колени принимают с той скоростью, с какой упал
	local tuck = hill(u, 0.08, 0.35, 0.55, 0.88)
	local flip = TAU * ease((u - 0.04) / 0.88)
	local turn = yaw * ease(u / 0.7)
	local hard = (2 * max(0, from.Y - to.Y) + arc) / (LAND - off) -- с какой скоростью коснулся снега
	local knees = one.doll.d.knees
	if not knees then -- R6: ноги не гнутся, поэтому скорость гасит раньше, широко расставив их, и досаживается на снег
		local h = if t < LAND then p.Y - to.Y else -hard * (t - LAND)
		p = V3(p.X, to.Y + (h + math.sqrt(h * h + 1.4)) / 2 * (1 - ease((t - LAND - 0.05) / 0.2)), p.Z)
	end
	local drift = V3(to.X - from.X, 0, to.Z - from.Z) / (LAND - off) / 0.9 * 0.095 * fell * exp(-fell) -- тело ещё несёт вбок
	s.hip = (p + drift) / k - V3(0, if knees then min(1.5, hard * 0.095 / math.exp(1) / k) * dip else 0, 0)
	local rest = 1 - ease(u / 0.3) -- поза, в которой сидел, тает в полёте, а не пропадает на толчке
	s.lean = (ride.lean + V3(0.1, 0, 0)) * rest + V3(0.3 * dip - flip, turn, 0)
	s.back = (ride.back + V3(0.18, 0, 0)) * rest + V3(0.55 * tuck + 0.3 * dip - 0.12 * ease((t - LAND - 0.12) / 0.2), 0, 0)
	s.look = ride.look * rest + V3(turn, 0.1 - 0.3 * tuck, 0)
	-- Стопы от таза, в осях, которыми он повёрнут.
	local spin = A(0, turn, 0) * A(flip, 0, 0)
	local st = one.doll.d.stand
	local function foot(side: number): Vector3
		local f = p + V3(0, st, 0) + spin * (V3(0.42 * side, -2.05 + 1.05 * tuck, -0.5 * tuck) * k * (st / 3 / k))
		local down = to + A(0, yaw, 0) * V3(0.5 * k * side, 0, 0)
		f = f:Lerp(down, ease((u - 0.8) / 0.2))
		return V3(f.X * side, max(0, f.Y), f.Z) / k
	end
	local free = ease(u / 0.15)
	s.lf, s.rf = ride.lf:Lerp(foot(-1), free), ride.rf:Lerp(foot(1), free)
	local toe = 0.6 * tuck
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	local cheer = ease((t - LAND - 0.1) / 0.16)
	local arms = V3(0.9, 0.6, -0.3):Lerp(V3(-0.1, -0.9, -1.0), tuck)
	s.lh = ride.lh:Lerp(arms, free):Lerp(V3(1.0, 1.45, -0.15), cheer)
	s.rh = ride.rh:Lerp(arms, free):Lerp(V3(1.0, 1.45, -0.15), cheer)
	return s, o
end

-- Поклонилась, свернулась в колесо, укатилась и нырнула в снег.
function Hoop.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	local go = q.t - 0.85
	b.own.bend = clamp((b.own.bend or 0) + dt * (if q.t < 0.5 then 2.9 else -3.4), 0, 1)
	b.own.nod = ease(b.own.bend)
	b.own.side = q.side
	b.own.leap = 0.5
	if go > 0 then
		b.own.fresh = 1
		if go > 0.25 then
			q.v = min(28, q.v + 34 * dt)
		end
		local curve = Kit.veer(q, dt, 4.2, go / 0.25) -- разворачивается ещё клубком, катится уже прочь
		q.at = q.at * A(0, curve * dt, 0) * CF(0, 0, -q.v * dt)
	end
	local dive = clamp((go - 1.45) / 0.5, 0, 1)
	if dive > 0.45 and not q.dug then
		q.dug = true
		Fx.burst(q.at * CF(0, 0.5, -2), 14, CLOUD)
		Fx.burst(q.at * CF(0, 0.5, -2), 16, CLOD)
		tools.hear(q.at.Position, "snow_hit", 0.8, 0.6)
	end
	local y = 5 * sin(pi * min(1, dive * 1.35)) - 12 * max(0, dive - 0.35) ^ 1.4 * 1.8
	return q.at * CF(0, y, 0), if go <= 0 then "bow" elseif dive > 0 then "air" else nil, if go <= 0 then 0.3 else 0.12, dive >= 1
end

return Hoop :: Kit.Look
