--!nonstrict
-- Шатёр и домик-зверь. Шатёр мнут, подбрасывают, крутят зонтиком и носят вместо шляпы. Домик живой: шевелит ушами, хихикает, бодается в ответ и стучит из себя.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local Lie = require(script.Parent.Lie)
local Craft = require(script.Parent.Craft)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, sqrt, exp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.sqrt, math.exp
local ease, hill = Kit.ease, Kit.hill
local RIM, EDGE = 4.6, 4.95 -- золотой обод шатра: высота и радиус
local FLOOR = { { 0.8, 5 }, { 1.2, 4.4 }, { 3.6, 4.4 }, { 3.9, 4.95 }, { 5.3, 4.95 }, { 6.9, 3.6 }, { 7.9, 1.8 }, { 10.2, 1.7 } }
local WALL = { { 1.6, 6.3 }, { 4.5, 6.2 }, { 6, 5.7 }, { 7, 5 }, { 8.4, 4.1 }, { 9.4, 3 }, { 10.2, 2 } }

-- Наклон вокруг дальнего края: вещь приподняли за ближний. a: насколько, к зверю стоит сторона p (оси вещи).
local function tip(p: Vector3, r: number, a: number): CFrame
	local far = -p * r
	return CF(far) * CFrame.fromAxisAngle(V3(-p.Z, 0, p.X), a) * CF(-far)
end

-- Кренится в сторону p на a: стоит на том краю, куда кренится, другой приподнялся. Сквозь снег не уходит.
local function lever(p: Vector3, r: number, a: number): CFrame
	if a < 0 then
		p, a = -p, -a
	end
	return CF(p * r) * CFrame.fromAxisAngle(V3(p.Z, 0, -p.X), a) * CF(-p * r)
end
-- Глубина стены домика на высоте y в стороне x от середины, как она есть: у него лапы по углам и щёки. Шатёр круглый, ему хватает списка.
local function wall(k: any, list: { { number } }): ((number, number) -> number)?
	if list ~= WALL then
		return nil
	end
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	return function(y: number, x: number): number
		local z = 5
		for _ = 1, 3 do
			local r = skin(y, c.X + x, c.Z + z)
			z = sqrt(max(0, r * r - x * x))
		end
		return z
	end
end
-- Как далеко от середины вещи держать хребет, чтобы бок только касался её. list: радиусы вещи по высоте.
local function flank(k: any, d: number, list: { { number } }): number
	local skin = Touch.home(k)
	local deep = wall(k, list)
	local far = 0
	for _, q in skin do
		if q.X * d < 0 or q.Y > list[#list][1] or q.Y < 0.4 then
			continue
		end
		local r = list[1][2]
		for i = 2, #list do
			local a, b = list[i - 1], list[i]
			if q.Y > a[1] and q.Y <= b[1] then
				r = a[2] + (b[2] - a[2]) * (q.Y - a[1]) / (b[1] - a[1])
			end
		end
		far = max(far, (if deep then deep(q.Y, d * q.Z) else sqrt(max(0, r * r - min(q.Z * q.Z, r * r)))) + abs(q.X))
	end
	return far
end

-- Радиус вещи на высоте y.
local function wide(list: { { number } }, y: number): number
	if y <= list[1][1] then
		return list[1][2]
	end
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if y <= b[1] then
			return a[2] + (b[2] - a[2]) * (y - a[1]) / (b[1] - a[1])
		end
	end
	return 0
end
-- Как далеко от середины вещи стоять к ней мордой, чтобы ничем не войти в неё. lift: насколько поднялся. skip: кости не в счёт.
local function outside(k: any, list: { { number } }, lift: number, skip: { string }?): number
	local far, deep = 0, wall(k, list)
	for _, q in Touch.home(k, skip) do
		local w = wide(list, q.Y + lift)
		if abs(q.X) < w or deep and q.Y + lift < 2 and abs(q.X) < 8.3 then
			far = max(far, (if deep then max(deep(max(0.25, q.Y + lift), q.X), if q.Y + lift < 2 then deep(1, q.X) else 0) else sqrt(w * w - q.X * q.X)) - q.Z)
		end
	end
	return far + 0.15
end
local function roof(r: number): number
	return if r < 1 then 10.5 elseif r < 2 then 10.5 - 0.6 * (r - 1) elseif r < 3 then 9.9 - 0.7 * (r - 2) elseif r < 4.2 then 9.2 - 0.9 * (r - 3) else 0
end

type Home = { [string]: any }
-- Общее: тело вещи, где она, полог или уши.
local function home(k: any, den: boolean): Home
	local c = k:at(0, 0, 0)
	local o: Home = { c = c, body = Acts.thing(k, "Body"), flips = {}, den = den, r = if den then 6.1 else EDGE, top = if den then 10.5 else 10.2 }
	local face = k.thing:VectorToObjectSpace(V3(0, 0, 1))
	o.p = V3(face.X, 0, face.Z).Unit -- к зверю, в осях вещи
	local leans = {}
	function o.lean(at: number, dir: Vector3, amp: number, w: number, calm: number)
		table.insert(leans, { at, (k.thing:VectorToObjectSpace(dir) * V3(1, 0, 1)).Unit, amp, w, calm })
	end
	table.insert(o.body.layers, function(t: number): (CFrame, Vector3)
		local cf = CFrame.identity
		for _, q in leans do
			local a = Kit.ring(t, q[1], q[3], q[4], q[5])
			if abs(a) > 1e-4 then
				cf *= lever(q[2], 0.9 * o.r, a)
			end
		end
		return cf, Vector3.one
	end)
	function o.kick(at: number, amp: number)
		table.insert(o.flips, { at, amp })
	end
	local function flap(t: number, late: number): number
		local a = 0
		for _, q in o.flips do
			a += Kit.ring(t, q[1] + late, q[2], 7.5, 2.2)
		end
		return a
	end
	if den then
		o.ears = {}
		function o.ear(a: number, b: number, c2: number, d: number, amp: number, which: number?) -- прижал (амп > 0) или навострил
			table.insert(o.ears, { a, b, c2, d, amp, which })
		end
		for i, side in { 1, -1 } do
			k:toy("Ear" .. i, function(t: number): CFrame
				local w = 0.5 * flap(t, 0.04 * i)
				for _, q in o.ears do
					if not q[6] or q[6] == i then
						w += q[5] * hill(t, q[1], q[2], q[3], q[4])
					end
				end
				return A(0.35 * flap(t, 0.02), 0, -side * w)
			end)
		end
	else
		k:toy("Flap", function(t: number): CFrame
			return A(-flap(t, 0), 0, 0.5 * flap(t, 0.08))
		end)
	end
	-- Удар о снег после подскока.
	function o.thud(at: number, power: number)
		k:cue(at, "thud", power)
		k:snow(at, V3(c.X, 0.1, c.Z), o.r, 0.5 + 0.6 * power)
		o.body.press(at, at + 0.06, 0.13 * power, 0.04)
		o.kick(at, 0.7 * power)
	end
	function o.hop(at: number, high: number): number
		o.body.press(at - 0.04, at, min(0.08, 0.05 * high), 0.12)
		local down = o.body.hop(at, high)
		o.kick(at + 0.05, 0.5)
		o.thud(down, min(1, 0.35 + 0.15 * high))
		return down
	end
	-- Снег съехал с крыши зверю на голову.
	function o.slide(at: number, z: number)
		for i = 0, 2 do
			Touch.burst(k, at + 0.07 * i, V3(c.X + 1.3 * (i - 1), 6.4 - 1.2 * i, z - 0.3 + 0.5 * i), "snow", 5, 1.2)
		end
		k:cue(at + 0.1, "toss", 0.5)
	end
	k.floor = k.flat
	return o
end

-- Точка на вещи вместе с её наклоном (оси сцены). p: место в осях вещи.
local function follow(k: any, o: Home, p: Vector3): (number) -> Vector3
	return function(t: number): Vector3
		local cf, size = o.body.state(t)
		return k.thing * (cf * (p * size))
	end
end

---------------------------------------------------------------------------
-- Кошки: на задние лапы, передние на крышу и мнёт, как плед
---------------------------------------------------------------------------
local function knead(k: any, den: boolean): any?
	local o = home(k, den)
	local c, d, h, len = o.c, k.dir, k.h, k.len
	local hind = -99
	for _, l in k.legs do
		hind = max(hind, l.a.Z)
	end
	local fore = k:front(d)
	local L = hind - fore.a.Z
	local high = if den then 6.3 else 5.6
	local r = if den then 7 else 4.75
	local tilt = clamp(math.asin(clamp((high - 0.25 * len) / L, 0, 0.8)), 0.4, 0.82)
	local z = c.Z + r + 0.3 * len + L * cos(tilt) - hind + 0.3
	local far = max(z, c.Z + outside(k, if den then WALL else FLOOR, 0) + 0.11 * h) -- на четырёх лапах морда ещё снаружи
	if not Acts.near(k, c.X, far, 3.4) or not Kit.free(k.info, c.X, far, 0) then
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, c.X, far, 1, 0.9, 0)
	-- Присел, вильнул задом, встал.
	k:pose(ready - 0.1, ready + 0.12, ready + 0.25, ready + 0.45, { lift = -0.07, neck = -0.1, ears = -0.3, tail = 0.5 })
	k:curve(ready, ready + 0.35, "shift", function(now: number): number
		return 0.025 * sin(26 * (now - ready)) * hill(now, ready, ready + 0.08, ready + 0.25, ready + 0.35)
	end)
	local up = ready + 0.8
	k:go(ready + 0.36, c.X, z, 0, 1.6) -- уже на задних подступает ближе
	local pace = 0.36 + 0.008 * h
	local n = max(3, math.floor((k.long - 1.4 - up) / pace))
	local off = up + pace * n + 0.1
	local down = off + 0.5
	local busy = {}
	local list = {}
	for i = 1, n do
		table.insert(list, { up + pace * (i - 0.4), if i % 2 == 0 then d else -d, 0.6 + 0.4 * i / n })
	end
	local deep = if den then 0.09 else 0.31
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local side = k.thing:VectorToObjectSpace(V3(1, 0, 0))
		local cf = lever(o.p, 0.9 * o.r, 0.05 * hill(now, up - 0.08, up + 0.15, off - 0.05, off + 0.1))
		local s = 0
		for _, q in list do -- продавил на треть, отпустил: выпрыгнула выше, чем была
			local u = now - q[1]
			local w = q[3] * (if u < 0.08 then ease((u + 0.1) / 0.18) else cos(13 * (u - 0.08)) * exp(-4.5 * (u - 0.08)))
			cf *= lever(side, 0.9 * o.r, 0.055 * q[2] * w)
			s += deep * w
		end
		s = clamp(s, -0.16, 1.1 * deep)
		return cf, V3(1 + 0.3 * s, 1 - s, 1 + 0.3 * s)
	end)
	for s, name in { [1] = "R", [-1] = "L" } do
		local l = k:front(s)
		busy[l] = true
		local spot = follow(k, o, k.thing:VectorToObjectSpace(V3(1.5 * s, 0, r)) + V3(0, high, 0))
		local points: { any } = { { up - 0.16, V3(c.X + 1.5 * s, high + 0.3 * len, c.Z + (if den then 7.4 + 0.25 * len else r + 0.35 * len)), -0.8 }, { up + 0.02 * s, spot, -0.5, hit = true } }
		for _, q in list do
			if q[2] == s then
				table.insert(points, { q[1] - 0.26, spot, -0.5 })
				table.insert(points, { q[1] - 0.13, function(now: number): Vector3
					return spot(now) + V3(0, 0.3 * len, 0.12 * len)
				end, -0.9 })
				table.insert(points, { q[1], spot, -0.35, hit = true })
			end
		end
		table.insert(points, { off, spot, -0.5 })
		table.insert(points, { off + 0.2, V3(c.X + 1.2 * s, high * (if den then 0.95 else 0.75), c.Z + o.r + (if den then 1.1 else 0) + 0.5 * len), -0.5 })
		k:paw(l, ready + 0.3, down + 0.03, points)
	end
	k:wait(off - 0.05)
	table.insert(k.stops, { down, c.X, far, y = 0, yaw = 0 })
	k:rear(ready + 0.32, up, down, tilt, busy)
	k:cue(up, "thud", 0.4)
	o.lean(up, V3(0, 0, -1), 0.07, 12, 4)
	o.kick(up, 0.5)
	for i, q in list do
		k:cue(q[1], "peck", 0.25)
		k:pose(q[1] - 0.12, q[1] + 0.06, q[1] + 0.1, q[1] + 0.32, { pitch = if den then 0 else -0.14 * q[3], lift = if den then 0 else -0.04 * q[3], roll = -0.05 * q[2], chestY = 0.09 * q[2], tilt = 0.12 * q[2] })
		o.kick(q[1], 0.12)
		if den then
			o.ear(q[1] - 0.05, q[1] + 0.05, q[1] + 0.12, q[1] + 0.3, 0.35, if q[2] > 0 then 1 else 2)
		end
	end
	k:pose(up + 0.2, up + 0.6, off - 0.2, off, { shut = 0.9, neck = 0.12, ears = -0.25, tail = 0.5, jaw = -0.15 }) -- блаженствует
	k:curve(up, off, "tail", function(now: number): number
		return 0.25 * sin(5 * (now - up)) * hill(now, up, up + 0.2, off - 0.2, off)
	end)
	k:look(up + 0.1, "", 0)
	-- Оттолкнулся: вещь кивнула прочь и назад, снег съехал на нос.
	o.lean(off + 0.02, V3(0, 0, -1), 0.17, 9, 2.6)
	o.kick(off + 0.05, 0.9)
	if not den then -- распрямился пружиной и подпрыгнул
		o.thud(o.body.hop(off + 0.08, 0.9), 0.5)
	end
	o.slide(off + 0.3, c.Z + r)
	k:cue(down, "thud", 0.5)
	k:pose(down - 0.05, down + 0.1, down + 0.2, down + 0.5, { lift = -0.06, neck = 0.14, shut = 1, ears = -0.7 })
	k:look(down + 0.1, "thing", 0.9)
	k:finish(down + 0.1)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Копытные и тяжёлые: чешет бок
---------------------------------------------------------------------------
local function rub(k: any, den: boolean): any?
	local o = home(k, den)
	local c, d = o.c, k.dir
	local yaw = d * pi / 2
	local side = k:tip(if d > 0 then "sideR" else "sideL")
	local z = c.Z + flank(k, d, if den then WALL else FLOOR) - 0.15
	local x = c.X
	if not Kit.free(k.info, x, z + 0.4, yaw) or not Acts.near(k, x, z, 3.2) then
		return nil
	end
	local t = k:notice(true)
	local on = k:spin(t - 0.1, x, z + 0.9 + (if k.big then 0.09 * k.h else 0) + (if k.s == "sand_moloch" and k.big then 1.5 else 0), yaw) -- у большого лапы на развороте метут шире
	on = k:go(on, x, z - 0.2, yaw, 0.8)
	k:look(on - 0.5, "", 0) -- стоит боком: взгляд на вещь сунул бы морду в неё
	local w = 2 * pi * (if k.kind == "heavy" then 0.95 else 1.25)
	local lean = max(on + 1.3, k.long - 2)
	local off = lean + 0.6
	local function wave(now: number): number
		return hill(now, on - 0.1, on + 0.25, lean - 0.15, lean + 0.15)
	end
	local along = k.thing:VectorToObjectSpace(V3(1, 0, 0))
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3) -- трётся: вещь тянет за шерстью, с опозданием
		local a = 0.075 * sin(w * (now - on) - 0.7) * wave(now)
		return lever(along, 0.9 * o.r, a) * lever(o.p, 0.9 * o.r, -0.03 * wave(now) * (1 + sin(2 * w * (now - on))) - 0.13 * hill(now, lean, lean + 0.4, off, off + 0.08)), Vector3.one
	end)
	k:curve(on - 0.1, lean + 0.2, "slide", function(now: number): number
		return 0.075 * sin(w * (now - on)) * wave(now) * -d
	end)
	k:curve(on - 0.1, lean + 0.2, "roll", function(now: number): number
		return -d * (0.05 + 0.05 * sin(2 * w * (now - on))) * wave(now)
	end)
	k:curve(on - 0.1, lean + 0.2, "neck", function(now: number): number
		return (0.16 + 0.08 * sin(2 * w * (now - on) - 0.8)) * wave(now)
	end)
	k:pose(on, on + 0.35, off - 0.1, off + 0.1, { shut = 1, ears = -0.3, jaw = -0.2, tail = 0.4 })
	for a = on + 0.25, lean, pi / w do
		k:cue(a, "creak", 0.35)
		o.kick(a, 0.3)
		if den then
			o.ear(a - 0.1, a + 0.1, a + 0.15, a + 0.4, 0.3)
		end
	end
	-- Навалился всем весом, вещь спружинила и отодвинула его.
	k:pose(lean - 0.1, lean + 0.35, off - 0.02, off + 0.12, { roll = -0.13 * d, neck = 0.24, lift = -0.03 })
	k:go(lean, x, z + (if k.s == "toxic_hydra" then 0.6 else -0.5), yaw, 0.7) -- у гидры первыми навалились бы головы
	local back = Acts.room(k, x, z, 0, max(1.2 + 0.05 * k.h, c.Z + outside(k, if den then WALL else FLOOR, 0) + 0.3 - z)) -- морда на развороте не метёт по стене
	k:wait(off)
	k:skid(off, max(0.42, back / 9), x, z + back, yaw)
	o.lean(off, V3(0, 0, 1), 0.2, 9, 2.4)
	o.kick(off, 1)
	o.slide(off + 0.15, c.Z + o.r)
	k:cue(off + 0.02, "skid", 0.6)
	k:snow(off + 0.1, V3(x, 0.1, z + 0.6), 1.6, 0.7)
	k:pose(off, off + 0.1, off + 0.3, off + 0.65, { ears = 0.9, neck = 0.16, roll = 0.09 * d, jaw = -0.4, tail = 0.7 })
	if den then
		o.ear(off - 0.1, off, off + 0.5, off + 0.9, -0.3)
	end
	k:look(off + 1, "thing", 0.9)
	if k.s == "ember_tarsier" then -- руки к груди, пока разворачивается: иначе метут по стене
		k:pose(off + 0.3, off + 0.6, off + 1.4, off + 1.8, { arms = -1 })
	end
	k:finish(off + 0.6)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- На самый верх: птица флюгером на короне, прыгун и птица меж ушей домика
---------------------------------------------------------------------------
local function perch(k: any, den: boolean): any?
	local at = if den then k:at(0, 0, 0.7) else k:at(-0.35, 0, -0.15)
	local top, room = if den then 10.35 else 10.1, if den then 1.7 else 1.4
	local fit = min(1, room / max(0.5, k.foot.r))
	if fit < 0.3 then
		return nil
	end
	local o = home(k, den)
	local d, h = k.dir, k.h
	local t = max(0.4, k:notice(true))
	k:tuck(t, t + k.body.sink, 999, 1000, fit)
	local on = k:leap(t, at.X, at.Z - k.foot.mid, top, (if den then 3.2 else 1.4) + 0.06 * h, 0)
	if den then -- ноги поджаты под себя, чтобы не волочить их сквозь стену
		k:pose(t + k.body.sink + 0.02, t + k.body.sink + 0.14, on - 0.2, on - 0.04, { B = { 0.12, 0.44, 0.36 } })
	end
	k:pose(t, t + k.body.sink, on - 0.2, on + 0.1, { ears = -0.5, tail = 0.4, arms = 0.6 })
	k.floor = function(x: number, z: number): number
		local far = (k.info.spot:PointToObjectSpace(V3(x, 0, z)) * V3(1, 0, 1) - at * V3(1, 0, 1)).Magnitude
		return if den then roof(far) elseif far < 3 then top else 0
	end
	k.dip = function(_: number, _: number, now: number): number
		return k:sag(now)
	end
	-- Скачет на макушке и крутится флюгером, пока есть время.
	local late = k.full < 6 and k.body.tail - k.body.nose > (if den then 1 else 2.5) -- хвост длинный, прыгать вниз далеко, а дело короткое: слезает задом, без разворота
	local highs = if k.kind == "hop" then { 1.6, 2.4 } else { 0.9 }
	local due = on
	for _, q in highs do
		due += 0.22 + Acts.time(q)
	end
	while due < k.long - 3.1 do
		local q = if #highs % 2 == 1 then 0.6 else (if k.kind == "hop" then 1.8 else 1)
		table.insert(highs, q)
		due += 0.22 + Acts.time(q)
	end
	table.insert(highs, 0.5)
	local away = if late then 0 else k:away()
	local last = k:bounce(highs, 0.8, away + (if #highs > 3 then 2 * pi * (if away < 0 then -1 else 1) else 0))
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local s = k:sag(now) / top
		return CFrame.identity, V3(1 + 0.5 * s, 1 - s, 1 + 0.5 * s)
	end)
	for i, q in k.hops do
		k:cue(q.at, "thud", 0.45)
		o.kick(q.at, 0.8)
		if den then
			o.ear(q.at - 0.02, q.at + 0.08, q.at + q.press, q.at + q.press + 0.25, 0.75)
		end
		if i < #k.hops then
			local a, time = q.at + q.press, 2 * q.up / Kit.G
			k:pose(a, a + time * 0.35, a + time * 0.6, a + time, { ears = 0.7, jaw = -0.3, tail = 0.5, arms = 0.8, spread = 0.8 })
		end
	end
	k:look(on, "", 0)
	-- Ловит равновесие, потом замирает королём и кричит на весь двор.
	local go = max(last + 1.1, k.long - (if den and k.body.tail > 5 then 1.75 else 1.35))
	k:curve(on + 0.1, last + 0.45, "roll", function(now: number): number
		return 0.14 * sin(9 * (now - on)) * hill(now, on + 0.1, on + 0.3, last, last + 0.45)
	end)
	k:raw(function(now: number, out: { [string]: Vector3 })
		local s, w = sin(9 * (now - on)), hill(now, on - 0.1, on + 0.15, last + 0.1, last + 0.5)
		if w > 0 then
			for _, q in { { "R", 1 }, { "L", -1 } } do
				local side = q[2] :: number
				out["Wing" .. q[1]] = V3(0, 0, side * (0.55 + 0.4 * s * side) * w)
				out["Arm" .. q[1]] = V3(0.5 * w, 0, side * (0.6 + 0.4 * s * side) * w)
			end
		end
	end)
	local cry = last + 0.45
	k:pose(cry - 0.25, cry - 0.02, cry + 0.4, cry + 0.7, { neck = 0.36, head = 0.12, chest = 0.12, jaw = -0.7, spread = 1, beat = 0.5, tail = 0.6, ears = 0.6, lift = 0.02 })
	k:cue(cry, if k.kind == "hop" then "yip" else "howl", 0.5)
	k:look(cry + 0.4, "owner", 0.9)
	if den then -- уху щекотно: дёрнулось раз, два и смахнуло гостя
		for i, a in { go - 0.75, go - 0.4 } do
			o.ear(a, a + 0.07, a + 0.1, a + 0.24, -0.45 * i, if d > 0 then 1 else 2)
			k:pose(a, a + 0.08, a + 0.14, a + 0.32, { tilt = 0.25 * d, ears = 0.6, roll = 0.03 * d })
		end
		o.ear(go + k.body.sink - 0.12, go + k.body.sink, go + k.body.sink + 0.05, go + k.body.sink + 0.4, -0.8)
	end
	-- Длинный хвост: приземляется дальше, чтобы на развороте не мести им по стене.
	local keep = k.body.tail
	if den and away ~= 0 and keep > 5 then
		k.body.tail += Acts.room(k, 0, keep - k.body.nose, k:last().yaw + pi, if k.s == "inferno_dragon" then 1 else 3.6)
	end
	local down = k:descend(go, if k.kind == "bird" then 1 + (if den and k.body.tail < 7 then 0.4 * k.body.tail else 0) else (if den then 1.4 + 3.2 else 1.4) + 0.06 * h)
	k.body.tail = keep
	if den and k.s == "phoenix" then -- крылья прижаты, пока разворачивается у стены
		k:pose(down, down + 0.25, down + 1.1, down + 1.4, { beat = 0.8 })
	end
	k.closes[1][3], k.closes[1][4] = down - 0.3, down
	if den then
		k:pose(go + k.body.sink + 0.02, go + k.body.sink + 0.12, down - 0.24, down - 0.05, { B = { 0.3 * 1, 0.8 * 1, 0.7 * 1 } })
	end
	o.lean(go + k.body.sink, V3(0, 0, -1), 0.13, 10, 2.8)
	k:pose(go + k.body.sink, go + k.body.sink + 0.2, down - 0.15, down + 0.2, { spread = 1, beat = 0.7, arms = 0.8, tail = if den and k.kind == "hop" then -0.5 else 0, ears = 0.6 })
	k:cue(down, "thud", 0.5)
	k:finish(down + 0.4)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Прыгун на шатре: запрыгнул на купол и съехал с него задом
---------------------------------------------------------------------------
local function dome(r: number): number
	return if r > 5 then 0 elseif r > 3.6 then 5.1 + (5 - r) / 1.4 * 1.8 else 6.9 + (3.6 - r) / 1.9 * 0.95
end
local function slide(k: any): any?
	local o = home(k, false)
	local c, d, h = o.c, k.dir, k.h
	local mid = k.foot.mid
	local fit = min(1, 1.3 / max(0.5, k.foot.r))
	local t = max(0.35, k:notice(true))
	k.floor = function(x: number, z: number): number
		return dome((k.info.spot:PointToObjectSpace(V3(x, 0, z)) * V3(1, 0, 1) - c * V3(1, 0, 1)).Magnitude)
	end
	local function ride(from: number, r: number, slow: number): number
		k:tuck(from, from + k.body.sink, from + 0.9 + slow, from + 1.2 + slow, fit)
		local on = k:leap(from, c.X, c.Z + r - mid, dome(r), 1.5 + 0.08 * h, 0)
		k:cue(on, "thud", 0.4)
		o.body.press(on, on + 0.08, 0.13, 0.05)
		o.lean(on, V3(0, 0, 1), 0.06, 10, 3)
		o.kick(on, 0.8)
		-- Скребёт лапами, а сам едет.
		local rim = on + 0.15 + slow
		k:wait(on + 0.15)
		for i = 1, 5 do
			local u = i / 5
			local now = r + (4.95 - r) * u * u
			table.insert(k.stops, { on + 0.15 + slow * u, c.X, c.Z + now - mid, y = dome(now) , yaw = 0, how = "slide" })
		end
		k:pose(on - 0.1, on + 0.1, rim - 0.02, rim + 0.16, { pitch = 0.5, neck = -0.2, tail = 0.4, lift = -0.05 })
		k:curve(on + 0.1, rim, "roll", function(now: number): number
			return 0.11 * sin(24 * (now - on)) * hill(now, on + 0.1, on + 0.2, rim - 0.1, rim)
		end)
		k:raw(function(now: number, out: { [string]: Vector3 })
			local w = hill(now, on, on + 0.12, rim - 0.05, rim + 0.05)
			if w > 0 then
				for _, q in { { "R", 1 }, { "L", -1 } } do
					local s = sin(24 * now) * (q[2] :: number)
					out["Arm" .. q[1]] = V3((0.7 + 0.6 * s) * w, 0, 0.3 * (q[2] :: number) * w)
				end
			end
		end)
		k:pose(on, on + 0.1, rim, rim + 0.3, { ears = 0.9, flash = 0.6, jaw = -0.4 })
		k:cue(on + 0.2, "skid", 0.5)
		local z = c.Z + 5.5 - Touch.front(k, 5, 2)
		local s = k:last()
		local time = sqrt(2 * 5.1 / Kit.G) + 0.06
		z = max(z, s[3] + 1.4)
		table.insert(k.stops, { rim + time, c.X, z, y = 0, yaw = 0, how = "leap", high = 0.35, sink = 0, set = k.body.set })
		o.lean(rim, V3(0, 0, -1), 0.12, 11, 3)
		o.kick(rim, 1)
		k:cue(rim + time, "thud", 0.6)
		k:snow(rim + time, V3(c.X, 0.1, z), 1.5, 0.8)
		k:pose(rim + time - 0.02, rim + time + 0.08, rim + time + 0.2, rim + time + 0.45, { lift = -0.09, pitch = 0.1, shut = 1, ears = -0.6 })
		return rim + time
	end
	local down = ride(t, 2.9, 0.75)
	if k.long - down > 2.2 then -- понравилось: ещё раз, с разбега повыше
		k:look(down + 0.2, "thing", 0.9)
		k:pose(down + 0.3, down + 0.42, down + 0.5, down + 0.65, { lift = -0.06, ears = 0.7, tail = 0.7, tilt = 0.25 * d })
		down = ride(down + 0.55, 2.5, 0.6)
	end
	o.slide(down + 0.12, c.Z + EDGE)
	k:finish(down + 0.2)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Парящий и шатёр: надул, шатёр взлетел шаром и опустился
---------------------------------------------------------------------------
local function balloon(k: any): any?
	local o = home(k, false)
	local c, d, h = o.c, k.dir, k.h
	local goal = V3(c.X, 3.4, c.Z + EDGE + 0.3)
	local x, z = Acts.stand(k, "nose", goal, 0, 9, 0.9)
	local t = k:notice(true)
	local a = Acts.walk(k, t, x, z, 1, 0.9, 0)
	k:touch("nose", a - 0.4, a, a + 1.5, a + 1.8, goal, 0.8)
	-- Вдох, вдох, дует долго.
	k:pose(a, a + 0.3, a + 0.42, a + 0.55, { pitch = 0.12, chest = 0.12, neck = 0.16, slide = 0.05, spread = 0.7, beat = 0.3 })
	local blow = a + 0.52
	local free = blow + 0.85
	k:pose(blow - 0.05, blow + 0.1, free - 0.1, free + 0.15, { pitch = -0.08, neck = -0.16, slide = -0.05, jaw = -0.5, ears = -0.6, tail = 0.4 })
	k:curve(blow, free, "tilt", function(now: number): number
		return 0.03 * sin(36 * now) * hill(now, blow, blow + 0.1, free - 0.1, free)
	end)
	k:cue(blow, "gust", 0.9)
	for i = 0, 3 do
		Touch.burst(k, blow + 0.18 * i, V3(c.X, 3.2, c.Z + EDGE - 0.3), "mist", 3, 0.9)
	end
	local land = max(free + 1.9, k.long - 1.4)
	local high = 4.2
	local function up(now: number): number
		return high * ease((now - free + 0.25) / 0.9) * (1 - ease((now - land + 0.75) / 0.75) ^ 1.6)
	end
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local fat = 0.13 * hill(now, blow, free, land - 0.7, land)
		local y = up(now)
		local w = min(1, y / 2)
		return CF(0, y, 0) * A(0.09 * sin(2.6 * (now - free)) * w, 0.5 * d * ease((now - free) / (land - free)) * 0, 0.09 * cos(2.2 * (now - free)) * w), V3(1 + fat, 1 + 0.5 * fat, 1 + fat)
	end)
	for q = free, land, 0.5 do
		o.kick(q, 0.45)
	end
	-- Провожает глазами вверх, качается вместе с ним.
	local clear = Acts.room(k, x, z, 0, 1.5 + 0.08 * h)
	k:wait(free + 0.1)
	k:glide(free + 0.7, x, 0, z + clear, 0)
	k:look(free, "", 0)
	k:pose(free + 0.1, free + 0.5, land - 0.6, land - 0.1, { neck = 0.34, head = 0.16, pitch = 0.1, ears = 0.7, jaw = -0.3, spread = 0.5 })
	k:curve(free + 0.3, land - 0.2, "roll", function(now: number): number
		return 0.13 * cos(2.2 * (now - free)) * hill(now, free + 0.3, free + 0.7, land - 0.5, land - 0.2)
	end)
	o.thud(land, 0.9)
	k:cue(land + 0.03, "gust", 0.6)
	Touch.burst(k, land + 0.02, V3(c.X, 1.2, c.Z + EDGE), "snow", 12, 1.5)
	Acts.blown(k, land + 0.05, land + 0.5, 0.9)
	k:look(land + 0.45, "thing", 0.9)
	k:finish(land + 0.6)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Руки: приподнял шатёр за край и заглянул, как под напёрсток
---------------------------------------------------------------------------
local function peek(k: any): any?
	local o = home(k, false)
	local c, d, h = o.c, k.dir, k.h
	local x, z = Acts.stand(k, "armR", V3(c.X + k:tip("armR").X * 0.8, RIM, c.Z + EDGE), 0, 7, 0.86)
	local t = k:notice(true)
	local on = Acts.walk(k, t, c.X, z, 1, 0.9, 0) + 0.4
	local up = on + 0.75
	local drop = max(up + 1.5, k.long - 1.7)
	local most = 0.42
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local w = ease((now - on - 0.12) / 0.6)
		local a = if now < drop then most * w + 0.015 * sin(23 * now) * w else most * (1 - ((now - drop) / 0.26) ^ 2)
		return if now > drop + 0.26 or now < on then CFrame.identity else tip(o.p, 4.6, max(0, a)), Vector3.one
	end)
	for s, name in { [1] = "armR", [-1] = "armL" } do
		local wide = clamp(abs(k:tip(name).X), 1.2, 2.6)
		local own = k.thing:VectorToObjectSpace(V3(wide * s, 0, EDGE + 0.1)) + V3(0, 4.3, 0)
		local spot = follow(k, o, own)
		k:touch(name, on - 0.45, on, drop - 0.02, drop + 0.3, function(now: number): Vector3
			return spot(min(now, drop)) + V3(0, 0.35 * h * ease((now - drop) / 0.25), 0.25 * h * ease((now - drop) / 0.25))
		end, 1.2)
	end
	k:cue(on, "peck", 0.4)
	k:cue(on + 0.2, "creak", 0.5)
	o.kick(on + 0.2, 0.7)
	k:pose(on - 0.3, on, on + 0.1, on + 0.35, { lift = -0.06, pitch = -0.08, neck = -0.05 })
	-- Поднял и нагнул голову под край: слева, справа. Никого.
	k:look(on, "", 0)
	k:pose(on + 0.2, up, drop - 0.1, drop + 0.1, { lift = -0.04, neck = -0.34, head = 0.05, pitch = -0.06, ears = 0.6 })
	k:curve(up - 0.1, drop - 0.05, "tilt", function(now: number): number
		return 0.42 * d * sin(2 * pi * (now - up) / max(1, drop - up)) * hill(now, up - 0.1, up + 0.2, drop - 0.3, drop - 0.05)
	end)
	for i = 0, 2 do
		Touch.burst(k, up + 0.3 + 0.35 * i, V3(c.X + 1.2 * (i - 1), 1.2, c.Z + 3.2), "spark", 3, 0.7)
	end
	-- Выронил.
	local hit = drop + 0.26
	o.thud(hit, 1)
	Touch.burst(k, hit + 0.02, V3(c.X, 1, c.Z + EDGE + 0.3), "snow", 14, 1.6)
	o.lean(hit + 0.02, V3(0, 0, 1), 0.07, 13, 4)
	local down = Acts.startle(k, hit + 0.03, 0.75)
	k:pose(hit, hit + 0.1, hit + 0.3, hit + 0.6, { shut = 1 })
	k:look(down, "thing", 0.95)
	k:finish(down + 0.4)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Щупальца: раскрутил, как зонтик, и сам закружился
---------------------------------------------------------------------------
local function whirl(k: any): any?
	local o = home(k, false)
	local c, d, h = o.c, k.dir, k.h
	local x, z = Acts.stand(k, "tentAL", V3(c.X, RIM, c.Z + EDGE), 0, 9, 0.84)
	local t = k:notice(true)
	local a = Acts.walk(k, t, x, z, 1, 0.9, 0) + 0.3
	local last = max(a + 1.6, k.long - 2.3)
	local pace = 0.42
	local n = math.floor((last - a) / pace)
	local hits = {}
	for i = 0, n do
		table.insert(hits, a + pace * i)
	end
	last = hits[#hits]
	-- Каждый шлепок добавляет хода, без шлепков ход тает; под конец встаёт точно на место.
	local stop = last + 1.05
	local turn = 0
	for i in hits do
		turn += 0.35 + 0.22 * i
	end
	local round = 2 * pi * max(1, math.floor(turn / (2 * pi) + 0.5))
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local u = clamp((now - a) / (stop - a), 0, 1)
		local yaw = round * (if u < 0.6 then u * u / 0.6 else 1 - (1 - u) ^ 2 / 0.4)
		local fast = sin(pi * u)
		return A(0, -d * yaw, 0) * A(0.035 * fast * sin(9 * now), 0, 0.035 * fast * cos(9 * now)), V3(1 + 0.05 * fast, 1 - 0.03 * fast, 1 + 0.05 * fast)
	end)
	for i, q in hits do
		for _, s in if i % 2 == 0 then { 1 } else { -1 } do
			k:touch(if s > 0 then "tentAR" else "tentAL", q - 0.26, q - 0.02, q + 0.06, q + 0.34, function(now: number): Vector3
				local u = clamp((now - q) / 0.2, -1, 1)
				return V3(c.X + d * (-1 + 3 * max(0, u)) + 1.8 * s * max(0, -u), RIM + 0.4 + 1.6 * max(0, -u), c.Z + EDGE + 0.1 + 2.2 * max(0, -u) + 0.7 * max(0, u))
			end, 0.95)
		end
		k:cue(q, "peck", 0.35)
		o.kick(q, 0.6)
		k:pose(q - 0.2, q, q + 0.05, q + 0.3, { chestY = 0.12 * d, roll = -0.06 * d })
	end
	-- Голова ходит кругом вслед за короной.
	k:look(a, "", 0)
	k:curve(a + 0.4, stop + 0.5, "look", function(now: number): number
		return 0.36 * sin(7 * (now - a)) * hill(now, a + 0.4, a + 0.9, stop, stop + 0.5)
	end)
	k:curve(a + 0.4, stop + 0.5, "neck", function(now: number): number
		return 0.2 * cos(7 * (now - a)) * hill(now, a + 0.4, a + 0.9, stop, stop + 0.5)
	end)
	-- Закружилась голова.
	k:curve(last + 0.4, stop + 0.75, "roll", function(now: number): number
		return 0.24 * sin(6.5 * (now - last)) * hill(now, last + 0.4, last + 0.7, stop + 0.3, stop + 0.75)
	end)
	k:pose(last + 0.3, last + 0.6, stop + 0.2, stop + 0.6, { shut = 0.6, ears = -0.4, jaw = -0.3, lift = -0.05 })
	o.kick(stop, 0.9)
	k:cue(stop, "creak", 0.5)
	k:finish(stop + 0.55)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Бросок носом. fly: место в воздухе; низкий кувыркает шатёр, великан надевает его шляпой
---------------------------------------------------------------------------
local function toss(k: any, o: Home, at: number, tool: string, from: Vector3, high: number, power: number)
	k:touch(tool, at - 0.45, at - 0.14, at + 0.04, at + 0.32, function(now: number): Vector3
		local dip, up = hill(now, at - 0.32, at - 0.14, at - 0.1, at), ease((now - at + 0.06) / 0.16)
		return from + V3(0, -0.5 * dip + high * up, 0.25 * up)
	end, 0.9)
	k:pose(at - 0.34, at - 0.12, at - 0.07, at + 0.02, { pitch = -0.08 * power, neck = -0.12, lift = -0.05 * power, ears = -0.6 })
	k:pose(at - 0.04, at + 0.08, at + 0.15, at + 0.4, { pitch = 0.13 * power, neck = 0.3 * power, head = 0.12, lift = 0.015, ears = 0.6, tail = 0.6, jaw = -0.25 })
	k:cue(at, "toss", 0.4 + 0.4 * power)
end
local function flip(k: any): any?
	local o = home(k, false)
	local c, d = o.c, k.dir
	local y = clamp(k:tip("nose").Y, 2.6, 4.2)
	local goal = V3(c.X, Acts.clear(k, "nose", y), c.Z + EDGE + 0.15)
	local x, z = Acts.stand(k, "nose", goal, 0, 9, 0.88)
	if not Acts.near(k, x, z, 3) then
		return nil
	end
	local t = min(0.3, k:notice(true))
	local a = Acts.walk(k, t, x, z, 1.1, 0.8, 0) + 0.38
	local n = if k.full > 6.3 then 3 else 2
	local free = Acts.vacant(k, { { c.X, c.Z, 6.2 } }, 1.4) -- на сальто нужен круг больше самого шатра
	local lifts = {}
	for i = 1, if free then n - 1 else n do -- поддел край: встал на дыбы и шлёпнулся
		table.insert(lifts, { a, 0.14 + 0.13 * i })
		toss(k, o, a, "nose", goal, 1.2, 0.6 + 0.15 * i)
		local fall = 0.5 + 0.1 * i
		o.thud(a + fall, 0.4 + 0.15 * i)
		k:pose(a + fall - 0.03, a + fall + 0.05, a + fall + 0.1, a + fall + 0.3, { neck = -0.06, shut = 0.8, ears = -0.5, lift = -0.03 })
		a += fall + 0.5
	end
	local big = if free then a + 0.05 else 1e3
	local time = Acts.time(4.6)
	if free then
		toss(k, o, big, "nose", goal, 2.4, 1.2)
	end
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		for _, q in lifts do
			local u = (now - q[1]) / (0.4 + q[2])
			if u > 0 and u < 1 then
				return tip(o.p, 4.6, q[2] * 4 * u * (1 - u)), Vector3.one
			end
		end
		local u = (now - big) / time
		if u > 0 and u < 1 then -- сальто
			return CF(0, 4.6 * 4 * u * (1 - u), 0) * CF(0, 5, 0) * CFrame.fromAxisAngle(V3(-o.p.Z, 0, o.p.X), 2 * pi * ease(u * 0.9 + 0.05)) * CF(0, -5, 0), Vector3.one
		end
		return CFrame.identity, Vector3.one
	end)
	local land = if free then big + time else a - 0.5
	if free then
		o.kick(big, 1.2)
		o.thud(land, 1)
		o.lean(land + 0.02, V3(0, 0, -1), 0.12, 12, 3)
		k:look(big, "", 0)
		k:pose(big + 0.1, big + 0.3, land - 0.25, land, { neck = 0.42, head = 0.2, pitch = 0.12, ears = 0.8, jaw = -0.4, flash = 0.5 })
	end
	local down = Acts.startle(k, land + 0.02, 0.7)
	if k.joke then -- шатёру понравилось: подпрыгнул сам и поклонился
		local up = o.hop(down + 0.35, 1.6)
		o.lean(up + 0.1, V3(0, 0, 1), 0.3, 6, 3)
		down = up
	end
	k:look(down, "thing", 0.95)
	-- Сам не ожидал: сел, смотрит на шатёр, на хозяина и снова на шатёр.
	local up = max(down + 0.7, k.long - 0.75)
	if up - down > 0.75 and #k.legs > 0 and not k.air then
		Lie.rump(k, down + 0.04, down + 0.3, up - 0.35, up, 0.38)
		k:pose(down + 0.2, down + 0.4, up - 0.4, up - 0.1, { jaw = -0.35, ears = 0.8, neck = 0.12, flash = 0.4 })
		k:curve(down + 0.25, up - 0.2, "tilt", function(now: number): number
			return 0.3 * d * sin(4.6 * (now - down - 0.25)) * hill(now, down + 0.25, down + 0.45, up - 0.4, up - 0.2)
		end)
	end
	k:finish(up)
	return Bow.done(k)
end
-- Великан: подбросил, поймал на макушку и показывается хозяину королём. Шатёр съехал на глаза, стряхнул его на место.
local function hat(k: any): any?
	local o = home(k, false)
	local c, d, h = o.c, k.dir, k.h
	local arm = k.kind == "hand" and k:has("armR") and k.s ~= "yeti_king"
	local tent = k.kind == "tent"
	local tool = if tent then "tentAR" elseif arm then "armR" elseif k:has("trunk") then "trunk" else "nose"
	local goal = V3(c.X, if k:has("trunk") then 4.2 else 4.4, c.Z + EDGE + (if k.s == "sun_lion" then 0.9 else 0.1)) -- грива льва шире морды: берёт край издали
	local x, z = Acts.stand(k, tool, goal, 0, 10.4, 0.88)
	local head2 = z - k.body.nose * 0.7
	if not Acts.vacant(k, { { c.X, c.Z, 6.2 }, { x, (c.Z + head2) / 2, 5.6 }, { x, head2, 5.6 } }, 2) then -- летит над соседом: не бросает
		return nil
	end
	local t = k:notice(true)
	local a = Acts.walk(k, t, x, z, 1, 0.9, 0) + 0.5
	toss(k, o, a, tool, goal, 0.16 * h, 1)
	k:look(a - 0.2, "", 0)
	-- Где верх головы в покое: рога, гребни и уши считаются.
	local crown = Touch.crown(k)
	local base = (k.rig.nodes[k.rig.index[crown[1]]] :: any).home + crown[2]
	local over = Touch.clear(k, base, V3(0, 1, 0), 1.3, 0.8 * h) - 1.5
	local lift = if tent then over + 0.06 * h else over
	local mane = k.s == "sun_lion" -- дно лежит на концах пик гривы, высокие задние пики стоят за шатром спинкой
	if mane then
		crown = { crown[1], V3(0, 0, 0.8) * k.rig.scale }
		lift = 5.35 * k.rig.scale
	end
	local on = a + 0.95
	local shake = max(on + 2, k.long - 1.75)
	local back = if k.s == "sun_lion" then 0.95 else 0.75
	local late: Vector3, was: number? = Vector3.zero, nil
	local seat: any
	local function head(now: number): CFrame
		local own = Touch.bone(k, crown[1])
		local up = own.UpVector
		-- На повороте шатёр отстаёт и кренится.
		local dt = if was and now > was then min(0.05, now - was) else 0
		was = now
		late = late:Lerp(up, 1 - exp(-7 * dt))
		if late.Magnitude < 0.1 then
			late = up
		end
		local lean = (late - up) * V3(1, 0, 1)
		local slip = 0.3 * hill(now, shake - 0.75, shake - 0.45, shake - 0.05, shake + 0.1) -- съехал на глаза
		local spin = if tent then 2.2 * (now - on) else 0
		if mane then -- наклонился на край, а не сквозь пики; сел и подпрыгнул, а не осел
			local tip = abs(slip) + 0.5 * lean.Magnitude + 0.03
			local at = own * CF(crown[2] + V3(0, lift + 0.5 * EDGE * sin(min(1, tip)), 0)) * A(-slip, 0, 0) * A(-0.5 * lean.Z + 0.03 * sin(5 * now), 0, 0.5 * lean.X)
			return at * CF(0, 0.8 * exp(-6 * max(0, now - on)) * abs(sin(16 * max(0, now - on))), 0)
		end
		local at = own * CF(crown[2] + V3(0, lift - 0.25 * slip * h * 0.1, 0)) * A(-slip, 0, 0) * A(-0.5 * lean.Z + 0.03 * sin(5 * now), spin, 0.5 * lean.X)
		return at * CF(0, -0.35 * exp(-6 * max(0, now - on)) * abs(sin(16 * max(0, now - on))), 0)
	end
	local held: any = nil
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		if now < a or now > shake + back then
			seat = nil
			return CFrame.identity, Vector3.one
		end
		if now < shake then
			held = nil
			local at = head(now)
			if now < on then
				local u = (now - a) / (on - a)
				return Touch.arc(CFrame.identity, at, on - a, u, 0) * CF(0, 5, 0) * CFrame.fromAxisAngle(V3(-o.p.Z, 0, o.p.X), 2 * pi * ease(u)) * CF(0, -5, 0), Vector3.one
			end
			seat = at
			return at, Vector3.one
		end
		held = held or seat or head(now)
		local u = (now - shake) / back
		local cf = Touch.arc(held, CFrame.identity, back, u, 0)
		if mane then -- слетает вперёд, перед гривой: сперва прочь, потом вниз
			local q = held.Position * V3(-1, 0, -1) * (1 - (1 - min(1, u)) ^ 3 - min(1, u))
			cf = CF(q) * cf
		end
		return cf, Vector3.one
	end)
	o.kick(a, 1.2)
	o.kick(on, 1)
	o.body.press(on, on + 0.06, 0.1, 0.04)
	k:cue(on, "thud", 0.6)
	k:pose(a + 0.35, on - 0.2, on - 0.05, on + 0.05, { neck = 0.16, head = -0.1, ears = 0.7 })
	k:pose(on - 0.03, on + 0.09, on + 0.14, on + 0.45, { lift = -0.05, neck = -0.2, shut = 1, ears = -0.7, pitch = -0.03 })
	if mane then -- грива пригнулась под шатром вместе с головой и пружинит: сел, качнулась, скинул, выпрямилась
		k:pose(on + 0.12, on + 0.22, on + 0.24, on + 0.4, { neck = 0.12, lift = 0.02 })
		k:pose(on + 0.22, on + 0.38, on + 0.42, on + 0.6, { neck = -0.12, lift = -0.02 })
		k:pose(shake + 0.12, shake + 0.3, shake + 0.6, shake + 0.85, { neck = 0.08, slide = 0.06, pitch = 0.05 })
	end
	if tent then
		for s, name in { [1] = "tentAR", [-1] = "tentAL" } do
			k:touch(name, on - 0.35, on, shake - 0.05, shake + 0.4, function(now: number): Vector3
				local at = k.thing * (if seat then seat else CF(k.thing:PointToObjectSpace(c)))
				return at.Position + V3(3.2 * s, -0.1, 0.6)
			end, 0.95)
		end
	end
	-- Королём: грудь вперёд, медленный кивок направо и налево.
	local s, e = on + 0.4, shake - 0.75
	k:pose(s, s + 0.4, e, e + 0.3, { neck = if k.s == "sun_lion" then -0.12 else 0.2, chest = if k.s == "sun_lion" then 0 else 0.12, lift = 0.015, tail = 0.5, spread = 0.7, ears = 0.4 })
	-- Поворачивается всем телом, переступая: в одну сторону, в другую и прямо. Голова впереди поворота.
	local from, last = on + 0.3, shake - 0.5
	local turn = min(0.6, (last - from) * k.body.whirl * (if k.kind == "low" or k.s == "void_tarasque" then 0.45 else 0.75) / 1.25 / 4) -- короткие лапы за быстрым поворотом не поспевают
	local turned = false
	local side = (if k.kind == "low" or k.s == "void_tarasque" then 0.03 else 0.08) * h
	local function free(w: number): boolean
		return Acts.open(k, V3(x, 0, z), V3(x + side * w, 0, z), -turn * w)
	end
	if turn > 0.1 and free(1) and free(-1) then
		turned = true
		local step = (last - from) / 4
		k:wait(from)
		for _, q in { { d, step }, { -d, 2 * step }, { 0, step } } do
			local at = k:last()[1] + q[2]
			table.insert(k.stops, { at, x + side * q[1], z, y = 0, yaw = -turn * q[1] })
		end
	end
	k:curve(s, e + 0.2, "look", function(now: number): number
		return (if turned then 0.25 else 0.55) * d * sin(2 * pi * (now - s) / max(1.1, e - s)) * hill(now, s, s + 0.25, e, e + 0.2)
	end)
	k:cue(s + 0.2, if k.s == "frost_mammoth" then "trumpet" elseif k.kind == "paw" then "roar" else "howl", 0.6)
	-- Съехал на глаза: мотнул головой.
	k:pose(shake - 0.7, shake - 0.45, shake - 0.3, shake - 0.18, { neck = -0.14, head = -0.1, ears = -0.6 })
	k:pose(shake - 0.3, shake - 0.12, shake - 0.06, shake + 0.05, { neck = 0.26, pitch = 0.05, lift = -0.02 })
	k:pose(shake - 0.05, shake + 0.08, shake + 0.14, shake + 0.45, { neck = -0.4, head = -0.2, pitch = -0.08, tail = 0.6, ears = -0.8 })
	k:cue(shake, "toss", 0.8)
	o.kick(shake, 1)
	o.thud(shake + back, 1)
	o.lean(shake + back, V3(0, 0, -1), 0.12, 11, 3)
	k:look(shake + (if mane then back - 0.1 else 0.3), "thing", 0.95) -- нагнётся раньше, и грива встанет на пути шатра
	k:finish(shake + back + 0.35)
	local scene = Bow.done(k)
	scene.worn = { Body = true, Flap = true, a = a - 0.05, b = shake + back }
	return scene
end

---------------------------------------------------------------------------
-- Цилинь: карусель. Кивнул шатру, пошёл рысью кругом, шатёр крутится вровень с ним: полог всё время у его бока. Последний оборот шатёр докручивает один, а он встаёт на дыбы.
---------------------------------------------------------------------------
local BEAT = 0.46
local function carousel(k: any): any?
	local c = k:at(0, 0, 0)
	local r0 = c.Magnitude -- отсюда он пришёл, сюда и вернётся
	local ring = EDGE + 0.9 + k.body.w -- шатёр у бока, но не в нём
	if k.big or ring > r0 + 0.5 then
		return nil
	end
	-- Место на круге. q: угол от своего места, 0 до 2 pi.
	local function place(q: number, d: number): (number, number, number)
		local w = ease(q / 0.95) * ease((2 * pi - q) / 0.95)
		local r = r0 + (ring - r0) * w
		return c.X + d * r * sin(q), c.Z + r * cos(q), -d * pi / 2 * w + d * q
	end
	local function clear(d: number): boolean
		for i = 1, 15 do
			local x, z, yaw = place(2 * pi * i / 16, d)
			if not Acts.open(k, V3(x, 0, z), V3(x, 0, z), yaw) then
				return false
			end
		end
		return true
	end
	local d = k.dir
	if not clear(d) then
		d = -d
		if not clear(d) then
			return nil
		end
	end
	k.straight = true -- дорога по кругу своя, вполоборота её не повернуть
	local o = home(k, false)
	local a = 0.2
	k:look(0, "thing", 0.9)
	k:pose(a, a + 0.3, a + 0.4, a + 0.75, { neck = -0.26, head = -0.1, pitch = -0.08, hinge = 1, ears = -0.3, shut = 0.8, tail = 0.5 })
	local go = a + 0.6
	local up = max(go + 4.6, k.long - 2.02) -- к этой секунде снова у себя
	local list, whole = { { place(0, d) } }, 0
	for i = 1, 24 do
		list[i + 1] = { place(2 * pi * i / 24, d) }
		whole += V3(list[i + 1][1] - list[i][1], 0, list[i + 1][2] - list[i][2]).Magnitude
	end
	-- Ровный ход, медленнее только с места и к месту.
	local v, now, times = (whole + 5) / (up - go), go, { go }
	k:wait(go)
	for i = 1, 24 do
		local p, q = list[i], list[i + 1]
		local slow = if i == 1 or i == 24 then 0.42 elseif i == 2 or i == 23 then 0.75 else 1
		now += V3(q[1] - p[1], 0, q[2] - p[2]).Magnitude / v / slow
		times[i + 1] = now
	end
	local f = (up - go) / (now - go)
	for i = 1, 24 do
		times[i + 1] = go + (times[i + 1] - go) * f
		local q = list[i + 1]
		table.insert(k.stops, { times[i + 1], q[1], q[2], y = 0, yaw = q[3], how = if i > 2 and i < 23 then "run" else "walk" })
	end
	local function round(t: number): number -- на каком он угле
		if t <= go then
			return 0
		elseif t >= up then
			return 2 * pi
		end
		local i = 1
		while times[i + 1] < t do
			i += 1
		end
		return 2 * pi / 24 * (i - 1 + (t - times[i]) / (times[i + 1] - times[i]))
	end
	local stop = up + 1.25
	table.insert(o.body.layers, function(t: number): (CFrame, Vector3)
		local q = round(t)
		local w = hill(t, go, go + 0.7, stop - 0.5, stop)
		local last = 2 * pi * (1 - (1 - clamp((t - up) / (stop - up), 0, 1)) ^ 2) -- ещё оборот сам, с разгона
		local beat = abs(sin(pi * (t - go) / BEAT))
		return CF(0, 0.55 * w * beat, 0) * A(0, d * (q + last), 0) * A(0.03 * w * sin(7 * t), 0, 0.03 * w * cos(7 * t)), V3(1 + 0.03 * w, 1 - 0.05 * w * (1 - beat), 1 + 0.03 * w)
	end)
	-- Кивает на каждый счёт и косится на шатёр.
	k:look(go + 0.3, "", 0)
	for i = 0, math.floor((up - go) / BEAT) - 1 do
		local hit = go + BEAT * i + 0.3
		k:pose(hit - 0.2, hit, hit + 0.03, hit + 0.26, { neck = -0.2, head = -0.1, tail = 0.35, ears = 0.4 })
		k:cue(hit, "thud", 0.25)
		o.kick(hit, 0.45)
	end
	k:pose(go + 0.2, go + 0.8, up - 0.6, up - 0.1, { look = 0.32 * d, neck = 0.1, spread = 0.6, tail = 0.4 })
	k:rear(up - 0.02, up + 0.35, up + 1.05, 0.5)
	k:cue(up + 0.3, "voice", 0.9)
	k:cue(up + 1.05, "thud", 0.6)
	for i = 0, 2 do
		Touch.burst(k, up + 0.4 + 0.1 * i, V3(c.X + 2 * (i - 1), 9, c.Z), "spark", 5, 0.9)
	end
	o.kick(stop - 0.1, 1)
	k:cue(stop - 0.1, "creak", 0.4)
	k:finish(up + 1.2)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Кругом не обойти (вырос или тесно): поклонился шатру, шатёр поклонился в ответ. Потом танец по дуге
---------------------------------------------------------------------------
local TURN = 0.3 -- насколько ещё доворачивает корпус на краю дуги
local function court(k: any): any?
	local o = home(k, false)
	local c, d = o.c, k.dir
	local x, z = Acts.stand(k, "nose", V3(c.X, 5, c.Z + EDGE + 1.8), 0, 11, 0.9)
	local t = k:notice(true)
	local a = Acts.walk(k, t, x, z, 0.8, 0.8, 0)
	local function bow(at: number, long: number)
		k:pose(at, at + 0.55, at + long - 0.45, at + long, { pitch = -0.27, hinge = -1, neck = -0.24, head = -0.12, ears = -0.4, shut = 1, tail = 0.9, spread = 0.6 })
	end
	local function answer(at: number, long: number, amp: number)
		table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
			local w = hill(now, at, at + 0.45, at + long - 0.4, at + long)
			return lever(o.p, 4.4, amp * w), V3(1 + 0.05 * w, 1 - 0.07 * w, 1 + 0.05 * w)
		end)
		o.kick(at, 1.1)
		o.kick(at + long - 0.3, 0.9)
		k:cue(at, "creak", 0.4)
	end
	k:look(a, "thing", 0.7)
	bow(a, 1.3)
	answer(a + 0.75, 1.1, 0.24)
	local s = a + 1.7
	k:pose(a + 1.2, a + 1.4, a + 1.6, a + 1.9, { neck = 0.2, ears = 0.9, flash = 0.5, tilt = 0.22 * d })
	-- Обрадовался: скачет боком по дуге туда и сюда, шатёр крутится и подпрыгивает. Потом на дыбы.
	local close = max(s + 1.8, k.long - 2.06)
	local from = V3(x - c.X, 0, z - c.Z)
	-- Прыгает боком на треть корпуса в каждую сторону: шагами на столько за танец не успеть, лапы едут.
	local wide = 0.35 * (k.body.nose + k.body.back)
	local round = 1 -- 1: по дуге вокруг шатра, 0: прямо вбок, когда корпусу негде развернуться
	local function spot(q: number): (Vector3, number)
		if round == 0 then
			return V3(x + q * wide, 0, z), 0
		end
		local w = q * wide / from.Magnitude
		return c + A(0, w, 0) * from, w + TURN * q
	end
	local function free(q: number): boolean
		local a0 = spot(0)
		local a1, w1 = spot(q / 2)
		local a2, w2 = spot(q)
		return Acts.open(k, a0, a1, w1) and Acts.open(k, a1, a2, w2)
	end
	local side, e = 0, close
	local keys = {}
	for _, way in { 1, 0 } do
		if side == 0 then
			round = way
			local one, two = free(d), free(-d)
			if one and two then
				side, keys = d, { d, 0, -d, 0 }
			elseif one or two then
				side = if one then d else -d
				keys = { side, 0, side, 0 }
			end
		end
	end
	local fly, sink, keep = 0.52, min(0.22, k.body.sink), k.body.sink -- приседает коротко: это подскоки, а не прыжки с места
	local beat = max(fly + sink + 0.08, (close - 0.24 - fly - sink - s) / 3) -- с последнего прыжка на дыбы ровно в срок
	k.body.sink = sink
	for i, q in keys do
		local p, yaw = spot(q)
		local way = if q == 0 then -keys[i - 1] else q
		local a1 = s + (i - 1) * beat
		local down = k:leap(a1, p.X, p.Z, 0, Kit.G * fly * fly / 8, yaw)
		k:pose(a1 + sink, a1 + sink + 0.15, down - 0.2, down - 0.05, { roll = 0.12 * way })
		-- Голова к шатру, хвост в противоход; приземлился, присел.
		local last = i == 4 -- с последнего сразу на дыбы
		k:pose(a1, a1 + 0.25, down - (if last then 0.15 else 0), down + (if last then 0.08 else 0.35), { whip = 0.8 * way, look = -0.5 * q, tail = 0.8, ears = 0.6, neck = 0.15 })
		if last then
			e = down + 0.24
		else
			k:pose(down - 0.02, down + 0.1, down + 0.14, down + 0.34, { lift = -0.04, neck = -0.3, head = -0.12 })
		end
		k:cue(down, "thud", if k.big then 0.6 else 0.35)
		o.kick(down, 0.9)
	end
	k.body.sink = keep
	local turns = 2 * pi * max(1, math.floor((e - s) / 3.5 + 0.5))
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local u = ease((now - s) / (e + 1 - s))
		local w = hill(now, s, s + 0.6, e + 0.4, e + 1)
		local beat = abs(sin(pi * (now - s) / BEAT))
		return CF(0, 0.45 * w * beat, 0) * A(0, (if side == 0 then d else side) * turns * u, 0), V3(1 + 0.03 * w, 1 - 0.05 * w * (1 - beat), 1 + 0.03 * w)
	end)
	if side == 0 then -- тесно: танцует на месте
		Acts.dance(k, s, e, 0.52, nil, 1.7)
	end
	for i = 0, (if side == 0 then math.floor((e - s) / BEAT) else 0) - 1 do
		local hit = s + BEAT * (i + 0.6)
		k:cue(hit, "thud", 0.2)
		o.kick(hit, 0.5)
	end
	k:rear(e, e + 0.42, e + 1.15, 0.66)
	k:cue(e + 0.35, "voice", 0.9)
	k:cue(e + 1.1, "thud", if k.big then 0.9 else 0.6)
	k:cue(e + 0.9, "creak", 0.4)
	for i = 0, 2 do
		Touch.burst(k, e + 0.45 + 0.1 * i, V3(c.X + 2 * (i - 1), 9, c.Z), "spark", 5, 0.9)
	end
	k:finish(e + 1.25)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Домик
---------------------------------------------------------------------------
-- Хихикает: мелкая тряска с приседанием.
local function giggle(k: any, o: Home, a: number, b: number, amp: number)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local w = amp * hill(now, a, a + 0.12, b - 0.15, b)
		local s = 0.035 * sin(27 * (now - a)) * w
		return A(0, 0, 0.03 * sin(19 * (now - a)) * w), V3(1 - 0.6 * s, 1 + s, 1 - 0.6 * s)
	end)
end
-- Щёки: шлёпнулся, его развело вширь и качнуло на сторону.
local function cheeks(o: Home, at: number, power: number, side: number)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local u = now - at
		if u <= 0 then
			return CFrame.identity, Vector3.one
		end
		local w = 0.13 * power * sin(17 * u) * exp(-4.5 * u)
		return A(0, 0, 0.055 * side * power * sin(12 * u) * exp(-3.5 * u)), V3(1 + w, 1 - 0.8 * w, 1 + 0.6 * w)
	end)
end
-- Парящий дует и щекочет ухо, домик терпит и подпрыгивает.
local function tickle(k: any): any?
	local o = home(k, true)
	local c, d, h = o.c, k.dir, k.h
	local tents = k.kind == "tent"
	local ear, i = k:at(2.6, 9.7, 0.85), 1
	local other = k:at(-2.45, 9.7, 0.85)
	if other.Z > ear.Z + 0.1 or abs(other.Z - ear.Z) < 0.1 and d < 0 then
		ear, i = other, 2
	end
	local goal = ear + V3(0, 0, 1.5)
	local tool = if tents then (if i == 1 then "tentAR" else "tentAL") else "nose" -- тем щупальцем, что ближе к уху: накрест не дотягивались
	local pair = if i == 1 then "tentAL" else "tentAR"
	local _, z = Acts.stand(k, tool, V3(goal.X, 5, c.Z + 5.2), 0, 11, 0.9)
	local lift = max(0, goal.Y - 0.6 - k:now("nose").Y)
	z = max(z, c.Z + outside(k, WALL, lift, { "Tent" }), c.Z + outside(k, WALL, lift - 1.9, { "Tent" }))
	if k.s == "crystal_dragon" then -- усы длиннее морды и летят вперёд
		z += 2.5
	end
	goal = V3(goal.X, goal.Y, max(goal.Z, z + k:now(tool).Z - 0.12 * h)) -- дует издали, если ближе не подплыть
	local side = goal.X * 0.7 + c.X * 0.3
	local second = goal + V3((if i == 1 then -1 else 1) * 1.8, -1.5, 0)
	if tents then -- не дальше, чем щупальце достаёт
		local body = V3(side, lift, z)
		local function near(p: Vector3, name: string): Vector3
			local free = body + k:now(name)
			local far = p - free
			return if far.Magnitude > 1.5 then free + far.Unit * 1.5 else p
		end
		goal, second = near(goal, tool), near(second, pair)
	end
	local t = k:notice(true)
	k:wait(t)
	local a = t + max(0.8, abs(k:last()[3] - z) / 7)
	k:glide(a, side, lift, z, 0)
	local n = 3
	local pace = max(0.62, min(0.85, (k.long - 2.2 - a) / n))
	for j = 0, n - 1 do
		local q = a + 0.35 + pace * j
		local p = 0.55 + 0.2 * j
		k:touch(tool, q - 0.32, q, q + 0.12, q + 0.36, function(now: number): Vector3
			return goal + V3(0.35 * sin(17 * (now - q)), 0.25 * cos(17 * (now - q)), 1.6 * ease((q - now) / 0.2))
		end, 0.9)
		if tents then
			k:touch(pair, q - 0.1, q + 0.22, q + 0.3, q + 0.5, second, 0.9)
		end
		k:pose(q - 0.25, q - 0.03, q + 0.1, q + 0.35, { jaw = -0.25, tilt = 0.2 * d, tail = 0.5, spread = 0.4 })
		k:cue(q, "gust", 0.25)
		for e = 0, 2 do
			o.ear(q + 0.12 * e, q + 0.05 + 0.12 * e, q + 0.06 + 0.12 * e, q + 0.12 + 0.12 * e, 0.5 * p, i)
		end
		giggle(k, o, q + 0.08, q + pace, p)
	end
	k:look(a, "", 0)
	local boom = a + 0.35 + pace * n
	o.ear(boom - 0.3, boom - 0.05, boom + 0.35, boom + 0.8, -0.5)
	o.hop(boom + 0.1, 1.4)
	k:cue(boom, "sneeze", 0.6)
	o.slide(boom + 0.05, c.Z + 5)
	Touch.burst(k, boom, V3(c.X, 9.5, c.Z + 1), "snow", 12, 1.6)
	local down = Acts.startle(k, boom - 0.03, 1.2)
	k:look(down, "thing", 0.95)
	k:finish(down + 0.3)
	return Bow.done(k)
end
-- Рогатый боднул стену, домик откачнулся и боднул в ответ.
local function butt(k: any): any?
	local o = home(k, true)
	local c, h = o.c, k.h
	local y = clamp(k:tip("brow").Y * 0.8, 3, 6)
	local goal = V3(c.X, y, c.Z + (if y < 4.5 then 6.15 else 5.8))
	-- Рога впереди лба: бьёт ими.
	local brow, reach = k:tip("brow"), 0
	for _, q in Touch.home(k, { "Body", "Leg", "Tail", "Neck", "Chest", "Jaw" }) do
		if abs(q.X) < 3 and q.Y > brow.Y - 0.5 then
			reach = max(reach, -(q.Z - brow.Z) * 0.86 + (q.Y - brow.Y) * 0.5)
		end
	end
	goal += V3(0, 0, reach + (if k.s == "grove_tortoise" and k.big then 1.3 else 0))
	local t = k:notice(true)
	local hit = Acts.strike(k, t, goal, 0, 10, 1)
	o.lean(hit, V3(0, 0, -1), 0.22, 7.5, 2.2)
	o.body.press(hit, hit + 0.05, 0.08, 0.04)
	o.ear(hit, hit + 0.08, hit + 0.3, hit + 0.55, 0.7)
	k:cue(hit, "thud", 1)
	k:snow(hit + 0.02, V3(c.X, 5, c.Z + 5), 2, 0.8)
	k:look(hit + 0.1, "thing", 0.95)
	k:pose(hit + 0.15, hit + 0.35, hit + 0.55, hit + 0.75, { neck = 0.16, tilt = 0.28 * k.dir, ears = 0.8 })
	-- Домик присел, набрал и ткнул его стеной. Тот отступил на полшага и ждёт.
	local s = hit + 0.95
	local was = k:last()
	k:go(hit + 0.25, was[2], was[3] + Acts.room(k, was[2], was[3], 0, 1.5), 0, 1.6)
	local after = k:last()
	local free = Acts.room(k, after[2], after[3], 0, 1.6 + 0.2 * h) -- сзади тесно: и тычок слабее
	local shove = clamp(free / 2, 0.1, 1)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local wind, out = hill(now, s - 0.5, s - 0.15, s - 0.1, s + 0.05), hill(now, s - 0.08, s + 0.04, s + 0.1, s + 0.5)
		return lever(o.p, 5, 0.18 * shove * out - 0.12 * wind) * CF(o.p * (0.9 * shove * out)), V3(1 + 0.05 * wind, 1 - 0.09 * wind + 0.04 * out, 1 + 0.05 * wind)
	end)
	o.ear(s - 0.5, s - 0.2, s + 0.05, s + 0.3, 0.6)
	o.ear(s + 0.15, s + 0.3, s + 1, s + 1.4, -0.35)
	k:cue(s + 0.02, "thud", 0.8)
	k:snow(s + 0.05, V3(c.X, 0.1, c.Z + 5), 3, 0.7)
	o.kick(s, 0.8)
	cheeks(o, o.hop(s - 0.06, 0.7), 1.1, k.dir)
	-- Отлетел на шаг и сел на хвост. Домик трясётся от смеха.
	local w = k:last()
	local far = free
	local stop = k:skid(s - 0.02, max(0.45, far / 7), w[2], w[3] + far, 0)
	k:cue(s + 0.05, "skid", 0.7)
	k:pose(s, s + 0.1, stop - 0.1, stop + 0.2, { ears = 0.9, neck = 0.18, jaw = -0.4 })
	local up = max(stop + 1.1, k.long - 0.75)
	if k.air then
		up = stop + 0.4
	else
		Lie.rump(k, s + 0.12, stop, up - 0.4, up, 0.45)
		k:cue(stop, "thud", 0.6)
		k:pose(stop + 0.05, stop + 0.2, up - 0.5, up - 0.2, { ears = 0.8, neck = 0.1, flash = 0.4 })
		k:curve(stop + 0.1, up - 0.3, "tilt", function(now: number): number
			return 0.28 * k.dir * sin(4.4 * (now - stop - 0.1)) * hill(now, stop + 0.1, stop + 0.4, up - 0.6, up - 0.3)
		end)
	end
	for q = s + 0.75, up - 0.4, 0.85 do
		giggle(k, o, q, q + 0.7, 1)
		o.ear(q, q + 0.1, q + 0.35, q + 0.6, -0.4)
	end
	k:finish(up)
	return Bow.done(k)
end
-- Рука: тук, тук, тук. Послушал. Домик постучал в ответ сам собой.
local function knock(k: any): any?
	local o = home(k, true)
	local c, d, h = o.c, k.dir, k.h
	local yeti = k.s == "yeti_king"
	local arm = if d > 0 then "armR" else "armL"
	local y = clamp(k:tip(arm).Y * 1.15, 3, 5.6)
	local goal = V3(c.X, y, c.Z + 6.15)
	local x, z = Acts.stand(k, arm, goal + V3(k:tip(arm).X * 0.5, 0, 0), 0, 10, 0.84)
	if yeti then
		z = max(z, c.Z + 6.5 - Touch.front(k, 10, 3))
	end
	local t = k:notice(true)
	local a = Acts.walk(k, t, c.X, z, 1, 0.9, 0) + 0.45
	local pace = 0.27
	local l = k:front(d)
	local points: { any } = {}
	local own = goal + V3(k:tip(arm).X * 0.5, 0, 0)
	for i = 0, 2 do
		local q = a + pace * i
		k:cue(q, "tok", 0.8)
		o.lean(q, V3(0, 0, -1), 0.035, 16, 5)
		o.ear(q, q + 0.05, q + 0.08, q + 0.2, 0.4)
		k:pose(q - 0.1, q, q + 0.02, q + 0.13, { pitch = -0.03, neck = -0.06 })
		table.insert(points, { q - 0.13, own + V3(0, 0.6, 0.35 * k.len), -0.9 })
		table.insert(points, { q, own, -0.9, hit = true })
	end
	if yeti then
		k:paw(l, a - 0.55, a + pace * 2 + 0.5, points)
	else
		k:touch(arm, a - 0.5, a - 0.14, a + pace * 2 + 0.05, a + pace * 2 + 0.4, function(now: number): Vector3
			local far = 1
			for i = 0, 2 do
				far = min(far, abs(now - a - pace * i) / 0.12)
			end
			return own + V3(0, 0.5 * ease(far), 0.13 * h * ease(far))
		end, 1.1)
	end
	-- Прислушался, наклонил голову. Тишина. Ушёл было...
	local hush = a + pace * 2 + 0.3
	k:look(hush, "", 0)
	k:pose(hush, hush + 0.25, hush + 0.7, hush + 0.95, { tilt = 0.42 * d, neck = 0.05, ears = 0.8, slide = -0.03 })
	local r = hush + 0.8
	local down = r
	for i = 0, 2 do -- тот же стук, только подпрыгивает сам: щёки и уши болтаются
		local q = r + 0.38 * i
		down = o.hop(q, 0.7 + 0.15 * i)
		k:cue(q, "tok", 0.9)
		o.kick(q, 0.7)
		o.ear(q, q + 0.08, q + 0.14, q + 0.34, -0.95)
		cheeks(o, down, 0.9 + 0.15 * i, if i % 2 == 0 then d else -d)
	end
	local back = Acts.startle(k, r + 0.08, 0.9)
	giggle(k, o, down + 0.1, down + 0.9, 0.9)
	k:look(back, "thing", 0.95)
	k:pose(back + 0.1, back + 0.3, back + 0.6, back + 0.9, { ears = 0.9, neck = 0.12, jaw = -0.4, tilt = -0.25 * d })
	local over = max(back + 0.6, down + 0.35)
	if not yeti and k.long - over > 0.75 then -- стукнул ещё разок, домик отозвался одним прыжком
		local q = k.long - 0.6
		k:touch(arm, q - 0.45, q - 0.14, q + 0.05, q + 0.35, function(now: number): Vector3
			local far = ease(abs(now - q) / 0.12)
			return own + V3(0, 0.5 * far, 0.13 * h * far)
		end, 1.1)
		k:cue(q, "tok", 0.8)
		o.lean(q, V3(0, 0, -1), 0.035, 16, 5)
		local last = o.hop(q + 0.22, 0.75)
		k:cue(q + 0.22, "tok", 0.9)
		o.kick(q + 0.22, 0.7)
		o.ear(q + 0.22, q + 0.3, q + 0.36, q + 0.56, -0.95)
		cheeks(o, last, 1, d)
		over = q + 0.25
	end
	k:finish(over)
	return Bow.done(k)
end
-- Великан: положил подбородок на крышу, домик просел и заурчал. Ухо щекочет нос, чих, домик подпрыгнул.
local function rest(k: any): any?
	local o = home(k, true)
	local c, d, h = o.c, k.dir, k.h
	local goal = V3(c.X, 10.3, c.Z + 1.6)
	-- Хобот и руки гладят по макушке, у остальных ложится подбородок.
	local tool = if k:has("trunk") then "trunk" elseif k:has("armR") and k.kind ~= "low" and k.kind ~= "hop" and k.s ~= "candy_hippocampus" and k.s ~= "yeti_king" then "armR" elseif k.kind == "tent" then "tentAR" else "chin"
	local pat = tool ~= "chin"
	if pat then -- звенья толще кончика
		goal = if k.kind == "tent" or k.s == "candy_baku" then V3(c.X, 9.6 + 0.05 * h, c.Z + 4.2) else V3(c.X, 10.3 + 0.05 * h, c.Z + 2.4) -- щупальце и хобот баку растут низко: гладят ближний скат
	end
	if tool == "chin" then -- борода, гребни и бивни ложатся первыми
		local chin, low = k:tip("chin"), 0
		for _, q in Touch.home(k, { "Leg", "Body", "Tail", "Chest", "Wing", "Arm", "Fin" }) do
			if abs(q.X) < 2.5 and abs(q.Z - chin.Z) < 0.16 * h then
				low = max(low, chin.Y - q.Y)
			end
		end
		goal += V3(0, 0.9 * min(low, 4.5), 0)
	end
	local up = if k.air then max(0, 10.6 - k:now(if pat then "brow" else "chin").Y) else 0
	local x, z = Acts.stand(k, tool, if up > 0 then V3(goal.X, k:now(tool).Y, goal.Z) else goal, 0, if up > 0 then 1 else 9.6, 0.92)
	z = max(z, c.Z + outside(k, WALL, up, { "Head", "Jaw", "Trunk", "Tusk", if k.s == "celestial_qilin" then "HornS" else "Horn", "Arm", "Whisk", "Beard", "TentA" }) + (if k.big and up == 0 then 0.09 * h else 0)) -- последний шаг ставит лапу дальше стойки
	local t = k:notice(true)
	local boom = 99
	k:look(t, "", 0) -- взгляд на вещь клонил бы рога в стену
	-- Борода и усы не протыкают крышу: стелются по ней вперёд и в стороны.
	k:raw(function(now: number, out: { [string]: Vector3 })
		local w = hill(now, t + 0.2, t + 0.7, boom + 1.5, boom + 2)
		if w > 0 then
			out.Beard = V3(-1.3 * w, 0, 0)
		end
	end)
	-- Сперва встал поодаль и поднял голову выше крыши, потом шагнул и опустил её.
	local far = max(z, c.Z + outside(k, WALL, -0.06 * h) + (if k.big and up == 0 then 0.09 * h else 0))
	local a = Acts.walk(k, t, x, far, 1.2, 0.8, 0)
	local rise = a - 0.2
	if up > 0 then -- сперва всплыл, потом над крышу: лапы не цепляют
		k:glide(a + 0.35, x, up, far, 0)
		k:glide(a + 0.85, x, up, z, 0)
		a += 1.05
	else
		k:wait(a + 0.15)
		a = max(Acts.walk(k, a + 0.15, x, z, 1, 0.6, 0), a + 0.5) + 0.35
	end
	local itch = max(a + 1.1, k.long - 2.6)
	boom = itch + 0.8
	local down = 1.5
	local function weigh(now: number): number
		return hill(now, a - 0.04, a + 0.45, itch + 0.64, itch + 0.86)
	end
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local s = (down / 10.4) * weigh(now) + 0.012 * sin(3.4 * (now - a)) * weigh(now)
		local purr = 0.008 * sin(42 * now) * hill(now, a + 0.4, a + 0.7, itch, itch + 0.2)
		return A(0, 0, purr), V3(1 + 0.6 * s, 1 - s, 1 + 0.6 * s)
	end)
	local free = if k.air then k:now(tool) else k:tip(tool)
	-- Морда едет вместе с телом: над крышей высоко, ложится только в середине, на чихе взлетает и уходит назад поверху.
	local let = if k.s == "snow_markhor" then 0.4 else 0 -- коротка шея: на отскоке к крыше уже не тянется
	k:touch(tool, if k.s == "yeti_king" then a - 0.25 else rise, max(rise + 0.4, a - 0.05), boom + 0.55 - let, boom + 0.95 - let, function(now: number): Vector3
		local s = if pat then sin(4.2 * (now - a)) * hill(now, a, a + 0.3, itch, itch + 0.3) else 0
		local over = max(ease((a - now) / 0.35), ease((now - boom + 0.16) / 0.16))
		local own = k.path(now).at * free
		return (goal + V3(1.7 * s, 0.35 * (1 - abs(s)) - down * weigh(now), 0)):Lerp(V3(own.X, if let > 0 and now > boom - 0.2 then own.Y else max(own.Y, goal.Y + 2.2 + 0.05 * h), own.Z), over)
	end, 1)
	if k.s == "yeti_king" then -- голову несёт над крышей шеей, а корпусом кланяется, только когда кулаки уже встали
		k:pose(rise - 0.35, rise, a - 0.22, a + 0.02, { neck = 0.6, head = 0.2 })
	end
	o.ear(a - 0.05, a + 0.12, a + 0.5, a + 0.9, 0.8)
	k:cue(a, "thud", 0.4)
	k:look(a - 0.2, "", 0)
	k:pose(a, a + 0.5, itch - 0.1, itch + 0.1, { shut = 1, ears = -0.4, tail = 0.3, lift = -0.03 })
	k:curve(a + 0.4, itch, "lift", function(now: number): number
		return 0.012 * sin(3.4 * (now - a)) * hill(now, a + 0.4, a + 0.7, itch - 0.2, itch)
	end)
	k:cue(a + 0.7, "snore", 0.5)
	local tall = k:tip("chin").Y - 10.3
	if not pat and tall > 3 then -- высокий: нагибается всем телом
		local w = min(1, (tall - 3) / 5) * (if k.s == "yeti_king" then 0.5 else 1) -- руки йети так глубоко не сгибаются
		k:pose(a - 0.3, a, itch + 0.3, itch + 0.6, { neck = -0.4 * w, pitch = -0.1 * w, lift = -0.05 * w })
	end
	for i = 0, 3 do -- ухо щекочет нос
		o.ear(itch - 0.5 + 0.2 * i, itch - 0.43 + 0.2 * i, itch - 0.4 + 0.2 * i, itch - 0.3 + 0.2 * i, -0.6)
	end
	Acts.sneeze(k, boom - 0.85, 1.7)
	if k.air then -- без шеи чихает всем телом: клюёт не вниз, а вперёд
		k:pose(boom - 0.12, boom - 0.02, boom + 0.15, boom + 0.45, { pitch = 0.24 })
	end
	o.ear(boom, boom + 0.05, boom + 0.3, boom + 0.8, 1)
	o.lean(boom + 0.02, V3(0, 0, -1), 0.2, 8, 2.4)
	local land = o.hop(boom + 0.3, 1.2)
	Touch.burst(k, boom + 0.02, V3(c.X, 10, c.Z + 2), "snow", 14, 1.8)
	-- Отдача уносит морду с крыши: стоит уже там, откуда подходил.
	local back = far + Acts.room(k, x, far, 0, 1.4 + 0.12 * h)
	k:pose(boom - 0.02, boom + 0.1, boom + 0.5, boom + 0.95, { neck = 0.6, head = 0.15, pitch = 0.12, lift = 0.03 })
	if up > 0 then
		k:wait(boom)
		k:glide(boom + 0.35, x, up * 0.8, back, 0)
		k:glide(boom + 0.9, x, 0, back, 0)
	else
		k:skid(boom, max(0.4, (back - z) / 9), x, back, 0)
		k:cue(boom + 0.05, "skid", 0.7)
		k:snow(boom + 0.1, V3(x, 0.1, back), 2, 0.8)
	end
	k:pose(boom + 0.45, boom + 0.6, boom + 0.9, boom + 1.2, { ears = 0.8, tilt = 0.25 * d })
	k:look(boom + 0.55, "owner", 0.9)
	k:finish(land + 0.25)
	return Bow.done(k)
end
-- Левиафан: заглянул одним глазом, спел, домик подпел трубой, и заснул кольцом над крышей.
local function lull(k: any): any?
	local o = home(k, true)
	local c, d, h = o.c, k.dir, k.h
	local x, z = Acts.stand(k, "nose", V3(c.X, 5, c.Z + 7), 0, 11, 0.92)
	local t = k:notice(true)
	k:wait(t)
	local a = t + max(1, abs(z) / 6)
	k:glide(a, x, -min(1.2, k:room()), z, 0)
	k:pose(t, t + 0.4, a, a + 0.4, { fold = 0.8, neck = -0.05, tail = -0.1 })
	-- Одним глазом: голова боком к стене.
	k:look(a - 0.3, "", 0)
	k:pose(a, a + 0.35, a + 0.7, a + 1, { look = 0.55 * d, tilt = 0.35 * d, ears = 0.4, slide = -0.02 })
	o.ear(a + 0.2, a + 0.4, a + 0.8, a + 1.1, -0.35)
	-- Поёт, домик подпевает и качается в такт.
	local s = a + 0.85
	local beat = 0.5
	local n = 3
	k:wait(s)
	k:glide(s + 0.5, x, 0.4, z + 0.6, 0)
	for i = 0, n - 1 do
		local q, side = s + 0.2 + beat * i, if i % 2 == 0 then d else -d
		k:pose(q - 0.1, q + 0.2, q + 0.35, q + beat + 0.1, { neck = 0.16, roll = 0.14 * side, tilt = -0.16 * side, jaw = -0.55, chest = 0.05 })
		if i % 2 == 0 then
			k:cue(q, "howl", 0.35)
		end
		o.lean(q + 0.1, V3(side, 0, 0), 0.07, 6, 2.6)
		o.body.press(q + 0.25, q + 0.32, 0.05, 0.12)
		o.ear(q, q + 0.18, q + 0.3, q + beat, 0.4, if side > 0 then 1 else 2)
		Touch.burst(k, q + 0.3, V3(c.X, 10.8, c.Z), "note", 3, 0.9)
	end
	-- Всплыл и обвис кольцом над крышей: голова и хвост по бокам.
	local up = s + 0.2 + beat * n
	local sleep = up + 0.95
	local high = max(0, 11.6 - k:tip("belly").Y)
	k:wait(up)
	k:glide(sleep, c.X, high, c.Z + 0.5 * k.foot.mid, 0.9 * d)
	k:pose(up + 0.3, sleep, 90, 91, { curl = 0.8 * d, neck = -0.24, look = 0.3 * d, shut = 1, ears = -0.3, lift = -0.01, fold = 0.5 })
	k:curve(sleep, sleep + 6, "lift", function(now: number): number
		return 0.012 * sin(2.4 * (now - sleep))
	end)
	table.insert(o.body.layers, function(now: number): (CFrame, Vector3)
		local w = 0.025 * sin(2.4 * (now - sleep)) * ease((now - sleep) / 0.6)
		return CFrame.identity, V3(1 - 0.4 * w, 1 + w, 1 - 0.4 * w)
	end)
	k:cue(sleep + 0.4, "snore", 0.4)
	o.ear(up + 0.5, sleep, 90, 91, 0.55)
	local wake = max(sleep + 0.6, k.long - 1.95) -- сколько гостить, решает план двора: лишнее он спит, а не топчется перед началом
	for _, q in k.hills do
		if q[4] == 91 then
			q[3], q[4] = wake, wake + 0.6
		end
	end
	for _, q in o.ears do
		if q[4] == 91 then
			q[3], q[4] = wake, wake + 0.5
		end
	end
	k:wait(wake)
	k:glide(wake + 1.1, 0, 0, 0, 0)
	k:finish(wake + 1.1)
	return Bow.done(k)
end

return {
	tent = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 9.8, 0), "snow", 5, function(s: number, node: string): (CFrame?, Vector3?) -- ветер качнул полог
			return if node == "Flap" then A(0.2 * s, 0, 0) else A(0.012 * s, 0, 0.012 * s), nil
		end)
		local kind, s = k.kind, k.s
		if k.fan then
			return carousel(k) or court(k)
		elseif k.big then
			return hat(k) or (if k.air then balloon(k) elseif kind == "tent" then whirl(k) elseif kind == "hand" and k:has("armR") and s ~= "yeti_king" then peek(k) else rub(k, false) or flip(k))
		elseif kind == "bird" then
			return perch(k, false) or rub(k, false) or flip(k) or hat(k)
		elseif kind == "hop" then
			return slide(k)
		elseif kind == "paw" or s == "yeti_king" then
			return knead(k, false) or rub(k, false) or hat(k)
		elseif kind == "fly" then
			return balloon(k)
		elseif kind == "tent" then
			return whirl(k)
		elseif kind == "hand" then
			return peek(k)
		elseif kind == "low" then
			return flip(k) or hat(k)
		end
		return rub(k, false) or hat(k)
	end),
	den = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 10.5, 0), "snow", 7, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега между ушей: домик стряхнул его
			return if node == "Ear1" then A(0, 0, -0.35 * s) elseif node == "Ear2" then A(0, 0, 0.35 * s) else nil, nil
		end, true)
		local kind = k.kind
		if k.fan then
			return lull(k)
		elseif k.big then
			local chin = k:tip("chin").Y
			return if k.air or k:has("trunk") or chin + 0.12 * k.h > 9.3 then rest(k) elseif kind == "hoof" then butt(k) elseif kind == "hand" then knock(k) else rub(k, true) or butt(k)
		elseif kind == "bird" or kind == "hop" then
			return perch(k, true) or rub(k, true) or rest(k)
		elseif kind == "paw" then
			return knead(k, true) or rub(k, true) or rest(k)
		elseif kind == "fly" or kind == "tent" then
			return tickle(k)
		elseif kind == "hand" then
			return knock(k)
		elseif kind == "hoof" then
			return butt(k)
		end
		return rub(k, true) or butt(k)
	end),
}
