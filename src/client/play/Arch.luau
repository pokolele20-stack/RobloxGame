--!strict
-- Арка-ладошки: две мохнатые руки над дорожкой. Прыгает под ними, шлёпают по макушке на лету; кто не прыгун, того гладят и чешут за ушами;
-- выросшему протягивают ладони, и он бьёт «дай пять»; пришёл сбоку, толкнул столб, и на голову съехал снег.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3 = CFrame.new, Vector3.new
local pi, min, max, sin, cos, abs, clamp, exp, sqrt, floor = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp, math.sqrt, math.floor
local ease, hill = Kit.ease, Kit.hill
local PIN = V3(3.183, 14.521, -0.016) -- шарнир узла руки (правая, у левой x с минусом)
local ELBOW = V3(5.45, 12.4, 0) -- рука гнётся тут: где кончается столб
local PALM = V3(0.45, 15.2, 0) -- середина ладони в покое
local HALF, POST = 4.5, 6.7 -- просвет от оси, столб снаружи

local function arch(k: any): any
	local own = k.thing
	local p = own:PointToObjectSpace(Vector3.zero)
	local flank = abs(p.X) - 6 > abs(p.Z) - 1.5
	local e = if flank then (if p.X > 0 then 1 else -1) else (if p.Z > 0 then 1 else -1)
	local out = own:VectorToWorldSpace(if flank then V3(e, 0, 0) else V3(0, 0, e))
	local side = own:VectorToWorldSpace(V3(1, 0, 0))
	local o: any = { c = k:at(0, 0, 0), e = e, flank = flank, out = out, side = side, yaw = Kit.face(-out), own = own, kicks = { {}, {} }, holds = { {}, {} } }
	k.floor = function(): number
		return 0
	end
	o.body = Acts.thing(k, "Body")
	local skin = Touch.skin(k)
	-- Верх зверя в столбике вокруг точки (оси вещи).
	function o.top(x: number, z: number, r: number): number
		skin.fresh()
		local y = 0
		for _, v in skin.list do
			local q = own:PointToObjectSpace(v)
			if q.Y > y and abs(q.X - x) < r and abs(q.Z - z) < r then
				y = q.Y
			end
		end
		return y
	end
	-- Рука i (1 правая, 2 левая) тянется ладонью к точке f(t) в осях вещи: с a, там к b, держит до c, дома к d.
	function o.reach(i: number, a: number, b: number, c: number, d: number, f: (number) -> Vector3)
		table.insert(o.holds[i], { a, b, c, d, f })
	end
	-- Руку отбросило: v куда и насколько.
	function o.kick(i: number, at: number, v: Vector3)
		table.insert(o.kicks[i], { at, v })
	end
	-- Хлопнули друг о дружку в at.
	function o.clap(at: number, power: number)
		for i, s in { 1, -1 } do
			o.reach(i, at - 0.3, at - 0.09, at - 0.08, at, function(): Vector3
				return V3(s * (1.4 + 2 * power), 15.6, 0)
			end)
			o.kick(i, at, V3(s * 0.5 * power, 0, 0))
		end
		Touch.sound(k, at, "voice", 1.2 - 0.2 * power, 0.5 + 0.4 * power)
		k:cue(at, "peck", 0.3 + 0.3 * power)
		Touch.burst(k, at, o.c + V3(0, 15.5, 0), "spark", math.round(4 + 6 * power), 1)
	end
	for i, s in { 1, -1 } do
		local flip = V3(s, 1, 1)
		local pin, elbow, palm = PIN * flip, ELBOW * flip, PALM * flip
		local v0 = palm - elbow
		k:toy("Hand" .. i, function(t: number): (CFrame, Vector3?)
			local turn, size = CFrame.identity, 1
			local push = Vector3.zero
			for _, q in o.kicks[i] do
				local u = t - q[1]
				if u > 0 then
					push += q[2] * (sin(14 * u) * exp(-3.6 * u))
				end
			end
			for _, q in o.holds[i] do
				local w = hill(t, q[1], q[2], q[3], q[4])
				if w > 0 then
					local v = q[5](t) - elbow
					local axis = v0:Cross(v)
					local r = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(v0.Unit:Dot(v.Unit), -1, 1))) else CFrame.identity
					turn = turn:Lerp(r, w)
					size += (clamp(v.Magnitude / v0.Magnitude, 0.6, 1.9) - size) * w
				end
			end
			if push.Magnitude > 1e-3 then
				local v = turn * v0
				local axis = v:Cross(v + push)
				if axis.Magnitude > 1e-3 then
					turn = CFrame.fromAxisAngle(axis.Unit, min(0.6, push.Magnitude / v.Magnitude)) * turn
				end
			end
			return CF(elbow + turn * ((pin - elbow) * size) - pin) * turn, if abs(size - 1) > 1e-4 then V3(size, size, size) else nil
		end)
	end
	return o
end
-- Снег с рук на голову.
local function shower(k: any, o: any, at: number, where: Vector3, count: number)
	for i = 0, 2 do
		Touch.burst(k, at + 0.08 * i, where + V3(1.2 * (i - 1), 0, 0), "snow", count, 1.2)
	end
	k:cue(at + 0.1, "toss", 0.5)
	Touch.sound(k, at + 0.25, "thud", 1, 0.6)
end

-- Под руками насквозь и обратно: на лету обе ладони хлопают по макушке.
local function through(k: any, o: any, t: number, times: number): number?
	local b, d, f = k.body, k.dir, k.foot
	local fly = k.air
	local brow = -(if k:has("brow") then k:tip("brow") else k:tip("nose")).Z
	local near = (o.c + o.out * (b.nose + 1.5)) * V3(1, 0, 1)
	local far = (o.c - o.out * (max(b.back, 0.6 * b.tail) + 1.5)) * V3(1, 0, 1)
	if b.w > HALF - 0.5 or near.Magnitude / b.speed > 1.25 or not Acts.open(k, near, far, o.yaw) or not Acts.open(k, far, far, o.yaw + pi) then
		return nil
	end
	local long = (far - near).Magnitude
	k:look(0, "thing", 0.9)
	k:pose(0.02, 0.25, 0.5, 0.8, { neck = 0.16, ears = 0.5, tail = 0.4 })
	local ready = Acts.walk(k, t, near.X, near.Z, 1.4, 0.7, o.yaw) -- проход посередине, а место зверя у столба: сразу туда
	local function pass(from: number, a: Vector3, z: Vector3, yaw: number, dir: Vector3, first: boolean, n: number): number
		k:look(from - 0.1, "", 0)
		local along = if first then (b.nose + 1.5 - brow) / long else ((a - o.c):Dot(-dir) - brow) / long -- где макушка под руками
		along = clamp(along, 0.12, 0.6)
		local want = clamp(10.4 - b.tall, 1.5, 6.5) -- чтобы макушка пришла под ладони
		local go, down, hit
		if fly then
			go, down = from, from + long / max(0.8 * b.run, 13) + 0.2
			k:wait(from)
			local m = a:Lerp(z, max(0.3, along))
			hit = go + (down - go) * max(0.3, along)
			k:glide(hit, m.X, want, m.Z, yaw)
			k:glide(down, z.X, 0.3 * k.h, z.Z, yaw)
			k:raw(function(now: number, own: { [string]: Vector3 })
				if now > hit and now < down then
					own.Body = V3(0, 0, 2 * pi * d * ease((now - hit) / (down - hit) / 0.94))
				end
			end)
			k:pose(go - 0.1, go + 0.12, down - 0.2, down, { fold = 0.5, spread = -0.2, ears = -0.8, tail = -0.2 })
		else
			local high = clamp(want / max(0.55, 1 - (1 - 2 * along) ^ 2), 1.8, 7)
			down = k:leap(from, z.X, z.Z, 0, high, yaw)
			go = down - sqrt(8 * high / Kit.G)
			hit = go + (down - go) * along
			k:pose(go, go + 0.14, down - 0.2, down - 0.05, { neck = 0.18, head = 0.1, ears = -0.8, tail = 0.45, arms = 1, fold = 0.9, spread = -0.3, F = if #k.legs >= 4 then { 0.25, -0.55, -0.6 } else nil, B = { 0.3, 0.55, 0.7 } })
			k:cue(down, "thud", clamp(0.02 * b.mass + 0.35, 0.35, 0.9))
			k:snow(down, z + V3(0, 0.1, 0), 1.6, 0.5)
		end
		local sweep = o.own:VectorToObjectSpace(dir).Z
		for i, s in { 1, -1 } do
			local late = hit + (if i == 1 then 0 else 0.05)
			local held
			o.reach(i, late - 0.34, late, late + 0.1, late + 0.55, function(now: number): Vector3
				local z1 = sweep * clamp((now - late) * 16, -1.5, 2)
				local y = o.top(s * 1.1, z1, 1.5)
				if y > 5 then
					held = y
				end
				return V3(s * (1.1 + 0.6 * clamp((late - now) / 0.2, 0, 1)), max(held or 10, 6) + 0.15 + 5 * clamp((late - now) / 0.25, 0, 1) ^ 2, z1)
			end)
			o.kick(i, late + 0.1, V3(0, 1.5, sweep * 2))
		end
		k:cue(hit, "peck", 0.8)
		Touch.sound(k, hit, "voice", 1.1 + 0.12 * n, 0.9)
		Touch.burst(k, hit, function(): Vector3
			return o.c + V3(0, 10.5, 0)
		end, "spark", 10, 1.2)
		shower(k, o, hit + 0.25, o.c + V3(0, 12, 0), 3)
		k:pose(hit - 0.02, hit + 0.05, hit + 0.12, hit + 0.35, { ears = 0.9, jaw = -0.4, neck = -0.1 })
		return down
	end
	k:pose(ready - 0.05, ready + 0.12, ready + 0.28, ready + 0.42, { lift = -0.08, neck = 0.12, ears = -0.4, tail = 0.6, slide = 0.04 })
	k:curve(ready, ready + 0.36, "shift", function(now: number): number
		return 0.03 * sin(26 * (now - ready)) * hill(now, ready, ready + 0.08, ready + 0.26, ready + 0.36)
	end)
	local now = ready + 0.36
	for i = 1, times do
		local there = i % 2 == 1
		now = pass(now, if there then near else far, if there then far else near, if there then o.yaw else o.yaw + pi * d, if there then -o.out else o.out, there, i)
		if i < times then
			local yaw = if there then o.yaw + pi * d else o.yaw
			local at = if there then far else near
			k:pose(now - 0.02, now + 0.1, now + 0.2, now + 0.42, { lift = -0.06, neck = 0.16, ears = 0.8, jaw = -0.35 })
			if fly then
				k:glide(now + 0.45, at.X, 0.3 * k.h, at.Z, yaw)
				k:glide(now + 0.62, at.X, 0.25 * k.h, at.Z, yaw)
				now += 0.66
			else
				local back = k:leap(now + 0.12, at.X, at.Z, 0, 1 + 0.03 * k.h, yaw)
				k:cue(back, "thud", 0.35)
				now = back + 0.06
			end
		end
	end
	return now
end

-- Хлопают сами себе, пока зверь идёт домой: понравилось.
local function applause(o: any, from: number, to: number)
	local n = max(1, floor((to - from) / 0.4))
	for i = 1, n do
		o.clap(from + 0.4 * i, 0.4 + 0.6 * (i % 2))
	end
end

-- Гладят по голове по очереди, потом чешут за ушами с двух сторон. Зверь тает: глаза закрыл, голову подставил, лапа стучит.
local function pat(k: any): any?
	local o = arch(k)
	local h, d = k.h, k.dir
	local tool = if k:has("brow") then "brow" else "nose"
	local tip = k:tip(tool)
	local horn = if k.s == "frost_narwhal" then (if k.big then 6 else 3.2) else 0 -- гладят лоб, а не кончик рога
	local p = o.c + o.out * (1.2 - tip.Z - horn)
	if not Acts.near(k, p.X, p.Z, 3) or not Acts.open(k, p, p, o.yaw) or p.Magnitude / k.body.speed > 1.5 then
		return nil
	end
	k:look(0, "thing", 0.9)
	k:pose(0.05, 0.3, 0.5, 0.8, { neck = 0.14, ears = 0.5, tail = 0.4 })
	local ready = Acts.walk(k, 0.1, p.X, p.Z, 1.6, 0.6, o.yaw)
	k:look(ready - 0.2, "", 0)
	local on = Acts.on(k, tool)
	local function head(now: number): Vector3
		local q = o.own:PointToObjectSpace(on(now))
		return if horn > 0 then V3(q.X, o.top(q.X, q.Z + o.e * horn, 1.2) - 0.2, q.Z + o.e * horn) else q
	end
	local first = max(0.75, ready + 0.1)
	local beat, n = 0.4, 4
	for i = 1, n do
		local at = first + beat * (i - 1)
		local i1 = if (i % 2 == 1) == (d > 0) then 1 else 2
		local s = if i1 == 1 then 1 else -1
		o.reach(i1, at - (if i == 1 then 0.45 else 0.3), at, at + 0.1, at + 0.42, function(now: number): Vector3
			local q = head(now)
			local y = o.top(q.X + s * 0.6, q.Z, 1.1)
			return V3(q.X + s * 0.5, max(y, q.Y - 0.5) + 0.12 + 2.6 * clamp((at - now) / 0.26, 0, 1) ^ 2, q.Z)
		end)
		Touch.sound(k, at, "voice", 0.9 + 0.08 * i, 0.6)
		k:cue(at, "tok", 0.5)
		k:pose(at - 0.02, at + 0.07, at + 0.1, at + 0.32, { neck = -0.16, lift = -0.025, ears = -0.5, shut = 0.6, tilt = 0.12 * s })
		Touch.burst(k, at, on, "snow", 2, 0.8)
	end
	-- За ушами.
	local a = first + beat * n + 0.05
	local z = max(a + 1.1, k.full - 1.35)
	local half = 0
	for i, s in { 1, -1 } do
		o.reach(i, a - 0.4, a, z, z + 0.35, function(now: number): Vector3
			local q = head(now)
			if half == 0 then
				half = clamp(0.1 * h, 0.7, 2.4)
			end
			local rub = 24 * now + (if i == 1 then 0 else 2)
			return V3(q.X + s * (half + 0.12 * sin(rub)), q.Y - 0.05 * h + 0.35 * cos(rub), q.Z + 0.1 * h + 0.3 * sin(rub))
		end)
	end
	Touch.sound(k, a, "voice", 0.7, 0.6)
	k:pose(a, a + 0.3, z - 0.1, z + 0.2, { shut = 1, jaw = -0.4, ears = -0.9, neck = -0.1, lift = -0.05, tail = 0.9, tilt = 0.18 * d })
	k:curve(a, z + 0.2, "roll", function(now: number): number
		return 0.05 * sin(5.2 * (now - a)) * hill(now, a, a + 0.3, z - 0.1, z + 0.2)
	end)
	k:curve(a, z + 0.2, "neck", function(now: number): number
		return 0.05 * sin(24 * now) * hill(now, a, a + 0.3, z - 0.1, z + 0.2)
	end)
	local leg = k.legs[#k.legs]
	if leg and not k.air and #k.legs >= 4 then -- задняя лапа чешет воздух
		local pts, q = {}, a + 0.35
		while q < z - 0.25 do
			local up = #pts % 2 == 0
			table.insert(pts, { q, function(now: number): Vector3
				return k:home(leg, now) + V3(0, if up then 0.16 * k.len else 0, 0)
			end, 0 })
			q += 0.11
		end
		if #pts > 2 then
			k:paw(leg, a + 0.2, z - 0.1, pts)
			for i = 0, floor((z - a - 0.7) / 0.44) do
				k:cue(a + 0.5 + 0.44 * i, "tok", 0.3)
			end
		end
	end
	applause(o, z + 0.4, k.full + 0.1)
	k:pose(z + 0.1, z + 0.25, z + 0.4, z + 0.7, { neck = 0.2, ears = 0.8, jaw = -0.4, tail = 0.7 })
	k:finish(z + 0.4)
	return Bow.done(k)
end

-- Выросшему ладони выдвигают вперёд: «дай пять» по очереди правой и левой, на последнем руки отбросило, трясут пальцами.
local function ten(k: any): any?
	local o = arch(k)
	local h, d = k.h, k.dir
	local y = clamp(0.6 * h, 7.5, 13.5)
	local by = o.c + o.out * (0.8 * k.body.nose + 3)
	if not Acts.near(k, by.X, by.Z, 3.4) or by.Magnitude / k.body.speed > 1.4 then
		return nil
	end
	local how: string? = if #k.legs > 0 and not k.air and not k:has("trunk") and k.kind ~= "heavy" then "paw" else nil
	k:look(0, "thing", 0.9)
	local on = 0.05
	local back = by.Magnitude / (k.body.speed * 0.6) * 1.25 -- дорога домой
	local n, step = if k.fan then 7 else 3, 1.3
	for i = 1, n do
		if i > 1 and on + step + max(0.8, back) > k.full + (if i == 2 then 0.8 else 0) then
			break
		end
		local s = (if i % 2 == 1 then d else -d) -- какой рукой бьёт: своя правая в осях сцены
		k.dir = s
		-- Ладонь подставляют под ту лапу, которой он бьёт: сам стоит посередине и не ходит туда-сюда.
		local wide = if how == "paw" then abs(k:front(s).a.X) * 0.8 else 0.7
		local reach = clamp(wide, 0.6, 3.6)
		k.beside = if how == "paw" and wide > reach then (reach - wide) / h else nil -- широкий йети бьёт чуть внутрь
		local x = o.own:VectorToObjectSpace(CFrame.Angles(0, o.yaw, 0) * V3(s * reach, 0, 0)).X
		local i1 = if x > 0 then 1 else 2
		local palm = V3(x, y, o.e * 3)
		local power = min(1, 0.3 + 0.25 * i)
		local at = (Acts.strike(k, on, k.thing * palm, o.yaw, 13, power, how))
		o.reach(i1, at - 0.6, at - 0.25, at + 0.05, at + 0.6, function(now: number): Vector3
			return palm - V3(0, 0, o.e * 0.9 * clamp((at - now) / 0.12, 0, 1))
		end)
		o.kick(i1, at + 0.02, V3(0, 1, -o.e * (1.2 + 2.2 * power)))
		k:cue(at, "peck", 0.5 + 0.4 * power)
		Touch.sound(k, at, "voice", 1.25 - 0.3 * power, 0.5 + 0.5 * power)
		Touch.burst(k, at, k.thing * palm, "spark", math.round(4 + 8 * power), 1.2)
		shower(k, o, at + 0.15, o.c + V3(0, 13, 0) + o.out, 1 + i)
		o.body.lean(at, -o.out, 0.012 * i, 9, 3)
		step = if i == 1 then 1.05 else at + 0.22 - on
		on = at + 0.22
	end
	k.dir, k.beside = d, nil
	-- Обе руки трясут ладонями: ух, силён! Потом хлопают.
	for i, s in { 1, -1 } do
		o.reach(i, on, on + 0.25, on + 0.75, on + 1.05, function(now: number): Vector3
			return V3(s * (2.6 + 0.6 * sin(30 * now)), 14.6 + 0.4 * cos(30 * now), o.e * 1.2)
		end)
	end
	k:pose(on, on + 0.2, on + 0.5, on + 0.8, { neck = 0.24, chest = 0.12, ears = 0.6, tail = 0.7, jaw = -0.5, spread = 0.8, tilt = 0.12 * d })
	applause(o, on + 1.15, k.full + 0.1)
	k:finish(max(on + 0.45, k.full - 0.35 - max(0.8, back)))
	return Bow.done(k)
end

-- Сбоку: толкает столб, руки наверху хлопают всё громче, на третий раз с них съезжает снег прямо на голову.
local function knock(k: any): any?
	local o = arch(k)
	local h = k.h
	local by = o.c + o.out * (POST + 0.9 * k.body.nose)
	local loud = false
	if not Acts.near(k, by.X, by.Z, 3) then
		if not k.big then
			return nil
		end
		loud = true
	end
	local reach = POST - 0.15
	local goal = if o.flank then o.c + o.out * reach + V3(0, clamp(0.55 * h, 2.2, 9), 0) else o.c + o.side * ((if o.side.X * k.dir > 0 then 1 else -1) * 5.7) + o.out * 1.05 + V3(0, clamp(0.55 * h, 2.2, 9), 0)
	local foot = k.big and #k.legs > 0 and not k.air and not k:has("trunk")
	local on = Acts.trio(k, goal, o.yaw, 13, if foot then "paw" else nil, loud, function(i: number, at: number, power: number)
		k:cue(at, "peck", 0.3 + 0.4 * power)
		Touch.sound(k, at, "thud", 1.2 - 0.3 * power, 0.4 + 0.4 * power)
		o.body.lean(at, -o.out, 0.02 + 0.035 * power, 10, 3)
		o.clap(at + 0.3, 0.3 * i)
		Touch.burst(k, at, goal, "snow", math.round(2 + 5 * power), 1)
	end, foot)
	local s = k:last()
	local crown = V3(s[2], k:tip("nose").Y + 0.25 * h, s[3]) - o.out * (0.7 * k.body.nose)
	k:look(on + 0.15, "", 0)
	k:pose(on + 0.12, on + 0.3, on + 0.6, on + 0.75, { neck = 0.3, head = 0.2, ears = 0.6, tilt = 0.15 * k.dir }) -- что там наверху?
	local fall = on + 0.72
	for i = 0, 3 do
		Touch.burst(k, fall - 0.35 + 0.06 * i, crown + V3(0, 5 - 1.4 * i, 0), "snow", 6, 1.4)
	end
	k:cue(fall, "toss", 0.6)
	Touch.sound(k, fall, "thud", 0.8, 1)
	k:snow(fall + 0.05, V3(crown.X, 0.1, crown.Z), 2, 0.8)
	k:pose(fall - 0.02, fall + 0.08, fall + 0.3, fall + 0.5, { neck = -0.35, lift = -0.08, ears = -1, shut = 1, tail = -0.4 }) -- плюх
	local shake = fall + 0.42
	local calm = max(shake + 0.7, k.full - 0.95)
	k:curve(shake, calm, "roll", function(now: number): number
		return 0.13 * sin(27 * (now - shake)) * hill(now, shake, shake + 0.12, calm - 0.35, calm)
	end)
	k:curve(shake, calm, "chestY", function(now: number): number
		return 0.12 * sin(27 * (now - shake) + 1) * hill(now, shake, shake + 0.12, calm - 0.35, calm)
	end)
	k:pose(shake, shake + 0.1, calm - 0.2, calm, { ears = 0.9, shut = 0.8, spread = 0.8, arms = 0.5, tail = 0.8 })
	for i = 0, 2 do
		Touch.burst(k, shake + 0.12 * i, crown, "snow", 5, 1)
	end
	applause(o, shake + 0.1, min(calm + 0.5, k.full))
	k:finish(calm - 0.1)
	return Bow.done(k)
end

-- Далеко или долго идти: ладошки сами отбивают такт, а зверь пляшет, где стоит.
local function party(k: any): any
	local o = arch(k)
	k:look(0, "thing", 0.9)
	local a, beat = 0.35, 0.46
	local z = a + beat * 2 * floor((k.full - 0.9 - a) / (2 * beat))
	local q, i = a, 1
	while q < z + 0.05 do
		o.clap(q, if i % 4 == 1 then 1 else 0.45)
		q += beat
		i += 1
	end
	k:pose(0.05, 0.2, 0.35, 0.5, { neck = 0.18, ears = 0.7, tail = 0.4 })
	local stop = Acts.dance(k, a + beat, z, beat)
	k:finish(max(stop, z) - 0.1)
	return Bow.done(k)
end

return {
	arch = Bow.hurry(function(k: any): any
		local o = arch(k)
		if o.flank then
			return knock(k) or party(k)
		end
		local kind = k.kind
		local crown = k.body.tall
		if not k.big and kind ~= "heavy" and kind ~= "tent" and k.s ~= "yeti_king" then
			local stop = through(k, o, 0.1, 2)
			if stop then
				applause(o, stop + 0.1, k.full + 0.1)
				k:finish(stop)
				return Bow.done(k)
			end
		end
		if crown < 12.6 then
			local scene = pat(k)
			if scene then
				return scene
			end
		end
		return ten(k) or knock(k) or party(k)
	end),
}
