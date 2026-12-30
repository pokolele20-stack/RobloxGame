--!nonstrict
-- Лапопианино. Запрыгнул на клавишу, а она запела: пробежал гамму, гордо встал, и тут кто-то играет сам: это его же хвост. Прыжок с разворотом, БЛЯМ всеми лапами.
-- Четвероногие играют передними стоя у клавиш, ходят вдоль и бьют с дыб; с краю идут по клавишам насквозь и чмокают кота в нос, тот хихикает волной клавиш.
-- Выросший жмёт лапой пять клавиш разом, потом одним пальцем, не дыша, берёт одну чистую ноту, кланяется: и лбом в клавиши.
-- Парящий ведёт носом глиссандо. Сладкий кракен играет восемью щупальцами всё быстрее, пока не завяжется узлом. Наутилус от своего аккорда прячется в раковину.
local Acting = require(script.Parent.Parent.Acting)
local Acts = require(script.Parent.Acts)
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Sound = require(script.Parent.Parent.Sound)
local Touch = require(script.Parent.Touch)
local V3, A = Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, cos, exp, clamp, floor = math.pi, math.min, math.max, math.abs, math.sin, math.cos, math.exp, math.clamp, math.floor
local ease, hill = Kit.ease, Kit.hill
local X0, STEP, HINGE, DROP = 4.95, 1.18, 2, 0.11 -- первая (красная, низкая) клавиша, шаг, ось позади, насколько жмётся (радиан)
local NEAR, FAR = -2.95, 1.95 -- клавиша от кончика до оси
local REACH = 1.05 -- во сколько длин ноги лапа дотягивается с наклоном тела
local STAND = 0.62 -- на какой высоте тело, когда лапы на нажатых клавишах
local TONE = { -5, -3, -1, 0, 2, 4, 6, 7 } -- полутона от средней ноты записи: мажорная гамма
local function keyx(i: number): number
	return X0 - STEP * (i - 1)
end

local function keyboard(k: any): any
	local o: any = { hits = {}, notes = {}, last = -9, body = Acts.thing(k, "Body") }
	for i = 1, 8 do
		o.hits[i] = {}
		k:toy(`Key{i}`, function(t: number): (CFrame, Vector3?)
			return A(-DROP * o.sink(i, t), 0, 0), nil
		end)
	end
	-- 0 клавиша дома, 1 нажата. Отпустили: выскочила с дрожью.
	function o.sink(i: number, t: number): number
		local held, free = 0, 0
		for _, q in o.hits[i] do
			if t >= q[1] then
				if t < q[2] then
					held = max(held, ease((t - q[1]) / 0.05))
				elseif t < q[2] + 0.45 then
					free += exp(-11 * (t - q[2])) * cos(30 * (t - q[2]))
				end
			end
		end
		return clamp(if held > 0 then max(held, free) else free, -0.3, 1)
	end
	-- На какой клавише точка сцены.
	function o.key(p: Vector3): number?
		local q = k.thing:PointToObjectSpace(p)
		local i = math.round((X0 - q.X) / STEP) + 1
		return if i >= 1 and i <= 8 and q.Z > NEAR and q.Z < FAR then i else nil
	end
	-- Опора под точкой сцены: клавиша под ней уже прогнута.
	function o.y(x: number, z: number, t: number): number
		local p = k.thing:PointToObjectSpace(V3(x, 0, z))
		return max(0, k:top(x, z) - o.dip(p, t))
	end
	function o.dip(p: Vector3, t: number): number
		local i = math.round((X0 - p.X) / STEP) + 1
		return if i >= 1 and i <= 8 and p.Z > NEAR and p.Z < FAR then o.sink(i, t) * DROP * (HINGE - p.Z) else 0
	end
	k.dip = function(x: number, z: number, t: number): number
		return o.dip(k.into * V3(x, 0, z), t)
	end
	function o.on(p: Vector3): (number) -> Vector3
		return function(t: number): Vector3
			return V3(p.X, o.y(p.X, p.Z, t), p.Z)
		end
	end
	function o.note(i: number, at: number, loud: number)
		table.insert(o.notes, { at, i, loud })
		if at - o.last > 0.07 then
			o.last = at
			Touch.burst(k, at + 0.02, k:at(keyx(i), 1.5, -1.4), "note", 1, 1 + 0.03 * k.h)
		end
	end
	-- Нажали клавишу с at по to. loud 0: молча (просто стоит на ней).
	function o.hit(i: number, at: number, to: number, loud: number)
		table.insert(o.hits[i], { at, max(to, at + 0.06) })
		if loud > 0 then
			o.note(i, at, loud)
		end
	end
	-- Несколько разом: звучат три, первая, средняя и последняя.
	function o.chord(list: { number }, at: number, to: number, loud: number)
		table.sort(list)
		for n, i in list do
			o.hit(i, at, to, if n == 1 or n == #list or n == (#list + 1) // 2 then loud else 0)
		end
		if loud > 0.8 then
			o.body.press(at + 0.04, at + 0.09, 0.12, 0.04)
			k:cue(at, "wood", 0.5)
		end
	end
	-- Волна по клавишам сама собой: кота пощекотали.
	function o.giggle(t: number, d: number, gap: number)
		for n = 0, 7 do
			o.hit(if d > 0 then n + 1 else 8 - n, t + gap * n, t + gap * n + 0.09, 0.5)
		end
	end
	-- Какие клавиши под лапами, если тело стоит в place.
	function o.under(place: CFrame): { number }
		local seen, list = {}, {}
		for _, l in k.legs do
			local i = o.key(place * V3(l.a.X, 0, l.a.Z))
			if i and not seen[i] then
				seen[i] = true
				table.insert(list, i)
			end
		end
		return list
	end
	function o.stand(a: number, b: number, loud: number)
		local list = o.under(Acting.path(k.stops)(a + 1e-3).at)
		if #list > 0 then
			o.chord(list, a, b, loud)
		end
	end
	-- Шаг за шагом, каждая лапа встаёт на середину своей клавиши, и та поёт. Место лап по пути, который уже задан. own(i, нога): своё место.
	function o.march(a: number, b: number, n: number, high: number, own: ((number, any) -> Vector3?)?)
		local path, beat = Acting.path(k.stops), (b - a) / n
		for _, leg in k.legs do
			local group = if #k.legs == 2 then (if leg.side == k.dir then 0 else 1) elseif (leg.side > 0) == leg.front then 0 else 1
			local function rest(t: number): Vector3
				return path(t).at * V3(leg.a.X, 0, leg.a.Z) * V3(1, 0, 1)
			end
			local from = o.on(rest(a))
			local points: { any } = { { a, from, 0 } }
			for i = 1 + group, n, 2 do
				local t0, t1, last = a + beat * (i - 1), a + beat * i, i + 2 > n
				local p = own and own(i, leg) or rest(if last then b else min(b, a + beat * (i + 0.5)))
				local key = o.key(p)
				if key and not last then
					local q = k.thing:PointToObjectSpace(p)
					p = k:at(keyx(key), 0, clamp(q.Z, NEAR + 0.4, FAR - 0.3)) * V3(1, 0, 1)
				end
				if key then
					o.hit(key, t1, (if last then b else t1 + beat) + 0.03, if leg.front or #k.legs == 2 then 0.8 else 0.4)
				end
				local was, to = from, o.on(p)
				table.insert(points, { t0 + 0.02, was, 0 })
				table.insert(points, { t0 + beat * 0.55, function(t: number): Vector3
					return was(t):Lerp(to(t), 0.6) + V3(0, high * k.len, 0)
				end, -0.45 })
				table.insert(points, { t1, to, 0, hit = true })
				from = to
			end
			table.insert(points, { b + 0.02, from, 0 })
			local list = k.paws[leg.name] or {}
			k.paws[leg.name] = list
			table.insert(list, { from = a, to = b + 0.25, l = leg, points = points })
		end
	end
	local each, last = k.each, nil :: number?
	k.each = function(t: number)
		if each then
			each(t)
		end
		for _, q in o.notes do
			if last and last < q[1] and t >= q[1] and t - q[1] < 0.2 then
				Sound.thing(k, "piano", "voice", (k.info.pet.act.base * k.info.spot * k.thing).Position, 2 ^ ((TONE[q[2]] - (if k.big then 5 else 0)) / 12), q[3], 3)
			end
		end
		last = t
	end
	return o
end

---------------------------------------------------------------------------
-- Общие куски
---------------------------------------------------------------------------
-- Заметил: коротко, чтобы первая нота была до 0,8 с.
local function begin(k: any): number
	k:look(0, "thing", 0.95)
	k:pose(0, 0.14, 0.18, 0.4, { ears = 0.6, neck = -0.08, tilt = 0.18 * k.dir, tail = 0.4 })
	return 0.12 + 0.1 * (1 - (k.hurry or 0))
end
-- Запело! Замер, уши торчком, смотрит под лапы то одним глазом, то другим.
local function wow(k: any, t: number, long: number)
	k:pose(t, t + 0.08, t + 0.6 * long, t + long, { ears = 0.9, neck = -0.16, head = -0.2, tilt = 0.32 * k.dir, tail = 0.9, jaw = -0.35, spread = 0.5, arms = 0.5, lift = -0.02 })
	k:look(t, "", 0)
	k:cue(t + 0.1, "yip", 0.35)
end
-- Поворот на клавишах: выше, с разворотом, БЛЯМ. Возвращает секунду удара.
local function pounce(k: any, o: any, t: number, p: Vector3, yaw: number, up: number): number
	local on = k:leap(t, p.X, p.Z, STAND, up, yaw)
	k:pose(t + 0.08, t + 0.2, on - 0.08, on + 0.05, { tail = 0.9, ears = 0.8, jaw = -0.4, arms = 1, spread = 1, beat = 0.6 })
	k:pose(on - 0.03, on + 0.05, on + 0.12, on + 0.4, { lift = -0.05, neck = 0.1, tail = 0.8 })
	return on
end
-- Прыгает домой с вещи.
local function off(k: any, t: number): number
	local s = k:last()
	local on = k:leap(t, 0, 0, 0, 1.1 + 0.07 * k.h + max(0, 0.04 * V3(s[2], 0, s[3]).Magnitude), s.yaw - ((s.yaw + pi) % (2 * pi) - pi) * (if abs((s.yaw + pi) % (2 * pi) - pi) > 2 then 0.35 else 1))
	k:cue(on, "thud", 0.4)
	return on
end
-- Хвост сам сыграл: замер, оглянулся, хвост ещё раз. Возвращает, когда понял; nil: хвостом не достать.
local function tail(k: any, o: any, t: number): number?
	if not k:has("tail") or k.kind == "bird" then
		return nil
	end
	local place = Acting.path(k.stops)(t).at
	local tip = k:tip("tail")
	local q = k.thing:PointToObjectSpace(place * V3(0, 0, 0.8 * tip.Z))
	local i = clamp(math.round((X0 - q.X) / STEP) + 1, 1, 8)
	local goal = k:at(keyx(i), 0, clamp(q.Z, -2, 0.8))
	local miss = Bow.miss(k, "tail", place, goal + V3(0, 0.8, 0), 1.2)
	if miss.Magnitude > 0.5 or table.find(o.under(place), i) then
		return nil
	end
	local f = 1 - 0.25 * (k.hurry or 0)
	local a, b = t + 0.3 * f, t + 0.95 * f
	local function where(now: number): Vector3
		local lift = 1.1 * hill(now, a + 0.06, a + 0.2, b - 0.14, b)
		return goal + V3(0, o.y(goal.X, goal.Z, now) + 0.1 + lift, 0)
	end
	k:touch("tail", t, a, b + 0.05, b + 0.3, where, 1.2)
	o.hit(i, a, a + 0.1, 0.9)
	o.hit(i, b, b + 0.1, 0.9)
	k:pose(t, t + 0.12, a - 0.05, a + 0.06, { neck = 0.24, chest = 0.1, head = -0.06, ears = 0.3 }) -- горд
	k:look(t, "owner", 0.8)
	k:pose(a + 0.03, a + 0.1, a + 0.24, a + 0.36, { ears = 1, neck = 0.12, jaw = -0.3, lift = -0.02 }) -- это не я
	k:look(a + 0.05, "", 0)
	k:pose(a + 0.22, a + 0.42, b - 0.04, b + 0.1, { look = 0.95 * k.dir, neck = 0.08, tilt = 0.25 * k.dir, ears = 0.7, chestY = 0.15 * k.dir })
	k:pose(b, b + 0.08, b + 0.2, b + 0.35, { look = 0.6 * k.dir, ears = 1, neck = 0.2, jaw = -0.5, lift = -0.03 })
	k:cue(b + 0.08, "yip", 0.6)
	return b + 0.22
end
local function wrap(w: number): number
	return (w + pi) % (2 * pi) - pi
end

---------------------------------------------------------------------------
-- Мелкие на двух ногах и прыгуны: гамма от края до края
---------------------------------------------------------------------------
local function runner(k: any, o: any): any
	local a1, a8 = k:at(X0, 0, 0), k:at(keyx(8), 0, 0)
	local d = if a1.Magnitude < a8.Magnitude + 1 then 1 else -1
	local from, to = if d == 1 then 1 else 8, if d == 1 then 8 else 1
	local yaw = Kit.face(k:at(-d, 0, 0) - k:at(0, 0, 0))
	yaw = if abs(yaw) > pi - 0.1 then k.dir * pi else yaw
	local z = -0.9
	local function spot(i: number, w: number): Vector3
		return k:at(keyx(i), 0, z) * V3(1, 0, 1) - A(0, w, 0) * V3(0, 0, k.foot.mid)
	end
	local t = begin(k)
	local p = spot(from, yaw)
	local on = k:leap(t, p.X, p.Z, STAND, (if d == -1 and abs(a8.X) < 3 then 2.6 else 1.1) + 0.05 * k.h, yaw)
	local calm = 1 - 0.3 * (k.hurry or 0)
	local again = on + 0.42 * calm
	o.hit(from, on, again + 0.05, 1)
	wow(k, on, 0.4 * calm)
	k.body.sink = min(k.body.sink, 0.12)
	local on2 = k:leap(again, p.X, p.Z, STAND, 0.5, yaw) -- а ну-ка ещё раз
	local go = on2 + 0.14
	k:pose(on2, on2 + 0.06, on2 + 0.1, on2 + 0.25, { neck = 0.15, ears = 0.8, jaw = -0.4, tail = 0.7 })
	-- Гамма: всё быстрее.
	local at = go
	if k.kind == "hop" or #k.legs > 2 then
		o.hit(from, on2, go + 0.05, 1)
		k.body.sink = 0.07
		for n = 1, 7 do
			local i = from + d * n
			local q = spot(i, yaw)
			local was = at
			at = k:leap(at, q.X, q.Z, STAND, 0.36 - 0.025 * n, yaw)
			o.hit(i, at, at + 0.06, 0.9)
			k:pose(was, was + 0.08, at - 0.03, at + 0.1, { ears = -0.5, tail = 0.8, whip = 0.4 * (if n % 2 == 0 then 1 else -1), pitch = 0.04 })
		end
	else
		local q = spot(to, yaw)
		local beat = clamp(0.15 + 0.004 * k.h, 0.16, 0.2)
		o.hit(from, on2, go + beat, 1)
		k:wait(go)
		at = go + 7 * beat
		table.insert(k.stops, { at, q.X, q.Z, y = STAND, yaw = yaw, how = "fly" })
		o.march(go, at, 7, 0.4, function(n: number, leg: any): Vector3?
			local i = from + d * n
			return k:at(keyx(i), 0, z) * V3(1, 0, 1) + A(0, yaw, 0) * V3(leg.a.X, 0, 0)
		end)
		k:pose(go, go + 0.15, at - 0.1, at + 0.1, { neck = 0.1, spread = 0.9, beat = 0.5, arms = 0.8, tail = 0.6, pitch = -0.06, jaw = -0.3 })
	end
	k:cue(go, "toss", 0.2)
	-- Гордо встал, а хвост играет сам. Нет хвоста: топнул дважды на последней ноте.
	local caught = tail(k, o, at)
	o.hit(to, at, (caught or at + 0.5) + 0.12, 0)
	local go2 = caught or at + 0.4 * calm
	if not caught then
		k:pose(at, at + 0.15, at + 0.3, at + 0.45, { neck = 0.25, chest = 0.1, spread = 1.1, beat = 0.6, arms = 0.8, tail = 0.6 })
		k:look(at, "owner", 0.8)
	end
	k.body.sink = 0.16
	local last = to - d -- на две последние
	local back = yaw + pi * k.dir
	local bang = pounce(k, o, go2, k:at(keyx(to) + d * STEP / 2, 0, z) * V3(1, 0, 1) - A(0, back, 0) * V3(0, 0, k.foot.mid), back, 1.6 + 0.06 * k.h)
	local leave = bang + 0.45 * calm
	if k.full - bang > 2.2 and k.kind ~= "bird" then -- времени вдоволь: вниз по клавишам кубарем
		local s = k:last()
		o.chord({ to, last }, bang, bang + 0.3, 1)
		local beat = 0.13
		k:wait(bang + 0.25)
		local q = spot(from + d * 2, back)
		local n = 5
		k.body.sink = 0.06
		local now = bang + 0.25
		for i = 1, n do
			local u = i / n
			now = k:leap(now, s[2] + (q.X - s[2]) * u, s[3] + (q.Z - s[3]) * u, STAND, 0.22, back)
			o.hit(clamp(to - d * i, 1, 8), now, now + 0.06, 0.8)
		end
		leave = now + beat
	else
		o.chord({ to, last, to - 2 * d }, bang, leave + 0.12, 1)
	end
	k:look(bang + 0.05, "owner", 0.9)
	k.body.sink = 0.16
	k:finish(off(k, leave))
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Мелкие четвероногие
---------------------------------------------------------------------------
local function front(k: any): (number, number) -- где передние и задние лапы вдоль тела
	local f, b, n, m = 0, 0, 0, 0
	for _, l in k.legs do
		if l.front then
			f, n = f + l.a.Z, n + 1
		else
			b, m = b + l.a.Z, m + 1
		end
	end
	if n == 0 or m == 0 then -- ни передних, ни задних: опирается всем низом
		return k.foot.front, k.foot.back
	end
	return f / max(1, n), b / max(1, m)
end
-- Встаёт на дыбы и обеими передними по клавишам. Возвращает секунду удара.
local function slam(k: any, o: any, t: number, to: number, power: number): number
	local up = if k.kind == "low" or k.kind == "heavy" then 0.26 else 0.42
	local hit = t + (if k.kind == "heavy" then 0.62 else 0.5) + 0.004 * k.h
	local place = Acting.path(k.stops)(t).at
	k:pose(t - 0.02, t + 0.1, t + 0.12, t + 0.28, { lift = -0.05, neck = -0.12 })
	k:pose(t + 0.08, hit - 0.2, hit - 0.14, hit, { pitch = up, hinge = -1, tail = -0.2, neck = 0.1, ears = 0.6, jaw = -0.4 })
	local _, back = front(k)
	local keys = {}
	for _, l in k.legs do
		if l.front then
			local p = place * V3(l.a.X, 0, l.a.Z) * V3(1, 0, 1)
			local high = (back - l.a.Z) * sin(up) + 0.2 * k.len
			local rest = o.on(p)
			local function top(now: number): Vector3
				return rest(now) + place.Rotation * V3(0, high + 0.06 * k.len * sin(20 * now + l.side), -0.12 * k.len)
			end
			k:paw(l, t + 0.05, hit + 0.1, { { hit - 0.22, top, -0.7 }, { hit - 0.12, top, -0.7 }, { hit, rest, 0, hit = true } })
			local i = o.key(p)
			if i then
				for j = max(1, i - 1), min(8, i + 1) do
					if not table.find(keys, j) then
						table.insert(keys, j)
					end
				end
			end
		end
	end
	if #keys > 0 then
		o.chord(keys, hit, to, power)
	end
	k:pose(hit - 0.02, hit + 0.06, hit + 0.14, hit + 0.42, { lift = -0.05, neck = -0.1, ears = -0.6, shut = 0.8, tail = 0.8 })
	k:cue(hit, "thud", 0.5)
	return hit
end
-- Чмок кота в нос: кот хихикает волной. Возвращает миг касания.
local function boop(k: any, o: any, t: number, d: number): number
	local goal = k:at(-3.95, 1.35, -0.3)
	local hit = t + 0.32
	k:touch(if k:has("trunk") then "trunk" else "nose", t, hit, hit + 0.08, hit + 0.34, goal, if k:has("trunk") then 1.4 else 0.9)
	k:cue(hit, "peck", 0.4)
	o.giggle(hit + 0.05, d, 0.055)
	k:pose(hit + 0.08, hit + 0.16, hit + 0.3, hit + 0.5, { ears = 1, neck = 0.2, jaw = -0.3, tail = 0.7 })
	return hit
end
-- С низкого края: идёт по клавишам насквозь, чмок, волна из-под лап, подскок с разворотом и вприпрыжку обратно.
local function stroll(k: any, o: any): any
	local f, b = front(k)
	local t = begin(k)
	local x = 0
	local goal = k:at(keyx(7), 0, 0).Z - f
	local low = k.kind == "low" or k.kind == "heavy"
	local time = clamp(k.full - 3.6, 1.7, 2.5)
	k:climb(t, x, goal, STAND, 0, abs(goal) * 1.25 / (k.body.speed * 0.62 * time))
	local at = k:last()[1]
	local n = max(6, math.round((at - t) / (if low then 0.27 else 0.2)))
	o.march(t, at, n, if low then 0.25 else 0.42)
	k:curve(t, at, "neck", function(now: number): number -- каждой ноте кивок
		return -0.1 + 0.08 * sin(2 * pi * n / 2 * (now - t) / (at - t))
	end)
	k:pose(t, t + 0.4, at - 0.2, at + 0.1, { tail = 0.7, ears = 0.5 })
	local hit = boop(k, o, at + 0.02, -1)
	local back = k.dir * pi
	k.body.sink = min(k.body.sink, 0.14)
	o.stand(at, hit + 0.34, 0)
	local mid = k:at(0.6, 0, 0)
	local on = pounce(k, o, hit + 0.22, V3(mid.X, 0, mid.Z), back, 1.5 + 0.06 * k.h)
	o.stand(on, on + 0.2, 1)
	local s = k:last()
	local far = -s[3]
	local two = V3(0, 0, s[3] + far * 0.52)
	local on2 = k:leap(on + 0.1, two.X, two.Z, k:top(0, two.Z) * 0.8, 0.9 + 0.05 * k.h, back)
	o.stand(on2, on2 + 0.18, 0.8)
	local home = k:leap(on2 + 0.04, 0, 0, 0, 0.9 + 0.05 * k.h, back * 0.12)
	k:cue(home, "thud", 0.4)
	k:finish(home + 0.12) -- лапы ещё пружинят с прыжка
	return Bow.done(k)
end
-- Со стороны кота: через его голову на клавиши, топчется, разворот, чмок, и домой тем же прыжком.
local function hopover(k: any, o: any): any
	local f = front(k)
	local t = begin(k)
	local z = k:at(keyx(8), 0, 0).Z - (k.foot.back - 0.2) -- задние на последней клавише
	local on = k:leap(t, 0, z, STAND, 2.3 + 0.06 * k.h, 0)
	local calm = 1 - 0.3 * (k.hurry or 0)
	local a = on + 0.42 * calm
	o.stand(on, a + 0.05, 1)
	wow(k, on, 0.42 * calm)
	local beat = if k.kind == "heavy" or k.kind == "low" then 0.24 else 0.17
	local n = max(4, floor((k.full - 3.6 - a) / beat))
	local b = a + n * beat
	k:wait(b)
	o.march(a, b, n, 0.35, function(i: number, leg: any): Vector3?
		if i + 2 > n then
			return nil
		end
		local p = V3(leg.a.X, 0, z + leg.a.Z)
		local key = o.key(p)
		return if key then k:at(keyx(clamp(key + (if i % 4 < 2 then 1 else 0), 1, 8)), 0, k.thing:PointToObjectSpace(p).Z) * V3(1, 0, 1) else p
	end)
	k:curve(a, b, "roll", function(now: number): number
		return 0.07 * sin(pi * (now - a) / beat) * hill(now, a, a + 0.2, b - 0.2, b)
	end)
	k:pose(a, a + 0.2, b - 0.1, b + 0.1, { tail = 0.8, ears = 0.6, neck = 0.08, jaw = -0.3 })
	k.body.sink = min(k.body.sink, 0.14)
	local back = k.dir * pi
	local kiss = k:at(-3.95, 0, 0).Z - 0.35 - k.body.nose * 0.9 -- носом у кота
	local on2 = pounce(k, o, b, V3(0, 0, kiss), back, 1.4 + 0.06 * k.h)
	local hit = boop(k, o, on2 + 0.06, -1)
	o.stand(on2, hit + 0.38, 1)
	local home = k:leap(hit + 0.28, 0, 0, 0, 2.2 + 0.06 * k.h, back * 0.12)
	k:cue(home, "thud", 0.4)
	k:finish(home + 0.12) -- лапы ещё пружинят с прыжка
	return Bow.done(k)
end
-- У длинной стороны: передними на клавиши, ходит вдоль и играет, в конце с дыб.
local function pianist(k: any, o: any): any
	local f, b = front(k)
	local from = k.thing:PointToObjectSpace(Vector3.zero)
	local deep = if from.Z < 0 then -1.9 else -0.1 -- сзади клавиша у самой оси почти не жмётся: тянется дальше
	local z = k:at(0, 0, deep).Z - f
	-- Стоит к клавишам вполоборота, мордой туда, куда идёт: видно и клавиши, и лапы, и шагает он вперёд, а не бочком.
	local bend = if k.kind == "heavy" or k.kind == "low" then 0.62 else 0.72
	local function place(x: number, yaw: number): (number, number)
		local q = V3(x, 0, z + f) - A(0, yaw, 0) * V3(0, 0, f)
		return q.X, q.Z
	end
	local e = k.thing.XVector.X -- куда в сцене растёт x вещи
	local w = k.foot.wide + 0.2
	local lo, hi = keyx(8) + w, X0 - w -- докуда ходит серединой, чтобы обе лапы были на клавишах
	if lo > hi then
		lo, hi = 0.82, 0.82
	end
	local home = clamp(from.X, lo, hi)
	local function sx(x: number): number
		return (x - from.X) * e
	end
	-- Куда смотрит, когда идёт к большим x вещи: в сцене это вправо (yaw меньше нуля), если оси смотрят в одну сторону.
	local function facing(up: boolean): number
		return if (e > 0) == up then -bend else bend
	end
	local function clear(x: number, yaw: number): boolean
		local px, pz = place(sx(x), yaw)
		return Kit.free(k.info, px, pz, yaw)
	end
	while hi > home + 0.3 and not clear(hi, facing(true)) do
		hi -= 0.4
	end
	while lo < home - 0.3 and not clear(lo, facing(false)) do
		lo += 0.4
	end
	hi, lo = max(hi, home), min(lo, home)
	local heavy = k.kind == "heavy" or k.kind == "low"
	local t = begin(k)
	local rise = 0.74 - 0.5 * DROP * (HINGE - deep)
	local room = k.full - 3.1
	local list = if hi - home > 0.9 and room > (hi - home + hi - lo) / STEP * (if heavy then 0.25 else 0.18) then { hi, lo } elseif home - lo > hi - home then { lo } else { hi }
	local yaw = facing(list[1] >= home)
	if not clear(home, yaw) then
		yaw = 0
	end
	local sway = yaw ~= 0
	local hx, hz = place(sx(home), yaw)
	local hind = k:top(hx, hz + b)
	local y, pitch = (rise + hind) / 2, math.atan2(rise - hind, b - f)
	local on
	if heavy then
		on = t + 0.62
		k:wait(t)
		table.insert(k.stops, { on, hx, hz, y = y, yaw = yaw, how = "fly" })
		o.march(t, on, 2, 0.5)
	else
		on = k:leap(t, hx, hz, y, 0.5 + 0.05 * k.h, yaw)
	end
	local stay = on + (if heavy then 0.45 else 0.4)
	o.stand(on, stay + 0.03, if heavy then 0 else 1)
	wow(k, on, stay - on)
	-- Вдоль клавиш: сперва к низкому краю, потом гамма до высокого.
	local beat = if heavy then 0.25 else 0.18
	local at = stay
	local was = home
	for _, x in list do
		local far = abs(x - was)
		local n = max(4, math.round(far / STEP) + (if was ~= home then 1 else 0))
		local turn = if sway and clear(x, facing(x >= was)) then facing(x >= was) else yaw
		local px, pz = place(sx(x), turn)
		k:wait(at)
		local stop = at + n * beat
		table.insert(k.stops, { stop, px, pz, y = y, yaw = turn, how = "fly" })
		o.march(at, stop, n, if heavy then 0.3 else 0.45)
		k:pose(at, at + 0.2, stop - 0.1, stop + 0.1, { tail = 0.7, ears = 0.5, neck = -0.06, jaw = -0.25 })
		at, was, yaw = stop, x, turn
	end
	if k:has("trunk") then -- хоботом доигрывает сам
		local s = k:last()
		local i = o.key(V3(sx(was), 0, k:at(0, 0, -1.4).Z)) or 5
		local tune: { number } = if (k.hurry or 0) >= 1 then {} elseif (k.hurry or 0) > 0 then { i } else { i, clamp(i + 2, 1, 8), clamp(i + 1, 1, 8) }
		for n, j in tune do
			local hit = at + 0.3 * n
			local goal = k:at(keyx(j), 0, clamp(deep - 0.4 * (if from.Z < 0 then -1 else 1), -2.5, 1))
			k:touch("trunk", hit - 0.24, hit, hit + 0.05, hit + 0.22, function(now: number): Vector3
				return V3(goal.X, o.y(goal.X, goal.Z, now) + 0.25, goal.Z)
			end, 1.4)
			o.hit(j, hit, hit + 0.08, 0.8)
		end
		o.stand(at, at + 0.08 + 0.3 * #tune, 0)
		at += 0.05 + 0.3 * #tune
	end
	o.stand(at, at + 0.12, 0)
	k:pose(at - 0.1, at + 0.05, at + 0.1, at + 0.2, { neck = 0.1 })
	local leave = at + (if heavy then 1.2 else 1)
	local hit = slam(k, o, at + 0.04, leave + 0.1, 1)
	k:pose(on - 0.12, on, leave, leave + 0.25, { pitch = pitch })
	k:look(hit + 0.16, "owner", 0.95)
	k:pose(hit + 0.2, hit + 0.34, leave - 0.06, leave + 0.1, { neck = 0.24, chest = 0.08, tail = 0.6, ears = 0.4 })
	if heavy then
		local s = k:last()
		k:wait(leave)
		local far = V3(s[2], 0, s[3]).Magnitude
		local stop = leave + max(0.6, far / (0.7 * k.body.speed))
		table.insert(k.stops, { stop, 0, 0, y = 0, yaw = 0, how = "fly" })
		o.march(leave, stop, max(3, math.round((stop - leave) / 0.24)), 0.3)
		k:finish(stop)
	else
		k:finish(off(k, leave))
	end
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Выросшие (и йети с богомолом любого роста): лапой пять клавиш, одну чистую, и лбом
---------------------------------------------------------------------------
local function maestro(k: any, o: any): any
	local from = k.thing:PointToObjectSpace(Vector3.zero)
	local long = abs(from.X) < 5.6
	-- Ближайшая клавиша и куда по ней.
	local near = if long then clamp(math.round((X0 - from.X) / STEP) + 1, 3, 6) elseif from.X > 0 then 2 else 7
	local arms = k.s == "prism_mantis" or k:has("trunk")
	local side = k.dir
	local deep = if from.Z < 0 or not long then -1.6 else -0.2
	local goal = k:at(keyx(near), 0, deep)
	local edge = Acts.edge(k, 0.1, 0)
	local toe = 99
	for _, q in k.legs do
		if q.front or #k.legs == 2 then
			toe = min(toe, q.a.Z - 0.35 * (q.toe or 0))
		end
	end
	local z = if #k.legs > 0 then edge + 0.3 - toe else 0
	local _, brow = Bow.stand(k, "brow", V3(0, 0.95, goal.Z), 0, 0.9)
	local close = k.big and not arms and #k.legs > 0 and k.s ~= "yeti_king" and k.s ~= "magma_therizino"
	if not close then -- выросший подходит вплотную, иначе лапе не дотянуться
		z = clamp(z, brow - 0.12 * k.h, brow + 0.12 * k.h) -- и лбом потом достать
	end
	z = max(z, if #k.legs > 0 then edge + 0.4 - toe + (if #k.legs > 2 then 0.1 * k.len else 0) else z)
	if k:has("trunk") then
		local _, reach = Bow.stand(k, "trunk", V3(0, 0.95, goal.Z), 0, 0.85, 1.3)
		z = reach
	end
	z = clamp(z, (if close then -0.9 else -0.5) * k.h, 0.45 * k.h)
	local t = begin(k)
	-- Вполоборота, чтобы клавиши были видны: передние лапы отходят от края на столько же.
	local function spot(yaw: number): (number, number)
		local g = V3(goal.X, 0, goal.Z)
		local look = A(0, yaw, 0)
		local p = g + look * (V3(0, 0, z) - g)
		for _ = 1, 30 do -- ни одна лапа не под пианино: пятится, пока не выйдет
			local free = true
			for _, q in k.legs do
				for _, w in { -0.4, 0, 0.4 } do
					local at = p + look * V3(q.a.X + w * (q.half or 1), 0, q.a.Z - 0.95 * (q.toe or 0) - 0.2)
					free = free and k:top(at.X, at.Z) < 0.1
				end
			end
			if free then
				break
			end
			p += look * V3(0, 0, 0.35)
		end
		return p.X, p.Z
	end
	local yaw = if k.s == "yeti_king" then 0 else Bow.aside(k, 1.3, spot, 2.2)
	local x
	x, z = spot(yaw)
	side = k.dir
	local l = if #k.legs > 0 then k:front(side) else nil
	if k.big and (k:has("trunk") or #k.legs > 0 and k:front(-side).a.Z - edge > 0.7 * k.h) then -- лапам до него далеко, топать без толку: подаёт голос и тянется
		k:pose(0.08, 0.36, 0.5, 0.7, { neck = 0.22, jaw = -0.45, ears = 0.9, chest = 0.06 })
		k:cue(0.42, "yip", 0.8)
	elseif k.big and #k.legs > 0 then -- только шагнул, а пианино уже подпрыгнуло и звякнуло само
		local on = t + 0.42
		if #k.legs > 2 then
			local other = k:front(-side)
			k:paw(other, t - 0.05, on + 0.12, { { on - 0.16, function(now: number): Vector3
				return k:home(other, now) + V3(0, 0.4 * k.len, -0.1 * k.len)
			end, -0.3 }, { on, function(now: number): Vector3
				return k:home(other, now) - V3(0, 0, 0.14 * k.len)
			end, 0, hit = true } })
			t = on + 0.02
		else
			on = Acts.stomp(k, 0, 0.1)
			t = on + 0.05
		end
		k:cue(on, "thud", 1.5)
		k:pose(on + 0.03, on + 0.12, on + 0.3, on + 0.5, { ears = 1, neck = 0.12, tilt = 0.2 * k.dir, lift = -0.02 })
		local down = o.body.hop(on + 0.02, 0.35)
		o.chord({ 2, 5, 7 }, down, down + 0.08, 0.6)
	end
	if abs(z) > 0.25 or x ~= 0 then
		Acts.walk(k, t, x, z, 1, 0.8, yaw)
	end
	local calm = 1 - 0.25 * (k.hurry or 0)
	local r = clamp(0.17 * k.len, 0.4, 2.4) -- сколько накрыла лапа
	local function wide(i: number, much: number): { number }
		local list = {}
		for j = 1, 8 do
			if abs(keyx(j) - keyx(i)) <= much then
				table.insert(list, j)
			end
		end
		return list
	end
	-- Лапе свой край клавиш: какой дотянется, иначе шлёпала бы по воздуху.
	local under, own = V3(goal.X, 0, goal.Z), near
	if k.big and l and not arms and l.l1 then
		local hip = CFrame.new(x, 0, z) * A(0, yaw, 0) * l.h
		local least = 1e9
		for i = 1, 8 do
			for deepz = NEAR + 0.5, FAR - 0.6, 0.45 do
				local p = k:at(keyx(i), 0, deepz)
				local far = V3(p.X - hip.X, 1.2 + l.a.Y - hip.Y, p.Z - hip.Z).Magnitude
				local cost = 6 * max(0, far - REACH * (l.l1 + l.l2)) + V3(p.X - goal.X, 0, p.Z - goal.Z).Magnitude
				if cost < least then
					least, under, own = cost, V3(p.X, 0, p.Z), i
				end
			end
		end
	end
	local where = o.on(under)
	-- Шлёп!
	local hit = max(t + 0.5, k:last()[1] + 0.12)
	local free = hit + 0.42 * calm
	local point = if k:has("trunk") then "trunk" elseif side > 0 then "armR" else "armL"
	local function strike(at: number, to: number, gentle: boolean)
		if arms or not l then
			k:touch(point, at - 0.4, at, to, to + 0.3, where, 1.3)
		else
			local high = (if gentle then 0.22 else 0.55) * k.len
			local wind = if gentle then 0.85 * calm else 0.38
			local function over(now: number): Vector3
				return where(now) + V3(0, high * (if gentle then 1 - 0.6 * ease((now - at + wind) / wind) else 1) + (if gentle then 0.02 * k.len * sin(34 * now) else 0), 0)
			end
			k:paw(l, at - wind - 0.1, to + 0.4, { { at - wind + 0.12, over, -0.4 }, { at - 0.1, over, if gentle then -0.6 else -0.2 }, { at, where, if gentle then -0.5 else 0, hit = not gentle }, { to, where, if gentle then -0.5 else 0 } })
		end
	end
	strike(hit, free, false)
	k:pose(hit - 0.36, hit - 0.14, hit - 0.04, hit + 0.16, { neck = 0.1, roll = -0.05 * side, ears = 0.4 })
	local fat = max(r, if k.big then 1.8 else 1.25)
	o.chord(wide(own, fat), hit, free + 0.05, 1)
	k:cue(hit, "thud", 0.5)
	k:pose(hit, hit + 0.08, hit + 0.24, hit + 0.5, { ears = -0.9, shut = 0.9, neck = 0.16, jaw = -0.4, lift = -0.02 }) -- ой, громко
	local let = hit + 0.5 * calm
	if (k.hurry or 0) < 0.5 then
		k:pose(hit + 0.36 * calm, hit + 0.55 * calm, hit + 0.85 * calm, hit + 1.1 * calm, { tilt = 0.35 * side, neck = -0.1, ears = 0.5 }) -- разглядывает лапу
		-- Одну. Не дыша.
		local one = hit + 1.75 * calm
		let = one + 0.5 * calm
		strike(one, let, true)
		k:pose(one - 0.8 * calm, one - 0.4 * calm, one + 0.05, one + 0.2, { neck = -0.24, head = -0.08, lift = -0.05, slide = -0.01, shut = 0.35, ears = 0.8, tilt = -0.2 * side, tail = -0.2 })
		k:curve(one - 0.6 * calm, one, "tail", function(now: number): number -- хвост дрожит от старания
			return 0.12 * sin(40 * now)
		end)
		o.hit(own, one, let + 0.04, 0.8)
		k:look(one + 0.1, "owner", 0.95)
		k:pose(one + 0.12, one + 0.32, let + 0.1, let + 0.3, { neck = 0.3, chest = 0.12, tail = 0.7, ears = 0.6, spread = 0.7, head = -0.08 }) -- слышали?
	end
	-- Поклон, и конец: лбом или носом в клавиши; хоботом по всем подряд; а кому не дотянуться, топает от гордости, и пианино, подпрыгнув, играет само.
	local bonk = let + 0.85 * calm
	k:look(let + 0.05, "", 0)
	k:pose(bonk - 0.5, bonk - 0.2, bonk + 0.14, bonk + 0.5, { fold = 1, beat = 0.7, ears = -1.1, spread = -0.3 }) -- крылья и уши назад: внизу снег
	local point, best = nil :: string?, 0.5
	local place = CFrame.new(x, 0, z) * A(0, yaw, 0)
	for _, name in if k.s == "magma_therizino" then { "nose" } else { "brow", "nose" } do -- у теризино на лбу гребень до самого снега
		if k:has(name) and not k:has("trunk") then
			local far = Bow.miss(k, name, place, V3(0, 0.95, goal.Z), 0.9).Magnitude
			if far < best then
				point, best = name, far
			end
		end
	end
	if k:has("trunk") then
		local d = k.dir
		local first = clamp(near - 3 * d, 1, 8)
		local last = clamp(near + 3 * d, 1, 8)
		local many = abs(last - first)
		local gap = 0.075 * calm
		local stop = bonk + many * gap
		local function sweep(now: number): Vector3
			local u = clamp((now - bonk) / (stop - bonk), 0, 1)
			local p = k:at(keyx(first) + (keyx(last) - keyx(first)) * u, 0, clamp(deep, -2, 0))
			return V3(p.X, o.y(p.X, p.Z, now) + 0.3, p.Z)
		end
		k:touch("trunk", bonk - 0.5, bonk, stop, stop + 0.4, sweep, 1.2)
		for i = 0, many do
			o.hit(first + (if last > first then i else -i), bonk + i * gap, bonk + i * gap + 0.1, 0.8)
		end
		k:pose(bonk - 0.45, bonk - 0.1, stop, stop + 0.4, { neck = -0.12, chest = -0.05, tail = 0.6, ears = 0.7, shut = 0.4 })
		k:pose(stop + 0.2, stop + 0.4, stop + 0.65, stop + 0.95, { neck = 0.26, chest = 0.1, jaw = -0.35, tail = 0.7, ears = 0.6 })
		k:look(stop + 0.2, "owner", 0.95)
		k:finish(stop + 0.9)
		return Bow.done(k)
	elseif point then
		k:touch(point, bonk - 0.42, bonk, bonk + 0.12, bonk + 0.42, function(now: number): Vector3
			return V3(goal.X, o.y(goal.X, goal.Z, now) + 0.12, goal.Z)
		end, 0.95)
		o.chord(wide(near, 3), bonk, bonk + 0.16, 1)
		k:cue(bonk, "thud", 0.6)
	else
		k:pose(let + 0.1, let + 0.3, bonk - 0.4, bonk - 0.3, { neck = 0.34, chest = 0.12, tail = 0.8 })
		if #k.legs > 2 then
			bonk = slam(k, o, max(bonk - 0.5, let + 0.42), bonk, 0)
		else
			bonk = k:leap(bonk - 0.3, x, z, 0, 0.5 + 0.05 * k.h, yaw)
		end
		k:snow(bonk, V3(x, 0.1, z) + A(0, yaw, 0) * V3(0, 0, k.foot.front), 3, 1)
		k:cue(bonk, "thud", 1.5)
		local down = o.body.hop(bonk + 0.02, 0.9)
		o.giggle(bonk + 0.06, k.dir, 0.06)
		o.chord({ 1, 4, 8 }, down, down + 0.12, 1)
	end
	k:pose(bonk + 0.1, bonk + 0.24, bonk + 0.42, bonk + 0.7, { neck = 0.34, ears = 1, jaw = -0.5, tail = 0.5, chest = 0.08, slide = if point then 0.03 else 0 }) -- отпрянул
	k:curve(bonk + 0.4, bonk + 0.95, "look", function(now: number): number
		return 0.4 * sin(22 * (now - bonk)) * hill(now, bonk + 0.4, bonk + 0.5, bonk + 0.8, bonk + 0.95)
	end)
	k:finish(bonk + 0.7)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Парящие: носом по клавишам
---------------------------------------------------------------------------
-- Чем жмёт клавиши: что у него свисает ниже всего, тем и достаёт. И насколько подняться над клавишами, чтобы ничем их не задеть.
local function finger(k: any): (string, number)
	local point = if k.s == "star_anomalocaris" then (if k.dir > 0 then "armR" else "armL") elseif k.s == "toxic_angler" or k.s == "moon_moth" then "chin" else "nose"
	return point, max((if k.s == "moon_moth" then 0.3 else 1.15) - k:room(), 1.05 - k:now(point).Y) -- у мотылька внизу только ленты крыльев
end
-- Дзынь носом, ага! Взмыл, развернулся вдоль и промчался над клавишами от края до края, развернулся за краем и назад ещё быстрее.
local function flyby(k: any, o: any): any
	local from = k.thing:PointToObjectSpace(Vector3.zero)
	local along = Kit.face(k:at(-1, 0, 0) - k:at(0, 0, 0)) -- мордой к верхним нотам
	local point, up = finger(k)
	local nose = -k:now(point).Z
	local line = -1
	local function spot(x: number, d: number): Vector3 -- нос над x, летит в сторону d (1: к верхним нотам)
		return k:at(x + d * nose, 0, line)
	end
	local start
	for _, d in if from.X > 5.6 then { 1 } elseif from.X < -5.6 then { -1 } elseif k.dir > 0 then { 1, -1 } else { -1, 1 } do
		local a, b = spot(if d > 0 then X0 + 0.7 else keyx(8) - 0.7, d), spot(if d > 0 then keyx(8) - 0.4 else X0 + 0.4, -d)
		if Kit.free(k.info, a.X, a.Z, if d > 0 then along else along + pi) and Kit.free(k.info, b.X, b.Z, if d > 0 then along + pi else along) then
			start = d
			break
		end
	end
	if not start then
		return nil
	end
	local d = start
	local calm = 1 - 0.3 * (k.hurry or 0)
	local long = abs(from.X) < 5.6
	local t = 0.1
	-- Дзынь.
	local near = if long then clamp(math.round((X0 - from.X) / STEP) + 1, 1, 8) elseif from.X > 0 then 1 else 8
	local side = if long and from.Z > 0 then 0.1 else -1.2
	local on = 0.7
	local c = k:at(keyx(near), 0, side)
	local sx, sz = Bow.stand(k, point, c + V3(0, 0.95, 0), 0, 0.9, 1)
	k:look(0, "thing", 0.95)
	k:glide(on, sx, 0, sz, 0)
	k:touch(point, t, on, on + 0.07, on + 0.35, function(now: number): Vector3
		return V3(c.X, o.y(c.X, c.Z, now) + 0.1, c.Z)
	end, 1)
	o.hit(near, on, on + 0.1, 1)
	k:pose(on + 0.05, on + 0.15, on + 0.35, on + 0.6, { ears = 1, neck = 0.2, jaw = -0.4, tail = 0.7, slide = 0.04 })
	k:cue(on + 0.14, "yip", 0.4)
	-- Взмыл к краю.
	local function yawing(was: number, to: number): number
		return was + wrap(to - was)
	end
	local first = if d > 0 then 1 else 8
	local last = 9 - first
	local yaw = yawing(0, if d > 0 then along else along + pi)
	local time = (0.75 + 0.02 * k.h) * calm
	local RUN, GO = 0.12 * 7 * STEP / time, 0.24 -- разгон до первой клавиши: с места на полную скорость за один кадр не срывается
	local a = spot(keyx(first) + RUN * d, d)
	local ready = on + 0.3 * calm + max(0.65, 0.25 + V3(a.X - sx, 0, a.Z - sz).Magnitude / 15 + 0.16 * abs(yaw)) * calm
	k:glide(on + 0.2, sx + 0.12 * (a.X - sx), 0.1 * k.h, sz + 0.05 * k.h + 0.12 * (a.Z - sz), 0)
	k:glide(ready - 0.18, sx + 0.86 * (a.X - sx), up + 0.12 * k.h, sz + 0.86 * (a.Z - sz), yaw) -- дугой, без остановки над краем
	k:glide(ready, a.X, up, a.Z, yaw)
	local function pass(t0: number, time: number, i0: number, i1: number, dir: number): number
		local n = abs(i1 - i0)
		local function key(now: number): number
			return i0 + (i1 - i0) * clamp((now - t0) / time, 0, 1)
		end
		local p, q = spot(keyx(i0), dir), spot(keyx(i1), dir)
		k:glide(t0, p.X, up, p.Z, k:last().yaw)
		k:glide(t0 + time, q.X, up, q.Z, k:last().yaw)
		for j = 0, n do
			local own = i0 + (if i1 > i0 then j else -j)
			local at = t0 + time * j / n
			o.hit(own, at, at + 0.1 + 0.02 * j, 0.75)
		end
		k:touch(point, t0 - 0.24, t0, t0 + time, t0 + time + 0.25, function(now: number): Vector3
			local w = k:at(X0 - STEP * (key(now) - 1), 0, line)
			return V3(w.X, o.y(w.X, w.Z, now) + 0.12, w.Z)
		end, 1)
		k:pose(t0 - 0.1, t0 + 0.1, t0 + time - 0.05, t0 + time + 0.2, { spread = 0.8, tail = -0.4, ears = -0.5, beat = 0.6, shut = 0.3 })
		return t0 + time
	end
	local stop = pass(ready + GO, time, first, last, d)
	-- Пролетел дальше, кувыркнулся на развороте.
	local turn = k:last().yaw + pi * d * k.dir
	local b = spot(keyx(last) - RUN * d, -d)
	local far = V3(b.X, 0, b.Z) - V3(k:last()[2], 0, k:last()[3])
	local mid = stop + max(0.45, far.Magnitude / 26) * calm
	k:glide(mid, b.X - far.X * 0.12, up + 0.16 * k.h, b.Z - far.Z * 0.12, turn - 0.35 * pi * d * k.dir)
	k:curve(stop, mid + 0.4, "roll", function(now: number): number
		return -0.4 * d * k.dir * hill(now, stop, mid - 0.1, mid, mid + 0.4)
	end)
	k:look(stop + 0.1, "", 0)
	local again = mid + 0.36 * calm
	k:glide(again, b.X, up, b.Z, turn)
	local over = pass(again + GO, time * 0.72, last, first, -d)
	-- Взмыл, раскланялся хозяину, домой.
	local top = over + 0.4
	local s = k:last()
	k:glide(top, s[2] * 0.75, up + 0.2 * k.h, s[3] * 0.75, s.yaw + 0.4 * wrap(-s.yaw))
	k:look(over + 0.15, "owner", 0.95)
	k:pose(over + 0.1, over + 0.35, top + 0.25, top + 0.5, { neck = 0.22, spread = 1.1, tail = 0.8, chest = 0.08, beat = 0.6, arms = 0.8 })
	local home = top + 0.2 + max(0.5, V3(s[2], 0, s[3]).Magnitude / 12)
	k:glide(home, 0, 0, 0, s.yaw + wrap(-s.yaw))
	k:finish(home)
	return Bow.done(k)
end
local function glissando(k: any, o: any): any
	if not k.big then
		local scene = flyby(k, o)
		if scene then
			return scene
		end
	end
	local from = k.thing:PointToObjectSpace(Vector3.zero)
	local long = abs(from.X) < 5.6
	local line = if long then (if from.Z < 0 then -1.7 else -0.4) else -1
	local first = if long then (if from.X * 0 + k.dir > 0 then 2 else 7) elseif from.X > 0 then 1 else 8
	local last = if first < 4 then (if long then 7 else 6) else (if long then 2 else 3)
	local most = 1
	local point = finger(k)
	local g0 = k:at(keyx(first), 0.95, line)
	local sx, sz = Bow.stand(k, point, g0, 0, 0.9, most)
	local whale = k.s == "astral_leviathan" -- на лету тянется хуже, чем стоя, а челюсть висит ниже носа
	local heavy = whale and k.big
	local gap = V3(sx - g0.X, 0, sz - g0.Z - (if whale then 2 else 0))
	local moth = k.s == "moon_moth" -- ленты крыльев до снега, а голова высоко: к клавишам клонится весь
	local lift = if moth then clamp(1.05 - k:now(point).Y, -k:room(), 0) elseif not long then 0.9 elseif k.big and point == "nose" then 0.06 * k.h else 0 -- летит над самими клавишами
	local function body(i: number): Vector3
		local p = k:at(keyx(i), 0, line)
		return V3(p.X, 0, p.Z) + gap
	end
	local d = if last > first then 1 else -1
	while abs(last - first) > 2 and not Kit.free(k.info, body(last).X, body(last).Z, 0) do
		last -= d
	end
	while abs(last - first) > 2 and not Kit.free(k.info, body(first).X, body(first).Z, 0) do
		first += d
	end
	local t = begin(k)
	local p1, p2 = body(first), body(last)
	local on = max(t + 0.48, 0.72)
	k:glide(on, p1.X, lift, p1.Z, 0)
	local n = abs(last - first)
	local fat = if k.big then 1 else 0
	local calm = 1 - 0.3 * (k.hurry or 0)
	-- Туда, обратно быстрее, ещё раз туда, если времени вдоволь.
	local legs = { { on + 0.25 * calm, 0.15 } }
	local turns = { { t = on, x = first } }
	local at = on + 0.3 * calm
	table.insert(turns, { t = at, x = first })
	local gaps = { 0.17, 0.12, 0.1 }
	local count = if k.full > 6.4 then 3 else 2
	for i = 1, count do
		at += n * gaps[i] * calm
		table.insert(turns, { t = at, x = if i % 2 == 1 then last else first })
		if i < count then
			at += 0.12
			table.insert(turns, { t = at, x = if i % 2 == 1 then last else first })
		end
	end
	local function key(now: number): number -- дробный номер клавиши под носом
		for i = 1, #turns - 1 do
			local q, r = turns[i], turns[i + 1]
			if now < r.t then
				return q.x + (r.x - q.x) * clamp((now - q.t) / max(0.01, r.t - q.t), 0, 1)
			end
		end
		return turns[#turns].x
	end
	for i = 2, #turns do
		local q = body(turns[i].x)
		k:glide(turns[i].t, q.X, lift, q.Z, 0)
	end
	o.hit(first, on, turns[2].t + 0.05, 1)
	if fat > 0 then
		o.hit(clamp(first - d, 1, 8), on, turns[2].t + 0.05, 0)
	end
	for i = 2, #turns - 1 do
		local q, r = turns[i], turns[i + 1]
		if q.x ~= r.x then
			local s = if r.x > q.x then 1 else -1
			local step = (r.t - q.t) / abs(r.x - q.x)
			for j = 1, abs(r.x - q.x) do
				local own = q.x + s * j
				local a = q.t + step * (j - 0.5)
				o.hit(own, a, a + step + (if j == abs(r.x - q.x) then 0.14 else 0.02), 0.75)
				if fat > 0 and own - s * 1 >= 1 and own - s <= 8 then
					o.hit(own - s, a, a + step, 0)
				end
			end
		end
	end
	k:touch(point, t + 0.05, on, at, at + 0.3, function(now: number): Vector3
		local p = k:at(X0 - STEP * (key(now) - 1), 0, line)
		return V3(p.X, o.y(p.X, p.Z, now) + 0.12, p.Z)
	end, most)
	k:pose(on, on + 0.1, at - 0.1, at + 0.2, { ears = 0.5, tail = 0.5, spread = 0.7, jaw = if heavy then 0 else -0.2 })
	k:curve(on, at, "roll", function(now: number): number
		local v = key(now + 0.05) - key(now - 0.05)
		return (if long then (if heavy then 0.2 else 0.5) * k.thing.XVector.X * v else 0) * hill(now, on, on + 0.2, at - 0.1, at)
	end)
	k:curve(on, at, "whip", function(now: number): number
		return 0.45 * sin(9 * (now - on)) * hill(now, on, on + 0.3, at - 0.2, at)
	end)
	-- Взмыл, поклон всем телом, и последняя нота кончиком носа.
	local up = at + 0.42
	local q = body(turns[#turns].x)
	k:glide(up, q.X, lift + 0.16 * k.h, q.Z + 0.1 * k.h, 0)
	k:look(at + 0.1, "owner", 0.95)
	k:pose(at + 0.05, at + 0.3, up + 0.02, up + 0.22, { neck = 0.22, spread = 1.1, tail = 0.8, chest = 0.08, beat = 0.6, arms = 0.8 })
	local ping = up + 0.6 * calm
	local top = turns[#turns].x
	k:glide(ping, q.X, lift, q.Z, 0)
	k:look(up + 0.05, "", 0)
	local c = k:at(keyx(top), 0, line)
	k:touch(point, up, ping, ping + (if k.s == "moon_moth" then 0.01 else 0.06), ping + 0.35, function(now: number): Vector3 -- мотылька взмах крыльев уносит сразу
		return V3(c.X, o.y(c.X, c.Z, now) + 0.12, c.Z)
	end, most)
	if moth then
		k:pose(on - 0.35, on, at, at + 0.3, { pitch = -0.32 })
		k:pose(ping - 0.4, ping - 0.02, ping + 0.08, ping + 0.4, { pitch = -0.36 })
	end
	if k.big then -- тянулся к одной, а нос с целую октаву
		local list = {}
		for j = max(1, top - 2), min(8, top + 2) do
			table.insert(list, j)
		end
		o.chord(list, ping, ping + 0.14, 1)
		k:pose(ping + 0.06, ping + 0.16, ping + 0.3, ping + 0.6, { neck = 0.25, ears = 1, jaw = if heavy then 0 else -0.4, shut = 0.6 })
		if heavy then -- нос у клавиш, а челюсть не в снегу
			k:pose(up, ping - 0.1, ping + 0.2, ping + 0.6, { pitch = 0.3 })
		end
	else
		o.hit(top, ping, ping + 0.12, 0.9)
		k:pose(ping + 0.08, ping + 0.2, ping + 0.4, ping + 0.7, { neck = 0.16, tilt = 0.3 * k.dir, ears = 0.6, tail = 0.6 })
	end
	local back = ping + 0.3 + max(0.45, V3(q.X, 0, q.Z).Magnitude / 11)
	k:glide(ping + 0.2, q.X, lift + 0.05 * k.h, q.Z, 0)
	k:glide(back, 0, 0, 0, 0)
	k:finish(back)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Щупальца
---------------------------------------------------------------------------
local TENTS = { "tentAL", "tentBL", "tentCL", "tentDL", "tentAR", "tentBR", "tentCR", "tentDR" }
local function octet(k: any, o: any): any
	local kraken = k.s == "candy_kraken"
	local c = k:at(keyx(4.5), 0, -0.9)
	-- Каждому щупальцу своя клавиша, по порядку вдоль ряда.
	local row = {}
	local axis = k.thing.XVector
	local low = 99
	for _, name in TENTS do
		if k:has(name) then
			local p = k:now(name)
			table.insert(row, { name = name, u = p:Dot(axis), p = p })
			low = min(low, p.Y)
		end
	end
	table.sort(row, function(a: any, b: any): boolean
		return a.u > b.u
	end)
	local f = clamp((k.full - 0.3) / 7.6, 0.68, 1.1)
	local y = max(0, 1.7 + 0.04 * k.h - low)
	local t = 0.1
	k:look(0, "thing", 0.95)
	local on = 0.74
	-- Летит к клавишам, а первое щупальце уже там.
	k:glide(on + 0.25, c.X * 0.9, y, c.Z * 0.92, 0)
	local warm = on + 0.2
	local play = warm + 8 * 0.11 * f
	local fast = play + 1.5 * f
	local cross = fast + (if kraken then 1 * f else 0.55 * f)
	local knot = cross + 0.14
	local hits: { { any } } = {}
	for i = 1, 8 do
		hits[i] = {}
	end
	local function press(i: number, at: number, loud: number)
		table.insert(hits[i], at)
		o.hit(i, at, at + 0.07, loud)
	end
	press(1, on, 0.9)
	for i = 2, 8 do -- разминка по одному
		press(i, warm + 0.11 * f * (i - 1), 0.7)
	end
	local at, gap, i, d = play + 0.1, 0.12 * f, 8, -1
	while at < cross - 0.05 do -- волной туда-сюда, всё быстрее
		press(i, at, 0.75)
		if at > play + 0.7 * f and i <= 4 then -- вторая рука
			press(i + 4, at, 0.5)
		end
		if i + d < 1 or i + d > 8 then
			d = -d
		end
		i += d
		at += gap
		gap = max(0.06, gap - 0.0045)
	end
	local all = { 1, 2, 3, 4, 5, 6, 7, 8 }
	o.chord({ 3, 4, 5 }, knot, knot + 0.2, 1) -- мимо
	local pop = if kraken then knot + 1.5 * f else knot + 1.25 * f
	local done = pop + 0.3
	local place = V3(c.X * 0.9, 0, c.Z * 0.92)
	for n, q in row do
		local name = q.name
		local mirror = 9 - n
		local rest = V3(q.p.X, q.p.Y, q.p.Z)
		local ring = pi * 2 * n / 8
		local start = if n == 1 then t + 0.1 else on + 0.05 + 0.02 * n
		local function where(now: number): Vector3
			-- На скорости щупальца перехлёстываются: едут к чужим клавишам.
			local swap = if kraken then ease((now - fast) / (cross - fast)) else 0
			local x = keyx(n) + (keyx(mirror) - keyx(n)) * swap
			local p = k:at(x, 0, -0.9 - 0.9 * cos(ring) * 0.6)
			local up = 0.55 + 0.03 * k.h + 0.25 * sin(7 * now + n)
			for _, h in hits[n] do
				up *= 1 - hill(now, h - 0.09, h, h + 0.05, h + 0.13)
			end
			local v = V3(p.X, o.y(p.X, p.Z, now) + 0.15 + up, p.Z)
			local tied = hill(now, knot - 0.16, knot, pop - 0.05, pop + 0.06)
			if tied > 0 then
				if kraken then -- узел под брюхом: каждое на чужой стороне
					local w = ring + 2.6 + 0.12 * sin(5 * now)
					local r = 0.055 * k.h * (1 + 0.3 * (n % 2))
					v = v:Lerp(V3(place.X + r * cos(w), y + low + 0.12 * k.h + 0.03 * k.h * (n % 3), place.Z + r * sin(w)), tied)
				else -- втянул в раковину
					v = v:Lerp(place + V3(rest.X * 0.3, y + rest.Y + 0.35 * k.h, rest.Z - 0.05 * k.h), tied)
				end
			end
			local wide = hill(now, pop - 0.02, pop + 0.07, pop + 0.22, done + 0.2)
			if wide > 0 and kraken then -- лопнул узел: врозь и по всем клавишам
				v = v:Lerp(V3(k:at(keyx(n), 0, 0).X, o.y(p.X, p.Z, now) + 0.15, k:at(keyx(n), 0, -0.9).Z), wide)
			end
			return v
		end
		k:touch(name, start, max(start + 0.2, if n == 1 then on else warm + 0.11 * f * (n - 1)), done, done + 0.4, where, 1.6)
	end
	k:pose(on - 0.3, on, on + 0.1, on + 0.3, { neck = -0.1, tilt = 0.2 * k.dir })
	k:curve(warm, cross, "roll", function(now: number): number
		return 0.09 * sin((5 + 1.2 * (now - warm)) * (now - warm)) * hill(now, warm, warm + 0.3, cross - 0.1, cross)
	end)
	k:curve(play, cross, "lift", function(now: number): number
		return 0.02 * sin(15 * (now - play)) * hill(now, play, play + 0.3, cross - 0.1, cross)
	end)
	k:pose(play, play + 0.4, cross - 0.05, cross + 0.05, { shut = 0.5, neck = 0.14, ears = 0.5, jaw = -0.25 }) -- в упоении
	if kraken then
		k:pose(knot - 0.05, knot + 0.07, knot + 0.35 * f, knot + 0.6 * f, { neck = -0.3, head = -0.12, ears = 0.8, jaw = -0.5 }) -- смотрит вниз: это что
		for _, u in { 0.45, 0.62, 0.95 } do -- моргает
			k:pose(knot + u * f, knot + u * f + 0.05, knot + u * f + 0.06, knot + u * f + 0.13, { shut = 1 })
		end
		k:look(knot + 0.6 * f, "owner", 0.95)
		k:pose(knot + 0.6 * f, knot + 0.75 * f, pop - 0.35, pop - 0.2, { neck = 0.05, tilt = 0.35 * k.dir, ears = -0.5 })
		k:curve(knot, pop - 0.3, "roll", function(now: number): number -- висит и качается
			return 0.12 * sin(4.4 * (now - knot)) * hill(now, knot, knot + 0.1, pop - 0.5, pop - 0.3)
		end)
		k:curve(pop - 0.42, pop, "chestY", function(now: number): number -- дёргается
			return 0.22 * sin(34 * (now - pop)) * hill(now, pop - 0.42, pop - 0.3, pop - 0.05, pop)
		end)
		o.chord(all, pop + 0.05, pop + 0.25, 1)
		k:pose(pop, pop + 0.07, pop + 0.2, pop + 0.45, { neck = 0.25, jaw = -0.6, ears = 1, lift = 0.05, spread = 1 })
	else
		k:cue(knot + 0.05, "yip", 0.6)
		k:pose(knot, knot + 0.1, pop - 0.2, pop, { slide = 0.05, shut = 0.9, neck = -0.2, lift = -0.03, curl = 0.4 })
		k:curve(knot + 0.1, pop - 0.2, "roll", function(now: number): number
			return 0.05 * sin(38 * now) * hill(now, knot + 0.1, knot + 0.2, pop - 0.6, pop - 0.2)
		end)
		-- Одно щупальце выглянуло и тихонько: дзынь.
		o.hit(4, pop + 0.12, pop + 0.22, 0.5)
		table.insert(hits[4], pop + 0.12)
		k:pose(pop + 0.12, pop + 0.25, pop + 0.4, pop + 0.6, { neck = 0.16, ears = 0.7, tilt = 0.3 * k.dir })
	end
	k:look(done, "owner", 0.95)
	k:wait(done)
	k:pose(done + 0.05, done + 0.25, done + 0.35, done + 0.65, { neck = -0.3, pitch = -0.12, arms = 0.8, spread = 0.6, tail = 0.5 }) -- поклон
	local home = done + 0.35 + max(0.5, place.Magnitude / 10)
	k:glide(home, 0, 0, 0, 0)
	k:finish(home)
	return Bow.done(k)
end

return { piano = Bow.hurry(function(k: any): any
	local o = keyboard(k)
	local from = k.thing:PointToObjectSpace(Vector3.zero)
	-- Долго идти: на клавишу упал ком снега, и она дзынькнула сама.
	k.hint = { cue = "wood", power = 0.15, at = k:at(keyx(6), 1, -1.4), kind = "snow", count = 5, clump = true, once = true, move = function(u: number, node: string): (CFrame, Vector3?)
		return if node == "Key6" then A(-DROP * hill(u, 0, 0.1, 0.25, 0.4) + 0.25 * DROP * sin(38 * u) * hill(u, 0.35, 0.45, 0.5, 1), 0, 0) else CFrame.identity
	end, sing = function(at: number)
		table.insert(o.notes, { at, 6, 0.7 })
	end }
	if k.kind == "tent" then
		return octet(k, o)
	elseif k.air then
		return glissando(k, o)
	elseif k.big or k.s == "prism_mantis" or k.kind == "hand" and #k.legs > 2 then
		return maestro(k, o)
	elseif k.kind == "hop" or #k.legs == 2 or k.foot.half < 0.6 then
		return runner(k, o)
	elseif abs(from.X) < 5.6 then
		return pianist(k, o)
	elseif from.X > 0 then
		return stroll(k, o)
	end
	return hopover(k, o)
end) }
