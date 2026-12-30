--!nonstrict
-- Обруч-тянучка: резиновый, живой. Кто пролезает, летит насквозь: обруч раздаётся под ним на лету и схлопывается волной. Парящие ввинчиваются бочкой.
-- Кто не влез, сунул голову, тянет обруч на себя жвачкой, и тот щёлкает обратно. Сбоку его крутят монеткой.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local Points = require(script.Parent.Points)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp, sqrt, floor = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp, math.sqrt, math.floor
local ease, hill = Kit.ease, Kit.hill
local PIN = V3(0, 0.49, 0.08) -- шарнир обруча на пружинах
local HIGH, HOLE, HOOK = 3.54, 2.25, 5.2 -- от шарнира до середины, просвет, до верхнего края просвета
local FAR = 3.85 -- обод снаружи

local function ring(k: any): any
	local own = k.thing
	local p = own:PointToObjectSpace(Vector3.zero)
	local flank = abs(p.X) > abs(p.Z)
	local e = if flank then (if p.X > 0 then 1 else -1) else (if p.Z > 0 then 1 else -1)
	local out = own:VectorToWorldSpace(if flank then V3(e, 0, 0) else V3(0, 0, e))
	local o: any = { c = k:at(0, 0, 0), e = e, flank = flank, out = out, yaw = Kit.face(-out), at = p, leans = {}, waves = {}, spins = {}, swings = {}, passes = {}, pull = nil }
	k.floor = k.flat
	o.body = Acts.thing(k, "Body")
	-- Качнулся в сторону dir (оси сцены) на amp радиан.
	function o.lean(at: number, dir: Vector3, amp: number, w: number?, damp: number?)
		table.insert(o.leans, { at, own:VectorToObjectSpace(dir), amp, w or 13, damp or 3 })
	end
	-- Волна по резине.
	function o.wave(at: number, amp: number)
		table.insert(o.waves, { at, amp })
	end
	-- Крутанули: качнулся вокруг стойки и вернулся, как дверь на пружине.
	function o.push(at: number, amp: number)
		table.insert(o.swings, { at, amp })
	end
	-- Волчок с at по to: разгоняется, привстаёт на цыпочки, под конец шатается всё шире и падает на лапы.
	function o.spin(at: number, to: number)
		table.insert(o.spins, { at, to, math.round((to - at) * 2.6) })
	end
	local function turn(t: number): number
		local a = 0
		for _, q in o.spins do
			if t > q[1] then
				local u = min(1, (t - q[1]) / (q[2] - q[1]))
				a += 2 * pi * q[3] * (1 - (1 - u) ^ 1.8) * ease(0.35 + 3 * u)
			end
		end
		for _, q in o.swings do
			if t > q[1] then
				a += q[2] * sin(8.5 * (t - q[1])) * exp(-2.6 * (t - q[1]))
			end
		end
		return a
	end
	-- Куда клонится волчок и насколько он привстал.
	function o.wobble(t: number): (Vector3, number)
		local lean, up = Vector3.zero, 0
		for _, q in o.spins do
			if t > q[1] then
				local u = (t - q[1]) / (q[2] - q[1])
				local a = if u < 1 then 0.05 + 0.24 * u ^ 2.5 else 0.29 * exp(-6 * (t - q[2])) * cos(17 * (t - q[2]))
				local w = if u < 1 then 7.5 * (t - q[1]) else 7.5 * (q[2] - q[1])
				lean += V3(cos(w), 0, sin(w)) * a * ease((t - q[1]) / 0.3)
				up += 0.45 * hill(u, 0, 0.18, 0.8, 1)
			end
		end
		return lean, up
	end
	-- Раздаётся ровно настолько, чтобы тело прошло: растёт сразу, опадает мягко.
	local skin = Touch.skin(k)
	local wide, tall, last = 1, 1, -99
	local function cover(t: number)
		local fade = exp(-11 * clamp(t - last, 0, 0.05))
		last = t
		wide, tall = 1 + (wide - 1) * fade, 1 + (tall - 1) * fade
		local on = false
		for _, q in o.passes do
			on = on or t > q[1] and t < q[2]
			-- Раздаётся под самым носом и отскакивает пружиной, как только прошёл хвост.
			local u = t - q[2]
			local v = 1 + (q[3] - 1) * (if u < 0 then ease((t - q[1]) / 0.12) else cos(19 * u) * exp(-7 * u))
			if t > q[1] and u < 1 then
				if u < 0 then
					wide, tall = max(wide, v), max(tall, v)
				else
					wide, tall = v, v
				end
			end
		end
		if not on then
			return
		end
		skin.fresh()
		local list = {}
		for _, v in skin.list do
			local q = own:PointToObjectSpace(v) - PIN
			if o.side then -- стоит ребром к своей стойке
				q = V3(-q.Z, q.Y, q.X)
			end
			if abs(q.Z) < 1.5 and abs(q.X) < 9 and q.Y > 0.4 then
				table.insert(list, q)
			end
		end
		for _ = 1, 30 do
			local bad = false
			for _, q in list do
				local y = (q.Y - HIGH * tall) / ((if q.Y > HIGH * tall and abs(q.X) < 1.1 then 1.75 else HOLE) * tall)
				local x = q.X / (HOLE * wide)
				if x * x + y * y > 1 then
					bad = true
					if abs(x) > 0.7 * abs(y) then
						wide += 0.05
					end
					if abs(y) > 0.7 * abs(x) and y > 0 then
						tall += 0.05
					end
				end
			end
			if not bad or wide > 4 or tall > 4 then
				break
			end
		end
		wide = max(wide, 0.6 * tall)
		tall = max(tall, 0.6 * wide)
	end
	k:toy("Ring", function(t: number): (CFrame, Vector3?)
		cover(t)
		local tilt, lean = Vector3.zero, CFrame.identity
		for _, q in o.leans do
			if t > q[1] then
				tilt += (q[2] :: Vector3) * (q[3] * sin(q[4] * (t - q[1])) * exp(-q[5] * (t - q[1])))
			end
		end
		if tilt.Magnitude > 1e-4 then
			lean = CFrame.fromAxisAngle(V3(tilt.Z, 0, -tilt.X).Unit, tilt.Magnitude)
		end
		local s = 0
		for _, q in o.waves do
			if t > q[1] then
				s += q[2] * sin(21 * (t - q[1])) * exp(-4.5 * (t - q[1]))
			end
		end
		local size = V3(wide * (1 + s), tall * (1 - s), 1 + 0.25 * (max(wide, tall) - 1))
		if o.pull then
			local cf, big, w = o.pull(t)
			if w > 0 then
				return CFrame.identity:Lerp(cf, w) * lean, size:Lerp(big, w)
			end
		end
		local top, up = o.wobble(t)
		if top.Magnitude > 1e-4 then
			lean = CF(0, up, 0) * CFrame.fromAxisAngle(V3(top.Z, 0, -top.X).Unit, top.Magnitude) * lean
		end
		return lean * A(0, turn(t), 0), size
	end)
	return o
end

-- Во сколько раз раздастся обруч под этим телом.
local function need(k: any): number
	return max(0.86 * k.body.tall / 4.4, 2 * k.body.w / 4.6, 1)
end

-- Насквозь и обратно. Парящий ввинчивается бочкой.
local function through(k: any, o: any, t: number, again: boolean): number?
	local b, h, d = k.body, k.h, k.dir
	local s = need(k)
	local nose, back = b.nose, b.back
	local fly = k.air
	local gap = if fly then 1.4 else max(1.3, 0.2 * (nose + back))
	local near = (o.c + o.out * (nose + gap)) * V3(1, 0, 1)
	local far = (o.c - o.out * (max(back, 0.8 * b.tail) + gap + 0.3)) * V3(1, 0, 1)
	if near.Magnitude / b.speed > 0.75 or not Acts.open(k, near, far, o.yaw) or not Acts.open(k, far, far, o.yaw + pi) then
		return nil
	end
	local home = PIN.Y + HIGH * s
	local mid = if fly then (if k:has("belly") and k:has("back") then (k:now("belly").Y + k:now("back").Y) / 2 else 0.5 * h) else 0
	local high = if fly then max(home - mid, 0.4 * h + 0.5 * b.w) else (PIN.Y + (HIGH - HOLE) * s + 0.35) / 0.72
	local ready = Acts.walk(k, t, near.X, near.Z, 1.2, 0.8, o.yaw)
	local function pass(from: number, a: Vector3, z: Vector3, yaw: number, dir: Vector3): number
		local long = (z - a).Magnitude
		local go, down
		k:look(from - 0.1, "", 0)
		if fly then
			go = from
			down = from + long / max(b.run, 15) + 0.1
			local s0 = k:last()
			k:wait(from)
			k:glide(from + 0.3 * (down - from), a:Lerp(z, 0.3).X, high, a:Lerp(z, 0.3).Z, yaw)
			k:glide(down, z.X, high * 0.7, z.Z, yaw)
			_ = s0
			k:raw(function(now: number, out: { [string]: Vector3 })
				if now > go and now < down then
					out.Body = V3(0, 0, Acts.lap(d * ease(((now - go) / (down - go) - 0.12) / 0.8)))
				end
			end)
			if k.s == "frost_narwhal" then -- бивень вдоль тела: вверх брюхом он чертил бы по снегу
				k:pose(go - 0.1, go + 0.12, down - 0.12, down + 0.1, { head = -0.4 })
			end
			k:pose(go - 0.1, go + 0.12, down - 0.2, down, { fold = 1, spread = -0.6, arms = -0.3, ears = -0.8, beat = -0.3, tail = -0.2 })
		else
			down = k:leap(from, z.X, z.Z, 0, high, yaw)
			go = down - sqrt(8 * high / Kit.G)
			k:pose(go, go + 0.14, down - 0.2, down - 0.05, { neck = 0.08, ears = -1.1, tail = 0.45, arms = -0.5, fold = 0.9, spread = -0.4, F = if #k.legs >= 4 then { 0.25, -0.55, -0.6 } else nil, B = { 0.3, 0.55, 0.7 } })
			k:cue(down, "thud", clamp(0.02 * b.mass + 0.35, 0.35, 0.9))
			k:snow(down, z + V3(0, 0.1, 0), 1.6, 0.5)
		end
		local enter, leave = go + (down - go) * gap / long, go + (down - go) * min(0.97, (long - 0.3) / long)
		table.insert(o.passes, { enter, leave, s })
		Touch.sound(k, enter, "voice", 1.25, 0.5)
		k:cue(enter + 0.05, "gust", 0.4)
		Touch.sound(k, leave, "voice", 0.85, 0.7)
		o.lean(leave - 0.05, dir, 0.28, 14, 3)
		o.wave(leave - 0.02, 0.2)
		o.body.press(leave, leave + 0.05, 0.16, 0.04)
		Touch.burst(k, leave, o.c + V3(0, 4, 0) + dir, "spark", 9, 1)
		return down
	end
	-- Примерился: присел, вильнул задом.
	k:pose(ready - 0.05, ready + 0.12, ready + 0.28, ready + 0.42, { lift = -0.08, neck = -0.1, ears = -0.4, tail = 0.6, slide = 0.04 })
	k:curve(ready, ready + 0.36, "shift", function(now: number): number
		return 0.03 * sin(26 * (now - ready)) * hill(now, ready, ready + 0.08, ready + 0.26, ready + 0.36)
	end)
	local first = pass(ready + 0.36, near, far, o.yaw, -o.out)
	k:pose(first - 0.02, first + 0.1, first + 0.2, first + 0.42, { lift = -0.06, neck = 0.16, ears = 0.8, jaw = -0.35 })
	-- Развернулся прыжком: ещё!
	local back2
	if fly then
		k:glide(first + 0.45, far.X, 0.6, far.Z, o.yaw + pi * d)
		k:glide(first + 0.62, far.X, high * 0.3, far.Z, o.yaw + pi * d)
		back2 = first + 0.62
	else
		back2 = k:leap(first + 0.12, far.X, far.Z, 0, 1 + 0.03 * h, o.yaw + pi * d)
		k:cue(back2, "thud", 0.35)
	end
	if again and k.long - back2 > 2.6 then -- просунул нос: а обруч-то качается
		k:look(back2, "thing", 0.95)
		k:pose(back2, back2 + 0.15, back2 + 0.35, back2 + 0.5, { tilt = 0.32 * d, ears = 0.7, tail = 0.5 })
		back2 += 0.45
	end
	local second = pass(back2 + 0.06, far, near, o.yaw + pi * d, o.out)
	k:pose(second - 0.02, second + 0.1, second + 0.2, second + 0.45, { lift = -0.06, neck = 0.2, ears = 0.9, jaw = -0.4, tail = 0.7 })
	k:look(second + 0.1, "thing", 0.95)
	return second + 0.15
end

-- Голова застряла: попятился, обруч тянется за ней жвачкой, соскочил, щёлк по воздуху. Зверь сел.
local function gum(k: any): any?
	local o = ring(k)
	local h, d = k.h, k.dir
	local high = PIN.Y + HIGH
	local tool = if k:has("nose") then "nose" else "brow"
	local goal = V3(o.c.X, clamp(high, 2.5, 5), o.c.Z) - o.out * (0.4 + 0.02 * h)
	local x, z = Acts.stand(k, tool, goal, o.yaw, 0.95, 0.9)
	if not Acts.near(k, x, z, 3) or not Acts.open(k, V3(x, 0, z), V3(x, 0, z), o.yaw) then
		return nil
	end
	local t = k:notice(true)
	local ready = Acts.walk(k, t, x, z, 1, 0.9, o.yaw)
	local on = ready + 0.4
	k:look(ready - 0.1, "", 0)
	k:touch(tool, ready - 0.3, on, on + 0.18, on + 0.6, goal, 0.95)
	table.insert(o.passes, { on - 0.1, on + 0.1, max(1, 0.115 * h) })
	Touch.sound(k, on, "peck", 1.1, 0.6)
	o.wave(on, 0.06)
	-- Обруч сел на морду: за что тянет, в костях головы.
	local own = (Points :: any)[k.s][tool]
	local bone = { own[1], CF(V3(own[2], own[3], own[4]) * k.rig.scale + V3(0, 0, (if k.big then 0.1 else 0.16) * h)) } :: { any }
	local pullT = on + 0.2
	local shot = clamp(k.long - 1.9, pullT + 1.2, pullT + 2.4)
	local s = k:last()
	local far = Acts.room(k, s[2], s[3], o.yaw, 1.6 + 0.16 * h)
	local step = (shot - pullT) / 3
	k:wait(pullT)
	for i = 1, 3 do -- пятится в три рывка
		local q = o.out * (far * ({ 0.45, 0.8, 1 })[i])
		if k.air then
			k:glide(pullT + step * (i - 0.35), s[2] + q.X, s.y, s[3] + q.Z, o.yaw)
		else
			k:go(pullT + step * (i - 1), s[2] + q.X, s[3] + q.Z, o.yaw, 1.2)
		end
		local p = pullT + step * (i - 0.5)
		Touch.sound(k, p, "voice", 0.55 + 0.12 * i, 0.5)
		k:pose(p - 0.2, p, p + 0.08, p + 0.3, { slide = 0.05, lift = -0.05, pitch = 0.06, ears = -0.6, tail = 0.5 })
	end
	k:pose(pullT, pullT + 0.35, shot - 0.05, shot + 0.05, { neck = 0.22, shut = 0.6, jaw = -0.15, ears = -0.7 })
	k:curve(pullT + 0.3, shot, "roll", function(now: number): number -- дрожит от натуги
		return 0.03 * sin(31 * now) * ease((now - pullT - 0.3) / 0.8) * (if now < shot then 1 else 0)
	end)
	local held, len = CFrame.identity, 1
	o.pull = function(now: number): (CFrame, Vector3, number)
		if now < pullT then
			return CFrame.identity, Vector3.one, 0
		end
		local u = now - shot
		if u < 0 then
			local v = (Touch.bone(k, bone[1]) * bone[2]).Position - PIN
			len = clamp(v.Magnitude / HOOK, 0.6, 4)
			local up = v.Unit
			local axis = V3(0, 1, 0):Cross(up)
			held = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(up.Y, -1, 1))) else CFrame.identity
			return held, V3(max(0.6, 1 / sqrt(max(1, len)), min(1.6, 0.05 * h)), len, 1), ease((now - pullT) / 0.25)
		end
		if u > 2.2 then
			return CFrame.identity, Vector3.one, 0
		end
		local w = cos(19 * u) * exp(-3.4 * u) -- щёлк: проскочил на ту сторону и дрожит
		local turn, ang = held:ToAxisAngle()
		local size = 1 + (len - 1) * w * 0.55
		return CFrame.fromAxisAngle(turn, ang * w), V3(1 / sqrt(max(0.4, size)), max(0.6, size), 1), 1
	end
	k:cue(shot, "toss", 0.8)
	Touch.sound(k, shot, "voice", 1.5, 1)
	Touch.burst(k, shot + 0.05, o.c + V3(0, 4.5, 0), "spark", 14, 1.4)
	o.body.press(shot, shot + 0.05, 0.3, 0.05)
	-- Отлетел и сел.
	local at = k:last()
	local stop
	if k.air or k.kind == "tent" or k.two then
		stop = Acts.startle(k, shot + 0.02, 1.2)
		k:pose(shot, shot + 0.1, stop + 0.2, stop + 0.5, { ears = 0.9, flash = 0.6, neck = 0.2, spread = 0.8 })
	else
		local room = Acts.room(k, at[2], at[3], o.yaw, 1.2 + 0.1 * h)
		stop = k:skid(shot, 0.42, at[2] + o.out.X * room, at[3] + o.out.Z * room, o.yaw)
		k:cue(shot + 0.05, "skid", 0.6)
		k:cue(shot + 0.3, "thud", 0.8)
		Lie.rump(k, shot, shot + 0.3, stop + 0.55, stop + 0.95, 0.3)
		stop += 0.45
	end
	k:look(stop - 0.2, "thing", 0.95)
	k:curve(stop - 0.2, stop + 0.5, "look", function(now: number): number -- глаза ещё ходят за обручем
		return 0.16 * sin(12 * (now - shot)) * hill(now, stop - 0.2, stop - 0.05, stop + 0.3, stop + 0.5)
	end)
	k:finish(stop + 0.3)
	return Bow.done(k)
end

-- Волчок. Тронул с ходу, поддал сильнее, на третий раз обруч раскручивается, шатается и падает на лапы, а голова ходит за ним.
local function rim(k: any, o: any): Vector3
	local side = k.thing:VectorToWorldSpace(V3(1, 0, 0))
	local y = clamp(0.85 * k:tip("nose").Y, 2.4, 5)
	local edge = if o.flank then o.c + o.out * sqrt(3.7 ^ 2 - (y - 4.03) ^ 2) else o.c + side * ((if side.X * k.dir > 0 then 1 else -1) * 3.2) + o.out * 0.3
	return V3(edge.X, y, edge.Z) - o.out * (0.45 + 0.015 * k.h)
end
-- Голова ходит за волчком, потом зверь мотает ею, стряхивая круги в глазах.
local function dizzy(k: any, o: any, a: number, b: number, calm: number)
	local h, d = k.h, k.dir
	k:look(a - 0.1, "", 0)
	k:curve(a, b + 0.3, "look", function(now: number): number
		return 0.36 * sin(7.5 * (now - a)) * hill(now, a, a + 0.25, b, b + 0.3)
	end)
	k:curve(a, b + 0.3, "tilt", function(now: number): number
		return 0.2 * cos(7.5 * (now - a)) * hill(now, a, a + 0.4, b, b + 0.3)
	end)
	k:pose(a, a + 0.25, b - 0.1, b + 0.1, { ears = 0.6, neck = 0.06, tail = 0.4 })
	if k:has("trunk") then -- хобот рисует круги вслед
		local p = k:now("trunk") + V3(0, 0.1 * h, -0.04 * h)
		k:touch("trunk", a, a + 0.35, b - 0.1, b + 0.4, function(now: number): Vector3
			return p + V3(cos(7.5 * (now - a)), sin(7.5 * (now - a)), 0) * 0.13 * h
		end, 0.9)
	end
	k:pose(b, b + 0.06, b + 0.12, b + 0.4, { ears = 0.9, neck = 0.16, jaw = -0.35, flash = 0.4 }) -- бух на лапы
	k:curve(b + 0.35, calm, "chestY", function(now: number): number
		return 0.13 * d * sin(24 * (now - b)) * hill(now, b + 0.35, b + 0.5, calm - 0.2, calm)
	end)
end
local function whirl(k: any, o: any, to: number): number
	local goal = rim(k, o)
	local loud = o.quake or k.big and (k.s == "yeti_king" or k.s == "void_tarasque") -- пальцем в такую мелочь не попасть
	local foot = k.big and #k.legs > 0 and not k.air and not k:has("trunk") -- выросший толкает лапой: иначе морда и рога в снегу
	local how: string? = if foot then "paw" elseif k.kind == "paw" or k.air or k:has("trunk") or k.kind == "tent" or k.s == "yeti_king" then nil else "peck"
	local on = Acts.trio(k, goal, o.yaw, 8.4, how, loud, function(i: number, at: number, power: number)
		o.wave(at, 0.05 + 0.05 * power)
		k:cue(at, "peck", 0.4 + 0.4 * power)
		Touch.sound(k, at, "voice", 0.8 + 0.4 * power, 0.4 + 0.5 * power)
		o.body.press(at, at + 0.05, 0.05 + 0.1 * power, 0.05)
		if loud then
			o.body.hop(at, 0.4 + 0.6 * power)
		else
			Touch.burst(k, at, goal, "spark", math.round(3 + 7 * power), 1)
		end
		if i < 3 then
			o.push(at, 0.1 + 0.45 * i)
		end
	end, foot)
	local stop = max(on + (if k.fan and k.tight then 0.95 else 1.3), to)
	o.spin(on, stop)
	k:cue(on + 0.1, "gust", 0.6)
	Touch.sound(k, on + 0.15, "voice", 1.5, 0.7)
	local down = if loud then on + 0.1 else Acts.startle(k, on + 0.08, 0.7, if o.flank then nil else 3.4 + 0.05 * k.h) -- отпрянул: обод мелькнул перед носом
	Touch.sound(k, stop, "voice", 0.7, 0.9)
	k:cue(stop, "thud", 0.5)
	o.body.press(stop, stop + 0.05, 0.22, 0.05)
	o.wave(stop, 0.1)
	return down
end
local function coin(k: any): any?
	local o = ring(k)
	local by = o.c + o.out * (0.9 * k.body.nose + 3)
	if not Acts.near(k, by.X, by.Z, 3) then
		if not k.big then
			return nil
		end
		o.quake = true
	end
	local down = whirl(k, o, k.full - 1.25)
	local stop = o.spins[1][2]
	dizzy(k, o, down, stop, stop + 0.95)
	k:finish(stop + 0.45)
	return Bow.done(k)
end
-- Секретарь: раскрутил волчком, прошёл насквозь туда и обратно, поклонился, и обруч поклонился в ответ.
local function show(k: any): any?
	local o = ring(k)
	k.again = true
	local down = whirl(k, o, 0)
	local spun = o.spins[1][2]
	if o.flank then -- пришёл сбоку: волчок останавливается к нему лицом, а в конце докручивается обратно
		o.side = true
		o.spins[1][3] += 0.25
	end
	dizzy(k, o, down, spun - 0.35, spun + 0.1)
	local stop = through(k, o, spun - 0.45, false)
	if not stop then
		return nil
	end
	local n = max(1, floor((k.full - 1 - stop) / 1.3))
	k:look(stop, "owner", 0.8)
	for i = 1, n do
		local a = stop + 1.3 * (i - 1)
		k:pose(a, a + 0.25, a + 0.5, a + 0.75, { chest = 0.1, neck = -0.5, pitch = -0.3, lift = -0.05, arms = 0.8, spread = 1.4, tail = 0.8, ears = 0.8 })
		o.lean(a + 0.55, o.out, 0.3, 6, 3)
		Touch.sound(k, a + 0.6, "voice", 0.9 + 0.15 * i, 0.6)
	end
	if o.flank then
		local a = stop + (if k.tight then 0.1 else 0.85)
		o.spin(a, a + 1.2)
		o.spins[2][3] = 2.75
		k:cue(a + 0.1, "gust", 0.5)
		k:cue(a + 1.2, "thud", 0.4)
	end
	k:finish(stop + 1.3 * n - (if k.tight then 0.5 else 0.3))
	return Bow.done(k)
end

return {
	hoop = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 7.8, 0), "snow", 5, function(s: number, node: string): (CFrame?, Vector3?) -- ветер качнул обруч
			return if node == "Ring" then A(0.06 * s, 0, 0) else nil, nil
		end)
		local p = k.thing:PointToObjectSpace(Vector3.zero)
		local flank = abs(p.X) > abs(p.Z)
		if flank and not (k.fan and not k.big) then
			return coin(k) or gum(k)
		elseif not k.big and k.kind ~= "heavy" and need(k) < 2.75 then
			if k.fan then
				local scene = show(k)
				if scene then
					return scene
				end
			end
			if flank then
				return coin(k) or gum(k)
			end
			local o = ring(k)
			local stop = through(k, o, k:notice(true), k.joke)
			if stop then
				k:finish(stop)
				return Bow.done(k)
			end
			return coin(k) or gum(k)
		elseif k.kind == "tent" then
			return coin(k) or gum(k)
		end
		return gum(k) or coin(k)
	end),
}
