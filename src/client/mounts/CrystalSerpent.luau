--!strict
-- Кристальный дракон. Важный старинный змей, который до сих пор ловит свой хвост. Не бежит, а плывёт над самым снегом: волна идёт по телу от шеи к хвосту, и всё тело проходит там, где прошла голова.
-- Главный миг: погнался за собственным хвостом вверх через голову, догнал, и кольцо замкнулось, как у него на портрете. Гостя поднимает волной спины, а ссаживает с неё, как с горки.
-- Лап у него для Kit нет: спина, шея и задние лапы считаются здесь, в finish. Числа в мерках модели (assets/models/crystal_dragon.json).
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt
local hill, keys, ease = Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2
local UPWARD = V3(0, 1, 0)

local WAVE = 36 -- длина волны вдоль тела
local Dragon: any = {
	height = 12, run = 42, nose = 9, zoom = 19, close = 1, bounce = 13, turn = 0.9, spring = 1.05, room = 9, bye = true, print = 0, settle = 0.25, fidget = true, loft = 0.12,
	glide = { fall = 12, flap = 46, over = 12 }, -- плывёт и по воздуху: опускается тихо, второе нажатие это ещё один гребок всем телом
	hinge = Vector3.zero, on = "Spine2", seat = V3(0, 6.4, 0.9), grip = { V3(0.55, 0, 0) }, wide = 2, hang = V3(1.25, -1.15, -0.55), bow = 0.8,
	pad = { { -0.99, 4.40, 0.22 }, { -1.29, 3.88, 0.18 }, { -1.71, 3.50, -0.16 }, { -1.36, 4.59, 0.50 }, { -1.65, 4.05, 0.48 }, { -2.04, 3.64, 0.21 }, { -1.75, 4.79, 0.75 }, { -1.99, 4.19, 0.84 }, { -2.33, 3.72, 0.69 }, { -2.10, 4.95, 1.07 }, { -2.32, 4.33, 1.21 }, { -2.66, 3.85, 1.08 } },
	legs = {},
	gaits = { { name = "swim", gait = { from = 0, rate = function(v) return 0.35 + 0.043 * v end, duty = 0.5, high = {}, curl = {}, off = {}, hit = 0 } } },
	lay = { { "Spine5", "Spine6", 0.9 }, { "Spine6", "Spine7", 0.9 }, { "Spine7", "Spine8", 0.9 }, { "Spine8", "Spine9", 0.9 }, { "Spine9" } }, -- хвост ложится на снег, а не уходит в него
	soft = { Mane = { 2.6, 0.35, 0.22 }, EarL = { 3, 0.35, 0.3 }, EarR = { 3, 0.35, 0.3 }, WhiskL1 = { 1.7, 0.4, 0.25 }, WhiskR1 = { 1.7, 0.4, 0.25 }, WhiskL2 = { 1.3, 0.35, 0.35 }, WhiskR2 = { 1.3, 0.35, 0.35 } },
	poses = {},
}
local P = Dragon.poses

---------------------------------------------------------------------------
-- Тело
---------------------------------------------------------------------------
local SPINE: { string }, HEAD = {}, { "Chest", "Neck", "Neck2", "Head" }
for i = 1, 9 do
	SPINE[i] = "Spine" .. i
end
-- Куда у модели в покое смотрит хребет каждой кости: в покое он свёрнут кольцом.
local BACK = { V3(0.6, 0.4, 0.97), V3(-0.1, -0.15, 0.9), V3(-1.41, 0, 0.27), V3(-0.81, 1.43, 0.31), V3(0.84, 1.31, 0.61), V3(1.05, 0, 0.99), V3(-0.06, 0.9, 0.38), V3(0.4, 0.9, 0.2), V3(0.5, 0.5, 0.3) }
local THICK = { 1.35, 1.4, 1.5, 1.55, 1.5, 1.45, 1.25, 0.9, 0.9 } -- на какой высоте лежит конец кости
local TIP = V3(-0.3, 0.9, 0.25).Unit * 6
local REACH = 10.6 -- от груди до пасти

local function frame(d: Vector3, up: Vector3): CFrame -- вправо, хребет, вдоль тела к хвосту
	d = d.Unit
	local s = up:Cross(d)
	s = if s.Magnitude > 1e-3 then s.Unit else V3(1, 0, 0)
	return CFrame.fromMatrix(Vector3.zero, s, d:Cross(s), d)
end
local function euler(c: CFrame): Vector3
	local x, y, z = c:ToEulerAnglesXYZ()
	return V3(x, y, z)
end
local function slerp(a: Vector3, b: Vector3, u: number): Vector3
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then
		return if a:Dot(b) > 0 then b else CFrame.fromAxisAngle(UPWARD, 0.02) * a
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(a:Dot(b), -1, 1)) * u) * a
end
type Foot = { r: { CFrame }, p: Vector3, from: Vector3, yaw: number, yaw0: number, u: number }
type Snake = { back: { [string]: CFrame }, dir: { [string]: Vector3 }, long: { number }, far: { number }, all: number, p: { Vector3 }, d: { Vector3 }, u: { Vector3 }, out: { Vector3 }, roll: { number }, ring: number, at: Vector3?, stand: number, foot: { Foot }, r: { CFrame }, seen: number, wave: number, fall: number, hit: number, high: number, spray: number, side: number, shy: number, from: number? }
local function build(b: any): Snake
	local H = b.homes
	local e: Snake = { back = {}, dir = {}, long = {}, far = {}, all = 0, p = {}, d = {}, u = {}, out = {}, roll = {}, ring = 1, at = nil, stand = 0, foot = {}, r = {}, seen = b.phase, wave = b.phase, fall = 0, hit = 0, high = 0, spray = 0, side = 1, shy = 0, from = nil }
	for i, n in SPINE do
		local d = if i == 9 then TIP * b.s else H[SPINE[i + 1]] - H[n]
		e.dir[n], e.long[i], e.far[i], e.roll[i] = d.Unit, d.Magnitude, e.all, 0
		e.all += d.Magnitude
		e.back[n] = frame(d, BACK[i]):Inverse()
	end
	for i, n in HEAD do
		local d = if n == "Head" then V3(0, -0.1, -1) else H[HEAD[i + 1]] - H[n]
		e.dir[n] = d.Unit
		e.back[n] = frame(d, if i <= 2 then V3(0, 0, 1) else UPWARD):Inverse()
	end
	e.dir.Body = (H.Chest - H.Body).Unit
	e.back.Body = frame(H.Chest - H.Body, V3(0, 0, 1)):Inverse()
	return e
end

-- h: высота плеч, bx bz: сдвиг; cp np mp hp: наклон груди, шеи, загривка и морды от горизонта; ly lt: взгляд; bank: крен; wa wb: размах волны вбок и вверх; hold: с какой силой тело держит форму t1…t9, а не тянется следом.
-- t: куда смотрит кость от головы к хвосту: вбок (плюс вправо) и вверх.
local DEFAULT: { [string]: any } = { h = 5, bx = 0, bz = -2.6, cp = 0.85, np = 0.95, mp = 0.05, hp = -0.15, ly = 0, lt = 0, bank = 0, wa = 0, wb = 0, hold = 4, jaw = 0.04, paw = 0, fold = 0 }
local function lay(o: any, list: { { number } }, k: number?)
	for i, q in list do
		o["t" .. i] = V3(q[1] * (k or 1), q[2], 0)
	end
end
local function throne(o: any)
	for k, v in DEFAULT do
		o[k] = v
	end
end
local LAZY = { { 0.05, -0.12 }, { 0.5, -0.42 }, { 1.15, -0.2 }, { 1.0, 0 }, { -0.1, 0.2 }, { -1.1, 0.3 }, { -1.35, -0.12 }, { -0.65, -0.16 }, { 0.25, 0.1 } }
local FLOAT = { { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0.08 }, { 0, 0.16 } }
local WIDE = { 0.1, 0.24, 0.42, 0.55, 0.64, 0.7, 0.74, 0.8, 0.9 } -- волна растёт к хвосту: под седлом спина почти ровная
local HIGH = { 0.06, 0.1, 0.18, 0.26, 0.3, 0.3, 0.3, 0.34, 0.4 }

-- Нога из двух костей: угол колена по расстоянию, потом вся нога поворачивается к цели. n: куда смотрит ось колена.
local function limb(v1: Vector3, v2: Vector3, goal: Vector3, n: Vector3): (CFrame, CFrame)
	local l1, l2 = v1.Magnitude, v2.Magnitude
	local far = clamp(goal.Magnitude, abs(l1 - l2) + 0.15 * l1, (l1 + l2) * 0.985)
	local axis = v1:Cross(v2).Unit
	local now = math.acos(clamp(v1:Dot(v2) / l1 / l2, -1, 1))
	local want = math.acos(clamp((far * far - l1 * l1 - l2 * l2) / (2 * l1 * l2), -1, 1))
	local knee = CFrame.fromAxisAngle(axis, want - now)
	return frame(goal, n) * frame(v1 + knee * v2, axis):Inverse(), knee
end

local LEGS = { { "LegBL", -1 }, { "LegBR", 1 } }
local splash: (any, Snake, number, number) -> ()
function Dragon.finish(o: any, b: any, dt: number)
	local e: Snake = b.snake or build(b)
	b.snake = e
	local s, H, own, info = b.s, b.homes, b.own, b.info
	local base: CFrame = b.base
	for k, v in DEFAULT do -- поза могла чего-то не назвать
		o[k] = if o[k] == nil then v else o[k]
	end
	e.ring = max(0, e.ring - dt / 0.7)
	local W = ease(e.ring)
	local fast = clamp(info.speed / Dragon.run, 0, 1)
	local arc: number, alpha: number = own.arc or 0, own.alpha or 0 -- петля: сколько её в позе и какой угол прошла грудь
	local R: number = (own.radius or 9) * s

	-- Голова и грудь.
	local turn = b.spin[1]
	local bank = o.bank + clamp(info.speed * b.spin[2] * 0.0046, -0.42, 0.42) * (1 - arc)
	local round = alpha * arc
	local function up(a: number, yaw: number, roll: number, ahead: number): CFrame -- ahead: сколько studs эта кость впереди груди, на петле она дальше по кольцу
		a = a * (1 - arc) + arc * (round + ahead / R)
		return A(0, yaw, 0) * A(a, 0, 0) * A(0, 0, roll)
	end
	local look = o.ly + clamp(turn * 0.13, -0.5, 0.5)
	-- Подплывает к игроку: шею поднял и отвёл в другую сторону, морда проходит мимо него, а не сквозь.
	local guest: Vector3? = own.guest
	local shy = if guest then ease((19 - guest.Magnitude) / 6) * ease((1.2 - guest.Z) / 3) else 0
	e.shy = (e.shy or 0) + (shy - (e.shy or 0)) * (1 - exp(-dt * 12))
	if guest and shy < 0.05 then
		e.from = if guest.X > 0 then 1 else -1
	end
	local dodge: number = e.shy
	look += 1.05 * dodge * (e.from or own.side or -1)
	-- Волна начинается с головы: шея изгибается раньше спины, вбок и вверх, а морда почти держит путь.
	local lead0 = (o.wv or 0) * (1 - arc)
	local function wag(ahead: number, side: number, high: number): (number, number)
		local x = TAU * ((own.wave or 0) + ahead / WAVE)
		return lead0 * side * sin(x), lead0 * high * cos(x)
	end
	local y1, p1 = wag(1.2, 0.08, 0.05)
	local y2, p2 = wag(3, 0.24, 0.17)
	local y3, p3 = wag(5.2, 0.32, 0.22)
	local y4, p4 = wag(8, 0.18, 0.12)
	local ways: { [string]: CFrame } = {
		Chest = up(o.cp + p1, 0.12 * look + y1, bank, 1.2 * s), Neck = up(o.np + p2 + 0.35 * dodge, 0.35 * look + y2, bank * 0.9, 3 * s),
		Neck2 = up(o.mp + p3 + 0.55 * dodge, 0.7 * look + y3, bank * 0.6 + 0.4 * o.lt, 5.2 * s), Head = up(o.hp + p4 - 0.1 * dodge, look + y4, bank * 0.3 + o.lt, 8 * s),
	}
	local function head(n: string): CFrame
		local w = ways[n]
		local r = frame(w.LookVector, w.UpVector) * e.back[n]
		return if W > 0 then r:Lerp(CFrame.identity, W) else r
	end
	local chest = ways.Chest
	local rot: { [string]: CFrame } = { Body = frame(chest.LookVector, chest.UpVector) * e.back.Body }
	if W > 0 then
		rot.Body = rot.Body:Lerp(CFrame.identity, W)
	end
	local at = V3(o.bx - 1.3 * dodge * (e.from or own.side or -1), o.h, o.bz) * s
	if arc > 0 then
		at = at:Lerp(V3(0, (own.deck or o.h) * s + R * (1 - cos(alpha)), o.bz * s - R * sin(alpha)), arc)
	end
	-- Касание: тело досаживается к снегу и гасит пад, а не останавливается об него.
	local up = info.up or 0
	if up > 0.05 then
		e.fall, e.hit, e.high = clamp(-(info.vy or 0), 0, 52), 0, base.Y
	elseif e.fall > 0 then
		e.hit += if e.hit > 0 then dt else max(0.001, dt - max(0, e.high - base.Y) / e.fall)
		at -= V3(0, e.fall * e.hit * exp(-e.hit / 0.115), 0)
		if e.hit > 1 then
			e.fall = 0
		end
	end
	at = at:Lerp(H.Body, W)

	-- Хребет: каждая кость тянется за той, что перед ней, и заодно возвращается к своей форме.
	local root = at + rot.Body * (H.Spine1 - H.Body)
	local J = base * root
	if not e.at or (J - (e.at :: Vector3)).Magnitude > 16 then -- только появился или его переставили
		local shift = if e.at then J - (e.at :: Vector3) else Vector3.zero
		for i, n in SPINE do
			e.p[i] = if e.at then e.p[i] + shift else J + base:VectorToWorldSpace((if i == 9 then H[n] + TIP * s else H[SPINE[i + 1]]) - H.Spine1)
			e.d[i], e.u[i] = e.d[i] or base:VectorToWorldSpace(e.dir[n]), base:VectorToWorldSpace(BACK[i].Unit)
		end
	end
	-- Прыгнул: спина под седоком поднимается вместе с грудью, вытягивается один хвост.
	local rise = (J.Y - (e.at or J).Y) * (1 - arc)
	for i, k in { 1, 0.85, 0.5, 0.2 } do
		e.p[i] += V3(0, rise * k, 0)
	end
	e.at = J
	local floor = if own.under then -1e9 else base.Y - (info.up or 0)
	if J.Y < floor + 0.3 * s then -- вылезает из сугроба
		floor = -1e9
	end
	local stiff = dt * o.hold * (1 - W)
	local from, was = J, -base:VectorToWorldSpace(chest.LookVector)
	local sun = base:VectorToWorldSpace(chest.UpVector)
	local lag = 1 - exp(-dt * max(6, info.speed * 1.1))
	local lead = bank
	local q = J
	-- Волна бежит без разрывов: после прыжка Kit начинает шаг заново, а тело плывёт дальше.
	local gone = (b.phase - e.seen) % 1
	e.seen = b.phase
	e.wave = (e.wave + (if up > 0.05 then 1.5 * dt elseif gone < 0.2 then min(gone, 3 * dt) else 0)) % 1 -- в воздухе шагов нет, а тело плывёт
	own.wave = e.wave
	for i, n in SPINE do
		local L = e.long[i]
		local d = e.p[i] - from
		d = if d.Magnitude > 1e-3 then d.Unit else e.d[i]
		local t: Vector3 = o["t" .. i] or Vector3.zero
		local goal = base:VectorToWorldSpace(V3(sin(t.X) * cos(t.Y), sin(t.Y), cos(t.X) * cos(t.Y)))
		d = slerp(d, goal, 1 - exp(-if i <= 2 then max(stiff, 14 * dt * (1 - W)) elseif i == 3 then max(stiff, 6 * dt * (1 - W)) else stiff * (1 + (o.whip or 0) * (i - 3) * max(0, 0.7 - d:Dot(goal))))) -- под седоком спина держит себя, дальше тянется следом
		-- Спина не ломается: между соседними костями не больше, чем гнётся змея.
		local most = (if i == 1 then 1.15 else 1.0) + 2.2 * W
		local bend = math.acos(clamp(was:Dot(d), -1, 1))
		if bend > most then
			d = slerp(was, d, most / bend)
		end
		if arc > 0 then -- на петле тело едет по кругу, как поезд по рельсам
			local a = alpha - (e.far[i] + L / 2) / R
			a = if own.open then a * own.open else max(0, a)
			d = slerp(d, base:VectorToWorldSpace(V3(0, -sin(a), cos(a))), arc)
		elseif from.Y + d.Y * L < floor + THICK[i] * s then
			local y = clamp((floor + THICK[i] * s - from.Y) / L, -0.95, 0.95)
			local flat = V3(d.X, 0, d.Z)
			flat = if flat.Magnitude > 1e-3 then flat.Unit else base:VectorToWorldSpace(V3(0, 0, 1))
			d = flat * sqrt(1 - y * y) + V3(0, y, 0)
		end
		e.d[i] = d
		e.p[i] = from + d * L
		from, was = e.p[i], d
		-- Волна поверх: вбок и вверх со сдвигом, хвост чертит спираль.
		local bed = UPWARD:Cross(d)
		bed = if bed.Magnitude > 0.1 then bed.Unit else base.RightVector
		local x = TAU * (e.wave - (e.far[i] + L / 2) / (WAVE * s))
		local wa, wb = o.wa * WIDE[i] * sin(x), o.wb * HIGH[i] * cos(x)
		local out = d * cos(wa) * cos(wb) + bed * sin(wa) + d:Cross(bed) * sin(wb)
		if arc < 0.5 and q.Y + out.Y * L < floor + THICK[i] * s then
			out = V3(out.X, clamp((floor + THICK[i] * s - q.Y) / L, -0.95, 0.95), out.Z)
		end
		out = out.Unit
		q += out * L
		-- Хребет смотрит вверх, на петле внутрь круга, в повороте кренится позже плеч.
		local axis = (if i == 1 then -base:VectorToWorldSpace(chest.LookVector) else e.out[i - 1]):Cross(out)
		local turned = if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.asin(clamp(axis.Magnitude, -1, 1))) * sun else sun
		local level = (1 - arc) * (1 - out.Y * out.Y)
		sun = turned * (if arc > 0.5 then 1 else 0.25) + UPWARD * level
		sun = (sun - out * sun:Dot(out)).Unit
		e.roll[i] += (lead - e.roll[i]) * lag
		lead = e.roll[i]
		e.out[i], e.u[i] = out, sun
		local spine = if W > 0 then sun:Lerp(base:VectorToWorldSpace(BACK[i].Unit), W) else sun
		rot[n] = base.Rotation:Inverse() * (frame(out, spine) * A(0, 0, -e.roll[i] * (1 - arc)) * e.back[n])
	end

	-- Кости: свой поворот каждой относительно той, что выше.
	o.Body = euler(rot.Body)
	local last = rot.Body
	for _, n in HEAD do
		local w = head(n)
		o[n] = euler(last:Inverse() * w)
		last = w
	end
	last = rot.Body
	local spot, hips = root, Vector3.zero
	for i, n in SPINE do
		-- Сустав не быстрее мышцы: разворачиваясь из кольца, хвост иначе перекручивался за кадр.
		local now, old = last:Inverse() * rot[n], e.r[i]
		if old then
			local _, a = (old:Inverse() * now):ToAxisAngle()
			if abs(a) > 20 * dt then
				now = Kit.turn(old, now, 20 * dt / abs(a))
				rot[n] = last * now
			end
		end
		e.r[i] = now
		o[n] = euler(now)
		last = rot[n]
		if i == 7 then
			hips = spot
		end
		spot += rot[n] * (e.dir[n] * e.long[i])
	end

	-- Задние лапы: стоят в снегу, в полёте гребут и тянутся следом.
	local body = rot.Spine7
	local line = body * e.back.Spine7:Inverse() -- вправо, вверх, назад
	local still = if (own.slope or 0) < 0.2 and info.speed < 3 and floor > -1e8 and (info.up or 0) < 0.6 and arc < 0.3 and W < 0.6 then 1 else 0
	e.stand += clamp(still - e.stand, -dt / 0.26, dt / 0.24)
	local stand = ease(e.stand)
	local _, yaw = base:ToEulerAnglesYXZ()
	local face = math.atan2(line.ZVector.X, line.ZVector.Z)
	for j, leg in LEGS do
		local name, side = leg[1] :: string, leg[2] :: number
		local h0, k0, a0 = H[name .. "1"], H[name .. "2"], H[name .. "3"]
		local v1, v2 = k0 - h0, a0 - k0
		local hip = hips + body * (h0 - H.Spine7)
		local n = body * v1:Cross(v2)
		local beat = TAU * (e.wave + 0.5 * (j - 1))
		local row = 0.35 + 0.65 * fast
		local trail = line * (V3(0.55 * side, -1.5 - 0.5 * row * cos(beat), 2.5 + 0.9 * row * sin(beat)) * s)
		local foot = e.foot[j]
		local under = base * (hip + line * V3(0.9 * side * s, 0, -0.35 * s))
		local spread = V3(under.X, floor, under.Z)
		if not foot then
			foot = { p = spread, from = spread, yaw = yaw + face, yaw0 = yaw + face, u = 1, r = {} }
			e.foot[j] = foot
		end
		if stand < 0.05 then
			foot.p, foot.from, foot.yaw, foot.yaw0, foot.u = spread, spread, yaw + face, yaw + face, 1
		elseif foot.u < 1 then
			foot.u = min(1, foot.u + dt / 0.2)
			foot.p, foot.yaw = foot.from:Lerp(spread, ease(foot.u)), foot.yaw0 + Kit.near(yaw + face - foot.yaw0) * ease(foot.u)
		elseif ((foot.p - spread).Magnitude > 0.9 * s or abs(Kit.near(foot.yaw - yaw - face)) > 0.45) and (not e.foot[3 - j] or e.foot[3 - j].u >= 1) then
			foot.from, foot.yaw0, foot.u = foot.p, foot.yaw, 0
		end
		local hop = sin(pi * foot.u) * 0.7 * s
		local sole = base:PointToObjectSpace(V3(foot.p.X, max(floor, -1e6), foot.p.Z)) + V3(0, a0.Y + hop, 0)
		local goal = trail:Lerp(sole - hip, stand)
		local r1, r2 = limb(v1, v2, goal, n)
		-- Лапа: на снегу ровно, в полёте пальцы назад.
		local home = e.back.Spine7:Inverse()
		local flat = A(0, foot.yaw - yaw - math.atan2(home.ZVector.X, home.ZVector.Z), 0)
		local drift = line * A(1.15 + 0.35 * row * sin(beat - 0.9), 0, 0) * home:Inverse()
		local toes = if stand <= 0 then drift elseif stand >= 1 then flat else drift:Lerp(flat, stand)
		-- Сустав не быстрее мышцы.
		local now = { body:Inverse() * r1, r2, (r1 * r2):Inverse() * toes }
		local old = foot.r
		if old[1] then
			for m, r in now do
				local _, a = (old[m]:Inverse() * r):ToAxisAngle()
				if abs(a) > 10.5 * dt then
					now[m] = Kit.turn(old[m], r, 10.5 * dt / abs(a))
				end
			end
		end
		foot.r = now
		for m, r in now do
			o[name .. m] = euler(r)
		end
	end
	-- Передние прижаты к груди и держат жемчужину.
	for _, side in { -1, 1 } do
		local l = if side < 0 then "L" else "R"
		o["LegF" .. l .. "1"] = V3(-0.25 * o.paw, 0.2 * o.paw * side, 0)
		o["LegF" .. l .. "2"] = V3(0.35 * o.paw, 0, 0)
		local stream = ease(fast) + 0.6 * arc
		o["Whisk" .. l .. "1"] = (o["Whisk" .. l .. "1"] or Vector3.zero) + V3(0.1 * sin(b.t * 2.1 + side), -side * (0.55 * stream + 0.08 * sin(b.t * 1.7 + side)), 0)
		o["Whisk" .. l .. "2"] = (o["Whisk" .. l .. "2"] or Vector3.zero) + V3(0.15 * sin(b.t * 2.1 + side - 0.8), -side * (0.5 * stream + 0.12 * sin(b.t * 1.7 + side - 0.8)), 0)
		o["Ear" .. l] = (o["Ear" .. l] or Vector3.zero) + V3(0, 0, side * 0.5 * o.fold)
	end

	-- Своё покачивание Kit здесь лишнее: место тела уже посчитано.
	o.roll = -clamp(b.spin[3] * 0.085 * fast, -0.24, 0.24)
	o.bend = -clamp(b.spin[3] * (0.05 + 0.03 * fast), -0.22, 0.22)
	o.yaw, o.pitch, o.arch, o.neck, o.nose, o.look, o.tilt = 0, 0, 0, 0, 0, 0, 0
	local move = at - H.Body
	o.x, o.y, o.z = move.X / s, move.Y / s, move.Z / s
	splash(b, e, floor, dt)
end

-- Точка на спине. x: сколько studs от начала второй кости к хвосту. Вправо, вверх от снега, назад.
local function bone(b: any, i: number): CFrame
	local n = SPINE[i]
	local c = Kit.bone(b, n)
	return CF(c.Position) * (c.Rotation * b.snake.back[n]:Inverse())
end
local function ride(b: any, x: number): CFrame
	local i = 2
	while i < 8 and x > b.snake.long[i] do
		x -= b.snake.long[i]
		i += 1
	end
	local now = bone(b, i)
	local L = b.snake.long[i]
	local mate = bone(b, if x < L / 2 then i - 1 else i + 1)
	local w = abs(x / L - 0.5) -- у сустава поровну от двух костей
	local d, u = now.ZVector:Lerp(mate.ZVector, w).Unit, now.YVector:Lerp(mate.YVector, w).Unit
	local r = u:Cross(d).Unit
	return CFrame.fromMatrix(now.Position + now.ZVector * x + u * 1.3 * b.s, r, d:Cross(r), d)
end
function Dragon.chair(b: any): CFrame
	return if b.snake then ride(b, 0.7 * b.s) else CF(Dragon.seat * b.s)
end
-- Последние шипы гривы: один с груди, другой со спины, поэтому среднее.
function Dragon.rest(b: any, side: number): Vector3
	if not b.snake then
		return V3(0.55 * side, 6, -1.2) * b.s
	end
	local s = b.s
	local c = Kit.bone(b, "Chest")
	local f = CF(c.Position) * (c.Rotation * b.snake.back.Chest:Inverse())
	local one = f * (V3(-0.55 * side, 1.5, -2.05) * s) -- у груди рамка смотрит вперёд
	return one:Lerp(bone(b, 1) * (V3(0.55 * side, 1.25, 1.45) * s), 0.5)
end

---------------------------------------------------------------------------
-- Лежит, плывёт, прыгает
---------------------------------------------------------------------------
-- Хвост калачиком с дальней от игрока стороны: перед камерой ему не место.
local COIL = { 0.55, 1.1, 1.65, 2.15, 2.5, 2.75, 2.9 }
local function coil(o: Kit.Pose, side: number, w: number)
	for n = 3, 9 do
		o["t" .. n] = (o["t" .. n] :: Vector3):Lerp(V3(-side * COIL[n - 2], if n == 9 then 0.25 else 0, 0), w)
	end
end
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	throne(o)
	local t = i.t
	local breath = sin(t * 1.3)
	o.h += 0.12 * breath
	o.cp += 0.03 * breath
	o.np += 0.05 * sin(t * 1.3 - 0.5) + 0.06 * sin(t * 0.55)
	o.hp += 0.05 * sin(t * 0.8 + 1) - 0.04 * breath
	o.ly, o.lt = 0.3 * sin(t * 0.47) + 0.16 * sin(t * 1.1 + 2), 0.08 * sin(t * 0.6 + 1)
	o.fold = 0.3 * max(0, sin(t * 0.9)) ^ 6
	o.paw = 0.25 * (1 + breath)
	lay(o, LAZY)
	coil(o, i.own.side or -1, 0.9) -- и стоит тоже калачиком: вытянутый хвост уходил прямо в камеру
	for n = 3, 9 do -- по кольцам медленно перекатывается волна, кончик хвоста живёт сам
		o["t" .. n] += V3(0.05 * sin(t * 1.1 - 0.7 * n), if n > 6 then 0.06 * sin(t * 1.5 - 0.6 * n) else 0, 0)
	end
	o.t8 += V3(0.2 * sin(t * 1.25), 0, 0)
	o.t9 += V3(0.45 * sin(t * 1.25 - 0.9), 0.1 * sin(t * 2.5), 0)
end
function P.swim(o: Kit.Pose, p: number, i: Kit.Info)
	throne(o)
	p = i.own.wave or p
	local v = clamp(i.speed / Dragon.run, 0, 1)
	local dash = clamp(i.accel / 30, 0, 1)
	o.h = 4.9 - 0.35 * v + 0.3 * cos(TAU * p) * (0.4 + 0.6 * v)
	o.wv = 0.55 + 0.45 * v
	o.bx = 0.22 * sin(TAU * (p - 0.1)) -- плечи и седок качаются следом за шеей
	o.bank = 0.09 * sin(TAU * (p + 0.04)) * (0.5 + 0.5 * v)
	o.cp = 0.62 - 0.34 * v + 0.05 * cos(TAU * (p + 0.12)) + 0.1 * dash
	o.np = 0.85 - 0.38 * v
	o.mp = 0.05
	o.hp = -0.12 - 0.05 * v
	o.ly, o.lt = 0, 0.08 * sin(TAU * (p + 0.25))
	o.wa, o.wb = 0.55 + 0.45 * v, 0.5 + 0.5 * v
	o.hold = 2.2
	o.whip = 1.6 -- калачик раскрывается с кончика: хвост уходит вбок и назад, мимо камеры
	o.fold = 0.5 * v
	o.paw = 0.5 + 0.4 * sin(TAU * p)
	o.jaw = 0.05 + 0.12 * dash
	lay(o, FLOAT)
end
function P.air(o: Kit.Pose, p: number, i: Kit.Info)
	P.swim(o, p, i)
	local u = i.own.leap or 0.5
	local rise = clamp(i.vy * 0.016, -0.55, 0.6)
	o.h = 4.7 + keys({ { 0, -0.7 }, { 0.15, 0.3 }, { 0.6, 0.3 }, { 1, 1.7 } }, u) -- к земле тело поднимается над брюхом: есть куда досесть
	o.cp += rise
	o.np += 0.8 * rise
	o.mp += 0.7 * rise
	o.hp += 0.55 * rise - 0.1 * hill(u, 0.55, 0.8, 0.9, 1.1)
	o.hold = 1.4
	o.paw = 0.5 + 0.9 * hill(u, 0.1, 0.35, 0.6, 1)
	-- Гребок: тело сжалось волной и толкнулось, лапы прижаты, грива легла.
	local push = hill(i.own.flap or 9, 0, 0.13, 0.2, 0.55)
	o.wa += 0.5 * push
	o.wb += 0.55 * push
	o.np += 0.14 * push
	o.hp -= 0.1 * push
	o.paw -= 0.4 * push
	o.jaw = 0.05 + 0.35 * hill(u, 0.02, 0.12, 0.3, 0.5)
	o.fold = 0.4 - 0.7 * hill(u, 0.5, 0.75, 1, 1.3)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	if i.speed > 6 then
		P.swim(o, p, i)
	else
		P.idle(o, p, i)
	end
	o.h -= 0.7
	o.cp += 0.12
end

---------------------------------------------------------------------------
-- Посадка: волна спины
---------------------------------------------------------------------------
local STEP, BOTH, TOSS, SAT = 0.34, 0.5, 0.86, 1.14 -- первая нога на спине, вторая, волна подбросила, сел
function P.offer(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local low: number, lift: number, sink: number = own.low or 0, own.up or 0, own.sink or 0
	P.idle(o, p, i)
	local calm = 1 - max(low, lift, sink)
	o.h = 5 + (o.h - 5) * calm - 3.3 * low + 1.1 * lift - 0.7 * sink
	o.bx = 1.5 * side * low
	o.cp += 0.22 * low - 0.1 * lift
	o.np += 0.1 * low
	o.hp += 0.05 * low + 0.1 * lift
	o.ly = o.ly * calm - side * (1.25 * own.glance) -- смотрит через плечо
	o.lt = o.lt * calm + side * 0.2 * own.glance
	o.hold = 9
	o.t1 = V3(side * 0.1 * low, -0.12 + 0.12 * low - 0.3 * lift, 0)
	o.t2 = V3(0.5 - 0.5 * low + side * 0.05 * low, -0.42 + 0.42 * low - 0.35 * lift, 0)
	o.t3 += V3(0, 0.2 * low - 0.1 * lift, 0)
	o.t9 += V3(0, 0.35 * lift, 0)
	coil(o, side, own.coil or 0)
	o.fold = 0.5 * low
end
Dragon.board = { long = 1.45, root = 0.3, free = 1.1, sat = SAT, weight = 8, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.low = hill(t, 0, 0.26, BOTH + 0.02, TOSS - 0.06)
	own.up = hill(t, BOTH + 0.04, TOSS, TOSS + 0.02, SAT + 0.04)
	own.sink = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.12, SAT + 0.3)
	own.glance = hill(t, 0.02, 0.28, TOSS - 0.1, SAT)
	own.coil = ease(t / 0.3)
	return "offer", 0.12
end }
function Dragon.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local sitting = Saddle.sit(one)
	local s = table.clone(sitting)
	local o: any = { step = true }
	local z0 = Dragon.seat.Z * b.s
	local start = V3(-(Dragon.wide + 1.05), 0, z0)
	local q = Kit.seat(b)
	local mid = V3(-one.side * q.X, q.Y, q.Z) -- спина под ногами, с левого бока
	if t < TOSS or not one.deck then
		one.deck = mid
	end
	local sit = sitting.hip * k + V3(0, st, 0)
	local ride = hill(t, BOTH - 0.1, BOTH + 0.06, TOSS - 0.06, TOSS + 0.06) -- спина под ногами поехала вверх: таз отстал, колени приняли, руки ловят равновесие
	local tip, late = ride * sin((t - BOTH + 0.06) * 14.5), ride * sin((t - BOTH) * 14.5)
	local crouch = 0.3 * hill(t, STEP, BOTH, BOTH + 0.06, TOSS) + 0.3 * hill(t, BOTH + 0.02, BOTH + 0.14, BOTH + 0.18, TOSS + 0.02) + 0.22 * hill(t, TOSS - 0.14, TOSS - 0.04, TOSS - 0.02, TOSS + 0.08)
	local go = ease((t - 0.1) / (STEP - 0.08))
	local hip = (start + V3(0.95 * go, st - 0.25 * hill(t, 0.16, 0.3, 0.32, 0.46), 0)):Lerp(mid + V3(-0.08, st - crouch * k, 0.06), ease((t - STEP + 0.06) / 0.24))
	hip += V3(-0.3 * tip, 0, 0.12 * late) * min(k, 1)
	local v = clamp((t - TOSS) / (SAT - TOSS), 0, 1)
	if v > 0 then -- волна ушла вниз, он ещё летит
		local off: Vector3 = one.deck + V3(-0.08, st - 0.1 * k, 0.06)
		hip = off:Lerp(sit, ease(v)) + V3(0, 1.5 * v * (1 - v), 0)
	end
	local yaw = -pi / 2 * (1 - ease((v - 0.05) / 0.8))
	local settle = ease((t - SAT + 0.06) / 0.26)
	local surf = hill(t, BOTH - 0.06, BOTH + 0.1, TOSS - 0.08, TOSS + 0.1)
	local thump = hill(t, SAT - 0.02, SAT + 0.08, SAT + 0.1, SAT + 0.28)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = V3(0.34 * hill(t, 0.14, 0.3, STEP, BOTH + 0.04) + 0.12 * surf + 0.3 * tip, yaw, 0.16 * late):Lerp(sitting.lean, settle)
	s.back = V3(0.16 * hill(t, 0.1, 0.28, STEP, BOTH) + 0.14 * surf - 0.1 * hill(v, 0.1, 0.4, 0.5, 0.9) - 0.36 * late, 0.16 * tip, -0.2 * late):Lerp(sitting.back, settle) + V3(0.2 * thump, 0, 0)
	s.look = V3(yaw + 0.5 * surf, -0.4 * hill(t, 0.08, 0.22, STEP, BOTH) + 0.08 * surf, 0):Lerp(sitting.look, settle)
	for side = -1, 1, 2 do
		local any: any = s
		local key, toe = if side < 0 then "lf" else "rf", if side < 0 then "lt" else "rt"
		local to = (sitting :: any)[key]
		local goal = V3(to.X * side, to.Y, to.Z) * k
		local home = start + V3(0, 0, 0.42 * side * k) -- лицом к боку: левая нога ближе к голове дракона
		local put = mid + V3(-0.05 * side, 0.04, 0.55 * side * k)
		local when = if side < 0 then STEP else BOTH
		local u = ease((t - when + 0.22) / 0.22)
		local p = home:Lerp(put, u) + V3(-0.25, 0.75, 0) * sin(pi * u) ^ 1.2 * (if side < 0 then 1 else 0.75)
		if v > 0 then
			local off: Vector3 = one.deck + V3(-0.05 * side, 0.04, 0.55 * side * k)
			p = off:Lerp(goal, ease(v / 0.95)) + V3(0.85 * side, 0.55, 0) * hill(v, 0, 0.4, 0.5, 1) -- ноги врозь над спиной
		end
		any[key] = V3(p.X * side, p.Y, p.Z) / k
		any[toe] = V3(-yaw * side, 0.35 * sin(pi * u) + 0.4 * hill(v, 0, 0.3, 0.6, 1), 0):Lerp((sitting :: any)[toe], ease((v - 0.4) / 0.6))
	end
	-- Ближняя рука на гриве, пока лезет; на волне держит равновесие, как на доске.
	local free = V3(0.4, -1.3, -0.35)
	local wing = V3(1.15, 0.45 + 0.75 * tip, -0.2 + 0.7 * late)
	local wing2 = V3(1.15, 0.45 - 0.75 * tip, -0.2 + 0.7 * tip)
	local open = hill(t, BOTH - 0.04, BOTH + 0.12, SAT - 0.16, SAT + 0.06)
	s.lh, s.rh = free:Lerp(wing, open), free:Lerp(wing2, max(open, hill(t, 0.12, 0.3, BOTH, TOSS)))
	local g = Dragon.rest(b, one.side)
	local mane = V3(-one.side * g.X, g.Y, g.Z)
	local grab = ease((t - SAT + 0.1) / 0.16)
	o.lh = if grab > 0 then { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab } else { at = mane, n = V3(-0.5, 0.85, 0), w = hill(t, 0.14, 0.3, BOTH - 0.04, BOTH + 0.08) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = ease((t - SAT + 0.06) / 0.16) }
	local base: CFrame = one.goal
	if t > STEP and not one.hits.step then
		one.hits.step = true
		tools.hear(base.Position, "tok", 0.7, 0.4)
	end
	if t > BOTH + 0.06 and not one.hits.wave then
		one.hits.wave = true
		tools.hear(base.Position, "jump", 0.75, 0.5)
		Fx.burst(base * CF(one.side * 1.2, 0.2, 0.5), 10, Dragon.SPRAY)
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: горка
---------------------------------------------------------------------------
local PUSH, EDGE, FEET = 0.24, 0.66, 0.87 -- поехал, кончилась горка, на снегу
local CHUTE = { { 0.1, -0.12 }, { 0.72, -0.34 }, { 1.38, -0.42 }, { 0.75, -0.04 }, { 0, 0.1 }, { -0.35, 0.45 }, { -0.5, 0.15 }, { -0.3, 0.05 }, { 0.2, 0.5 } }
function P.chute(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.side or -1
	local w: number = own.slope or 0
	P.idle(o, p, i)
	local was = {}
	for n = 1, 9 do
		was[n] = o["t" .. n]
	end
	lay(o, CHUTE, side)
	for n = 1, 9 do
		o["t" .. n] = (was[n] :: Vector3):Lerp(o["t" .. n], w * (if n > 1 then 1 - (own.pull or 0) else 1)) -- pull: седок слетел, горка отъезжает назад, от него
	end
	o.hold = 4 + 16 * hill(own.off or 0, 0, 0.1, 0.7, 1.15)
	o.h += 0.25 * w + 0.3 * (own.kick or 0)
	o.ly = o.ly * (1 - w) - side * 1.35 * (own.glance or 0)
	o.lt = o.lt * (1 - w) + side * 0.22 * (own.glance or 0)
	o.cp += 0.08 * w - 0.35 * (own.nod or 0)
	o.np -= 0.3 * (own.nod or 0)
	o.hp -= 0.3 * (own.nod or 0)
	o.fold = 0.6 * (own.nod or 0)
end
Dragon.leave = { long = 1.2, off = PUSH, feet = FEET, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side, own.off = one.side, t
	own.slope = ease(t / 0.3)
	own.pull = 0.8 * ease((t - EDGE - 0.03) / 0.45)
	own.kick = hill(t, EDGE - 0.06, EDGE + 0.1, EDGE + 0.14, EDGE + 0.4)
	own.glance = ease((t - 0.16) / 0.3)
	own.nod = 0
	return "chute", 0.1
end }
local SPOT = V3(9.4, 0, 1.6)
local function aside(one: any): number
	return clamp((one.free or 99) - 1, 5.6, SPOT.X)
end
function Dragon.spot(one: any): CFrame
	return CF(aside(one) * one.side, 0, SPOT.Z) * A(0, -one.side * pi / 2, 0)
end
function Dragon.slide(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local X = -aside(one)
	local sitting = Saddle.sit(one)
	local s = table.clone(sitting)
	local o: any = { step = true }
	local function on(x: number): (Vector3, Vector3) -- место на горке и куда она ведёт, с левого бока
		local c = ride(b, x)
		return V3(-one.side * c.X, c.Y, c.Z), V3(-one.side * c.ZVector.X, c.ZVector.Y, c.ZVector.Z)
	end
	-- Оттолкнулся и едет всё быстрее.
	local far = (b.snake.long[2] + b.snake.long[3]) * (if X > -6 then 0.72 else 0.84)
	local x0 = 0.7 * b.s
	local u = clamp((t - PUSH + 0.04) / (EDGE - PUSH + 0.04), 0, 1)
	local run = u * u * (1.6 - 0.6 * u)
	local p, way = on(x0 + (far - x0) * run)
	local seat = p + V3(0, one.low + 0.02, 0)
	local turned = ease((t - 0.06) / 0.28)
	local hip = (sitting.hip * k + V3(0, st, 0)):Lerp(seat, ease(t / 0.2))
	local goal = V3(X, st, SPOT.Z)
	if t >= EDGE or not one.edge then
		if not one.edge then
			one.edge, one.edgeT = nil, t
		end
	end
	if t < EDGE then
		one.cliff, one.fling = hip, if one.cliffWas and t > (one.cliffT or 0) then (hip - one.cliffWas) / (t - one.cliffT) else Vector3.zero
		one.cliffWas, one.cliffT = hip, t
	else
		-- Слетел с края: та же скорость, что на горке, ноги вперёд, встал и прошёл шаг.
		local from: Vector3 = one.cliff or hip
		local long = FEET - EDGE
		local w = clamp((t - EDGE) / long, 0, 1)
		local stop = V3(X + 0.75, st - 0.25, SPOT.Z)
		hip = from:Lerp(stop, w) + V3(0, 1.1 * w * (1 - w), 0) + (one.fling * long - (stop - from) - V3(0, 1.1, 0)) * w * (1 - w) ^ 2 -- с края сходит с той скоростью, с какой ехал
		local late = max(0, t - FEET)
		hip += (stop - from) / long * V3(1, 0, 1) * late * exp(-late / 0.06)
		hip = hip:Lerp(goal, ease((t - FEET - 0.04) / 0.24))
	end
	local squat = hill(t, FEET - 0.01, FEET + 0.07, FEET + 0.08, FEET + 0.24)
	hip -= V3(0, 0.3 * squat * k, 0)
	-- Лицом туда, куда едет: влево и немного назад, потом прямо от дракона.
	local yaw = pi / 2 * turned + 0.25 * hill(t, 0.2, 0.4, EDGE - 0.1, EDGE + 0.1)
	local glide = hill(t, 0.12, 0.32, EDGE, FEET)
	local wind = ease((t - EDGE + 0.04) / 0.14)
	s.hip = (hip - V3(0, st, 0)) / k
	s.lean = sitting.lean:Lerp(V3(-0.42 * glide + 0.3 * wind * (1 - ease((t - FEET) / 0.2)) + 0.12 * squat, yaw, 0), ease(t / 0.2))
	s.back = sitting.back:Lerp(V3(0.3 * glide * (1 - wind) + 0.3 * squat, 0.1 * glide * sin(t * 14), 0), ease(t / 0.2))
	s.look = sitting.look:Lerp(V3(yaw, 0.12 * glide - 0.3 * hill(t, EDGE - 0.1, EDGE + 0.06, FEET, FEET + 0.14), 0), ease(t / 0.18))
	local front, right = V3(-sin(yaw), 0, -cos(yaw)), V3(cos(yaw), 0, -sin(yaw))
	local slope = V3(way.X, way.Y, way.Z)
	for w = -1, 1, 2 do
		local any: any = s
		local key, toe = if w < 0 then "lf" else "rf", if w < 0 then "lt" else "rt"
		local a = (sitting :: any)[key]
		local q = V3(a.X * w, a.Y, a.Z) * k
		-- Правая переезжает через спину вперёд, обе вытянуты по горке.
		if w > 0 then
			q = q:Lerp(sitting.hip * k + V3(0.25, st + 0.5 * k, -1.5 * k), hill(t, 0.02, 0.16, 0.17, 0.3))
		end
		local lay_ = hip + (slope.Unit * 1.55 + V3(0, 0.05 + 0.25 * (1 - wind), 0)) * k + right * 0.34 * w * k
		q = q:Lerp(lay_, ease((t - (if w < 0 then 0.06 else 0.14)) / 0.2))
		local plant = V3(X + 0.75, 0, SPOT.Z) + (right * 0.4 * w + front * (if w < 0 then 0.45 else 0.1)) * k
		q = q:Lerp(plant, ease((t - EDGE + 0.02) / (FEET - EDGE - 0.02)))
		local done = V3(X, 0, SPOT.Z) + right * 0.4 * w * k
		local c = clamp((t - (if w > 0 then FEET + 0.02 else FEET + 0.12)) / 0.17, 0, 1)
		q = q:Lerp(done, ease(c)) + V3(0, 0.28 * sin(pi * c), 0)
		any[key] = V3(q.X * w, q.Y, q.Z) / k
		any[toe] = (sitting :: any)[toe]:Lerp(V3(-yaw * w, 0.5 * glide * (1 - wind) + 0.35 * sin(pi * c), 0), ease(t / 0.18))
	end
	-- Руки вверх, как на горке.
	local whee = hill(t, 0.2, 0.36, EDGE + 0.04, FEET + 0.1)
	local drop = ease((t - FEET) / 0.22)
	local rest = V3(0.38, -1.4, -0.2)
	s.lh = s.lh:Lerp(V3(0.7, 1.4, -0.35), whee):Lerp(rest, drop)
	s.rh = s.rh:Lerp(V3(0.7, 1.4, -0.35), whee):Lerp(rest, drop)
	local hold = 1 - ease((t - 0.08) / 0.12)
	o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = hold }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = hold }
	if t > PUSH and not one.hits.whee then
		one.hits.whee = true
		if tools then
			tools.hear(one.at.Position, "snow_kick", 0.8, 0.5)
		end
	end
	return s, o
end

-- Кивнул, взвился и нырнул в снег: тело уходит в ту же прорубь следом за головой.
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 2.6, life = 0.8, speed = 14, smoke = true, spread = 60, gravity = 16 }
local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.7, life = 0.7, speed = 24, spread = 26, gravity = 70 }
Dragon.SPRAY = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.55, life = 0.5, speed = 13, spread = 24, gravity = 55 } :: Make.Burst
local SPRAY: Make.Burst = Dragon.SPRAY
local ARC = { { 0, 0 }, { 0.3, 0.6 }, { 0.62, 3.2 }, { 0.85, 3.6 }, { 1.08, 0 }, { 1.3, -6.5 }, { 2.4, -14 } }
function Dragon.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	local own = b.own
	local go = q.t - 0.62
	own.off = (own.off or 0) + dt
	own.slope = max(0, (own.slope or 0) - dt / 0.5)
	own.pull = min(0.8, (own.pull or 0) + 2.2 * dt) -- игрок ушёл раньше конца: горка доезжает сама
	own.nod = hill(q.t, 0.02, 0.26, 0.34, 0.66)
	own.glance = max(0, (own.glance or 0) - (if q.t > 0.4 then dt / 0.3 else 0))
	own.leap = 0.5
	if go <= 0 then
		return q.at, "chute", 0.1, false
	end
	q.v = min(30, q.v + 46 * dt)
	local curve = Kit.veer(q, dt, 4.2, go / 0.3)
	q.at = q.at * A(0, curve * dt, 0) * CF(0, 0, -q.v * dt)
	local y: number = keys(ARC, go)
	own.slope2 = ((keys(ARC, go + 0.04) :: number) - y) / 0.04 / max(6, q.v)
	if y < 1.2 and go > 0.9 then
		own.under = 1
		if not q.dug then
			q.dug, q.hole = true, q.at * CF(0, 0, -2.5)
			Fx.burst(q.hole, 14, CLOUD)
			Fx.burst(q.hole, 18, CLOD)
			tools.hear(q.at.Position, "snow_hit", 0.8, 0.6)
		end
		q.crumb = (q.crumb or 0) + dt
		if q.crumb > 0.11 and go < 2 then
			q.crumb = 0
			Fx.burst(q.hole, 5, CLOD)
		end
	end
	return q.at * CF(0, y, 0), "away", 0.14, go > 2.15
end
function P.away(o: Kit.Pose, p: number, i: Kit.Info)
	P.swim(o, p, i)
	local a = math.atan(i.own.slope2 or 0)
	o.cp, o.np, o.mp, o.hp = 0.2 + a, 0.3 + a, 0.05 + 1.05 * a, 1.05 * a
	o.hold = 0.7
	o.fold = 0.7
	o.paw = 1
end

---------------------------------------------------------------------------
-- Трюк: догнал свой хвост
---------------------------------------------------------------------------
local LONG = 5
local FLICK, GO, SNAP, LET, FLAT = 0.64, 0.86, 3.3, 4.16, 4.58 -- хвост ускользнул, прыгнул, поймал, отпустил, тело легло
local TURNS = TAU
local TEASE = { { 0.3, -0.1 }, { 0.85, -0.25 }, { 1.5, -0.1 }, { 2.05, 0.05 }, { 2.6, 0.1 }, { 3.0, 0.2 }, { 3.1, 0.2 }, { 2.9, 0.1 }, { 2.5, 0.6 } }
Dragon.trick = { long = LONG, sound = 0.02, event = "call" }
-- Угол груди на петле: разогнался, к укусу притормозил, а с хвостом в пасти замкнутое кольцо прокатилось чуть дальше и качнулось назад, как люлька.
local ROLL = { { GO, 0, 0 }, { GO + 0.4, 0.6, 2.9 }, { SNAP - 0.34, TAU - 0.78, 2.9 }, { SNAP, TAU, 1.7 }, { SNAP + 0.3, TAU + 0.27, 0 }, { SNAP + 0.62, TAU - 0.07, -0.3 }, { LET + 0.02, TAU, 0 } }
local function swirl(t: number): number
	return if t <= GO then 0 elseif t >= LET + 0.02 then TURNS else Kit.herm(ROLL, t)
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local t = (own.trick or 0) * LONG
	P.idle(o, p, i)
	local view = own.view or 1
	local calm = 1 - hill(t, 0, 0.15, LONG - 0.6, LONG - 0.1)
	local bait = hill(t, 0, 0.42, FLICK - 0.04, FLICK + 0.16)
	local crouch = hill(t, FLICK, GO - 0.08, GO - 0.04, GO + 0.14)
	local line = hill(t, FLICK - 0.02, GO - 0.02, FLAT, LONG - 0.1)
	for n = 1, 9 do
		local key = "t" .. n
		local tease = V3(view * TEASE[n][1], TEASE[n][2], 0)
		if n >= 8 then -- кончик хвоста дразнится перед носом
			tease += V3(0.35 * sin(t * 15), 0.3 * sin(t * 15 + 1), 0)
		end
		o[key] = (o[key] :: Vector3):Lerp(tease, bait):Lerp(V3(0, if n > 7 then 0.15 else 0, 0), line)
	end
	o.hold = 4 + 9 * max(bait, line)
	o.ly = o.ly * calm - view * (1.15 * hill(t, 0.06, 0.26, FLICK, FLICK + 0.1) - 0.5 * hill(t, FLICK, FLICK + 0.1, FLICK + 0.14, GO))
	o.lt = o.lt * calm + 0.3 * view * hill(t, 0.2, 0.4, 0.55, FLICK)
	o.h += -1.3 * crouch + 0.3 * bait
	o.cp += -0.35 * line - 0.25 * crouch
	o.np += -0.4 * line - 0.15 * crouch
	o.hp += 0.1 * bait + 0.2 * crouch
	o.paw = 0.25 + 0.7 * hill(t, GO, GO + 0.2, SNAP, SNAP + 0.3)
	o.fold = 0.5 * bait + 0.8 * hill(t, GO, GO + 0.15, SNAP, SNAP + 0.1) - 0.6 * hill(t, SNAP, SNAP + 0.06, LET, LET + 0.2)
	o.jaw = 0.05 + 0.45 * hill(t, GO + 0.1, GO + 0.3, SNAP - 0.06, SNAP + 0.01) + 0.18 * hill(t, SNAP, SNAP + 0.05, LET, LET + 0.03) + 0.6 * hill(t, LET - 0.02, LET + 0.05, LET + 0.25, LET + 0.5)
	-- Петля. Хвост всё время чуть впереди носа; в миг SNAP круг сжался, и пасть закрылась на нём.
	own.arc = hill(t, GO - 0.03, GO + 0.1, FLAT - 0.05, FLAT + 0.22)
	own.deck = 4.6
	local shiver = 0.03 * sin(t * 55) * exp(-max(0, t - SNAP) * 7) * hill(t, SNAP, SNAP + 0.02, LET, LET + 0.05)
	own.radius = 9.7 - 0.72 * ease((t - SNAP + 0.3) / 0.3) + 0.3 * hill(t, LET - 0.16, LET - 0.05, LET - 0.04, LET)
	own.alpha = swirl(t) + shiver
	own.open = if t > SNAP then 1 - keys({ { LET, 0 }, { LET + 0.18, 0.55 }, { LET + 0.38, 1.06 }, { FLAT, 0.98 }, { FLAT + 0.1, 1 } }, t) else nil
	own.soar = 6.2 * hill(t, GO - 0.1, GO + 0.3, SNAP - 0.1, LET)
	if t >= FLAT + 0.22 then
		own.alpha, own.arc, own.open = 0, 0, nil
	elseif t > SNAP then
		own.alpha -= TURNS -- полных оборотов не видно
	end
end
local GOLD: Make.Burst = { color = Color3.fromHex("FFE14A"), color2 = Color3.fromHex("FF6FE2"), size = 0.5, life = 0.9, speed = 17, spread = 75, gravity = 24 }
local GLINT: Make.Burst = { color = Color3.fromHex("F1C8FF"), color2 = Color3.fromHex("FF6FE2"), size = 0.34, life = 0.8, speed = 4, spread = 180, glow = 1, gravity = 3 }
local function ring(at: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.2, cos(way) * far) * A(0, way, 0) * A(1.1, 0, 0), each, o)
	end
end
function Dragon.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local t, b = u * LONG, one.body
	local own = b.own
	local base: CFrame = one.at
	local view = own.view or 1
	local point = hill(t, 0.22, 0.4, FLICK - 0.04, FLICK + 0.12)
	local duck = hill(t, FLICK, GO - 0.05, GO + 0.2, GO + 0.5)
	local fly = hill(t, GO + 0.35, GO + 0.6, SNAP - 0.25, SNAP)
	local wow = hill(t, SNAP + 0.04, SNAP + 0.16, LET - 0.1, LET + 0.06)
	local jolt = hill(t, LET - 0.02, LET + 0.06, LET + 0.1, LET + 0.34)
	local pat = hill(t, FLAT, FLAT + 0.14, LONG - 0.24, LONG - 0.02)
	local w: number = own.arc or 0
	if w <= 0 then
		own.rise = if one.lay then one.lay.now else 0
	end
	if w > 0 then -- вниз головой: наклон считается по петле, углы Эйлера тут врут
		local a: number = (own.alpha or 0) * w
		local q = Kit.seat(b)
		local k = one.doll.k
		local lift: number = own.rise or 0 -- поправку таза общая посадка считает по вертикали, на петле берётся та, что была перед прыжком
		local hip = (q.Position + q.UpVector * (one.low + 0.07 + lift) - V3(0, one.doll.d.stand, 0)) / k
		local turned = A(a, 0, 0)
		s.hip = s.hip:Lerp(hip, min(1, w * 3))
		s.lean = V3(s.lean.X * (1 - min(1, w * 3)) * (if abs(s.lean.X) < 1 then 1 else 0) - a + 0.12 * w, s.lean.Y * (1 - w), s.lean.Z * (1 - min(1, w * 3)))
		local hang: Vector3 = Dragon.hang
		for side = -1, 1, 2 do
			local any: any = s
			local f = q.Position + turned * V3(hang.X * side, hang.Y * k + 0.15, hang.Z + 0.25)
			local key = if side < 0 then "lf" else "rf"
			any[key] = (any[key] :: Vector3):Lerp(V3(f.X * side, f.Y, f.Z) / k, min(1, w * 3))
		end
	end
	s.back += V3(-0.1 * point + 0.35 * duck - 0.12 * fly - 0.1 * wow + 0.4 * jolt + 0.3 * pat, -0.35 * view * point, 0.06 * wow * sin(t * 18))
	s.look += V3(-0.9 * view * point, 0.1 * point + 0.25 * fly + 0.3 * wow - 0.25 * pat, 0.14 * wow * sin(t * 9))
	local arms = V3(0.6, 1.5, -0.25 + 0.1 * sin(t * 16))
	local arms2 = V3(0.6, 1.5, -0.25 - 0.1 * sin(t * 16))
	local near, far = if view > 0 then "rh" else "lh", if view > 0 then "lh" else "rh"
	local any: any = s
	any[near] = any[near]:Lerp(V3(0.95, 0.35 + 0.15 * sin(t * 15), -0.9), point):Lerp(arms, fly):Lerp(V3(0.75, 1.55, -0.1), wow):Lerp(V3(0.35, -0.75 + 0.3 * abs(sin(t * 11)), -1.35), pat)
	any[far] = any[far]:Lerp(arms2, fly):Lerp(V3(0.75, 1.55, -0.1), wow)
	hands[near], hands[far] = { free = max(point, fly, wow, pat) }, { free = max(fly, wow) }
	local _ = dt

	if u < 0.03 then
		own.lit = 0
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and own.lit == n - 1 then
			own.lit = n
			run()
		end
	end
	local function mouth(): CFrame
		return base * Kit.bone(b, "Head") * CF(0, -0.6 * b.s, -4 * b.s)
	end
	on(0.3, function()
		tools.hear(base.Position, "peep", 0.7, 0.4)
	end)
	on(FLICK, function()
		tools.hear(base.Position, "whoosh", 1.3, 0.5)
	end)
	on(GO, function()
		ring(base, 1.6, 9, 4, CLOD)
		ring(base, 1.4, 6, 2, CLOUD)
		tools.hear(base.Position, "jump", 0.7, 0.9)
	end)
	for j = 1, 3 do -- искры с гривы на ходу
		on(GO + 0.55 * j, function()
			Fx.burst(mouth(), 9, GLINT)
			tools.hear(base.Position, "whoosh", 0.9 + 0.12 * j, 0.45)
		end)
	end
	on(SNAP, function()
		Fx.burst(mouth(), 16, GOLD)
		ring(base, 2, 8, 2, SPRAY)
		tools.hear(base.Position, "tok", 0.6, 0.9)
		if one.own then
			Fx.shake(0.45)
		end
	end)
	on(SNAP + 0.14, function()
		tools.hear(base.Position, "glass", 1.3, 0.5)
		for j = 1, 9 do -- кольцо вспыхивает целиком
			Fx.burst(CF(b.snake.p[j]), 6, GLINT)
		end
	end)
	on(LET, function()
		Fx.burst(mouth(), 22, GOLD)
		Fx.burst(mouth(), 8, CLOUD)
		tools.hear(base.Position, "sneeze", 0.8, 0.7)
	end)
	on(FLAT - 0.1, function()
		ring(base * CF(0, 0, 9), 1.5, 7, 3, CLOD)
		tools.hear(base.Position, "land", 0.9, 0.7)
	end)
end

---------------------------------------------------------------------------
-- Снег: где волна касается земли, летит пыль
---------------------------------------------------------------------------
function splash(b: any, e: Snake, floor: number, dt: number)
	if not b.onFoot or floor < -1e8 or b.info.speed < 8 then
		return
	end
	e.spray += b.info.speed * dt
	if e.spray < 5 then
		return
	end
	e.spray = 0
	e.side = e.side % 3 + 1
	local p = e.p[e.side * 2 + 1]
	if p.Y < floor + 4 * b.s then
		local foot: any = b.onFoot
		foot("Belly", V3(p.X, floor, p.Z), 0, clamp(b.info.speed / Dragon.run, 0.2, 1))
	end
end
function Dragon.footfall(b: any, _: string, at: Vector3, power: number, tools: any)
	Fx.burst(CF(at) * A(0, b.yaw, 0) * A(0.9, 0, 0), math.ceil(3 + 4 * power), SPRAY)
	tools.hear(at, "snow_kick", 0.85, 0.06 + 0.1 * power)
end
function Dragon.flap(one: any, tools: any)
	ring(CF(one.at.X, one.at.Y - one.up, one.at.Z), 1.8, 9, math.ceil(3 * clamp(1.2 - one.up / 12, 0.25, 1)), SPRAY)
	for j = 2, 6, 2 do
		Fx.burst(CF(one.body.snake.p[j]), 4, GLINT)
	end
	tools.hear(one.at.Position, "whoosh", 0.8, 0.5)
end
function Dragon.thud(one: any, power: number, tools: any)
	ring(one.at, 1.4, 8, math.ceil(3 * power), CLOD)
	tools.hear(one.at.Position, "land", 0.9, 0.4 * power)
end
return Dragon :: Kit.Look
