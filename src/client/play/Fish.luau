--!nonstrict
-- Рыбная верёвка: рыбы качаются, тянутся, крутятся вокруг верёвки и шлёпают по морде. Кто с ними как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp, abs, asin = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp, math.abs, math.asin
local ease, hill = Kit.ease, Kit.hill
local PIN = { V3(2.627, 6.35, 0), V3(0.027, 6.2, 0), V3(-2.573, 6.35, 0) } -- прищепки: синяя спит, скелет, рыжая таращится
local LONG = 4.6
local BLUE, RED = "4FA6D8", "F0813C"

type Life = {
	hits: { { any } }?, -- { рыба, секунда, сила, куда }: качнулась
	loops: { { number } }?, -- { рыба, секунда, оборотов, за сколько }: вокруг верёвки, от зверя
	twist: { { number } }?, -- { рыба, секунда, оборотов, за сколько }: волчком
	pull: ((number, number) -> (Vector3?, number, number))?, -- (рыба, t) -> куда, угол, во сколько раз длиннее
	press: ((number) -> number)?, -- на сколько просела вся сушилка
	steal: { size: number, i: number, from: number, on: number, off: number, home: number, where: (number) -> (Vector3, CFrame) }?, -- рыба i снялась с прищепки, повисла в where и улетела обратно
	from: number,
}
-- Возвращает, где сейчас точка рыбы i: доля длины вниз от прищепки, вбок и к морде.
local function alive(k: any, b: any, o: Life): (number, number, number, Vector3?) -> Vector3
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local function lean(i: number, t: number): (Vector3, number)
		local v, long = Vector3.zero, 1
		for _, q in o.hits or {} do
			local u = t - q[2]
			if (q[1] == i or q[1] == 0) and u > 0 and u < 5 then
				v += (q[4] or away) * (q[3] * exp(-1.15 * u) * sin(5.2 * u + (if q[1] == 0 then 0.3 * i * min(1, u * 4) else 0)))
			end
		end
		if o.pull then
			local d, f, l = o.pull(i, t)
			if d then
				v += d * f
			end
			long = l
		end
		return v, long
	end
	local function frame(i: number, t: number): (CFrame, number)
		local v, long = lean(i, t)
		local turn = CFrame.identity
		local far = v.Magnitude
		if far > 0.0005 then
			local d = (k.thing:VectorToObjectSpace(v) * V3(1, 0, 1)).Unit
			turn = CFrame.fromAxisAngle(d:Cross(Vector3.yAxis), far)
		end
		for _, q in o.loops or {} do
			if q[1] == i and t > q[2] and t < q[2] + q[4] then
				local d = (k.thing:VectorToObjectSpace(away) * V3(1, 0, 1)).Unit
				local u = (t - q[2]) / q[4]
				turn = CFrame.fromAxisAngle(d:Cross(Vector3.yAxis), 2 * pi * q[3] * (0.6 * u + 0.4 * ease(u))) * turn
			end
		end
		for _, q in o.twist or {} do
			if q[1] == i and t > q[2] and t < q[2] + q[4] then
				turn *= A(0, 2 * pi * q[3] * ease((t - q[2]) / q[4]), 0)
			end
		end
		return turn, long
	end
	local function low(t: number): number
		return if o.press then o.press(t) else 0
	end
	for i = 1, 3 do
		k:toy("Fish" .. i, function(t: number): (CFrame, Vector3?)
			if t < o.from then
				return CFrame.identity, nil
			end
			local turn, long = frame(i, t)
			local q = o.steal
			if q and q.i == i and t > q.from and t < q.home then
				local spin = k.thing.Rotation
				local function seat(now: number): Vector3
					return (q.where(now))
				end
				local pin, p, rot = k.thing * PIN[i], Vector3.zero, CFrame.identity
				local fat = 1 + (q.size - 1) * hill(t, q.from, q.on, q.off, q.home) -- надулась от важности: у великана на носу её иначе не разглядеть
				local _, hang = q.where(t)
				if t < q.on then
					p, rot = b:fly(pin, seat, q.from, q.on, 0.8, t), hang.Rotation
				elseif t < q.off then
					p, rot = q.where(t)
				else
					local u = (t - q.off) / (q.home - q.off)
					p, rot = b:fly(seat, pin, q.off, q.home, 3, t), A(0, 0, 4 * pi * u)
				end
				return CF(k.thing:PointToObjectSpace(p) - PIN[i]) * (spin:Inverse() * rot.Rotation * spin), V3(fat, fat, fat)
			end
			return turn, V3(1 / math.sqrt(long), long, 1 / math.sqrt(long))
		end)
	end
	if o.press then
		k:toy("Body", function(t: number): (CFrame, Vector3?)
			local s = low(t)
			return CFrame.identity, V3(1 + 0.25 * s, 1 - s, 1 + 0.25 * s)
		end)
	end
	return function(t: number, i: number, share: number, side: Vector3?): Vector3
		local turn, long = CFrame.identity, 1
		if t >= o.from then
			turn, long = frame(i, t)
		end
		local p = PIN[i] + turn * (V3(0, -LONG * share * long, 0) + (if side then k.thing:VectorToObjectSpace(side) else V3()))
		return k.thing * (p * V3(1, 1 - low(t), 1))
	end
end

-- Место перед рыбой i: сушилка плоская, сбоку к ней не подступиться, он заходит с лица. Возвращает F: низ прищепки на снегу, ось z к зверю.
local function face(k: any, i: number): (CFrame, number)
	local n = k.thing:VectorToWorldSpace(V3(0, 0, 1)) * V3(1, 0, 1)
	if n.Z < 0 then
		n = -n
	end
	local a = math.atan2(n.X, n.Z)
	local yaw = if abs(a) < 0.7 then 0 else a - (if abs(a) > 1.2 then 0.75 else 0.55) * math.sign(a)
	local long = -k:tip("nose").Z
	if abs(yaw) > 0.3 and (k.big or k.kind == "heavy" or math.sin(abs(yaw)) * long > 2.6) then -- длинному обходить сушилку некогда: полкруга в двадцать studs. Встаёт с торца, у ближней рыбы
		yaw = math.sign(yaw) * (if k.big or k.kind == "heavy" then 0 else min(abs(yaw), asin(min(1, 2.6 / long))))
		i = if i == 2 then (if (k.thing * PIN[1]).Z > (k.thing * PIN[3]).Z then 1 else 3) else i
	end
	local p = k.thing * (PIN[i] * V3(1, 0, 1))
	return CF(p.X, 0, p.Z) * A(0, yaw, 0), yaw
end
-- Стоит с торца: до средней рыбы не достать.
local function ends(k: any): boolean
	local _, yaw = face(k, 2)
	return yaw == 0 and abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4
end
-- Ближняя из двух живых рыб.
local function pick(k: any): number
	local one, two = k.thing * PIN[1], k.thing * PIN[3]
	if abs(one.Z - two.Z) < 1.5 then
		return if k.dir > 0 then (if one.X > two.X then 1 else 3) else if one.X > two.X then 3 else 1
	end
	return if one.Z > two.Z then 1 else 3
end
-- Подошёл почти прямо к торцу: между ним и рыбой столб.
local function post(k: any): boolean
	local _, yaw = face(k, 2)
	return abs(yaw) < 0.3 and abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4
end
-- Как дотянуться до высоты y: наклон и сколько от тела до точки.
local function reach(k: any, points: { string }, y: number, soft: number?): (any, number)
	local z = if abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4 then (k.thing * PIN[pick(k)]).Z + 1 else k:at(0, 0, 0).Z + 1
	local plan = Craft.best(k, points, V3(0, y, z), soft)
	return plan, plan.z - z
end
local function stride(k: any, t: number, x: number, z: number, yaw: number, rate: number): number
	local s = k:last()
	local far, turn = V3(x - s[2], 0, z - s[3]).Magnitude, abs(yaw - (s.yaw or 0))
	local v = k.body.speed * 0.62
	if k.s == "yeti_king" then -- ходит на кулаках: медленный шаг ему не по росту
		return k:go(t, x, z, yaw, 1.1)
	end
	return k:go(t, x, z, yaw, min(rate * (1 - 0.3 * turn), far / v * 1.25 / max(0.05, (if turn > 0.6 then 0.45 else 0.25) + 1.6 * turn + (if far > 0.3 then 0 else -0.2))))
end
-- Подошёл: от носа до рыбы gap (или тело ровно в far от неё). Возвращает секунду и F.
local function come(k: any, t: number, i: number, gap: number, y: number?, far: number?): (number, CFrame)
	local F, yaw = face(k, i)
	if abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4 then -- с торца: обходит столб, на это уходит время
		k.hurry = 1
	end
	local p = F * V3(0, 0, far or gap - k:tip("nose").Z)
	if k.air then
		k:wait(t)
		k:glide(t + 0.55 + 0.012 * k.h + 0.35 * abs(yaw), p.X, y or 0, p.Z, yaw)
		return k:last()[1], F
	end
	return stride(k, t, p.X, p.Z, yaw, if k.kind == "heavy" then 0.6 elseif k.big then 0.75 else 0.9), F
end
-- Отошёл от рыб и заодно встал ровно, как стоял до них.
local function back(k: any, t: number, F: CFrame, gap: number): number
	local p = F * V3(0, 0, gap - k:tip("nose").Z)
	if k.air then
		k:wait(t)
		k:glide(t + 0.6 + 0.012 * k.h + 0.3 * abs(k:last().yaw or 0), 0, 0, p.Z, 0)
		return k:last()[1]
	end
	local s = k:last()
	if k.kind == "heavy" then -- тяжёлый уходит сразу домой, не спеша: второй раз ему не разгоняться
		return stride(k, t, 0, max(0, s[3]), 0, 0.55)
	end
	if abs(s.yaw or 0) < 0.05 and abs(s[2]) < 0.2 and p.Z - s[3] < 0.3 then
		return t
	end
	if abs(s[2]) > 1.2 and abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4 then -- стоял сбоку от столба: сначала назад мимо него, потом домой
		return stride(k, t, 0.8 * s[2], max(p.Z, s[3]) + 0.12 * k.h, 0, 0.85)
	end
	return stride(k, t, 0, max(p.Z, s[3]), 0, if k.kind == "heavy" then 0.55 elseif k.big then 0.7 else 0.85)
end
local function small(k: any): number
	return clamp(0.2 * k.h, 1.4, 2.8)
end
-- Шлёп рыбой по морде.
local function slap(k: any, b: any, t: number, power: number?)
	local p = power or 1
	k:pose(t - 0.02, t + 0.06, t + 0.14, t + 0.5, { neck = 0.2 * p, look = 0.5 * p * k.dir, tilt = 0.3 * p * k.dir, shut = 1, ears = -0.9, slide = 0.05, jaw = -0.3 })
	k:cue(t, "thud", 0.9 * p)
	k:cue(t + 0.03, "yip", 0.6)
	b:burst(t, function()
		return b:tip("nose")
	end, 12, "water", { speed = 13 })
end
local function side(F: CFrame): Vector3
	return F:VectorToWorldSpace(V3(0, 0, 1))
end

---------------------------------------------------------------------------
-- Кто с ними как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки: вцепился и тянет, рыба как резинка. Выскользнула, взвилась, вернулась и шлёп по морде. А из неё выпала рыбёшка.
function SCENE.paw(k, b)
	local t = 0.7 * Craft.notice(k)
	local i = pick(k)
	local plan, far = reach(k, { "nose" }, 3.6)
	local go, F = come(k, t, i, 0, plan.y, 0.35 + far)
	local n = side(F)
	local h = go + 0.4
	local tug = h + 0.15
	local snap = tug + 0.95
	local hit = snap + 0.62
	local pop = hit + 0.4
	local at = asin(clamp((0.9 + 0.05 * k.h) / LONG, 0, 0.95))
	local where = alive(k, b, { from = h, hits = { { 0, snap, 0.18 }, { i, hit + 0.02, 0.5 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		if j ~= i then
			return nil, 0, 1
		elseif now < snap then
			local u = ease((now - tug) / (snap - tug - 0.15))
			return n, 0.5 * u + 0.03 * sin(now * 38) * u, 1 + (0.25 + 0.012 * k.h) * u
		end
		local u = (now - snap) / (hit - snap) -- туда и обратно в морду
		if u > 1 then
			return n, at * exp(-9 * (now - hit)), 1
		end
		return n, if u < 0.55 then 0.5 - 1.7 * sin(u / 0.55 * pi / 2) else -1.2 + (1.2 + at) * ((u - 0.55) / 0.45) ^ 2, 1 + 0.3 * exp(-14 * (now - snap)) * cos((now - snap) * 40)
	end })
	Craft.lay(k, "nose", plan, h - 0.36, h, snap, snap + 0.2, function(now: number): Vector3
		return where(min(now, snap), i, 0.62, n * 0.45)
	end, 1)
	k:pose(h - 0.3, h - 0.08, h, h + 0.08, { jaw = -0.6, neck = -0.05 })
	k:cue(h, "chomp", 0.8)
	k:pose(tug - 0.05, snap - 0.1, snap, snap + 0.1, { slide = 0.13, lift = -0.06, pitch = -0.05, tail = 0.4, ears = -0.5, shut = 0.6 }) -- упёрся
	k:curve(tug, snap, "look", function(now: number): number
		return 0.12 * sin((now - tug) * 15) * hill(now, tug, tug + 0.2, snap - 0.1, snap)
	end)
	k:cue(tug + 0.2, "gust", 0.3)
	k:cue(tug + 0.6, "gust", 0.3)
	k:cue(snap, "toss", 1)
	k:cue(snap + 0.01, "gust", 0.5)
	k:pose(snap, snap + 0.12, snap + 0.2, hit, { slide = 0.1, neck = 0.18, lift = -0.05, jaw = -0.3 })
	k:look(h, "", 0)
	slap(k, b, hit)
	pop = max(pop, back(k, hit + 0.2, F, 0.9 + 0.1 * k.h) - 0.4)
	local free = Ways.catch(k, b, { at = pop, from = function(now: number): Vector3
		return where(now, i, 0.9)
	end, kind = "fish", color = if i == 1 then BLUE else RED, size = small(k), look = "water" })
	return Ways.fed(k, b, free + 0.05, 2)
end

-- Прыгуны: допрыгнул, вцепился зубами и качается на рыбе, как на качелях. Соскочил кувырком.
local function swing(k: any, b: any, count: number): any
	local t = 0.7 * Craft.notice(k)
	local i = pick(k)
	local go, F = come(k, t, i, 0.5)
	local n = side(F)
	local yaw = k:last().yaw
	local mouth = k:tip("nose")
	local high = max(0.9, 5.3 - mouth.Y) -- на сколько висит
	local share = 0.42
	local beat = 0.62
	local from = k:last()
	local hang = F * V3(0, 0, 0.55 - mouth.Z)
	k:pose(go, go + 0.18, go + 0.2, go + 0.32, { lift = -0.06, neck = -0.1, ears = -0.5 })
	local grab = k:leap(go + 0.1, hang.X, hang.Z, high, 0.34 * high, yaw)
	local up = grab - math.sqrt(8 * 0.34 * high / Kit.G)
	local off = grab + beat * count
	k:glide(off, hang.X, high, hang.Z, yaw)
	local pin = k.thing * PIN[i]
	local axis = n:Cross(Vector3.yAxis)
	local function angle(now: number): number
		local u = now - grab
		return if u < 0 then 0 else 0.62 * sin(-u * pi / beat) * ease(u / 0.35) * (if now > off then 0 else 1)
	end
	alive(k, b, { from = grab, hits = { { 0, grab, 0.12 } }, loops = { { i, off + 0.02, -1, 0.7 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		if j ~= i then
			return nil, 0, 1
		end
		return n, angle(now), 1 + 0.22 * hill(now, grab, grab + 0.12, off, off + 0.1)
	end })
	local drop = off
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now > up and now < drop then -- лапы в воздухе: поджаты, пока висит, снова вниз к снегу
			k.info.pet.act.hung = now >= grab and now < off or nil
			p.tau = if now < grab then 0.4 * (now - up) / (grab - up) elseif now < off then 0.4 else 0.4 + 0.6 * (now - off) / (drop - off)
		end
		if now > grab and now < off then
			p.at = CF(pin) * CFrame.fromAxisAngle(axis, angle(now)) * CF(-pin) * p.at
		end
		if now > up and now < drop then
			p.up = p.at.Position.Y
		end
	end
	k:touch("nose", grab - 0.2, grab, off, off + 0.1, function(now: number): Vector3
		return pin + CFrame.fromAxisAngle(axis, angle(now)) * (V3(0, -LONG * share, 0) + n * 0.4)
	end, 1)
	k:pose(grab - 0.3, grab - 0.08, grab, grab + 0.05, { jaw = -0.7, arms = -0.3 })
	k:pose(grab, grab + 0.2, off - 0.1, off + 0.1, { tail = -0.4, ears = -0.3, pitch = 0.2, arms = 0.3, shut = 0.3 })
	k:cue(grab, "chomp", 1)
	for j = 1, count do
		k:cue(grab + beat * (j - 0.5), "gust", 0.45)
		k:cue(grab + beat * j, "yip", 0.4)
	end
	local land = k:leap(off - k.body.sink, 0, max(from[3], (F * V3(0, 0, 1.5 - mouth.Z)).Z) + (if post(k) or abs(from[2]) > 1 then 0.28 * k.h else 0), 0, high + 1.2 + 0.08 * k.h, 0)
	drop = land
	k:cue(off, "toss", 1)
	k:cue(land, "thud", 0.7)
	k:pose(off, off + 0.1, land - 0.15, land, { ears = 0.6, tail = 0.5, neck = 0.15 })
	k:pose(land - 0.02, land + 0.08, land + 0.14, land + 0.4, { lift = -0.06, neck = -0.1 })
	k:look(go, "", 0)
	local free = Ways.catch(k, b, { at = land + 0.05, from = function(): Vector3
		return pin - V3(0, 2, 0)
	end, kind = "fish", color = if i == 1 then BLUE else RED, size = small(k), look = "water" })
	return Ways.fed(k, b, free + 0.05, 2)
end
function SCENE.hop(k, b)
	return swing(k, b, if (k.hurry or 0) > 0.5 then 2 else 3)
end

-- Копытные: понюхал: фу! Боднул, рыба намотала два круга на верёвке и чмокнула его в лоб.
function SCENE.hoof(k, b)
	local t = 0.7 * Craft.notice(k)
	local i = pick(k)
	local plan, far = reach(k, { "brow" }, 3.8)
	local go, F = come(k, t, i, 0, plan.y, 0.6 + far)
	local n = side(F)
	local tight = abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4 and k.full < 6 -- обходил столб: на долгое «фу» времени нет
	local fu = go + (if tight then 0.15 else 0.55)
	local h = fu + (if tight then 0.65 else 0.95)
	local spin = if tight then 0.85 else 1.15
	local kiss = h + spin + 0.12
	local gap = 1.6
	local at = asin(clamp((gap + 0.03 * k.h) / LONG, 0, 0.95))
	local where = alive(k, b, { from = h, loops = { { i, h, 2, spin } }, hits = { { 0, h, 0.12 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		if j ~= i or now < h + spin - 0.2 then
			return nil, 0, 1
		end
		return n, at * hill(now, h + spin - 0.2, kiss, kiss + 0.3, kiss + 0.75) + 0.12 * sin((now - kiss) * 5) * ease((now - kiss - 0.5) / 0.3) * exp(-(now - kiss)), 1
	end })
	for j = 0, 1 do -- нюхает
		local q = go + 0.1 + 0.2 * j
		k:pose(q - 0.05, q + 0.05, q + 0.09, q + 0.2, { head = 0.08, neck = -0.05, slide = -0.03 })
		k:cue(q, "sneeze", 0.2)
	end
	b:spray(go, fu + 0.4, 0.25, F * V3(0, 5, 0.6), 2, "steam", { color = Color3.fromHex("A9D67A"), color2 = Color3.fromHex("7FB052"), size = 0.9, speed = 4 }) -- душок
	k:pose(fu - 0.05, fu + 0.1, fu + 0.35, fu + 0.55, { look = 0.55 * k.dir, neck = 0.18, shut = 1, ears = -0.8, jaw = -0.3 }) -- фу
	k:cue(fu, "yip", 0.6)
	local butt = k.thing * V3(PIN[i].X + 0.75 * math.sign(PIN[i].X), 3.8, 0)
	Craft.lay(k, "brow", plan, h - 0.32, h, h + 0.03, h + 0.3, function(now: number): Vector3
		return if post(k) then butt else where(min(now, h), i, 0.55, n * 0.5) -- с торца бодает столб: рыбы и закрутились
	end, 1)
	k:pose(h - 0.4, h - 0.16, h - 0.12, h, { slide = 0.06, neck = 0.1 })
	k:cue(h, "peck", 1.2)
	k:cue(h + 0.05, "gust", 0.6)
	k:cue(h + 0.55, "gust", 0.6)
	k:look(h, "", 0)
	k:pose(h + 0.25, h + 0.4, kiss - 0.12, kiss - 0.02, { neck = 0.14, ears = 0.7 })
	k:curve(h + 0.2, kiss - 0.1, "head", function(now: number): number -- провожает круги
		return 0.12 * sin((now - h) * 11) * hill(now, h + 0.2, h + 0.35, kiss - 0.3, kiss - 0.1)
	end)
	k:pose(kiss - 0.02, kiss + 0.08, kiss + 0.4, kiss + 0.75, { neck = 0.1, head = -0.08, shut = 1, ears = -0.3, tilt = 0.12 * k.dir })
	k:cue(kiss, "chomp", 0.4)
	b:burst(kiss, function()
		return b:tip("nose") + V3(0, 0.06 * k.h, 0)
	end, 8, "heart", { size = 1.3 })
	local free = back(k, kiss + 0.35, F, gap + 0.1 * k.h)
	k:look(kiss + 0.4, "owner", 0.7)
	Ways.joy(k, kiss + 0.6, kiss + 1.3)
	return Ways.shed(k, b, max(free, kiss + 0.8))
end

-- Тяжёлые: потянул вниз, вся сушилка присела. Отпустил, и рыбы запрыгали, а сверху пошёл рыбный дождь.
function SCENE.heavy(k, b)
	local t = 0.6 * Craft.notice(k)
	local point = if k.s == "yeti_king" then nil elseif k:has("trunk") then "trunk" else "nose"
	local plan, far = reach(k, { point or "nose" }, 3)
	local mid = if post(k) then pick(k) else 2
	local go, F = come(k, t, mid, 0.5, plan.y, if point then 0.4 + far else nil)
	local n = side(F)
	local h = go + 0.55
	local down = h + 0.85
	local snap = down + 0.3
	local where = alive(k, b, { from = h, hits = { { 0, snap + 0.05, 0.3 } }, loops = { { 1, snap + 0.02, 1, 0.75 }, { 3, snap + 0.06, 1, 0.8 } }, press = function(now: number): number
		return if now < snap then 0.34 * ease((now - h) / (down - h)) else 0.34 * exp(-4.2 * (now - snap)) * cos((now - snap) * 17)
	end, pull = function(j: number, now: number): (Vector3?, number, number)
		return n, if j == mid then (if mid == 2 then 0.25 else 0.4) * hill(now, h, down, snap, snap + 0.1) else 0, 1 + (if j == mid then 0.15 * hill(now, h, down, snap, snap + 0.1) else 0)
	end })
	local function grab(now: number): Vector3
		return where(min(now, snap), mid, 0.55, n * 0.4)
	end
	if point then
		Craft.lay(k, point, plan, h - 0.4, h, snap, snap + 0.25, grab, 1.1)
	else
		k:paw(k:front(k.dir), h - 0.5, snap + 0.5, { { h, grab, 0, hit = true }, { snap, grab, 0 } })
	end
	k:pose(h - 0.35, h - 0.08, h, h + 0.1, { jaw = -0.5, neck = 0.05 })
	k:pose(h + 0.05, down, snap, snap + 0.12, { lift = -0.03, neck = -0.04, ears = -0.4, shut = 0.5 })
	k:cue(h, "chomp", 0.8)
	k:cue(h + 0.3, "gust", 0.3)
	k:cue(snap, "toss", 1.2)
	k:cue(snap + 0.01, "gust", 0.6)
	Ways.start(k, snap + 0.02, 1.5)
	k:look(h, "", 0)
	local home = back(k, snap + 0.12, F, 0.8 + 0.1 * k.h)
	local rain = snap + 0.55
	for j = 1, 3 do -- две мимо: по спине и в снег
		local z = rain + 0.55 + 0.2 * j
		local r = small(k) * 0.9
		local x = 0.2 * k.h * (j - 2)
		b:put("fish", r, if j % 2 == 0 then BLUE else RED, function(now: number): (any, any)
			if now < rain or now > k.long - 0.5 then
				return nil, nil
			end
			local spot = F * V3(x + 0.28 * k.h * (if j == 2 then 1 else j - 2), 0.3 * r, 2.4 + 0.3 * j)
			if now < z then
				return CF(b:fly(k.thing * V3(PIN[j].X, 6, 0), spot, rain, z, 5 + j, now)) * A(now * 9, now * 4, 0), nil
			end
			local u = now - z
			return CF(spot + V3(0, 1.1 * abs(sin(u * 8)) * exp(-2 * u), 0)) * A(0, j * 2 + 0.5 * sin(u * 16) * exp(-1.2 * u), pi / 2), nil -- бьётся на снегу
		end)
		k:cue(z, "peck", 0.7)
		b:burst(z, F * V3(x, 0.4, 2.4), 6, "snow")
	end
	local free = Ways.catch(k, b, { at = max(rain, home - 0.4), from = k.thing * V3(0, 6, 0), kind = "fish", color = RED, size = small(k), up = 4 + 0.1 * k.h, look = "water" })
	return Ways.fed(k, b, free + 0.05, 3)
end

-- Низкие: стрельнул языком, прилип к рыбе. Тянет, рыба не отдаёт... Щёлк: язык втянулся вместе с рыбёшкой, сам сел на хвост.
function SCENE.low(k, b)
	local t = 0.7 * Craft.notice(k)
	local i = pick(k)
	local gap = 2 + 0.12 * k.h
	local go, F = come(k, t, i, gap)
	local n = side(F)
	local h = go + 0.45
	local snap = h + 1.15
	local z = snap + 0.2
	local where = alive(k, b, { from = h, hits = { { i, snap, 0.6 }, { 0, snap, 0.12 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		if j ~= i then
			return nil, 0, 1
		end
		local u = ease((now - h - 0.1) / (snap - h - 0.25)) * (1 - ease((now - snap) / 0.08))
		return n, (0.42 + 0.05 * sin(now * 34)) * u, 1 + 0.18 * u
	end })
	local function spot(now: number): Vector3
		return where(now, i, 0.75, n * 0.5)
	end
	b:rod(0.06 * k.h, "FF7D9C", function(now: number): (Vector3?, Vector3?)
		if now < h - 0.12 or now > z then
			return nil, nil
		end
		local p = b:bite()
		local u = if now < h then (now - h + 0.12) / 0.12 elseif now > snap then 1 - (now - snap) / (z - snap) else 1
		return p, p:Lerp(spot(min(now, snap)), u)
	end)
	k:pose(h - 0.4, h - 0.15, h - 0.1, h, { slide = 0.04, lift = -0.04, neck = -0.05 }) -- прицелился
	k:pose(h - 0.12, h, snap, z + 0.02, { jaw = -0.5, neck = 0.08 })
	k:cue(h, "peck", 1)
	k:cue(h, "gust", 0.3)
	k:pose(h + 0.1, snap - 0.15, snap, snap + 0.1, { slide = 0.12, lift = -0.05, ears = -0.6, shut = 0.6, tail = 0.4 })
	k:curve(h + 0.2, snap, "tilt", function(now: number): number
		return 0.12 * sin((now - h) * 17) * hill(now, h + 0.2, h + 0.35, snap - 0.1, snap)
	end)
	k:cue(h + 0.35, "gust", 0.3)
	k:cue(snap, "toss", 1)
	k:cue(snap + 0.01, "gust", 0.5)
	local r = small(k)
	b:put("fish", r, if i == 1 then BLUE else RED, function(now: number): (any, any) -- едет на языке, потом хвост торчит изо рта
		if now < snap or now > z + 0.85 then
			return nil, nil
		elseif now < z then
			return CF(spot(snap):Lerp(b:bite(), (now - snap) / (z - snap))) * A(0, 0, now * 20), nil
		end
		local u = (now - z) / 0.85
		return CFrame.lookAt(b:bite(), b:bite() + n) * A(0, pi / 2 + 0.5 * sin(now * 24), 0) * CF(-0.2 * r, 0, 0), 1 - 0.7 * u
	end)
	k:cue(z, "chomp", 1)
	local p = F * V3(0, 0, gap + 0.22 * k.h - k:tip("nose").Z)
	local land = k:leap(snap + 0.02 - k.body.sink, 0, max(p.Z, k:last()[3]), 0, 0.05 * k.h, 0) -- отбросило назад
	k:cue(land, "thud", 0.8)
	k:pose(land - 0.05, land + 0.08, land + 0.4, land + 0.8, { hinge = -1, pitch = 0.14, lift = -0.05, ears = 0.4, shut = 0.7 })
	k:look(h, "", 0)
	k:look(land + 0.2, "owner", 0.7)
	b:lick(z + 0.95, z + 1.4)
	return Ways.fed(k, b, max(land + 0.75, z + 0.85), 2)
end

-- Рукастые играют на рыбах, как на ксилофоне: дзынь, дзынь, дзынь, и ещё разок быстрее. За музыку упала рыбёшка.
function SCENE.hand(k, b)
	if k.s == "yeti_king" then
		return SCENE.heavy(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local edge = abs((k.thing:VectorToWorldSpace(V3(0, 0, 1))).Z) < 0.4 -- с торца: до дальней не дойти, стучит по двум ближним
	local go, F = come(k, t, if edge then pick(k) else 2, 0.9, 0)
	local n = side(F)
	local own = Craft.here(k) * k:tip("nose")
	local order = {}
	for i = 1, 3 do
		order[i] = i
	end
	table.sort(order, function(p, q)
		return (F:PointToObjectSpace(k.thing * PIN[p]).X < F:PointToObjectSpace(k.thing * PIN[q]).X) == (k.dir > 0)
	end)
	if edge then
		order = { pick(k), 2, pick(k) }
	end
	local list = { { order[1], go + 0.5 }, { order[2], go + 0.9 }, { order[3], go + 1.3 }, { order[3], go + 1.95 }, { order[2], go + 2.17 }, { order[1], go + 2.39 } }
	if edge then -- пока обходил столб, время ушло: четыре удара
		list = { { order[1], go + 0.36 }, { order[2], go + 0.66 }, { order[3], go + 1 }, { order[1], go + 1.22 } }
	end
	local hits = {}
	for _, q in list do
		table.insert(hits, { q[1], q[2], 0.3 })
	end
	local where = alive(k, b, { from = list[1][2], hits = hits, twist = { { order[1], list[#list][2], 2, 0.8 } } })
	local _ = own
	for j, q in list do
		local x = F:PointToObjectSpace(k.thing * PIN[q[1]]).X
		local arm = if x > 0.5 or abs(x) <= 0.5 and j % 2 == 0 then "armR" else "armL"
		local wind = if j > 3 then 0.2 else 0.34
		k:touch(arm, q[2] - wind, q[2], q[2] + 0.02, q[2] + wind * 0.9, function(now: number): Vector3
			return where(min(now, q[2]), q[1], 0.5, n * 0.5)
		end, 1.4)
		k:pose(q[2] - wind, q[2], q[2] + 0.05, q[2] + 0.25, { tilt = 0.18 * math.sign(x + 0.01), roll = -0.05 * math.sign(x + 0.01), neck = 0.05, tail = 0.2 })
		k:cue(q[2], "peck", 0.6 + 0.12 * j)
		b:burst(q[2], where(q[2], q[1], 0.5, n * 0.5), 4, "water", { speed = 8 })
	end
	k:look(go, "", 0)
	local done_ = list[#list][2]
	if k.air then
		k:wait(done_ + 0.1)
	end
	back(k, done_ + 0.1, F, 1 + 0.1 * k.h)
	if edge and k.full < 6 then
		return Ways.shed(k, b, done_ + 0.75)
	end
	local free = Ways.catch(k, b, { at = done_ + (if edge then 0.2 else 0.45), from = function(now: number): Vector3
		return where(now, order[1], 0.9)
	end, kind = "fish", color = RED, size = small(k), up = 3 + 0.1 * k.h, look = "water" })
	return Ways.fed(k, b, free + 0.05, 2)
end

-- Птицы: цап клювом за хвост и крутанула: рыба волчком, у неё закружилась голова. Из волчка вылетела рыбёшка, поймала.
function SCENE.bird(k, b)
	local t = 0.7 * Craft.notice(k)
	local i = pick(k)
	local plan, far = reach(k, { "nose" }, 4)
	local go, F = come(k, t, i, 0, plan.y, 0.4 + far)
	local n = side(F)
	local one = go + 0.45
	local h = one + 0.5
	local whirl = 1.7
	local out = h + 1.05
	local where = alive(k, b, { from = one, hits = { { i, one, 0.2 }, { i, h, 0.12 }, { 0, h, 0.08 } }, twist = { { i, h, 5, whirl } } })
	for j, q in { one, h } do
		Craft.lay(k, "nose", plan, q - 0.3, q, q + 0.04, q + 0.28, function(now: number): Vector3
			return where(min(now, q), i, 0.5, n * 0.5)
		end, 1)
		k:pose(q - 0.32, q - 0.1, q - 0.05, q + 0.02, { neck = 0.14, slide = 0.03 })
		k:pose(q, q + 0.1, q + 0.14, q + 0.35, { look = (if j == 2 then 0.5 else 0) * k.dir, tilt = 0.2 * k.dir })
		k:cue(q, "peck", 0.8 + 0.3 * j)
	end
	k:cue(h + 0.03, "gust", 0.6)
	k:cue(h + 0.5, "gust", 0.4)
	k:look(one, "", 0)
	k:curve(h + 0.35, out + 0.2, "tilt", function(now: number): number -- голова кружится вслед
		return 0.35 * sin((now - h) * 13) * hill(now, h + 0.35, h + 0.55, out - 0.1, out + 0.2)
	end)
	k:curve(h + 0.35, out + 0.2, "neck", function(now: number): number
		return 0.09 * cos((now - h) * 13) * hill(now, h + 0.35, h + 0.55, out - 0.1, out + 0.2)
	end)
	b:spray(h + 0.1, h + whirl - 0.3, 0.12, function(now: number): Vector3
		return where(now, i, 0.6)
	end, 4, "water", { speed = 12, spread = 160 })
	back(k, h + 0.3, F, 1 + 0.1 * k.h)
	k:cue(out, "toss", 0.9)
	local free = Ways.catch(k, b, { at = out, from = function(now: number): Vector3
		return where(now, i, 0.6)
	end, kind = "fish", color = if i == 1 then BLUE else RED, size = small(k), look = "water" })
	return Ways.fed(k, b, free + 0.05, 2)
end

-- Парящий подплыл к рыбе бочком и чмокнул. Рыба подумала... и залепила ему хвостом: он кувырком назад, рыба крутится, довольная.
function SCENE.fly(k, b)
	local t = 0.45 * Craft.notice(k)
	local w = pick(k)
	local go, F = come(k, t, 2, 1.4 + 0.06 * k.h, 0)
	local n = side(F)
	local across = F:VectorToWorldSpace(V3(1, 0, 0))
	local s = k:last()
	local pin = k.thing * PIN[w]
	local sign = if (pin - k.thing * PIN[2]):Dot(across) > 0 then -1 else 1
	local yaw = s.yaw + (if ends(k) then 0 else 0.87 * sign) -- вполоборота: рыбу и поцелуй видно
	local lips = if k.s == "frost_narwhal" then "chin" else "nose" -- у нарвала дальше всех рог, а не губы
	local nose = k:now(lips)
	local share = clamp((pin.Y - max(nose.Y, 0.3)) / LONG, 0.08, 0.85) -- целует там, где у него нос: ниже снега не опуститься
	local lip = pin + V3(0, -LONG * share, 0) + n * 0.45
	local function spot(gap: number): Vector3
		local p = lip - A(0, yaw, 0) * (nose + V3(0, 0, -gap))
		return V3(p.X, max(0, p.Y), p.Z)
	end
	local near = go + 0.45
	local kiss = near + 0.4
	local off = kiss + 0.75
	local far = 0.7 + 0.05 * k.h
	local smack = off + 0.85
	local at = asin(clamp((far + 0.3) / (LONG * max(0.4, share)), 0.2, 0.95))
	for _, q in { { near, 0.55 }, { kiss, 0 }, { kiss + 0.4, 0 }, { off, far }, { smack, far } } do
		local p = spot(q[2])
		k:glide(q[1], p.X, p.Y, p.Z, yaw)
	end
	local where = alive(k, b, { from = kiss, twist = { { w, smack + 0.35, 3, 1.1 } }, hits = { { 0, smack, 0.12 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		if j ~= w then
			return nil, 0, 1
		end
		local wind = -0.55 * hill(now, smack - 0.5, smack - 0.16, smack - 0.12, smack - 0.02) -- замахнулась
		return A(0, yaw, 0) * V3(0, 0, 1), wind + 1.1 * at * hill(now, smack - 0.12, smack, smack + 0.05, smack + 0.4) + 0.06 * sin((now - kiss) * 9) * hill(now, kiss, kiss + 0.05, kiss + 0.4, off), 1
	end })
	k:look(go, "", 0)
	k:pose(near - 0.3, near, kiss + 0.35, off, { neck = 0.04, tail = 0.3, spread = 0.3 })
	k:touch(lips, kiss - 0.3, kiss, kiss + 0.38, off, function(now: number): Vector3
		return where(now, w, share, n * 0.45)
	end, 0.8)
	k:pose(kiss - 0.12, kiss - 0.02, kiss + 0.38, kiss + 0.6, { shut = 1, ears = 0.6, fold = 0.4 })
	k:cue(kiss, "chomp", 0.6)
	k:cue(kiss + 0.02, "gust", 0.25)
	b:burst(kiss + 0.05, function()
		return b:tip("nose") + V3(0, 0.5, 0)
	end, 10, "heart", { size = 1.2 })
	k:pose(off, off + 0.2, smack - 0.2, smack, { tilt = 0.3 * sign, ears = 0.8, tail = 0.5 }) -- ну как?
	k:look(off + 0.1, "owner", 0.5)
	k:look(smack - 0.4, "", 0)
	k:cue(smack - 0.52, "gust", 0.4)
	k:cue(smack, "peck", 1.4)
	k:cue(smack + 0.03, "yip", 1)
	b:burst(smack, function()
		return b:tip("nose")
	end, 11, "water", { speed = 13, spread = 130 })
	k:pose(smack - 0.01, smack + 0.07, smack + 0.25, smack + 0.7, { neck = 0.2, look = 0.5 * sign, tilt = 0.3 * sign, shut = 1, ears = -1, jaw = -0.4, spread = 1 })
	local rest = F * V3(0, 0, 1.4 + 0.16 * k.h - k:tip("nose").Z)
	local clear = Craft.clear(k)
	local tumble = clear < 5 and k.h < 8.5 -- длинному кувыркаться негде: его просто сносит назад и качает
	local high = if tumble then max(0.18 * k.h, clear) else 0.14 * k.h
	local was = k:last()
	local back_ = max(rest.Z, 0, was[3])
	local up = smack + clamp(0.27 * math.sqrt(V3(was[2] * 0.5, high - was.y, back_ - was[3]).Magnitude), 0.5, 1)
	k:glide(up, 0.5 * was[2], high, back_, yaw * 0.5)
	k:glide(up + clamp(0.3 * math.sqrt(high), 0.6, 1.1), 0, 0, back_, 0)
	if tumble then
		Craft.roll(k, up - 0.4, up + 0.35, sign)
	else
		k:curve(smack, up + 0.7, "roll", function(now: number): number
			return 0.4 * sign * exp(-2.2 * (now - smack)) * sin((now - smack) * 9) * hill(now, smack, smack + 0.1, up + 0.4, up + 0.7)
		end)
	end
	k:cue(smack + 0.5, "gust", 0.5)
	k:look(smack + 0.9, "owner", 0.8)
	Ways.joy(k, up + 0.6, up + 1.2)
	return Ways.shed(k, b, up + 1)
end

-- Щупальца жонглируют рыбёшками: одна, две, три, и все по очереди в рот. Рыбы на верёвке крутятся в восторге.
function SCENE.tent(k, b)
	local t = 0.6 * Craft.notice(k)
	local go, F = come(k, t, 2, 2 + 0.05 * k.h, 0)
	local n = side(F)
	local start = go + 0.35
	local beat = 0.4
	local many = 3
	local stop = start + beat * (if (k.hurry or 0) > 0.5 then 5 else 8)
	local r = small(k) * 0.85
	local list = {}
	local hold = {}
	local W = Craft.here(k)
	for s = -1, 1, 2 do
		hold[s] = W * V3(0.3 * k.h * s, 0.36 * k.h, k:tip("nose").Z - 0.06 * k.h)
	end
	k:touch("tentAL", start - 0.4, start, stop, stop + 0.4, function(now: number): Vector3
		return hold[-1] + V3(0, 0.035 * k.h * sin(2 * pi * (now - start) / (2 * beat)), 0)
	end, 1.5)
	k:touch("tentAR", start - 0.4, start, stop, stop + 0.4, function(now: number): Vector3
		return hold[1] + V3(0, 0.035 * k.h * sin(2 * pi * (now - start) / (2 * beat) + pi), 0)
	end, 1.5)
	for j = 1, many do
		local a = start + (j - 1) * beat
		local eat = stop + 0.1 + 0.32 * j
		list[j] = eat
		b:put("fish", r, ({ BLUE, RED, "BFD0DE" })[j], function(now: number): (any, any)
			if now < a - 0.45 or now > eat then
				return nil, nil
			end
			local s0 = if j % 2 == 1 then 1 else -1
			local spin = A(0, 0, now * 9 + j)
			if now < a then
				return CF(b:fly(k.thing * (PIN[j] - V3(0, 3, 0)), hold[s0], a - 0.45, a, 2, now)) * spin, nil
			end
			local u = (now - a) / (beat * 1.5)
			local n_ = math.floor(u)
			local s = if n_ % 2 == 0 then s0 else -s0
			local last = eat - 0.32
			if now > last then
				return CF(b:bite():Lerp(b:bite(), 1) + V3(0, 0.3 * k.h * (1 - ease((now - last) / 0.32)), 0) + n * 0.02 * k.h) * spin, nil
			end
			local p = hold[s]:Lerp(hold[-s], u - n_) + V3(0, 4 * 0.42 * k.h * (u - n_) * (1 - u + n_), 0)
			return CF(p:Lerp(b:bite() + V3(0, 0.3 * k.h, 0), ease((now - last + 0.25) / 0.25))) * spin, nil
		end)
	end
	alive(k, b, { from = start - 0.45, hits = { { 0, start - 0.45, 0.25 } }, twist = { { 1, start + 0.4, 2, 1 }, { 3, start + 1.2, 2, 1 }, { 2, stop, 2, 1 } } })
	k:cue(start - 0.47, "gust", 0.25) -- рыбки сами выпрыгнули ему в щупальца
	for q = start, stop, beat do
		k:cue(q, "toss", 0.35)
		k:cue(q, "gust", 0.25)
	end
	k:look(start - 0.3, "", 0)
	k:pose(start - 0.2, start, stop, stop + 0.2, { neck = 0.1, spread = 0.3 })
	k:curve(start, stop, "look", function(now: number): number
		return 0.16 * sin(2 * pi * (now - start) / (2 * beat)) * hill(now, start, start + 0.3, stop - 0.2, stop)
	end)
	for _, q in list do
		k:pose(q - 0.2, q - 0.08, q - 0.02, q + 0.08, { jaw = -0.7, neck = 0.14 })
		k:cue(q, "chomp", 0.9)
	end
	return Ways.fed(k, b, list[many] + 0.05, 2)
end

-- Выросший принюхался: рыбы потянулись к ноздрям, как на ветру. А-а-апчхи: все три крутанулись вокруг верёвки, одна шлёп по носу.
local function suck(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local plan, far = reach(k, { "nose" }, if k.air then 7.4 else 6)
	local go, F = come(k, t, 2, 0, plan.y, 3.4 + far)
	local n = side(F)
	local a = go + 0.35
	local extra = clamp(k.full - (a + 4.6), 0, 2.2) -- времени много: первый раз не вышло, набирает воздуха ещё
	local again = if extra > 0.7 then a + 0.9 else nil
	local out = a + 1.25 + (if again then 0.45 + 0.3 * extra else 0)
	local spin = 1 + 0.45 * extra
	local hit = out + spin + 0.3
	local which = pick(k)
	alive(k, b, { from = a, loops = { { which, out, if again then 4 else 2, spin }, { 2, out + 0.04, 2, 1.05 }, { 4 - which, out + 0.08, 2, 1 } }, hits = { { 0, out + spin, 0.2 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		local u = if again then 0.6 * hill(now, a, a + 0.35, again - 0.35, again - 0.1) + hill(now, again, again + 0.4, out - 0.12, out) else hill(now, a, a + 0.4, out - 0.12, out)
		local f = (0.95 + 0.09 * sin(now * 31 + 2 * j)) * u
		if j == which then
			f += 1.15 * hill(now, out + spin, hit, hit + 0.05, hit + 0.4)
		end
		return n, f, 1 + 0.12 * u
	end })
	k:look(go - 0.1, "", 0)
	for _, q in { { go - 0.15, a, out - 0.4, out - 0.12 }, { hit - 0.5, hit - 0.12, hit, hit + 0.3 } } do -- наклонился к ним
		Craft.lay(k, "nose", plan, q[1], q[2], q[3], q[4], F * V3(0, if k.air then 7.4 else 6, 3.4))
	end
	k:pose(a - 0.1, a + 0.35, out - 0.25, out - 0.05, { neck = -0.06, head = 0.06, chest = 0.08, slide = 0.02, ears = 0.5, spread = 0.5, jaw = -0.1 })
	k:cue(a, "gust", 0.8)
	k:cue(a + 0.5, "gust", 0.8)
	if again then -- а-а... нет
		k:pose(again - 0.5, again - 0.3, again - 0.2, again, { neck = 0.16, head = 0.1, jaw = -0.3, shut = 0.7 })
		k:cue(again, "gust", 0.8)
	end
	b:spray(a + 0.1, out - 0.2, 0.1, F * V3(0, 5, 1), 4, "steam", { speed = 4, size = 0.8 })
	k:pose(out - 0.35, out - 0.1, out - 0.05, out + 0.03, { neck = 0.26, head = 0.14, jaw = if k.s == "yeti_king" then -0.3 else -0.6, shut = 0.8 })
	k:pose(out - 0.02, out + 0.08, out + 0.2, out + 0.6, { neck = -0.1, slide = -0.04, shut = 1, ears = -1, lift = -0.03, tail = 0.4 })
	k:cue(out, "sneeze", 1.5)
	b:burst(out, function()
		return CFrame.lookAt(b:bite(), F * V3(0, 4, 0)) * A(-pi / 2, 0, 0)
	end, 22, "steam", { speed = 30, spread = 25, gravity = 0, size = 1.6 })
	k:cue(out + 0.3, "gust", 0.5)
	k:cue(out + 0.8, "gust", 0.5)
	k:pose(out + 0.55, out + 0.75, hit - 0.15, hit - 0.02, { tilt = 0.2 * k.dir, ears = 0.8 }) -- нагнулся поглядеть
	slap(k, b, hit, 0.8)
	local free = back(k, hit + 0.15, F, 2.6 + 0.14 * k.h)
	k:look(hit + 0.35, "owner", 0.8)
	Ways.joy(k, hit + 0.7, hit + 1.4)
	return Ways.shed(k, b, max(free, hit + 0.75))
end

-- Тяжёлый ткнулся в рыбу, а та прицепилась: висит на бивне (у кого бивней нет, на носу) и качается. Он водит за ней глазами, голова туда, рыба сюда. Шлёп его по морде... чихнул, рыба улетела обратно на верёвку.
local function rest(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	local i = pick(k) -- скелет ему неинтересен
	local spot = if ends(k) then i else 2
	local hand = math.sign((k.thing * PIN[i]).X - (k.thing * PIN[2]).X + 0.01 * k.dir)
	local plan, far = reach(k, if k:has("trunk") then { "trunk" } else { "chin", "nose" }, 4.6)
	local go, F = come(k, t, spot, 0, plan.y, far - 0.2)
	local n = side(F)
	local h = go + 0.5
	local bite = h + 0.2
	local on = bite + 0.3
	local slap = on + 2.1 + clamp(k.full - (on + 4.7), 0, 1.2)
	local out = slap + 0.45
	local home = out + 0.65
	local tusk = k.s == "frost_mammoth"
	local pace = 3.4
	local function sway(now: number): number
		return 0.62 * sin((now - on) * pace) * hill(now, on - 0.1, on + 0.35, slap - 0.2, slap)
	end
	local where = alive(k, b, { from = h, hits = { { 0, h, 0.1 }, { i, home, 0.7 }, { 0, home, 0.12 } }, steal = { size = if k.big then 1.4 else 1.1, i = i, from = bite, on = on, off = out, home = home, where = function(now: number): (Vector3, CFrame)
		local p = if tusk then b:bone("Head", V3(3.15 * hand, -3.2, -7.4)) else b:tip("nose") + V3(0, 0, -0.03 * k.h)
		local up = 1.9 * hill(now, slap - 0.25, slap, slap + 0.05, slap + 0.4) -- взмахнула хвостом вверх, по морде
		return p, A(-up, 0, 0) * A(0, 0, sway(now)) * A(0.1 * sin(now * 19) * hill(now, on, on + 0.1, on + 0.3, on + 0.6), 0, 0)
	end } })
	Craft.lay(k, plan.point, plan, h - 0.45, h, h + 0.05, h + 0.4, function(now: number): Vector3
		return where(min(now, h), spot, 0.4)
	end, 1.2)
	k:cue(h, "peck", 0.7)
	k:cue(bite, "gust", 0.4)
	k:cue(on, "chomp", 0.9)
	k:cue(on + 0.02, "yip", 0.6)
	k:look(h - 0.4, "", 0)
	k:pose(on - 0.05, on + 0.12, on + 0.2, on + 0.5, { neck = 0.12, slide = 0.03, ears = -0.7, shut = 1 })
	k:pose(on + 0.1, on + 0.6, slap - 0.1, slap + 0.05, { neck = 0.16, ears = 0.6, tail = 0.3 }) -- поднял, разглядывает
	k:curve(on + 0.2, slap, "look", function(now: number): number -- голова за рыбой, с опозданием
		return -0.34 * sin((now - on) * pace - 0.7) * hill(now, on + 0.2, on + 0.5, slap - 0.25, slap)
	end)
	k:curve(on + 0.2, slap, "tilt", function(now: number): number
		return 0.24 * sin((now - on) * pace - 0.5) * hill(now, on + 0.2, on + 0.5, slap - 0.25, slap)
	end)
	k:cue(slap, "peck", 1.3)
	k:cue(slap - 0.2, "gust", 0.4)
	b:burst(slap, function()
		return b:tip("nose")
	end, 12, "water", { speed = 11, spread = 120 })
	k:pose(slap, slap + 0.07, slap + 0.12, slap + 0.3, { neck = 0.12, shut = 1, ears = -1, slide = 0.04 })
	k:pose(slap + 0.12, out - 0.08, out - 0.05, out + 0.05, { neck = 0.32, head = 0.12, shut = 0.8, jaw = if k.s == "yeti_king" then -0.3 else -0.5 })
	k:pose(out - 0.03, out + 0.07, out + 0.2, out + 0.55, { neck = -0.16, slide = -0.05, shut = 1, ears = -0.9, tail = 0.4 })
	k:cue(out, "sneeze", 1.4)
	b:burst(out, function()
		return CFrame.lookAt(b:bite(), F * V3(0, 5, 0)) * A(-pi / 2, 0, 0)
	end, 18, "steam", { speed = 26, spread = 25, gravity = 0, size = 1.6 })
	k:cue(home, "toss", 0.8)
	local _ = n
	local free = back(k, out + 0.3, F, 1 + 0.1 * k.h)
	k:look(home + 0.1, "owner", 0.8)
	Ways.joy(k, home + 0.15, home + 0.8)
	return Ways.shed(k, b, max(free, home + 0.3))
end

-- Шутка: понюхал рыжую поближе, а она как влепит. Понюхал синюю... и эта туда же.
local function twice(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local go, F = come(k, t, 2, 1.8)
	local n = side(F)
	local one, two = go + 0.95, go + 2.1
	local a, c = if k.dir > 0 then 1 else 3, if k.dir > 0 then 3 else 1
	local across = F:VectorToWorldSpace(V3(1, 0, 0))
	alive(k, b, { from = one - 0.35, hits = { { a, one, 0.4 }, { c, two, 0.4 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		local q = if j == a then one elseif j == c then two else nil
		if not q then
			return nil, 0, 1
		end
		local to = (n + across * (0.55 * math.sign(F:PointToObjectSpace(k.thing * PIN[2]).X - F:PointToObjectSpace(k.thing * PIN[j]).X))).Unit
		return to, 0.8 * hill(now, q - 0.1, q, q + 0.03, q + 0.3) - 0.45 * hill(now, q - 0.35, q - 0.15, q - 0.12, q - 0.06), 1 + 0.2 * hill(now, q - 0.1, q, q + 0.03, q + 0.2)
	end })
	for j, q in { one, two } do
		k:pose(q - 0.6, q - 0.35, q - 0.1, q, { neck = -0.08, slide = -0.03, head = 0.05, ears = 0.6, look = 0.2 * (if j == 1 then 1 else -1) * k.dir })
		k:cue(q - 0.45, "sneeze", 0.2)
		k:cue(q - 0.35, "gust", 0.35)
		slap(k, b, q, if j == 1 then 1 else -1)
	end
	k:look(go, "", 0)
	local free = back(k, two + 0.2, F, 1.8 + 0.12 * k.h)
	k:look(two + 0.5, "owner", 0.9)
	k:pose(two + 0.55, two + 0.75, two + 1.2, two + 1.5, { neck = -0.08, ears = -0.6, tail = -0.4 })
	return Ways.shed(k, b, max(free, two + 1.2))
end

-- Выросший топнул: рыбы взлетели выше верёвки и намотали по кругу. Топнул ещё: сорвалась рыбёшка, и он её поймал.
local function stomp(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local go, F = come(k, t, 2, 2.2 + 0.08 * k.h)
	local s = k:last()
	local function hop(at: number, high: number): number
		if k.kind == "hoof" then
			local h = at + 0.62
			k:rear(at, h - 0.22, h, 0.26 + 0.05 * high)
			return h
		end
		return k:leap(at, s[2], s[3], 0, (0.5 + 0.06 * k.h) * high)
	end
	local one = hop(go + 0.1, 0.9)
	local two = hop(one + 0.65, 1.5)
	for i, h in { one, two } do
		k:cue(h, "thud", 1.6)
		k:cue(h + 0.02, "gust", 0.5)
		k:snow(h, F * V3(0, 0, 4), 0.13 * k.h, 0.8)
		k:pose(h - 0.02, h + 0.07, h + 0.14, h + 0.4, { lift = -0.045, neck = -0.08, ears = -0.5 })
		b:burst(h + 0.05, F * V3(0, 5, 0), 8 * i, "water", { speed = 10 + 4 * i, spread = 150 })
	end
	alive(k, b, { from = one, hits = { { 0, one, 0.5 }, { 0, two + 1, 0.25 } }, loops = { { 1, two, 2, 1 }, { 2, two + 0.05, 1, 0.8 }, { 3, two + 0.02, 2, 1.05 } }, press = function(now: number): number
		local u = 0
		for i, h in { one, two } do
			if now > h then
				u += 0.09 * i * exp(-4.5 * (now - h)) * sin((now - h) * 24)
			end
		end
		return u
	end })
	k:look(go, "", 0)
	k:pose(one + 0.1, one + 0.3, two - 0.5, two - 0.35, { neck = 0.08, tilt = 0.25 * k.dir, ears = 0.7 }) -- ого, прыгают
	k:cue(two + 0.05, "yip", 0.8)
	local free = Ways.catch(k, b, { at = two + 0.15, from = k.thing * V3(0, 6, 0), kind = "fish", color = if k.dir > 0 then BLUE else RED, size = 1.3 * small(k), up = 5 + 0.3 * k.h, look = "water" })
	return Ways.fed(k, b, free + 0.05, 2)
end

-- Пантера на охоте: припала, виляет задом... Прыжок, вцепилась и пятится, а рыба тянется, как резинка. Щёлк! Пантеру унесло кувырком.
local function hunt(k: any, b: any): any
	k.again = true
	local brief = k.tight == true -- времени мало: крадётся меньше, а рыбёшку ловит, только если успеет домой
	local low = 0.35
	local spy = if brief then 0.75 else 1.4 -- сколько крадётся
	k:pose(0.1, low, low + spy - 0.05, low + spy + 0.2, { lift = -0.12, neck = -0.22, ears = -0.5, tail = 0.5, chest = -0.03 })
	k:move("yard_wag", low + 0.1, spy - 0.1, 0.9)
	k:cue(low + 0.4, "leaves", 0.3)
	if not brief then
		k:cue(low + 0.9, "leaves", 0.3)
	end
	local i = pick(k)
	local plan, far = reach(k, { "nose" }, 3.6)
	local F, yaw = face(k, i)
	local n = side(F)
	local p = F * V3(0, 0, 0.5 + far)
	local h = k:leap(low + spy, p.X, p.Z, 0, 0.3 * k.h, yaw)
	k:pose(low + 1.4, low + 1.6, h - 0.1, h, { arms = 0.8, neck = 0.12, tail = 0.3, jaw = -0.7 })
	k:cue(h, "chomp", 1)
	k:cue(h, "thud", 0.6)
	local pull = 0.55 * k.h
	local q = F * V3(0, 0, 0.5 + far + pull)
	local tug = h + 0.3
	local snap = k:go(tug, q.X, q.Z, yaw, 0.42 * 0.95) + 0.45
	local pin = k.thing * PIN[i]
	local share = 0.62
	local function bite(now: number): Vector3 -- где зубы держат рыбу
		local at = k.path and k.path(now).at or CFrame.identity
		local z = F:PointToObjectSpace(at.Position).Z - far
		return F * V3(0, 3.6 + 0.12 * sin(now * 31) * ease((now - tug) / 0.5), max(0.3, z))
	end
	local function stretch(now: number): (number, number)
		local v = bite(now) - n * 0.4 - pin
		return math.atan2(v:Dot(n), -v.Y), v.Magnitude / (LONG * share)
	end
	alive(k, b, { from = h, hits = { { 0, snap, 0.25 } }, loops = { { i, snap + 0.12, -3, 1.3 } }, pull = function(j: number, now: number): (Vector3?, number, number)
		if j ~= i then
			return nil, 0, 1
		end
		local a, l = stretch(min(now, snap))
		if now < snap then
			local u = ease((now - h) / 0.12)
			return n, a * u, 1 + (l - 1) * u
		end
		local u = 1 - ease((now - snap) / 0.12)
		return n, a * u, 1 + (l - 1) * u + 0.25 * exp(-5 * (now - snap)) * sin((now - snap) * 30)
	end })
	Craft.lay(k, "nose", plan, h - 0.12, h + 0.02, snap, snap + 0.12, function(now: number): Vector3
		return bite(min(now, snap))
	end, 1.2)
	k:pose(tug, tug + 0.4, snap, snap + 0.08, { slide = 0.08, lift = -0.05, ears = -0.7, tail = 0.4, shut = 0.6, chest = -0.03 })
	k:curve(tug + 0.3, snap, "tilt", function(now: number): number
		return 0.11 * sin(now * 19) * hill(now, tug + 0.3, tug + 0.5, snap - 0.1, snap)
	end)
	for a = tug + 0.2, snap - 0.2, 0.45 do
		k:cue(a, "gust", 0.25)
	end
	k:cue(snap, "toss", 1.4)
	k:cue(snap + 0.01, "gust", 0.7)
	local up = 0.75 * k.h
	local e = F * V3(0, 0, 0.5 + far + pull + 0.35 * k.h)
	local land = k:leap(snap - k.body.sink, e.X, e.Z, 0, up, yaw * 0.5)
	local was = k.over
	local off = land - math.sqrt(8 * up / Kit.G)
	k.over = function(now: number, w: any) -- кувырок назад
		if was then
			was(now, w)
		end
		local a = max(snap, off)
		k.info.pet.act.hung = now >= a and now < land or nil -- вертится вокруг середины: летит она, а не точка под лапами
		if now > a and now < land then
			local u = (now - a) / (land - a)
			local mid = V3(0, 0.45 * k.h, 0)
			w.at = w.at * CF(mid) * A(2 * pi * (0.65 * u + 0.35 * ease(u)), 0, 0) * CF(-mid)
		end
	end
	k:pose(snap + 0.05, snap + 0.2, land - 0.15, land, { ears = 0.6, arms = 0.7, tail = 0.3, jaw = -0.4 })
	k:pose(land - 0.02, land + 0.08, land + 0.16, land + 0.45, { lift = -0.08, neck = -0.12, shut = 1 })
	k:cue(land, "thud", 0.9)
	k:cue(snap + 0.1, "yip", 0.8)
	k:look(0, "thing", 1)
	k:look(h - 0.1, "", 0)
	k:look(land + 0.3, "thing", 0.8)
	k.must = land + 0.3
	if brief and k.full < land + 4.8 then
		k:look(land + 1, "owner", 0.8)
		return Ways.shed(k, b, land + 0.55)
	end
	local free = back(k, land + 0.25, F, 0.5 + pull + 0.3 * k.h)
	local eat = Ways.catch(k, b, { at = max(free - 0.35, land + 0.6), from = pin - V3(0, 2, 0), kind = "fish", color = if i == 1 then BLUE else RED, size = small(k) * 1.2, up = 5 + 0.3 * k.h, look = "water" })
	return Ways.fed(k, b, eat + 0.05, 2)
end

return {
	fish = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "night_panther" and not k.big then
			return hunt(k, b)
		elseif k.big then
			if k.kind == "heavy" then
				return rest(k, b)
			elseif k.kind == "hoof" or k.kind == "hop" or k.kind == "hand" and not k.air and k.s ~= "yeti_king" then
				return stomp(k, b)
			end
			return suck(k, b)
		elseif k.joke then
			return twice(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
