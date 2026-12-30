--!nonstrict
-- Соломенное гнездо: взбил по-своему, плюхнулся так, что солома вверх, и заснул. Каждый выдох шевелит солому, одна соломинка садится на нос.
-- Кто не помещается, ложится рядом и кладёт в гнездо один подбородок. Зверь пустоты сворачивается вокруг гнезда кольцом и мурлычет.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.exp, math.clamp
local ease, hill = Kit.ease, Kit.hill
local IN, RIM = 2.7, 4.8 -- радиус донышка и всего гнезда

-- Гнездо под весом: push(t): насколько осело (доля высоты), толчки поверх. Голова из соломы запаздывает и кивает.
local function straw(k: any): any
	local o: any = { hits = {}, holds = {}, jumps = {}, c = k:at(0, 0, 0) }
	function o.sag(t: number): number
		local s = 0
		for _, q in o.holds do
			s = max(s, q[5] * hill(t, q[1], q[2], q[3], q[4]))
		end
		for _, q in o.hits do
			s += Kit.ring(t, q[1], q[2], 17, 6)
		end
		return clamp(s, -0.25, o.most or 0.5)
	end
	function o.high(t: number): number -- подпрыгнуло целиком, с одним отскоком
		for _, q in o.jumps do
			local u = t - q[1]
			for _, high in { q[2], q[2] * 0.15 } do
				local time = math.sqrt(8 * high / 85)
				if u >= 0 and u < time then
					return 4 * high * (u / time) * (1 - u / time)
				end
				u -= time
			end
		end
		return 0
	end
	function o.hold(a: number, b: number, c: number, d: number, power: number)
		table.insert(o.holds, { a, b, c, d, power })
	end
	-- Удар: осело, пружинит, солома вверх. n: сколько соломинок.
	function o.hit(at: number, power: number, n: number)
		table.insert(o.hits, { at, power })
		if n > 0 then
			Touch.burst(k, at + 0.03, o.c + V3(0, 1.1, 0), "straw", n, clamp(0.8 + 0.04 * k.h, 0.9, 1.5))
			k:cue(at, "voice", clamp(0.35 + power * 2, 0.4, 1.2))
		end
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		if o.worn then -- прилипло к заду: место в осях вещи
			local at, size = o.worn(t)
			if at then
				return at, size
			end
		end
		local s, y = o.sag(t), o.high(t)
		return CF(0, y, 0) * A(0.12 * sin(9 * y), 0, 0.1 * sin(7 * y)), V3(1 + (o.wide or 0.3) * s, 1 - s, 1 + (o.wide or 0.3) * s)
	end)
	k:toy("Head", function(t: number): (CFrame, Vector3?)
		if o.worn then
			local at = o.worn(t)
			if at then
				return at, nil
			end
		end
		return CF(0, o.high(t) - 1.1 * o.sag(t), -1 * max(0, o.sag(t))) * A(-0.9 * o.sag(t - 0.07), 0, 0.5 * o.sag(t - 0.12)), nil
	end)
	local mid, up, when, much = k.info.spot * o.c, k:top(o.c.X, o.c.Z), -1e9, 0
	k.dip = function(x: number, z: number, t: number): number
		if (x - mid.X) ^ 2 + (z - mid.Z) ^ 2 >= RIM * RIM then
			return 0
		end
		if t ~= when then
			when, much = t, if o.away and t > o.away[1] and t < o.away[2] then 9 else up * o.sag(t) -- away: гнезда на месте нет, под лапой снег
		end
		return much
	end
	return o
end

-- Где нос сейчас, в осях сцены.
local function muzzle(k: any): Vector3
	local bone = k.rig.index.Head or k.rig.index.HeadA or k.rig.index.Body
	local p = k.rig.nodes[bone].world * (k:tip("nose") - k.rig.nodes[bone].home)
	return (k.info.pet.act.base * k.info.spot):Inverse() * p
end

-- Одна настоящая соломинка: с at вылетела из гнезда на выдохе, к on, качаясь, легла на нос, в off её сдуло чихом.
local function float(k: any, at: number, on: number, off: number, from: Vector3)
	local part: Part? = nil
	local bone = k.rig.index.Head or k.rig.index.HeadA or k.rig.index.Body
	local spot = k:tip("nose") - k.rig.nodes[bone].home + V3(0, 0.05 * k.h * 0.4, 0.03 * k.h)
	local gone: CFrame? = nil
	local before, leave = k.each, k.leave
	local function drop()
		if part then
			part:Destroy()
			part = nil
		end
	end
	k.each = function(t: number)
		if before then
			before(t)
		end
		if t < at or t > off + 0.8 then
			drop()
			return
		end
		local size = clamp(k.h / 8, 0.9, 2.2)
		if not part then
			part = Make.part(V3(1.5, 0.12, 0.12) * size, CFrame.identity, Color3.fromHex("FFD04D"), Rig.root)
		end
		local head = k.rig.nodes[bone].world * CF(spot)
		local place = head
		if t < on then
			local u = (t - at) / (on - at)
			local a = (k.info.pet.act.base * k.info.spot * CF(from)).Position
			local s = sin(5 * (on - t)) * (1 - u)
			place = CF(a:Lerp(head.Position, ease(u)) + V3(0.9 * s, 4 * (1.6 + 0.12 * k.h) * u * (1 - u), 0)) * A(0.8 * s, 5 * (1 - u) * (1 - u), 1.2 * s) * head.Rotation
		elseif t > off then
			gone = gone or head
			local g = gone :: CFrame
			local u = t - off
			place = CF(g.Position + g.LookVector * 9 * u + V3(0, 5 * u - 11 * u * u, 0)) * A(9 * u, 7 * u, 4 * u) * g.Rotation
		end
		;(part :: Part).CFrame = place
	end
	k.leave = function()
		if leave then
			leave()
		end
		drop()
	end
end

-- Куда лежачий кладёт ногу: подобрана под себя, у птицы вытянута вперёд, пальцы вверх (согнутое колено ушло бы сквозь дно). tight: насколько подобрана.
local function limb(k: any, l: any, now: number, body: CFrame, tight: number, off: Vector3?): Vector3
	if k.kind == "bird" then
		return Lie.out(k, l, now, body, V3(l.side * 0.3, 0, -1), 0.9)
	end
	local p = k.path(now).at * V3((0.4 + 0.6 * tight) * l.a.X, 0, k.foot.mid + tight * (l.a.Z - k.foot.mid))
	if off then -- лежит рядом: лапу кладёт за край гнезда, а не в него
		local d = V3(p.X - off.X, 0, p.Z - off.Z)
		local far = RIM + 0.5 * k.foot.r + 0.3
		if d.Magnitude < far then
			p = off + (if d.Magnitude > 0.1 then d.Unit else V3(l.side, 0, 0)) * far
		end
	end
	return V3(p.X, k:top(p.X, p.Z) + 0.05, p.Z)
end

-- Лёг с a до b, встаёт с c до d. Цилинь спит стоя: облачка под копытами не складываются.
local function settle(k: any, a: number, b: number, c: number, d: number, turn: (number) -> Vector3, foot: (any, number, number, CFrame) -> Vector3?, deep: number)
	if k.s == "celestial_qilin" then
		k:pose(a, b, c, d, { lift = -0.05, pitch = -0.07, neck = -0.16 })
		return
	end
	Touch.lay(k, a, b, c, d, turn, foot, function(): number
		return if k.kind == "bird" then -0.5 else 0
	end, nil, deep)
end

-- Дыхание спящего с a до b: бока ходят, на выдохе из-под носа летит солома. Возвращает миги выдоха.
local function doze(k: any, o: any, a: number, b: number, deep: number, far: boolean?): { number }
	local beats = max(1, math.floor((b - a) / 0.95 + 0.3))
	local step = (b - a) / beats
	local list = {}
	k:curve(a, b, "chest", function(t: number): number
		return 0.09 * deep * sin(2 * pi * (t - a) / step) * min(1, 5 * (t - a), 5 * (b - t))
	end)
	k:curve(a, b, "neck", function(t: number): number
		return 0.1 * deep * sin(2 * pi * (t - a) / step - 0.5) * min(1, 5 * (t - a), 5 * (b - t))
	end)
	k:curve(a, b, "lift", function(t: number): number
		return 0.012 * deep * sin(2 * pi * (t - a) / step) * min(1, 5 * (t - a), 5 * (b - t))
	end)
	k:curve(a, b, "tail", function(t: number): number
		return (if k.wrapped then 0.05 else 0.2) * sin(2 * pi * (t - a) / step - 1.4) * min(1, 5 * (t - a), 5 * (b - t))
	end)
	for i = 1, beats do
		local out = a + (i - 0.45) * step
		table.insert(list, out)
		if not far then
			table.insert(o.hits, { out, 0.035 * deep })
		end
		Touch.burst(k, out, if far then o.c + V3(0, 1.1, 0) else function(): Vector3
			return muzzle(k)
		end, "straw", if far then 8 else 3, if far then 1.3 else 0.7)
	end
	return list
end

-- Где встать, чтобы середина лап пришлась на середину гнезда.
local function over(k: any, o: any, yaw: number): (number, number)
	local p = o.c - A(0, yaw, 0) * V3(0, 0, k.foot.mid)
	return p.X, p.Z
end

-- Взбивает солому, каждый по-своему, и доворачивается мордой к выходу. Возвращает, когда готов ложиться.
type Prep = (k: any, o: any, t: number, yaw: number) -> number
local PREP: { [string]: Prep } = {}
function PREP.paw(k, o, t, yaw) -- кружит, принюхиваясь, лапы мнут солому
	local turn = if yaw == 0 then 2 * pi * k.dir else yaw
	if k.full > 8 and yaw ~= 0 or k.joke then
		turn += 2 * pi * math.sign(turn)
	end
	local x, z = over(k, o, turn)
	local on = k:spin(t, x, z, turn)
	k:pose(t, t + 0.25, on - 0.25, on, { neck = -0.42, head = -0.1, look = 0.4 * math.sign(turn), lift = -0.03, tail = 0.4, curl = 0.35 * math.sign(turn), whip = 0.5 * math.sign(turn), ears = 0.2 })
	for i = 1, math.floor((on - t) / 0.34) do
		o.hit(t + i * 0.34 - 0.1, 0.05, 3)
	end
	return on
end
function PREP.hop(k, o, t, yaw) -- топчет прыжками, каждый выше прежнего
	local n = if k.full > 7 then 3 else 2
	for i = 1, n do
		local w = yaw * i / n
		local x, z = over(k, o, w)
		t = k:leap(t + 0.02, x, z, k:last().y, 0.8 + 0.7 * i + 0.05 * k.h, w)
		o.hit(t, 0.1 + 0.05 * i, 6 + 4 * i)
		k:pose(t - 0.3, t - 0.15, t - 0.1, t + 0.15, { ears = 0.9, arms = 0.8, tail = 0.6 })
	end
	return t + 0.05
end
function PREP.bird(k, o, t, yaw) -- топчется с ноги на ногу, крылья для равновесия, клювом поправляет соломинку
	local x, z = over(k, o, yaw)
	local on = k:spin(t, x, z, yaw)
	k:pose(t, t + 0.15, on - 0.3, on, { beat = 0.45, spread = 0.4, tail = 0.5 })
	k:curve(t, on, "roll", function(now: number): number
		return 0.13 * sin(2 * pi * (now - t) / 0.44) * min(1, 5 * (now - t), 5 * (on - now))
	end)
	for i = 1, math.floor((on - t) / 0.3) do
		o.hit(t + i * 0.3 - 0.1, 0.05, 3)
	end
	k:pose(on - 0.1, on + 0.12, on + 0.16, on + 0.34, { neck = -0.55, head = -0.35, look = 0.5 * k.dir })
	k:cue(on + 0.14, "peck", 0.5)
	Touch.burst(k, on + 0.16, function(): Vector3
		return muzzle(k)
	end, "straw", 5, 0.9)
	return on + 0.32
end
function PREP.hoof(k, o, t, yaw) -- бьёт копытом, солома назад, потом поворот
	local l = k:front(k.dir)
	for i = 0, 1 do
		local hit = t + 0.34 + 0.32 * i
		k:paw(l, hit - 0.24, hit + 0.06, { { hit - 0.1, function(now: number): Vector3
			return k:home(l, now) + A(0, k.path(now).at.Rotation:ToOrientation(), 0) * V3(0, 0.42 * k.len, -0.35 * k.len)
		end, -0.5 }, { hit, function(now: number): Vector3
			return k:home(l, now)
		end, 0, hit = true } })
		o.hit(hit, 0.09, 6)
	end
	k:pose(t, t + 0.2, t + 0.6, t + 0.8, { neck = -0.3, head = -0.12, chest = 0.05, tail = 0.4, ears = 0.4 })
	local x, z = over(k, o, yaw)
	return k:spin(t + 0.72, x, z, yaw)
end
function PREP.hand(k, o, t, yaw) -- гребёт обеими руками под себя и подбрасывает
	k:pose(t, t + 0.18, t + 0.7, t + 0.9, { neck = -0.3, pitch = -0.12, arms = 0.5, lift = -0.04 })
	k:move("yard_dig", t, 0.95, 0.8)
	for i = 0, 1 do
		o.hit(t + 0.3 + 0.32 * i, 0.09, 8)
	end
	local x, z = over(k, o, yaw)
	return k:spin(t + 0.82, x, z, yaw)
end
function PREP.heavy(k, o, t, _) -- переминается: гнездо проседает то под одним боком, то под другим
	local n = if k.full > 7 then 4 else 3
	for i = 1, n do
		local at = t + i * 0.36
		local s = if i % 2 == 0 then 1 else -1
		k:pose(at - 0.36, at - 0.06, at, at + 0.3, { roll = 0.08 * s, look = 0.25 * s, neck = -0.15, tail = 0.25 })
		o.hit(at, 0.09, 6)
		k:cue(at, "thud", 0.5)
	end
	return t + n * 0.36 + 0.05
end
PREP.low = function(k, o, t, _) -- пашет носом: морда ушла в солому, вынырнула с охапкой
	k:pose(t - 0.1, t + 0.2, t + 0.36, t + 0.56, { neck = -0.42, head = -0.16, pitch = -0.05, tail = 0.5, slide = -0.03 })
	k:pose(t + 0.4, t + 0.56, t + 0.6, t + 0.85, { neck = 0.3, head = 0.2, jaw = -0.3, ears = 0.5, tail = 0.5 })
	k:curve(t, t + 0.9, "curl", function(now: number): number
		return 0.5 * sin(2 * pi * (now - t) / 0.45) * min(1, 5 * (now - t), 5 * (t + 0.9 - now))
	end)
	o.hit(t + 0.24, 0.1, 6)
	Touch.burst(k, t + 0.52, function(): Vector3
		return muzzle(k)
	end, "straw", 12, 1)
	return t + 0.85
end

-- Как спит: поза головы и хвоста, пока лежит.
local NAP: { [string]: { [string]: number } } = {
	paw = { neck = -0.85, head = 0.05, look = 1.3, curl = 1.6, whip = 1.4, tail = -0.6, ears = -0.5 }, -- калачиком, нос к хвосту
	hop = { neck = -0.12, ears = -1, tilt = 0.25 },
	hoof = { neck = -0.28, head = -0.2, look = 0.55, ears = -0.5, tail = -0.2 },
	heavy = { neck = -0.26, head = -0.06, ears = -0.6, look = 0.2 },
	low = { neck = -0.12, look = 0.6, curl = 0.7, whip = 0.9 },
	bird = { neck = -0.3, head = -0.35, look = 1.15, fold = 1, tilt = 0.3 }, -- клюв под крыло
	hand = { neck = -0.36, head = -0.24, tilt = 0.3, arms = 0.15 },
}

-- Помещается: влез, взбил, плюхнулся, спит, проснулся, спрыгнул.
local function sleeper(k: any): any
	local o = straw(k)
	local floor = k:top(o.c.X, o.c.Z)
	local dir, kind = k.dir, if PREP[k.kind] then k.kind else "paw"
	local t = k:notice(true) * 0.6
	local x, z = over(k, o, 0)
	local slow = kind == "heavy" or kind == "low" or k.big and k.h > 16
	local on
	if slow then
		on = k:climb(t, x, z, floor, 0, 1.7)
		k:pose(t, t + 0.2, on - 0.2, on, { neck = 0.2, head = 0.1, tail = 0.4 })
	else
		on = k:leap(t, x, z, floor, 1.5 + 0.06 * k.h, 0)
	end
	k:look(on - 0.1, "", 0)
	local wide = max(k.foot.half, k.foot.wide)
	if wide > IN + 0.3 then -- кто шире донышка, собирает ноги вместе, как козёл на камне
		o.gather = clamp((IN + 0.3) / wide, 0.6, 1)
	end
	o.hit(on, if slow then 0.08 else 0.16, if slow then 4 else 8)
	o.hold(on - 0.05, on + 0.12, 90, 91, 0.12)
	local yaw = if slow or o.gather then 0 else k:away()
	yaw = abs(yaw) * dir
	local down = if o.gather then on + 0.1 else PREP[kind](k, o, on + 0.05, yaw) -- на носочках не топчется: сразу ложится
	-- Плюх: главный миг. Солома столбом, гнездо раздалось.
	local time = if slow then 0.6 else 0.34
	local flat = down + time
	local out = if slow then 1.2 else k.body.sink + 0.4 + 0.6 * k.body.set + 0.3 + abs(yaw) * max(0.34, 0.8 / k.body.whirl) -- сколько уйдёт на дорогу домой
	local sneezes = k:dice(5) < 0.5
	local rest = clamp(k.long - out - flat - (if sneezes then 0.9 else 0.35), 1.1, 3.4)
	local wake = flat + rest
	local up = wake + (if sneezes then 1 else 0.35)
	local stand = up + (if slow then 0.45 else 0.3)
	local tuck = kind ~= "low"
	if o.gather then
		k:tuck(on - 0.25, on, down, down + 0.2, o.gather)
	end
	settle(k, down, flat, up, stand, function(now: number): Vector3
		return V3(if kind == "hop" then 0.12 else 0, 0, (if kind == "paw" then 0.22 * dir else 0) + 0.015 * sin(5 * (now - flat)))
	end, function(l: any, now: number, _: number, body: CFrame): Vector3?
		return if tuck then limb(k, l, now, body, 0.55) else Lie.out(k, l, now, body, V3(l.side, 0, if l.front then -0.9 else 0.9), 0.9)
	end, -0.25)
	k:pose(down, down + 0.4 * time, flat - 0.05, flat + 0.15, { neck = 0.18, ears = 0.6, tail = 0.6, arms = 0.4 })
	o.hit(flat - 0.06, if slow then 0.16 else 0.24, if slow then 26 else 22)
	k:cue(flat - 0.06, "thud", 0.5)
	o.hold(flat - 0.12, flat + 0.05, up + 0.1, stand, 0.26 + 0.004 * k.h)
	local curl = if kind ~= "hop" and kind ~= "hand" then Touch.wrap(k, down + 0.1, flat + 0.35, wake - 0.05, stand + 0.1, dir) else nil
	local side = curl or dir
	local nap: { [string]: any } = { shut = 1 }
	for name, v in NAP[kind] do
		nap[name] = if name == "look" or name == "curl" or name == "whip" or name == "tilt" then v * side else v
	end
	if curl then -- хвост к носу, нос к хвосту
		k.wrapped = true
		nap.whip, nap.tail, nap.look = nil, nil, 1.2 * side
		nap.curl = if nap.curl then 0.5 * nap.curl else nil
	end
	k:pose(flat + 0.1, flat + 0.6, wake - 0.1, wake + 0.25, nap)
	doze(k, o, flat + 0.45, wake + (if sneezes then 0 else 0.1), 1)
	if sneezes then -- соломинка села на нос: щекотно
		local hit = Acts.sneeze(k, wake, 0.8, not k.air)
		float(k, flat + 0.55, wake - 0.15, hit, o.c + V3(0, 1, 0))
		o.hit(hit, 0.2, 14)
	else -- потянулся и зевнул
		k:pose(wake, wake + 0.2, wake + 0.3, stand, { neck = 0.32, head = 0.16, jaw = -0.7, ears = 0.4, arms = 0.6, tail = 0.5 })
	end
	local free
	if slow then -- пятится, оглядываясь
		free = k:climb(stand, 0, 0, 0, 0, 1.4)
		o.hit(stand + 0.45 * (free - stand), 0.12, 8)
		k:cue(stand + 0.75 * (free - stand), "thud", 0.4)
		k:look(stand, "owner", 0.8)
	else
		free = k:descend(stand, 1.2 + 0.05 * k.h)
		k:cue(free, "thud", 0.4)
		o.hit(stand + k.body.sink, 0.08, 6)
		free += k.body.set
	end
	k:finish(free)
	return Bow.done(k)
end

-- Парящий: падает листом, качаясь с боку на бок, ложится брюхом в солому, спит и всплывает, солома за ним вихрем.
local function floater(k: any): any
	local o = straw(k)
	local floor = k:top(o.c.X, o.c.Z)
	local dir = k.dir
	local t = k:notice(true) * 0.6
	local belly = k:now("belly")
	local y = max(floor + 0.25 - belly.Y, -k:room() * 0.9)
	local mid = o.c - V3(0, 0, belly.Z)
	local high = 1.6 + 0.12 * k.h
	local top = t + clamp(V3(mid.X, 0, mid.Z).Magnitude / (k.body.speed * 0.7), 0.7, 1.1)
	k:glide(top, mid.X, high, mid.Z, 0)
	k:pose(t, t + 0.25, top - 0.25, top, { pitch = 0.14, beat = 0.6, spread = 0.7, tail = 0.4 })
	local swings, step = 3, 0.42
	for i = 1, swings do
		local side = if i % 2 == 0 then -dir else dir
		local u = i / swings
		k:glide(top + i * step, mid.X + (if i < swings then side * 0.14 * k.h * (1 - 0.4 * u) else 0), y + (high - y) * (1 - u) ^ 1.3, mid.Z, 0)
	end
	local flat = top + swings * step
	k:curve(top, flat, "roll", function(now: number): number
		return -0.32 * dir * sin(pi * (now - top) / step) * hill(now, top, top + 0.15, flat - 0.35, flat)
	end)
	k:pose(top, top + 0.3, flat - 0.2, flat + 0.2, { spread = 1, arms = 0.8, neck = 0.1, ears = 0.4 })
	k:look(top, "", 0)
	o.hit(flat - 0.05, 0.18, 20)
	o.hold(flat - 0.1, flat + 0.15, 90, 91, 0.2)
	local home = clamp(V3(mid.X, 0, mid.Z).Magnitude / (k.body.speed * 0.7), 0.8, 1.2)
	local sneezes = k:dice(5) < 0.5
	local wake = flat + clamp(k.long - 0.3 - home - 0.45 - flat - (if sneezes then 0.9 else 0.2), 1.2, 3.4)
	k:pose(flat, flat + 0.5, wake - 0.1, wake + 0.2, { shut = 1, neck = -0.24, head = -0.1, look = 0.4 * dir, tilt = 0.25 * dir, curl = 0.6 * dir, whip = 0.7 * dir, fold = 0.8, ears = -0.5, arms = -0.2, spread = -0.3 })
	doze(k, o, flat + 0.35, wake, 1)
	local up = wake + 0.2
	if sneezes then
		up = Acts.sneeze(k, wake, 0.8, not k.air)
		float(k, flat + 0.4, wake - 0.15, up, o.c + V3(0, 1, 0))
		o.hit(up, 0.2, 16)
	end
	k:wait(up)
	k:glide(up + 0.45, mid.X, 0.16 * k.h, mid.Z + 0.1 * k.h, 0)
	k:pose(up, up + 0.2, up + 0.35, up + 0.7, { pitch = 0.16, beat = 0.9, spread = 1, arms = 0.7, tail = -0.3 })
	Touch.burst(k, up + 0.12, o.c + V3(0, 1.2, 0), "straw", 14, 1.1)
	k:cue(up + 0.05, "voice", 0.6)
	o.holds[1][3], o.holds[1][4] = up, up + 0.25
	k:glide(up + 0.45 + home, 0, 0, 0, 0)
	k:finish(up + 0.45 + home * 0.7)
	return Bow.done(k)
end

-- Гнездо слишком низкое, чтобы по нему бить: рога, бивни и клешни уйдут в снег. Ложится сразу.
local DIRECT: { [string]: boolean } = { spirit_stag = true, prism_mantis = true, frost_mammoth = true }
-- Не влез. Взбил край своим способом, прилёг рядом и положил в гнездо один подбородок. Выдохи гонят солому, соломинка садится на нос: чих, и гнездо подпрыгивает.
local function guest(k: any): any
	local o = straw(k)
	local t = k:notice(true) * 0.6
	local rim = o.c + V3(0, 0, IN + 0.9)
	rim = V3(rim.X, k:top(rim.X, rim.Z), rim.Z)
	local hit = t
	if not k.air and not k.hurry and not DIRECT[k.s] then -- времени в обрез: сразу ложится
		hit = Acts.strike(k, t, rim, 0, 1.6, 0.4, if Acts.way(k) == "ram" then "paw" else nil) -- рогами в низкое гнездо не бьют: копытом
		o.hit(hit, 0.24, 18)
		hit += 0.3
	end
	local point = if k.s == "star_anomalocaris" then "nose" else "chin"
	local chin = k:tip(point)
	local goal = o.c + V3(0, if k.s == "toxic_angler" then 2.4 else 1.15, 0.8) -- у удильщика челюсть при чихе уходит вниз
	local z = goal.Z - chin.Z * 0.9
	if not k.air then
		z = max(z, o.c.Z + RIM + 0.3 - (k.foot.mid + 0.75 * (k.foot.toe - k.foot.mid)))
	end
	local at = Acts.walk(k, hit, goal.X - chin.X, z, 1.1, 0.8, 0)
	local soft = if k.big and #k.legs > 0 then 0.25 else 0 -- большой ложится и встаёт дольше
	local down, flat = at - 0.1, at + 0.55 + soft
	local back = V3(goal.X, 0, z).Magnitude / (k.body.speed * 0.5) + 0.35
	local wake = flat + clamp(k.long - back - flat - 1.1 - 0.5, 1.2, 3.6)
	local boom = Acts.sneeze(k, wake, 1.2, not k.air)
	local up, stand = boom + 0.15, boom + 0.65 + soft
	local far = k.kind == "tent" -- парит высоко или рот под щупальцами, подбородком не достать: дремлет над гнездом, солома танцует от дыхания
	if k.air then
		local face, dive, low = k:now(point), 0, -k:room() * 0.4
		local pivot = V3(0, 0.35 * k.h, 0)
		while dive < 0.55 and (A(-dive, 0, 0) * (face - pivot) + pivot).Y + low > goal.Y + 0.5 do
			dive += 0.03
		end
		local reach = A(-dive, 0, 0) * (face - pivot) + pivot
		far = far or reach.Y + low - goal.Y > 2.4
		if far then
			dive = 0.38
			reach = A(-dive, 0, 0) * (face - pivot) + pivot
		end
		z = goal.Z - reach.Z * 0.97
		k:pose(at, flat, wake, wake + 0.5, { pitch = -dive, tail = 0.3, fold = 0.5 })
		k:wait(at)
		k:glide(flat, goal.X - chin.X, low, z, 0)
		k:wait(up)
		k:glide(stand, goal.X - chin.X, 0, z + 0.06 * k.h, 0)
	else
		settle(k, down, flat, up, stand, function(): Vector3
			return Vector3.zero
		end, function(l: any, now: number, _: number, body: CFrame): Vector3?
			return limb(k, l, now, body, 0.75, o.c)
		end, 0)
		k:cue(flat - 0.08, "thud", 1)
		k:snow(flat - 0.08, V3(goal.X, 0, z), 0.3 * k.h, 1)
	end
	if not far then
		local chinAt = flat + 0.05 + (if DIRECT[k.s] then soft else 0) -- сначала лёг, потом голова: с ещё высокого корпуса шея складывалась вдвое
		k:touch(point, if DIRECT[k.s] and soft > 0 then flat - 0.4 else down + 0.1, chinAt, wake + 0.1, wake + 0.45, function(now: number): Vector3
			return goal - V3(0, 1.2 * o.sag(now), 0)
		end)
		if k.s == "spirit_stag" and k.big then -- шея вниз, а голова ровно: иначе рога втыкаются в снег
			local last = k.touches[#k.touches]
			last.chain = table.clone(last.chain)
			table.remove(last.chain, table.find(last.chain, "Head") or 0)
			k:pose(at - 0.4, chinAt, wake + 0.1, wake + 0.6, { head = 1, neck = -0.4 })
		end
		o.hit(chinAt, 0.14, 12)
		o.hold(chinAt - 0.1, chinAt + 0.15, wake + 0.1, wake + 0.4, 0.22)
	end
	k:look(flat - 0.2, "", 0)
	local wraps = Touch.wrap(k, down + 0.1, flat + 0.4, wake + 0.1, stand + 0.2, k.dir)
	k.wrapped = wraps ~= nil
	k:pose(flat - 0.1, flat + 0.4, wake - 0.1, wake + 0.2, { shut = 1, ears = -0.6, tail = if wraps then 0 else 0.2, whip = if wraps then 0 else 0.5 * k.dir, tilt = 0.12 * (wraps or k.dir) })
	doze(k, o, flat + 0.3, wake, if far then 1.4 else 0.6, far)
	float(k, flat + 0.6, wake - 0.1, boom, goal)
	o.hit(boom + 0.03, 0.2, 30)
	table.insert(o.jumps, { boom + 0.03, 1 + 0.05 * k.h })
	k:look(boom + 0.35, "thing", 0.9)
	k:look(boom + 0.8, "owner", 0.9)
	k:pose(boom + 0.35, boom + 0.55, boom + 0.95, boom + 1.3, { neck = 0.14, ears = 0.8, tilt = 0.25 * k.dir, jaw = -0.25 })
	k:finish(stand)
	return Bow.done(k)
end

-- Зверь пустоты: обходит гнездо и ложится вокруг него кольцом, подбородок в солому. Мурлычет, каждый выдох поднимает солому, одна соломинка садится на нос. Сдул её и встал.
local function ring(k: any): any
	local o = straw(k)
	local t = 0.25
	k:look(0, "thing", 0.95)
	k:pose(0, 0.4, 0.8, 1.2, { neck = -0.1, ears = 0.5, tail = 0.4 })
	local chin = k:tip("chin")
	local dir, yaw, x, z, turn = k.dir, 0, 0, 0, 0
	for _, a in { 1.05, -1.05, 0.75, -0.75, 0.45, -0.45, 0 } do -- насколько боком ляжет: сколько места вокруг
		dir, yaw, turn = if a * k.dir < 0 then -1 else 1, a * k.dir, 0.75 * abs(a)
		local side = V3(dir * sin(turn) * abs(chin.Z), 0, -math.cos(turn) * abs(chin.Z) * 0.95) -- где подбородок в осях зверя: гнездо остаётся с внутренней стороны
		local p = o.c - A(0, yaw, 0) * side
		x, z = p.X, p.Z
		if a == 0 or Kit.free(k.info, x, z, yaw) then
			break
		end
	end
	local at = k:go(t, x, z, yaw, 1.3)
	k:look(t + 0.5, "", 0)
	local down, flat = at - 0.1, at + 1 + (if k.big then 0.3 else 0)
	local back = max(V3(x, 0, z).Magnitude / (k.body.speed * 0.6), abs(yaw) * max(0.34, 0.8 / k.body.whirl)) + 0.5
	local wake = flat + clamp(k.long - back - flat - 1.2, 1.6, 6)
	local up, stand = wake + 0.55, wake + 1.15
	settle(k, down, flat, up, stand, function(): Vector3
		return Vector3.zero
	end, function(l: any, now: number, _: number, body: CFrame): Vector3?
		return limb(k, l, now, body, 0.8, o.c)
	end, 0)
	k:cue(flat - 0.1, "thud", 1)
	k:snow(flat - 0.1, V3(x, 0, z), 0.32 * k.h, 1.2)
	local goal = o.c + V3(0, 1.15 + 0.045 * k.h, 0)
	k:touch("chin", at + 0.3, flat + (if k.big then 0.4 else 0.15), wake + 0.1, wake + 0.5, function(now: number): Vector3
		return goal - V3(0, 1.1 * o.sag(now), 0)
	end, 1.2)
	local lies = flat + (if k.big then 0.4 else 0.15) -- выросший ложится дольше
	o.hit(lies, 0.16, 18)
	o.hold(lies, lies + 0.25, wake + 0.1, wake + 0.45, 0.22)
	k:pose(at, flat, wake, stand, { look = -dir * 0.9 * turn, curl = -0.9 * dir, whip = 1.6 * dir, tail = -0.7 })
	k:pose(flat, flat + 0.5, wake - 0.25, wake, { shut = 1, ears = -0.4 })
	doze(k, o, flat + 0.4, wake - 0.2, 0.8)
	k:cue(flat + 0.7, "purr", 0.6)
	local blow = wake + 0.18 -- приоткрыл глаз, скосил на соломинку, сдул
	float(k, flat + 1, wake - 0.35, blow, goal)
	k:pose(wake - 0.25, wake - 0.05, wake + 0.02, wake + 0.15, { neck = 0.06, head = 0.1, tilt = 0.15 * dir })
	k:pose(blow - 0.08, blow, blow + 0.12, blow + 0.4, { jaw = -0.5, head = -0.12, neck = 0.08, chest = -0.06 })
	k:look(stand - 0.2, "owner", 0.9)
	k:finish(stand)
	return Bow.done(k)
end

-- Любимец: пятится в гнездо задом, не влезает, ёрзает и садится с хрустом: гнездо сплющилось и раздалось. Вздох, задремал.
-- Встал, а гнездо на заду. Шаг, оглянулся, встряхнулся: слетело, упало на место и расправилось. Выросшему оно на один зубок: прилипло на миг и отвалилось.
-- Домой неловкой рысью: поворот обычный, а дорога на четверть быстрее, чем после обычного дела.
local function trot(k: any, from: number): number
	local n = #k.stops
	k:finish(from)
	local done, was = from, from
	for i = n + 1, #k.stops do
		local a, s = k.stops[i - 1], k.stops[i]
		local far, time = (V3(s[2], 0, s[3]) - V3(a[2], 0, a[3])).Magnitude, s[1] - was
		was = s[1]
		if far > 0.01 or s.yaw ~= a.yaw then
			done += if far > 0.3 * k.body.w then 0.75 * time else time
			s[1] = done
		else
			s[1] = max(done, s[1])
		end
	end
	k.ended = done
	return done
end
local function wedge(k: any): any
	local dir, big = k.dir, k.big
	local c = k:at(0, 0, 0) * V3(1, 0, 1)
	local f = (V3() - c).Unit
	local yaw = Kit.face(f)
	if yaw * dir < 0 and abs(yaw) > 2.8 then
		yaw += 2 * pi * dir
	end
	local high = if big then 0.5 else 0.95
	local behind = k.body.back
	local seat = c + f * (behind * (if big then 0.84 else 0.8)) -- гнездо под крупом, а не за ним
	local far = c + f * (behind + RIM * 0.75)
	-- У края двора великан и на своём месте стоит впритык; спиной к гнезду он занимает не больше, чем мордой: ближе к вещи и не длиннее.
	if Kit.free(k.info, 0, 0, 0) and not (Kit.free(k.info, seat.X, seat.Z, yaw) and Kit.free(k.info, far.X, far.Z, yaw)) then
		return nil
	end
	local o = straw(k)
	k:look(0, "thing", 0.95)
	k:pose(0, 0.25, 0.4, 0.7, { neck = -0.12, ears = 0.6, tail = 0.5 }) -- моё!
	-- Повернулся спиной, оглядывается через плечо и пятится, хвост над гнездом.
	local back = k:go(0.3, far.X, far.Z, yaw, 1.5)
	k:pose(0.4, back - 0.2, back + 0.2, back + 0.6, { tail = 1 })
	k:look(back - 0.3, "thing", 0.8)
	local on = k:go(back, seat.X, seat.Z, yaw, 0.9)
	-- Не влезает: ёрзает, гнездо кряхтит то под одним боком, то под другим.
	local a = on + 0.05
	local flee = k.tight == true -- времени мало: «ой», встал и пошёл домой с гнездом на заду, у своего места стряхнул
	local wiggles = if flee then 1 elseif big then 2 else 3
	local step = 0.3
	local b = a + wiggles * step
	local down = b + 0.32 + (if big and not flee then 0.15 else 0)
	local legs = 0.45 + (if big then 0.15 else 0)
	-- Домой ещё развернуться и дойти.
	k.again = true
	local home = 0.25 + pi * max(0.34, 0.8 / k.body.whirl) + (seat.Magnitude + 1.6) * 0.9 / (k.body.speed * 0.6) * 1.1
	local nap = if flee then (if big then 0.4 else 0.7) else clamp(k.long - down - legs - (if big then 0.8 else 2.6) - 0.3 - home, 1.1, 3)
	local wake = down + nap
	local stand = wake + legs
	local tilt = if big then 0.22 else 0.3
	k.give = 0.6
	Touch.lay(k, a, down, wake, stand, function(): Vector3
		return V3(tilt, 0, 0)
	end, function(l: any, t: number, _: number, body: CFrame): Vector3?
		if l.a.Z < 0.2 * k.foot.front then -- передние стоят
			local p = k.path(t).at * V3(l.a.X, 0, l.a.Z)
			return V3(p.X, 0, p.Z)
		end
		return Lie.out(k, l, t, body, V3(l.side, 0, if l.front then -0.8 else -0.45), 0.9) -- задние разъехались в стороны
	end, function(l: any): number
		return 0
	end, nil, high)
	k:look(a + 0.1, "", 0)
	k:curve(a, down, "roll", function(t: number): number
		return 0.1 * dir * sin(pi * (t - a) / step) * hill(t, a, a + 0.1, b, down)
	end)
	k:curve(a, down, "whip", function(t: number): number
		return 0.5 * dir * sin(pi * (t - a) / step - 0.7) * hill(t, a, a + 0.1, b, down)
	end)
	k:pose(a, a + 0.2, b, down, { ears = -0.5, neck = 0.1, jaw = -0.15, tail = 0.8 })
	for i = if big then min(2, wiggles) else 1, wiggles do -- выросший садится дольше: сначала гнездо ещё не тронуто
		o.hit(a + (i - 0.3) * step, 0.1, 6)
	end
	-- Хрусть.
	local hit = down - 0.06
	o.most, o.wide = 0.62, 0.5
	o.hit(hit, 0.12, 30)
	k:cue(hit, "thud", 1.2)
	k:cue(hit + 0.04, "peck", 1)
	k:snow(hit, c, RIM, 1)
	o.hold(if big then hit - 0.12 else a + 0.15, down, 90, 91, if big then 0.62 else 0.52)
	k:pose(hit - 0.04, hit + 0.06, hit + 0.3, hit + 0.55, { neck = 0.16, ears = 0.9, jaw = -0.35 }) -- ой
	-- Вздох на весь двор, голова на грудь.
	if not flee then
		k:pose(down + 0.3, down + 0.62, down + 0.72, down + 1.05, { neck = 0.2, chest = 0.1, shut = 0.7, ears = -0.2 })
		Touch.burst(k, down + 0.85, function(): Vector3
			return muzzle(k)
		end, "straw", 4, 1)
		k:pose(down + 0.75, down + 1.1, wake - 0.15, wake + 0.1, { shut = 1, neck = -0.5, head = -0.16, look = 0.3 * dir, tilt = 0.2 * dir, ears = -0.6, tail = 0 })
		doze(k, o, down + 0.95, wake - 0.05, 0.7)
	end
	-- Встал, а оно на заду.
	k:pose(wake, wake + 0.2, stand - 0.1, stand + 0.2, { neck = 0.14, ears = 0.4, tail = 0.8 })
	local s = k:last()
	local walked = if flee then trot(k, stand) elseif big then stand else k:go(stand, s[2] + f.X * 1.6, s[3] + f.Z * 1.6, yaw, 1)
	local shake = walked + (if flee then -0.6 elseif big then 0.02 else 0.75)
	local loose = shake + (if big and not flee then 0.12 else 0.42)
	if not big and not flee then
		k:pose(walked - 0.15, walked + 0.05, walked + 0.2, walked + 0.4, { ears = 0.9, neck = 0.14, lift = -0.02 }) -- что-то не то
		k:look(walked - 0.05, c + V3(0, 2, 0), 1)
		k:pose(walked + 0.2, walked + 0.4, shake, shake + 0.15, { ears = 0.6, tilt = 0.3 * dir, jaw = -0.3 })
	end
	k:look(shake, "", 0)
	k:curve(shake, loose + 0.3, "roll", function(t: number): number
		return 0.13 * sin(26 * (t - shake)) * hill(t, shake, shake + 0.08, loose, loose + 0.3)
	end)
	k:curve(shake, loose + 0.3, "whip", function(t: number): number
		return 0.7 * sin(26 * (t - shake) - 0.8) * hill(t, shake, shake + 0.08, loose, loose + 0.3)
	end)
	k:cue(shake + 0.1, "voice", 0.7)
	Touch.burst(k, loose, function(): Vector3
		return c + f * 2 + V3(0, 0.3 * k.h, 0)
	end, "straw", 16, 1.2)
	-- Гнездо в осях вещи: чашкой к заду, потом дугой на место.
	local rump = k:tip("rump") - k.rig.nodes[k.rig.index.Body].home
	local lean = if big then 0.45 else 1.15
	local turn = A(0, yaw, 0):Inverse() * k.thing.Rotation
	local into = A(-lean, 0, 0) * V3(0, 1, 0)
	local gone: CFrame? = nil
	local high2 = if flee then 0.3 * k.h elseif big then 0.5 else 2.6
	local wing = if flee then k.thing.Rotation:Inverse() * V3((if k.info.spot.RightVector.Z < 0 then -1 else 1) * 2 * k.body.w, 0, 0) else V3() -- с дальней стороны: облетает его боком, что к калитке
	local time = Touch.air(V3(0, if big then 1.5 else 0.45 * k.h, 0), V3(), high2)
	local land = loose + time
	o.away = { wake + 0.5 * legs, land - 0.05 }
	o.worn = function(t: number): (CFrame?, Vector3?)
		if t <= wake or t >= land then
			return nil, nil
		elseif t < loose then
			local w = ease((t - wake - 0.05) / (stand - wake))
			local size = V3(1.26, 0.48, 1.26):Lerp(V3(1.05, 0.85, 1.05), w)
			local held = Touch.bone(k, "Body") * CF(rump - into * 0.7) * A(-lean, 0, 0) * turn
			local at = CFrame.identity:Lerp(held, w)
			at = CF(at.Position / size) * at.Rotation
			gone = at
			return at, size
		elseif gone then
			local u = (t - loose) / time
			local size = V3(1.05, 0.85, 1.05):Lerp(Vector3.one, u)
			return Touch.arc(gone :: CFrame, CFrame.identity, time, u, 0) + wing * sin(pi * clamp(u, 0, 1)), size
		end
		return nil, nil
	end
	o.holds[1][3], o.holds[1][4] = land - 0.01, land + 0.02
	o.hit(land, 0.22, 22)
	o.hold(land - 0.02, land + 0.04, land + 0.25, land + 0.7, 0.3)
	k:cue(land, "thud", 0.6)
	k:snow(land, c, RIM, 0.6)
	k:look(land - 0.1, "thing", 0.95)
	k:pose(land - 0.05, land + 0.1, land + 0.3, land + 0.6, { ears = 0.9, neck = 0.12 })
	k:look(land + 0.7, "owner", 0.8)
	if big and flee then
		k.more = function(a: number, b: number) -- шестиногий великан от качки ехал лапами: провожает гнездо головой и хвостом
			local d = b - a
			k:pose(a, a + 0.3 * d, a + 0.55 * d, b, { neck = -0.18, tilt = 0.25 * k.dir, ears = -0.4, tail = 0.6 })
		end
	end
	k.must = land + 0.1 -- раньше этого обрывать нельзя: гнездо ещё летит
	if flee then
		k.ended = max(k.ended, land + 0.3)
		k:wait(max(k.ended, k.long))
	else
		k:finish(land + 0.3)
	end
	return Bow.done(k)
end

return {
	nest = Bow.hurry(function(k: any): any
		k.hint = { cue = "voice", power = 0.4, at = k:at(0, 1.2, 0), kind = "straw", count = 6, move = function(u: number, node: string): (CFrame, Vector3?) -- ветер шевельнул солому
			local s = sin(16 * u) * (1 - u) ^ 2
			return A(0, 0, 0.05 * s), if node == "Head" then nil else V3(1 + 0.05 * s, 1 - 0.09 * s, 1 + 0.05 * s)
		end }
		k.more = function(a: number, z: number) -- солома в шерсти
			Acts.shed(k, a, z, "straw", 7)
		end
		k:early(0.25)
		if k.fan then
			return wedge(k) or ring(k)
		end
		local fits = if k.air then k.body.w < 7 and k.h < 13 and not k.big else max(k.foot.half, 0.8 * k.foot.wide) < 4.4 and (k.h < 17 or k.kind == "bird" and k.h < 26)
		if not fits then
			return guest(k)
		elseif k.air then
			return floater(k)
		end
		return sleeper(k)
	end),
}
