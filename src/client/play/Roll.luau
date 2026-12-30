--!nonstrict
-- Круглое: снежный ком и мяч-великан. Катятся без проскальзывания, подлетают дугой с тяжестью двора, сминаются от удара и под лапой.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Touch = require(script.Parent.Touch)
local Brow = require(script.Parent.Brow)
local Acts = require(script.Parent.Acts)
local Points = require(script.Parent.Points)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, sqrt, exp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.sqrt, math.exp
local ease, hill, ring = Kit.ease, Kit.hill, Kit.ring

type Ball = {
	r: number, c: Vector3, legs: { any }, dents: { any }, free: { any },
	roll: (number, number, Vector3, string?) -> number, fly: (number, Vector3, number, number?) -> number, dent: (number, Vector3, number) -> (), home: () -> (), at: (number) -> (Vector3, CFrame), flat: ((number) -> number)?, drift: ((number) -> Vector3)?,
}
-- Мяч живёт отрезками: покатился, полетел. Поворот считается из пройденного пути. at(t): середина в осях сцены и поворот.
local function ball(k: any, r: number, skip: string?): Ball
	local c = k:at(0, r, 0)
	local o: any = { r = r, c = c, legs = {}, dents = {}, free = {} } -- free: { от, до }, тело его не толкает: едут верхом, держат, лапа на нём
	local function last(): Vector3
		local n = #o.legs
		return if n > 0 then o.legs[n].to else c
	end
	-- how: "kick" разогнали сразу и катится тише, "soft" тронулся и встал мягко.
	function o.roll(a: number, time: number, to: Vector3, how: string?): number
		table.insert(o.legs, { a = a, time = time, from = last(), to = to, how = how or "kick" })
		return a + time
	end
	-- Дугой: high над высшим из концов, время даёт тяжесть. spin: сколько оборотов назад.
	function o.fly(a: number, to: Vector3, high: number, spin: number?): number
		local from = last()
		local top = max(from.Y, to.Y) + high
		local up, down = sqrt(2 * (top - from.Y) / Kit.G), sqrt(2 * (top - to.Y) / Kit.G)
		table.insert(o.legs, { a = a, time = up + down, from = from, to = to, v = up * Kit.G, spin = spin or 0 })
		return a + up + down
	end
	function o.home()
		o.legs[#o.legs].home = true
	end
	-- Вмятина: удар в сторону dir силой amp, мяч дрожит.
	function o.dent(a: number, dir: Vector3, amp: number)
		table.insert(o.dents, { a, dir.Unit, amp })
		if amp > 0.09 then
			Touch.sound(k, a, if r > 2 then "ball" else "snowball", 1.15 - amp, min(1, 0.35 + 2 * amp))
		end
	end
	function o.at(t: number): (Vector3, CFrame)
		local p, turn = c, CFrame.identity
		for _, q in o.legs do
			if t < q.a then
				break
			end
			local w = min(1, (t - q.a) / q.time)
			local s = w
			if q.v then
				local u = min(q.time, t - q.a)
				p = q.from:Lerp(q.to, w)
				p = V3(p.X, q.from.Y + q.v * u - 0.5 * Kit.G * u * u, p.Z - (q.out or 0) * hill(w, 0, 0.4, 0.7, 1))
			else
				s = if q.how == "kick" then 1 - (1 - w) ^ 1.8 else ease(w)
				p = q.from:Lerp(q.to, s)
			end
			local go = (q.to - q.from) * V3(1, 0, 1)
			if go.Magnitude > 0.01 then
				turn = CFrame.fromAxisAngle(V3(go.Unit.Z, 0, -go.Unit.X), go.Magnitude * s / r) * turn
			end
			if q.spin and q.spin ~= 0 then
				turn = A(2 * pi * q.spin * s, 0, 0) * turn
			end
			if q.home then -- последний отрезок: доворачивается как стоял
				turn = turn:Lerp(CFrame.identity, s)
			end
		end
		if o.drift then
			local d = o.drift(t)
			p += d
			if d.Magnitude > 1e-3 then
				turn = CFrame.fromAxisAngle(V3(d.Unit.Z, 0, -d.Unit.X), d.Magnitude / r) * turn
			end
		end
		return p, turn
	end
	local own = k.thing
	-- Лёгкий: любая часть тела отодвигает его от себя, потом он закатывается обратно.
	local skin = Touch.skin(k, skip, nil, if k.big then 2.2 else nil)
	local push, before, R = Vector3.zero, nil :: number?, r + 0.15
	local function shove(t: number, p: Vector3): Vector3
		local dt = if before then clamp(t - before, 0, 0.05) else 1 / 60
		before = t
		push *= exp(-dt * 4)
		for _, q in o.free do
			if t > q[1] and t < q[2] then
				push *= exp(-dt * 12)
				return push
			end
		end
		skin.fresh(p + push, 2.4 * r + 0.5, true)
		local away = (p - k.path(t).at.Position) * V3(1, 0, 1)
		away = if away.Magnitude > 0.1 then away.Unit else V3(0, 0, -1)
		if p.Y > r + 0.4 then
			away = (away + V3(0, 0.6, 0)).Unit
		end
		for _ = 1, 2 do
			local most = 0
			for _, v in skin.list do
				local q = p + push - v
				if q:Dot(q) < R * R then
					local along = q:Dot(away)
					most = max(most, sqrt(max(0, along * along + R * R - q:Dot(q))) - along)
				end
			end
			push += away * min(most, 1.2 * r)
		end
		return push
	end
	-- Где мяч сейчас и как быстро летит: дело оборвут, и дальше он живёт сам.
	local seen: any = { t = nil, p = c, v = Vector3.zero, turn = CFrame.identity, size = Vector3.one, held = false }
	o.seen = seen
	local function note(t: number, p: Vector3, turn: CFrame, size: Vector3)
		local dt = if seen.t then t - seen.t else 0
		if dt > 0.004 and dt < 0.1 then
			local v = (p - seen.p) / dt
			seen.v = if v.Magnitude > 26 then v.Unit * 26 else v
		elseif dt ~= 0 then
			seen.v = Vector3.zero
		end
		seen.t, seen.p, seen.turn, seen.size, seen.held = t, p, turn, size, false
		for _, q in o.free do
			seen.held = seen.held or t > q[1] - 0.45 and t < q[2] -- и когда ещё летит на него: сядет, оттолкнётся
		end
	end
	-- Дело оборвали: мяч падает, катится домой и обходит зверя, а не пружинит к месту сквозь него. Зверь стоит на этом месте: мяч ждёт у его бока.
	local whole, spare = Touch.skin(k, nil, nil, if k.big and k.s ~= "yeti_king" then 1.6 else 1), if k.s == "yeti_king" and k.big then 1.5 elseif k.big then 1.2 else 0.35 -- точки шкуры редки: запас побольше, пока зверь рядом ходит
	local marks: { Vector3 }, side = {}, Vector3.zero
	local out, least = (c * V3(1, 0, 1)).Unit, if r > 2 then 0.5 else 0.15 -- least: до скольки мнётся
	local brow = {}
	for bone, text in Brow[k.s] or {} do
		local n = {}
		for q in string.gmatch(text, "%S+") do
			table.insert(n, (tonumber(q) or 0) / 10)
		end
		for i = 1, if k.rig.index[bone] then #n else 0, 3 do
			table.insert(brow, { k.rig.nodes[k.rig.index[bone]], V3(n[i], n[i + 1], n[i + 2]) })
		end
	end
	local pin = false
	local gone, all = 0, 0 -- gone: сколько он уже сам по себе, пока гладят, не считается: потом зверь пойдёт домой мимо мяча
	local function loose(dt: number): (boolean, CFrame, Vector3)
		dt = clamp(dt, 0, 0.05)
		gone += dt
		if all == 0 and (seen.t or 0) > (k.ended or k.long) - 0.1 and (seen.p - c).Magnitude < 0.1 and seen.v.Magnitude < 1 then -- доиграл сам: мяч уже дома и лежит
			return false, CFrame.identity, Vector3.one
		end
		if all == 0 then
			pin = seen.size.Y < 0.8 and seen.p.Y < r * seen.size.Y + 0.3 -- на снегу, а не сплющен ударом в воздухе
		end
		all += dt
		if k.info.pet.hold then
			gone = min(gone, 0.3)
		end
		local p, v = seen.p, seen.v
		local wide = r + spare
		local to = (c - p) * V3(1, 0, 1)
		local low = r * seen.size.Y
		local air = p.Y > low + 0.05
		v += (to * 12 - v * V3(1, 0, 1) * 6.5) * dt * (if air then 0.3 else 1)
		v -= V3(0, Kit.G * dt, 0)
		local was = p
		p += v * dt
		if p.Y < low then
			p = V3(p.X, low, p.Z)
			v = V3(v.X, if v.Y < -6 then -0.35 * v.Y else 0, v.Z)
		end
		local drop = k.info.pet.drop
		local early = seen.held and (all < 0.06 or drop ~= nil and not drop.walk and (drop.fly ~= nil or drop.t < drop.sink + 0.02)) -- ехал верхом: отталкивается от макушки, мяч под ним, а потом укатывается вперёд: зверь прыгает назад
		local fast = Vector3.zero
		local busy = drop ~= nil or gone < 2 or seen.size.Y < 0.75 or k.info.pet.go.Magnitude > 1 or to.Magnitude > r
		if busy then
			whole.fresh(nil, nil, nil, true) -- все точки: у каждой своя скорость, номера не должны съезжать
			local home = (k.info.pet.act.base * k.info.spot):Inverse()
			for _, x in brow do -- голова подробнее: ею он бьёт и ловит
				table.insert(whole.list, home * (x[1].world * (x[2] * k.rig.scale)))
			end
		end
		-- Точки, до которых он сейчас достаёт, и где они будут через миг: откатывается заранее, а не скачком, когда лапа уже в нём.
		local near, under, most, swing = {}, 0, 0, Vector3.zero
		local reach = (4 * r + 9) ^ 2
		for i, q in if busy then whole.list else {} do
			local mark = marks[i]
			marks[i] = q
			local far = p - q
			if far:Dot(far) > reach then
				continue
			end
			local go = if mark and dt > 0 then (q - mark) / dt else Vector3.zero
			go = if go.Magnitude > 220 then Vector3.zero else go
			for e = 0, 3 do
				local d = p - q - go * (0.033 * e)
				local ridden = (early or r < 2 and seen.size.Y < 0.75) and d.Y < -0.2 * r * seen.size.Y -- и пока примятый не расправился: под лапой не растёт
				if e == 0 and (ridden or d.Y < -0.5 * r and not air) then -- мнётся под лапами: сколько от верха целого шара до лапы
					local flat = d.X * d.X + d.Z * d.Z
					if flat < r * r then
						under = max(under, sqrt(r * r - flat) + max(p.Y, if air then 0 else r) - q.Y + 0.1)
					end
				end
				if ridden then
					continue
				elseif d.Magnitude < (if e == 0 then 4 * r else wide) then
					table.insert(near, d)
					if wide - d.Magnitude > most then
						most, swing = wide - d.Magnitude, go
					end
				end
			end
		end
		pin = pin and all < 0.6 and most > 1.0 * spare -- был зажат в лапах: лежит, пока они не разойдутся
		local hit = most > 0 and busy and not pin
		if hit then -- потом зверь уже на своём месте, а щупальца и хвосты в покое мяч не катают
			local best, way = 1e9, side
			for i = 0, 15 do
				local dir = V3(sin(i * pi / 8), 0, cos(i * pi / 8))
				local need, free = 0, false
				for _ = 1, 9 do -- до первого свободного места в эту сторону: выкатится из-под одной лапы, а там вторая
					local more = need
					for _, d in near do
						local along = d:Dot(dir)
						local off = along * along + wide * wide - d:Dot(d)
						if off > 0 and need + along > -sqrt(off) and need + along < sqrt(off) then
							more = max(more, sqrt(off) - along)
						end
					end
					if more - need < 0.01 then
						free = true
						break
					end
					need = more
				end
				local cost = need * (1.4 - 0.4 * dir:Dot(side)) * 300 / clamp(300 - swing:Dot(dir), 60, 400) + (if free then 0 else 2 * r) + min(4, max(0, 0.8 * c.Magnitude - (p + dir * need):Dot(out))) -- за спину зверю не катится: оттуда ему домой не пройти
				if cost < best then
					best, way = cost, dir
					fast = dir * need
				end
			end
			side = way
			most = 120 * dt
			if fast.Magnitude > most then
				fast = fast.Unit * most
			end
			p += fast
			if dt > 0 then
				local go = (p - was) / dt * V3(1, 0, 1)
				v = V3(0, v.Y, 0) + (if go.Magnitude > 9 then go.Unit * 9 else go)
			end
		end
		local far = (p - was) * V3(1, 0, 1)
		local turn = seen.turn
		if far.Magnitude > 1e-4 then
			turn = CFrame.fromAxisAngle(V3(far.Unit.Z, 0, -far.Unit.X), far.Magnitude / r) * turn
		end
		turn = turn:Lerp(CFrame.identity, 1 - exp(-dt * 3))
		local size = seen.size:Lerp(Vector3.one, if pin then 0 else 1 - exp(-dt * (if hit then 4 else 12)))
		if under > 0 then
			local down = clamp(1 - under / (2 * r), least, size.Y)
			p = V3(p.X, if air then p.Y else r * down, p.Z)
			size = V3(max(size.X, 1 + 0.4 * (1 - down)), down, max(size.Z, 1 + 0.4 * (1 - down)))
		end
		seen.p, seen.v, seen.turn, seen.size = p, v, turn, size
		local _, angle = turn:ToAxisAngle()
		local home = (p - c).Magnitude < 0.02 and v.Magnitude < 0.3 and abs(angle) < 0.02 and (size - Vector3.one).Magnitude < 0.01
		return not (home and not busy) and all < 120, CF(own:VectorToObjectSpace(p - c)) * (own.Rotation:Inverse() * turn * own.Rotation), size
	end
	k.freed = { Ball = loose }
	k:toy("Ball", function(t: number): (CFrame, Vector3?)
		local p, turn = o.at(t)
		local d = shove(t, p)
		if d.Magnitude > 1e-3 then
			p += d
			turn = CFrame.fromAxisAngle(V3(d.Z, 0, -d.X) / max(1e-3, (d * V3(1, 0, 1)).Magnitude), (d * V3(1, 0, 1)).Magnitude / r) * turn
		end
		local size = Vector3.one
		for _, q in o.dents do -- сплющило вдоль удара, раздало поперёк, качается
			local u = t - q[1]
			local amp = q[3] * (hill(u, -0.02, 0.05, 0.06, 0.18) - (if u > 0.12 then 0.5 * sin(30 * (u - 0.12)) * exp(-8 * (u - 0.12)) else 0))
			local d = own:VectorToObjectSpace(q[2])
			local along = V3(d.X * d.X, d.Y * d.Y, d.Z * d.Z)
			size *= Vector3.one + (Vector3.one - along) * amp * 0.4 - along * amp
		end
		local flat = if o.flat then o.flat(t) else 0
		if flat ~= 0 then
			size *= V3(1 + 0.4 * flat, 1 - flat, 1 + 0.4 * flat)
			p -= V3(0, r * flat, 0)
		end
		note(t, p, turn, size)
		return CF(own:VectorToObjectSpace(p - c)) * (own.Rotation:Inverse() * turn * own.Rotation), if size ~= Vector3.one then size else nil
	end)
	k.floor = k.flat
	return o
end

-- Дойти шагом, но не дольше срока.
local function walk(k: any, t: number, x: number, z: number, rate: number, most: number): number
	local s = k:last()
	local far = V3(x - s[2], 0, z - s[3]).Magnitude
	return k:go(t, x, z, 0, max(rate, far * 1.25 / (k.body.speed * 0.62 * most)))
end
-- Сколько места сзади, не больше far.
local function room(k: any, from: number, far: number): number
	while far > 0.4 and not Kit.free(k.info, 0, from + far, 0) do
		far -= 0.5
	end
	return from + max(0, far)
end

---------------------------------------------------------------------------
-- Чеканит: поддел, раз, два, три, всё выше, последний поймал на нос и держит, как тюлень
---------------------------------------------------------------------------
-- Где встать щиколотке за шаром, чтобы пальцы легли на него в миг удара, а не проткнули и не промахнулись. y: щиколотка над серединой шара.
-- Пальцы бьющей лапы, какими они будут в этом кадре: кости прошлого кадра плюс их ход. Отдаёт, на сколько сдвинуть шар, чтобы они легли на него, а не вошли.
local UP = V3(0, 0.35, -1).Unit
local function toesOf(k: any, leg: any, r: number): (Vector3, number, boolean) -> number
	local bones = {}
	for i = max(1, #leg.bones - 2), #leg.bones do
		if leg.bones[i] ~= "" then
			table.insert(bones, leg.bones[i])
		end
	end
	local skins = {}
	for _, b in bones do
		table.insert(skins, Touch.skin(k, nil, "^" .. b .. "$", 0.9))
	end
	local old: { { Vector3 } }, go: { { Vector3 } }, at = {}, {}, -1
	return function(p: Vector3, now: number, gone: boolean): number
		local far = 0
		if now ~= at then
			at = now
			for i, s in skins do
				s.fresh()
				local was, step = old[i], {}
				for j, v in s.list do
					step[j] = if was and was[j] and (v - was[j]).Magnitude < 7 then v - was[j] else Vector3.zero
				end
				old[i], go[i] = table.clone(s.list), step
			end
		end
		for i, list in old do
			for j, v in list do
				local step = go[i][j]
				for e = 0, if gone then 2 else 4 do -- до удара лапа ещё разгоняется
					local q = p - v - step * (0.5 + 0.5 * e)
					local along = q:Dot(UP)
					local off = r * r - q:Dot(q) + along * along
					if off > 0 and along < r and q:Dot(q) < r * r then
						far = max(far, sqrt(off) - along)
					end
				end
			end
		end
		return far
	end
end
local function foot(k: any, leg: any, r: number, y: number, was: number): number
	local far = -99
	local last = leg.bones[#leg.bones]
	if last == "" then
		last = leg.bones[#leg.bones - 1]
	end
	local skip = {}
	for name in k.rig.index do
		if name ~= last and not string.find(name, "Finger") then
			table.insert(skip, "^" .. name .. "$")
		end
	end
	for _, v in Touch.home(k, skip) do
		local q = v - leg.a
		if abs(q.X) < 0.4 * k.len + 0.4 then
			q = A(-0.3, 0, 0) * q
			local d2 = r * r - q.X * q.X - (y + q.Y) ^ 2
			if d2 > 0 then
				far = max(far, sqrt(d2) - q.Z)
			end
		end
	end
	return if far > 0 then far - 0.95 * r else was
end
-- На сколько вперёд выгнуть первый подлёт, чтобы шар обошёл морду и лоб, а не прошёл сквозь них. at: где стоит зверь.
local function around(k: any, q: any, r: number, at: Vector3, drop: boolean?): number
	local body = Touch.home(k, { "Leg", "Tail", "Wing", "Tent", "Fin", "Arm", "Fingers", "Trunk" })
	if k.s == "void_tarasque" then -- Bow.slant повернёт его вокруг вещи в одну или другую сторону
		local pivot = (V3(q.from.X, 0, q.from.Z) - at) * 0.75
		local both = {}
		for _, a in { 0.52, -0.52 } do
			for _, v in body do
				table.insert(both, pivot + A(0, a, 0) * (v - pivot))
			end
		end
		body = both
	end
	local out = 0
	while out < 0.5 * k.h + 2 * r do
		Kit.breathe()
		local clear = true
		for i = if drop then 5 else 2, 9 do
			local w = i / 10
			local p = q.from:Lerp(q.to, w)
			p = V3(p.X, q.from.Y + q.v * w * q.time - 0.5 * Kit.G * (w * q.time) ^ 2, p.Z - out * hill(w, 0, 0.4, 0.7, 1)) - at
			for _, v in body do
				local d = p - v
				if d.Z > -0.1 * r and d.Z < 9 * r and abs(d.X) < r and abs(d.Y) < r or d:Dot(d) < 1.2 * r * r then
					clear = false
					break
				end
			end
			if not clear then
				break
			end
		end
		if clear then
			break
		end
		out += 0.4 * r
	end
	return out + (if k.s == "void_tarasque" and out > 0 then 2.4 else 0) -- морда ещё доворачивается
end
local function keepy(k: any, o: Ball, point: string): any
	local r, c = o.r, o.c
	local t = k:notice(true)
	local tip = if k.air then k:now(point) else k:tip(point)
	local horns = k.kind == "hoof" or k.s == "lava_babirusa" or k.s == "frost_narwhal"
	local crown = point == "brow"
	local TILT, CURL, NAUT = 0.5, 1.4, 1.2
	local tilt = if k.s == "candy_kraken" then TILT elseif point ~= "nose" then 0.25 elseif horns then 1.3 else 0.8 -- мяч лежит спереди и сверху
	local high = max(tip.Y * (if point == "nose" or crown then 0.96 else 0.8), 1.8)
	local thick = if point == "trunk" and r > 2 then (if k.big then 2 else 0.5) else 0 -- хобот толстый: у большого мяча касается боком, а не серединой
	local low = V3(c.X, max(0.7, r * 0.55), c.Z + r * 0.9 + thick)
	local puff = k.air or k.s == "prism_mantis" or k.s == "phoenix" and k.big -- клешнёй и когтем под ком не подлезть: дуют и хлопают крыльями
	local leg = if #k.legs >= 2 and not puff and k.kind ~= "tent" and point ~= "trunk" then k:front(k.dir) else nil
	local x, z, on, footing = c.X, 0, 0, 0
	if puff then -- дунул под него: ком подскочил на воздухе прямо к носу
		z = c.Z + r + 0.6 + 0.03 * k.h - tip.Z + (if k.s == "crystal_nautilus" then 0.75 * k.rig.scale else 0) -- щупальца торчат вперёд морды: не в мяч
		on = t + 0.8
		if k.air then
			k:wait(t)
			k:glide(on - 0.3, x, max(-0.25 * k:room(), min(0, r * 1.2 - tip.Y)), z)
		else
			on = walk(k, t - 0.15, x, z, 0.9, 0.8) + 0.45
		end
		k:pose(on - 0.6, on - 0.16, on - 0.1, on + 0.02, { neck = 0.16, head = 0.12, chest = 0.14, pitch = 0.08, tail = 0.3, spread = 0.5, ears = 0.4 })
		k:pose(on - 0.1, on + 0.03, on + 0.16, on + 0.35, { neck = -0.14, head = -0.1, jaw = -0.6, chest = -0.06, pitch = -0.07, ears = -0.6, beat = 0.6 })
		k:cue(on - 0.05, "gust", 0.8)
		Touch.burst(k, on - 0.03, V3(c.X, 0.4, c.Z + 0.8 * r), "snow", 8, 1.1)
		Touch.burst(k, on, V3(c.X, 0.4, c.Z + 0.5 * r), "crumb", 7, 1)
		if k.air then
			k:glide(on + 0.35, x, 0, z)
		end
	elseif leg then -- подкинул ступнёй
		x = c.X - leg.a.X * 0.6
		z = c.Z + r + 0.3 * k.len + max(0, k.foot.front - k.foot.toe) * 0.5 - k.foot.front
		local fist = 0
		if k.s == "yeti_king" then -- кулаки и лоб далеко впереди плеч: встаёт так, чтобы мяч был перед ними
			local ahead = Touch.front(k, 2.2 * r, if k.big then 9 else 4)
			z = max(z, c.Z + r + 0.35 - ahead)
			fist = 0.8 * (leg.a.Z - ahead) -- мяч подбивают пальцы, а не запястье
		end
		if k.s ~= "yeti_king" then -- подбивают пальцы: у великана лапа выступает далеко вперёд щиколотки
			for _, v in Touch.home(k, { "Head", "Jaw", "Neck", "Body", "Tail", "Wing", "Horn", "Mane", "Arm" }) do
				if v.Y < 2 * r and abs(v.X - leg.a.X) < 0.2 * k.len + 0.5 then
					fist = max(fist, leg.a.Z - v.Z)
				end
			end
			local toe = k.foot.front - k.foot.toe
			fist = max(toe, min(0.7 * fist, 0.3 * k.len))
			z += fist - toe
			if k.kind == "heavy" or k.kind == "low" then -- лоб впереди лап: мячу не в лоб
				z = max(z, c.Z + r + 1 - Touch.front(k, 2.2 * r, 4))
			end
		end
		fist = foot(k, leg, r, min(0.5 * r, 0.3 * k.len) + leg.a.Y - r, fist)
		footing = fist
		on = max(t + 0.35, walk(k, t - 0.15, x, z, 0.9, 0.8) + 0.4)
		k:paw(leg, on - 0.36, on + 0.42, {
			{ on - (if k.big then 0.2 else 0.12), V3(c.X, 0.22 * k.len, max(z + leg.a.Z + 0.4 * k.len, c.Z + r + fist)), 0.5 }, { on, V3(c.X, min(0.5 * r, 0.3 * k.len), c.Z + r * 0.95 + fist), -0.3, hit = true }, { on + (if k.big then 0.18 else 0.12), V3(c.X, 0.45 * k.len, c.Z + r * 0.75 + fist), -0.7 },
		})
		if k.s == "void_tarasque" or k.s == "grove_tortoise" and k.big then -- морда нависает над мячом: задирает её до пинка
			k:pose(on - 1.0, on - 0.6, on + 0.35, on + 0.65, { slide = 0.02, neck = 0.3, head = 0.16, ears = 0.4 })
		else
			k:pose(on - 0.34, on - 0.12, on - 0.05, on + 0.12, { slide = 0.03, neck = -0.14, head = -0.06, ears = 0.4, pitch = -0.02 })
		end
		k:pose(on - 0.04, on + 0.08, on + 0.12, on + 0.3, { slide = -0.02, neck = 0.1, pitch = 0.05, tail = 0.4 })
	else
		_, z = Bow.stand(k, point, V3(c.X, low.Y, low.Z), 0, 0.85)
		if #k.legs > 0 then
			z = max(z, c.Z + r * 0.55 + 0.3 - min(0, k.foot.toe))
		end
		on = max(t + 0.35, walk(k, t - 0.15, c.X, z, 0.9, 0.8) + 0.12)
	end
	local spot = V3(x, high, z + tip.Z - 0.1) -- где нос встречает мяч
	local dir = V3(0, cos(tilt), -sin(tilt))
	local seat = dir * (if point == "nose" then Touch.clear(k, k:tip(point), dir, r, r + 0.4 * k.h) + (if k.s == "toxic_hydra" and k.big then 0.7 else 0) elseif k.kind == "tent" then r + (if k.s == "candy_kraken" then CURL + 0.25 else NAUT + 0.25) * k.rig.scale else r) -- мяч лежит на завитке, а не продет сквозь него
	if crown then -- ком насаживается на ледяной шип
		seat = V3(0, -0.1 * r, 0)
	end
	local hits = {}
	-- Бьёт всем телом: подскакивает к мячу, туда и сюда вбок, и мяч ходит за ним. sides: где стоит между ударами.
	local still = crown or k.s == "phoenix" and k.big -- у большого феникса крылья до снега: стоит и хлопает
	local wide = 0
	if not still then
		for _, q in if k.air then { 0.3, 0.2, 0.1 } else { 0.22, 0.12 } do
			if wide == 0 and Acts.open(k, V3(x, 0, z), V3(x + q * k.h, 0, z), 0) and Acts.open(k, V3(x, 0, z), V3(x - q * k.h, 0, z), 0) then
				wide = (if k.air then min(q * k.h, 1.5) else q * k.h) * k.dir -- летучего на большой мах дёргало бы
			end
		end
	end
	local SIDES = { 0, wide, 0, -wide, 0, wide, 0 }
	local function high2(n: number): number -- на сколько подлетает мяч после удара n
		return (1.3 + 0.75 * n) * (1 + 0.02 * k.h)
	end
	local function gap(n: number): number
		return 2 * sqrt(2 * high2(n) / Kit.G)
	end
	local sink, keep = 0.1, k.body.sink
	local airy = clamp(sqrt(8 * 0.2 * k.h / Kit.G), 0.2, if k.kind == "heavy" then 0.26 else 0.36)
	local function rise(i: number): (Vector3, number) -- где тело в миг удара i и сколько длится подскок
		if still then
			return Vector3.zero, 0
		end
		if k.air then
			return V3(if i % 2 == 1 then wide else -wide, min(0.2 * k.h, 1) * min(1, 0.4 + 0.2 * i), 0), 0
		end
		local time = max(0.18, min(airy, gap(i - 1) - sink - 0.02, if i > 1 then gap(i - 2) - sink - 0.02 else 9))
		return V3((SIDES[i] + SIDES[i + 1]) / 2, Kit.G * time * time / 8, 0), time
	end
	local first0 = rise(1)
	local at = o.fly(on, spot + seat + first0, if crown then 4 + 0.1 * k.h elseif k.big then 2.5 + 0.08 * k.h else 1 + 0.06 * k.h, 0.3)
	o.legs[#o.legs].out = around(k, o.legs[#o.legs], r, V3(x, 0, z))
	table.insert(hits, { at, 0 })
	o.dent(on, V3(0, 1, 0.6), 0.12)
	k:cue(on, "thud", 0.4)
	local flyTo, until2, n = at, k.long - 2.4, 0
	while n < 5 do
		local up = high2(n)
		local time = 2 * sqrt(2 * up / Kit.G)
		if crown or at + time > until2 and n >= 2 then
			break
		end
		n += 1
		local dx = (if n % 2 == 1 then k.dir else -k.dir) * 0.05 * k.h * min(1, 0.4 * n)
		o.dent(at, V3(0, 1, 0), 0.12)
		k:cue(at, "peck", 0.5 + 0.1 * n)
		at = o.fly(at, spot + seat + V3(dx, 0, 0) + rise(n + 1), up, 0.5)
		table.insert(hits, { at, dx })
	end
	local catch = at
	local hold = if crown then max(catch + 0.95, min(k.long - 1.5, k.full - 0.3 - (if k.big then 1.1 else 0.8) - 2.1 * V3(x, 0, z).Magnitude / k.body.speed * (if k.big then 1.7 else 1))) else catch + 0.95
	if k.air then -- ныряет между ударами
		for i, q in hits do
			local p = rise(i)
			local was = if i > 1 then hits[i - 1][1] else on
			if i > 1 or (was + q[1]) / 2 > k:last()[1] + 0.25 then -- перед первым ударом он ещё всплывает от броска: на нырок остаётся кадра три, и тело дёргалось
				k:glide((was + q[1]) / 2, x + (if i > 1 then (p.X + rise(i - 1).X) / 2 else 0), -min(0.12 * k.h, 0.3 * k:room(), 0.7), z)
			end
			k:glide(q[1], x + p.X, p.Y, z)
		end
		local w = if rise(#hits).X > 0 then -abs(wide) else abs(wide)
		k:glide(catch + 0.45, x + w, 0, z)
		local bank = clamp(0.5 * k:room() / k.h, 0.05, 0.22)
		for i, q in hits do -- кренится в сторону, куда несёт
			local was, way = if i > 1 then hits[i - 1][1] else on, if rise(i).X > 0 then 1 else -1
			k:pose(was + 0.02, (was + q[1]) / 2, (was + q[1]) / 2 + 0.05, q[1] + 0.08, { roll = -bank * way, whip = 0.6 * way, tail = 0.4 })
		end
	elseif not still then
		k.body.sink = sink
		for i, q in hits do
			local _, time = rise(i)
			if q[1] - time / 2 - sink > k:last()[1] - 0.02 then
				k:leap(q[1] - time / 2 - sink, x + SIDES[i + 1], z, 0, Kit.G * time * time / 8, 0)
			end
		end
		local time = min(airy, 0.28) -- поймал: перескакивает под мячом, чтобы не уронить
		local a = if SIDES[#hits + 1] ~= 0 then -SIDES[#hits + 1] else wide
		for i, w in { a, 0 } do
			local down = k:leap(catch + 0.26 + (i - 1) * 0.36, x + w, z, 0, Kit.G * time * time / 8, 0)
			k:cue(down, "thud", 0.25)
		end
		k.body.sink = keep
	end
	local function body(now: number): Vector3 -- на сколько тело ушло от места, где встало
		if still or now < on then
			return Vector3.zero
		elseif not k.path then -- сцена ещё складывается: спрашивают только про поимку и конец
			return if now < hold - 0.01 then rise(#hits) else Vector3.zero
		end
		return k.path(now).at.Position - V3(x, 0, z)
	end
	local function nose(now: number): Vector3
		local dx, y = 0, 0
		for i, q in hits do
			local before = if i > 1 then hits[i - 1] else { on, 0 }
			if now >= before[1] and now < q[1] then
				local u = (now - before[1]) / (q[1] - before[1])
				dx = before[2] + (q[2] - before[2]) * ease(u)
				y = -0.06 * k.h * hill(u, 0, 0.35, 0.6, 1) -- присел перед ударом, выпрямился в удар
			end
		end
		if now >= catch then
			local u = now - catch
			dx = hits[#hits][2] * (1 - ease(u / 0.5)) + 0.03 * k.h * sin(5.2 * u) * ease(u / 0.4)
			if crown then
				dx = 0.09 * k.h * k.dir * sin(2 * pi * (u - 0.76) / 0.48) * hill(now, catch + 0.7, catch + 0.85, hold - 0.45, hold - 0.25)
			end
			y = -0.045 * k.h * sin(18 * u) * exp(-7 * u)
		end
		local off = Vector3.zero
		if now > hold and k.kind == "tent" then -- отдал и убрал щупальце вбок: мяч падает мимо
			off = V3(0.22 * k.dir, 0.02, 0.08) * k.h * (if k.s == "crystal_nautilus" then 0.55 else 1) * ease((now - hold) / 0.3)
		end
		return spot + V3(dx, y, 0) + off + body(now)
	end
	if not leg and not puff then
		k:touch(point, on - 0.5, on - 0.3, on, if point == "trunk" then on + 0.35 else on + 0.01, function(now: number): Vector3 -- сзади по снегу под низ шара, и вверх
			local u = ease((now - on + 0.32) / 0.32)
			return low + V3(0, -0.3 + 0.5 * ease((now - on + 0.12) / 0.12), (0.75 * r + 0.3) * (1 - u))
		end, 1.3)
	end
	k:touch(point, if leg or puff then flyTo - 0.3 elseif point == "trunk" then min(on + 0.14, flyTo - 0.2) else on - 0.02, flyTo - 0.06, hold + (if k.kind == "tent" then 0.55 else 0), hold + (if k.kind == "tent" then 1 else 0.35), nose, 0.95)
	-- Держит: мяч едет вместе с носом.
	o.legs[#o.legs].to = nose(catch) + seat
	local before = o.at
	local where, slip = (Points :: any)[k.s][point], Vector3.zero -- slip: на сколько настоящий шип разошёлся с задуманным
	-- Лапа великана быстрая: мяч трогается, когда до него правда дошла щиколотка, кадром раньше или позже, а прилетает в тот же миг.
	local toes, gone, lead, last = if leg and k.big then toesOf(k, leg, r + (if k.s == "inferno_dragon" then 1.4 else 0.2)) else nil, nil :: number?, 0, 0
	local first = hits[1][1]
	o.at = function(real: number): (Vector3, CFrame)
		local now = real
		local free = false
		if toes and real > on - 0.6 and real < first then
			local ready = real > on - (if k.s == "void_tarasque" then 0.34 else 0.14)
			local need = toes(c, real, false)
			if not gone and (ready and need > 0 or real > on + 0.1) then
				gone = real
			end
			now = if gone then on + (real - gone) * (first - on) / max(0.05, first - gone) else min(real, on - 1e-3)
			free = gone ~= nil
		end
		local p, turn = before(now)
		if free and toes then
			lead = max(lead * exp(-6 * clamp(real - last, 0, 0.05)), 0)
			lead = max(lead, toes(p, real, true))
			p += UP * lead * (1 - ease((real - first + 0.12) / 0.12))
		end
		last = real
		if crown and now >= catch then
			if now < hold then
				local bone = k.rig.nodes[k.rig.index[where[1]]].world * (V3(where[2], where[3], where[4]) * k.rig.scale)
				slip = (k.info.pet.act.base * k.info.spot):Inverse() * bone + seat - nose(now)
			end
			local ok = ease((now - catch) / 0.08) * (1 - ease((now - hold) / 0.25))
			return (if now < hold then nose(now) else p) + slip * ok + V3(0, 0.5 * (1 - ease((now - catch) / 0.12)), 0) * (if now < hold then 1 else 0), turn
		end
		if now >= catch and now < hold then
			p = nose(now) + V3(r * sin(0.12 * sin(5.2 * (now - catch) + 0.9)) * ease((now - catch) / 0.2), seat.Y, seat.Z)
			turn = A(0, 3 * (now - catch), 0) * turn
		end
		return p, turn
	end
	local loose = k.s ~= "crystal_nautilus"
	if not loose then -- верхние щупальца распахнуты, мяч сидит между ними
		k:raw(function(now: number, out: { [string]: Vector3 })
			local f = 1.4 * hill(now, on, on + 0.3, hold - 0.05, hold + 0.25)
			if f ~= 0 then
				out.TentCL, out.TentCR = V3(f, 0.4 * f, 0), V3(f, -0.4 * f, 0)
				out.TentCL2, out.TentCR2 = V3(f, 0, 0), V3(f, 0, 0)
			end
		end)
	end
	for _, q in hits do -- приседает и встречает мяч всем телом
		k:pose(q[1] - 0.26, q[1] - 0.13, q[1] - 0.1, q[1] - 0.02, { lift = -0.05, pitch = -0.04, ears = 0.2 })
		k:pose(q[1] - 0.09, q[1], q[1] + 0.03, q[1] + 0.2, { neck = 0.16, head = 0.12, pitch = 0.08, lift = 0.04, ears = 0.7, beat = 0.35, spread = loose and 0.4 or 0, tail = 0.4, roll = 0.05 * k.dir })
	end
	if crown then -- сел на шип. Где ком? Мотает головой, а он сидит; кивнул изо всех сил, и слетел
		table.insert(o.free, { catch - 0.12, hold + 0.12 })
		o.dent(catch, V3(0, 1, 0), 0.3)
		k:cue(catch, "peck", 1)
		k:pose(catch - 0.02, catch + 0.07, catch + 0.12, catch + 0.4, { neck = -0.16, lift = -0.05, shut = 1, ears = -0.8 })
		k:pose(catch + 0.4, catch + 0.55, catch + 0.7, catch + 0.85, { tilt = 0.35 * k.dir, jaw = -0.25 })
		local n = math.floor((hold - 0.35 - catch - 0.8) / 0.24)
		for i = 0, n - 1 do
			local a, d = catch + 0.8 + 0.24 * i, if i % 2 == 0 then k.dir else -k.dir
			k:pose(a - 0.04, a + 0.08, a + 0.12, a + 0.26, { chestY = 0.22 * d, roll = 0.1 * d, shift = 0.03 * d, tilt = -0.2 * d, jaw = -0.3 })
		end
	end
	k:pose(catch, catch + 0.15, hold - 0.1, hold + 0.1, { neck = 0.12, head = 0.14, tail = 0.35, ears = -0.3, spread = loose and 0.7 or 0, arms = loose and 0.5 or 0 })
	k:curve(catch, hold, "roll", function(now: number): number
		return 0.09 * sin(5.2 * (now - catch) - 0.6) * hill(now, catch, catch + 0.3, hold - 0.2, hold)
	end)
	k:curve(catch, hold, "shift", function(now: number): number
		return 0.03 * sin(5.2 * (now - catch) - 0.3) * hill(now, catch, catch + 0.3, hold - 0.2, hold)
	end)
	-- Стряхнул на место.
	table.insert(o.legs, { a = hold - 1e-3, time = 1e-3, from = nose(hold) + seat, to = nose(hold) + seat, how = "soft" })
	local drop = o.fly(hold, c - V3(0, 0, 0.6), 0.9 + 0.04 * k.h)
	o.home()
	if not crown and k.kind ~= "tent" then -- и вниз мимо длинной морды
		o.legs[#o.legs].out = min(1.5 * r, around(k, o.legs[#o.legs], r, V3(x, 0, z), true))
	end
	k:pose(hold - 0.2, hold - 0.08, hold - 0.05, hold, { neck = -0.06, lift = -0.04 }) -- присел и подбросил от себя, голова назад: мяч падает мимо морды
	k:pose(hold - 0.02, hold + 0.1, drop - 0.05, drop + 0.25, { neck = 0.22, head = 0.08, slide = 0.04, lift = 0.01 })
	o.dent(drop, V3(0, 1, 0), 0.28)
	local two
	if k.joke then -- мяч отскочил ему в лоб
		local crown = k:tip("brow")
		local bonk = o.fly(drop + 0.02, V3(x, crown.Y * 0.94 + r * 0.6, z + crown.Z - r * 0.8), 0.8 + 0.03 * k.h, 1)
		o.dent(bonk, V3(0, 0.5, 1), 0.2)
		k:cue(bonk, "peck", 1)
		k:pose(bonk - 0.01, bonk + 0.07, bonk + 0.16, bonk + 0.6, { neck = 0.26, head = 0.14, pitch = 0.07, slide = 0.04, ears = -0.9, shut = 1, jaw = -0.2, tail = 0.5 })
		two = o.fly(bonk, c, 0.5)
		k:cue(two, "thud", 0.4)
	else
		two = o.fly(drop + 0.02, c, 0.5)
	end
	o.home()
	o.dent(two, V3(0, 1, 0), 0.12)
	k:cue(drop, "thud", 0.6)
	k:snow(drop, V3(c.X, 0.1, c.Z), r, 0.4)
	k:look(on - (if k.s == "void_tarasque" or k.s == "grove_tortoise" and k.big then 0.95 else 0.45), "", 0) -- рога и клюв не метут по мячу, пока он в воздухе
	k:look(drop + (if k.big then 0.4 else -0.05), "thing", 0.9) -- у большого морда над самым мячом: сперва пусть отскачет
	k:pose(drop + 0.05, drop + 0.2, drop + 0.4, drop + 0.7, { neck = 0.2, chest = 0.05, tail = 0.5, ears = 0.4 })
	k:finish(if crown then hold + 0.3 elseif k.joke then two - 0.05 else drop + 0.3)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Из лапы в лапу, как кошка с клубком, всё быстрее. Прыгнул на него, а он выскользнул и упал сверху
---------------------------------------------------------------------------
local function bat(k: any, o: Ball): any
	local r, c = o.r, o.c
	local t = k:notice(true)
	local f, l = k:front(1), k:front(-1)
	local toe = k.foot.front - k.foot.toe -- от середины стопы до когтей
	local z = c.Z + max(0.5 * k.len, r + toe + 0.25) - k.foot.front
	local on = max(t + 0.3, walk(k, t - 0.15, c.X, z, 0.9, 0.7) + 0.3)
	local wide = max(0.9, min(1.7, k.foot.wide))
	local hits = {}
	local a, side = on, k.dir
	local pace = 0.46 + 0.006 * k.h
	while (a < k.long - 2.9 or #hits < 3) and #hits < 7 do
		table.insert(hits, { a, side })
		a += pace
		pace = max(0.3, pace * 0.9)
		side = -side
	end
	for i, q in hits do -- первый удар с места, дальше ком ходит от лапы к лапе
		local next = hits[i + 1]
		o.roll(q[1], if next then next[1] - q[1] - 0.02 else 0.4, V3(if next then c.X - q[2] * wide * 0.62 else c.X, r, c.Z), if next then "kick" else "soft")
		o.dent(q[1], V3(1, 0, 0), 0.1)
		k:cue(q[1], "peck", 0.5)
		k:pose(q[1] - 0.2, q[1] - 0.05, q[1] + 0.05, q[1] + 0.24, { shift = 0.04 * q[2], roll = 0.1 * q[2], chestY = 0.2 * q[2], lift = -0.03, tail = 0.3 })
	end
	for s, leg in { [1] = f, [-1] = l } do
		for i, q in hits do
			if q[2] == s then
				local x0 = if i == 1 then c.X else c.X + s * wide * 0.62
				local hit = V3(x0 + s * (r + 0.15), r * 0.9, c.Z)
				k:paw(leg, q[1] - 0.26, q[1] + 0.26, { { q[1] - 0.1, hit + V3(s * 0.8, 0.9, 0.3), -0.5 }, { q[1], hit, -0.3, hit = true }, { q[1] + 0.09, hit + V3(-s, -0.1, 0), 0.1 } })
			end
		end
	end
	k:curve(on - 0.3, a, "look", function(now: number): number
		return -0.14 * (o.at(now).X - c.X) * hill(now, on - 0.3, on, a - 0.2, a)
	end)
	k:pose(on - 0.4, on - 0.1, a - 0.2, a, { neck = -0.2, head = -0.05, lift = -0.05, ears = 0.6 })
	-- Прицелился, прыгнул двумя лапами: ком выстрелил вверх.
	local final = hits[#hits][1] + 0.42
	k:curve(final - 0.1, final + 0.35, "roll", function(now: number): number
		return 0.07 * sin(24 * (now - final)) * hill(now, final - 0.05, final + 0.05, final + 0.2, final + 0.3)
	end)
	k:pose(final - 0.1, final + 0.08, final + 0.26, final + 0.4, { lift = -0.1, neck = -0.1, ears = -0.5, pitch = -0.05, tail = 0.5 })
	local land = k:leap(final + 0.2, c.X, z - 0.3, 0, 1 + 0.07 * k.h, 0)
	k:pose(land - 0.22, land - 0.08, land - 0.02, land + 0.2, { pitch = -0.12, neck = -0.1, F = { 0.25, -0.5, 0.3 } })
	k:cue(land, "thud", 0.7)
	local crown = k:tip("brow")
	local headAt = V3(c.X, crown.Y * 0.88 + r, z + crown.Z)
	o.dent(land - 0.02, V3(0, 1, 0), 0.3)
	local bonk = o.fly(land, headAt, max(2, 5.5 + 0.15 * k.h - headAt.Y), 1.5)
	k:pose(land + 0.05, land + 0.2, bonk - 0.3, bonk - 0.12, { neck = -0.18, head = -0.12, look = 0.35 * k.dir, lift = -0.05 }) -- ищет под лапами
	k:look(land, "", 0)
	k:cue(bonk, "peck", 1)
	o.dent(bonk, V3(0, 1, 0), 0.2)
	k:pose(bonk - 0.01, bonk + 0.06, bonk + 0.12, bonk + 0.5, { neck = -0.24, lift = -0.09, ears = -0.9, shut = 1, tail = 0.8, jaw = -0.2 })
	local down = o.fly(bonk, c, 1.1)
	o.home()
	o.dent(down, V3(0, 1, 0), 0.2)
	k:cue(down, "thud", 0.4)
	k:look(down, "thing", 0.95)
	k:pose(bonk + 0.35, bonk + 0.5, bonk + 0.8, bonk + 1.05, { tilt = 0.35 * k.dir, neck = 0.08 })
	k:finish(bonk + 0.5)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Едет верхом: залез, перебирает лапами, мяч под ним ходит вперёд и назад
---------------------------------------------------------------------------
local function ride(k: any, o: Ball, hug: boolean?): any
	local r, c, home = o.r, o.c, o.c
	local t = k:notice(true)
	local still = r < 2
	if still then -- на макушке кома рукавичка: толкнул вбок, она ушла на ось и под лапы больше не попадает
		local d = if Kit.free(k.info, c.X + k.dir * r * pi / 2, c.Z - k.foot.mid, 0) then k.dir else -k.dir
		local on = max(0.4, t + 0.15)
		k:touch("nose", on - 0.3, on, on + 0.02, on + 0.3, c + V3(-d * r * 0.7, 0.35 * r, r * 0.6), 0.95)
		k:pose(on - 0.12, on - 0.01, on + 0.02, on + 0.2, { look = -0.2 * d, neck = -0.05, slide = -0.02 })
		c += V3(d * r * pi / 2, 0, 0)
		k:cue(on, "peck", 0.4)
		t = o.roll(on, 0.5, c, "kick") - 0.12
	end
	-- Лапы собраны на макушке. Стоит на столько ниже верха, на сколько шар под ними уже скруглился.
	local fit = clamp(0.5 * r / max(0.1, k.foot.half, k.foot.wide), 0.25, 1)
	local drop = r - sqrt(r * r - min(0.8 * r, fit * V3(k.foot.wide, 0, k.foot.half).Magnitude) ^ 2)
	local top = 2 * r - 0.85 * drop + (if still then -0.28 elseif k.s == "sand_moloch" then 1 elseif k.s == "storm_wolf" then 0.35 elseif k.s == "shroom_armadillo" then 0.12 else 0) -- ноги толстые: корпус выше, чтобы бедро не лежало в мяче
	local on = k:leap(max(0.4, t), c.X, c.Z - k.foot.mid, top, (if k.s == "ember_tarsier" and not still then 2.8 else 1.2) + 0.06 * k.h, 0)
	local off = max(on + 1.4, k.long - (if hug then 3.3 else 1.7))
	local w = 2 * pi * (if k.fan then 0.62 else 0.55)
	local reach = min(1.5, 0.45 * r) * (if k.fan then 1.25 else 1)
	local function drift(now: number): Vector3
		local s = hill(now, on + 0.1, on + 0.9, off - 0.5, off - 0.05)
		return V3(if still then 0 else 0.35 * reach * sin(w * 0.5 * (now - on) + 1) * s, 0, reach * sin(w * (now - on)) * s)
	end
	o.drift = drift
	table.insert(o.free, { on - 0.2, off + 0.04 })
	o.dent(on, V3(0, 1, 0), min(0.2, 0.08 + 0.008 * k.h))
	k:cue(on, "thud", 0.5)
	local function shape(p: Vector3, x: number, z: number): number -- верх шара
		local d2 = (x - p.X) ^ 2 + (z - p.Z) ^ 2
		local own = if still then r - 0.28 else r -- ком лепленый, гранями: ниже круглого
		return if d2 < own * own then p.Y + sqrt(own * own - d2) else 0
	end
	-- Перебирает лапами: стоящая едет вместе с поверхностью, другая переступает ей навстречу.
	local beat = if #k.legs == 2 then 0.36 else 0.44
	local sole = if still then 0 elseif k.s == "sand_moloch" then 0.3 else 0 -- ступня плашмя: на крутом боку пятка уходила в мяч
	for i, l in k.legs do
		local own = V3(l.a.X * fit, 0, (l.a.Z - k.foot.mid) * fit)
		local shift = if (l.side > 0) == (l.front or #k.legs == 2) then 0 else 0.5
		local function put(n: number): (number, number, Vector3) -- шаг номер n: когда встала, когда сняла, половина пути за опору
			local a = on + (n + shift) * beat
			return a, a + 0.62 * beat, (drift(a + 0.62 * beat) - drift(a)) / 2
		end
		local function foot(now: number): Vector3
			local n = math.floor((now - on) / beat - shift)
			local a, b, half = put(n)
			local rel, up
			if now <= b or now > off - 0.12 then
				rel, up = drift(min(now, b)) - drift(a) - half, 0
			else
				local _, _, next = put(n + 1)
				local u = (now - b) / (0.38 * beat)
				local calm = hill(now, on + 0.1, on + 0.35, off - 0.45, off - 0.2)
				rel, up = half:Lerp(-next, ease(u)), 0.17 * k.len * sin(pi * u) * calm
			end
			local p = o.at(now)
			local x, z = p.X + own.X + rel.X, p.Z + own.Z + rel.Z
			return V3(x, max(shape(p, x, z), p.Y + 0.5 * r) + up + sole, z)
		end
		local tilt = (if k.s == "sand_moloch" then -0.5 else -0.7) * own.Z / r
		k:paw(l, on - 0.16, off + 0.2, { { on - 0.01, foot, tilt }, { off, foot, tilt } })
		local _ = i
	end
	k.floor = function(): number
		return top
	end
	k.dip = function(x: number, z: number, now: number): number
		local q = k.info.spot:Inverse() * V3(x, 0, z)
		o.cut = o.cut or now <= -0.99
		if o.cut and o.seen.held then -- дело оборвали (YardLife спрашивает секунду -1): опора под ним всё ещё мяч, а не снег сквозь него
			local d2 = (q.X - o.seen.p.X) ^ 2 + (q.Z - o.seen.p.Z) ^ 2
			return if d2 < 9 * r * r then top - r - sqrt(max(0.3 * r * r, r * r - 0.35 * d2)) else top -- лапы расходятся с макушки и мимо неё: корпус за ними до снега не тянется, иначе сел бы в мяч
		end
		return if now < on - 0.25 or now > off + 0.2 then top else top - shape(o.at(now), q.X, q.Z)
	end
	k.over = function(now: number, p: any)
		if now > on and now < off then
			p.at = CF(drift(now)) * p.at
		end
	end
	-- Равновесие: мяч вперёд, тело назад, хвост и крылья ловят.
	k:curve(on, off, "pitch", function(now: number): number
		return 0.15 * cos(w * (now - on)) * hill(now, on, on + 0.6, off - 0.4, off)
	end)
	k:curve(on, off, "roll", function(now: number): number
		return 0.12 * sin(w * 1.5 * (now - on)) * hill(now, on, on + 0.5, off - 0.4, off)
	end)
	k:curve(on, off, "tail", function(now: number): number
		return (0.4 - 0.35 * cos(w * (now - on) - 0.5)) * hill(now, on, on + 0.4, off - 0.3, off)
	end)
	k:pose(on, on + 0.25, off - 0.2, off, { arms = 0.8, spread = 0.9, beat = 0.25, ears = 0.4, neck = 0.08, lift = -0.05 })
	if k.s == "sun_lion" and k.fan then -- царь горы: рык с вершины
		local shout = off - 1.1
		k:cue(shout + 0.35, "roar", 1)
		k:pose(shout, shout + 0.3, shout + 0.8, shout + 1, { neck = 0.34, head = 0.1, jaw = -0.7, chest = 0.12, tail = 0.7, flash = 0.8 })
	end
	local down = k:descend(off - k.body.sink, 2 + 0.05 * k.h)
	k:cue(down, "thud", 0.5)
	o.dent(off, V3(0, 1, 0), 0.16)
	if hug then -- ком откатился, вернулся и ткнулся в живот: обнял
		local s = k:last()
		local away = o.roll(off + 0.02, 0.55, V3(c.X, r, c.Z - 1.6), "kick")
		local p = V3(c.X, r, min(c.Z + 0.6, max(c.Z - 0.5, s[3] - k.body.nose - r - 0.1)))
		local bump = o.roll(away + 0.25, 0.6, p, "soft")
		k:pose(bump - 0.06, bump + 0.04, bump + 0.1, bump + 0.4, { slide = 0.05, neck = 0.14, ears = 0.9, tail = 0.5 })
		k:cue(bump, "peck", 0.6)
		local arm = bump + 0.35
		k:go(bump + 0.05, c.X, p.Z + r + 0.2 - k.foot.toe, 0, 1)
		local to = max(arm + 0.8, k.long - 1)
		for side, name in { [1] = "armR", [-1] = "armL" } do
			if k:has(name) then
				k:touch(name, arm - 0.2, arm + 0.1, to, to + 0.3, p + V3(side * r * 0.8, r * 0.45, r * 0.4), 1.3)
			end
		end
		k:touch("chin", arm, arm + 0.3, to, to + 0.3, p + V3(0, r * 0.95, r * 0.35), 0.9)
		k:pose(arm, arm + 0.3, to, to + 0.3, { shut = 1, ears = -0.3, tail = 0.3, tilt = 0.25 * k.dir, lift = -0.04 })
		k:curve(arm, to, "roll", function(now: number): number -- качает его
			return 0.08 * sin(6 * (now - arm)) * hill(now, arm + 0.1, arm + 0.4, to - 0.2, to)
		end)
		o.roll(to + 0.1, 0.75, home, "soft")
		o.home()
		k:finish(to + 0.1)
	else
		o.roll(off + 0.02, 0.45, c + V3(0, 0, -min(1.2, 0.35 * r)), "kick")
		o.roll(off + 0.52, 0.8, home, "soft")
		o.home()
		k:finish(down + k.body.set * 0.7 + 0.1)
	end
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Лбом в мяч: мяч сплющился и отпружинил, бодун уехал назад и сел
---------------------------------------------------------------------------
local function pound(k: any, o: Ball): any -- йети: вскинул кулаки, вбил мяч в блин, а тот распрямился и подбросил его руки вверх
	local r, c = o.r, o.c
	local t = k:notice(true)
	local f, l = k:front(1), k:front(-1)
	local wide = min(0.62 * r, f.a.X)
	local z = c.Z + 0.2 * r - (k.foot.front - 0.25 * k.len)
	z = max(z, c.Z + r + 0.6 - Touch.front(k, 1.6 * r, 0.8 * r))
	local on = max(t + 0.2, walk(k, t - 0.25, c.X, z, 1.4, 0.45) - 0.15)
	local FLAT, lead = 0.55, if k.big then 0 else 0.04
	-- Раз вбил, подскочил вместе с мячом, вбил ещё сильнее и навалился. Коротко: один раз.
	local hits = { on + 0.72 }
	if on + 4.1 < k.full then
		hits[2] = on + 1.55
	end
	local hit = hits[#hits]
	local off = hit + (if k.long > 6.2 then 0.75 else 0.5)
	table.insert(o.free, { on - 0.1, off + 0.9 })
	local function flat(now: number): number
		if #hits == 2 and now < hits[1] + 0.5 then
			local a = hits[1]
			return 0.42 * hill(now, a - lead, a + 0.03, a + 0.12, a + 0.26) - 0.1 * hill(now, a + 0.24, a + 0.3, a + 0.32, a + 0.45)
		end
		return if now < hit - lead then 0 elseif now < off then FLAT * ease((now - hit + lead) / 0.07) + 0.03 * sin(26 * (now - hit)) * ease((now - hit) / 0.1) else (FLAT * (1 - ease((now - off) / 0.07)))
	end
	o.flat = flat
	for _, q in { f, l } do
		local s = q.side
		local function lie(now: number): Vector3
			return V3(c.X + s * wide, 2 * r * (1 - flat(now)) - 0.1, c.Z + 0.45 * r)
		end
		local up = V3(c.X + s * (wide + 0.35 * k.len), 2 * r + 1.6 * k.len, c.Z + 1.2 * r)
		local keys: { { any } } = { { on + 0.36, up, -1 } }
		for i, h in hits do
			table.insert(keys, { h - 0.14, up - V3(s * 0.15 * k.len, 0.1 * k.len, 0.1 * r), -1 })
			table.insert(keys, { h, lie, 0, hit = true })
			if i < #hits then
				table.insert(keys, { h + 0.2, lie, 0 })
				table.insert(keys, { h + 0.48, up, -1 })
			end
		end
		table.insert(keys, { off, lie, 0 })
		table.insert(keys, { off + 0.2, V3(c.X + s * (wide + 0.35 * k.len), 2 * r + 1.9 * k.len, z + f.a.Z + 0.1 * k.len), -1 })
		table.insert(keys, { off + 0.45, V3(c.X + s * (wide + 0.4 * k.len), 2 * r + 1.8 * k.len, z + f.a.Z + 0.2 * k.len), -1 })
		k:paw(q, on - 0.15, off + 0.95, keys)
	end
	for i, h in hits do
		k:pose(if i == 1 then on - 0.1 else hits[1] + 0.12, h - 0.36, h - 0.12, h, { pitch = 0.8, hinge = -1, neck = 0.1, jaw = -0.6, ears = 0.5 })
		local rest = if h == hit then off else h + 0.2
		k:pose(h - 0.08, h + 0.04, rest - 0.02, rest + 0.06, { pitch = -0.12, hinge = -1, lift = -0.04, neck = 0.1, jaw = -0.4, shut = 0.4 })
	end
	k:pose(off - 0.02, off + 0.16, off + 0.5, off + 0.9, { pitch = 0.85, hinge = -1, neck = 0.25, jaw = -0.9, ears = 0.9, lift = -0.04 })
	if #hits == 2 then
		k:cue(hits[1], "thud", 0.7)
		Touch.sound(k, hits[1], "ball", 0.9, 0.8)
	end
	k:cue(hit, "thud", 1)
	Touch.sound(k, hit, "ball", 0.7, 1)
	k:snow(hit, V3(c.X, 0.1, c.Z), r, 0.8)
	k:cue(off, "toss", 1)
	-- Мяч сам подскочил, и ещё раз, а йети приземлился на кулаки и вздрогнул.
	local a = o.fly(off + 0.05, c, 5.5, 1)
	o.dent(a, V3(0, 1, 0), 0.25)
	k:cue(a, "thud", 0.7)
	local b = o.fly(a, c, 1.4)
	o.home()
	o.dent(b, V3(0, 1, 0), 0.12)
	k:cue(b, "thud", 0.4)
	k:look(off, "thing", 0.9)
	local down = off + 0.95
	k:cue(down - 0.05, "thud", 0.8)
	k:pose(down - 0.08, down + 0.05, down + 0.15, down + 0.5, { lift = -0.06, neck = -0.1, shut = 1 })
	k:finish(down + 0.25)
	return Bow.done(k)
end
local function ram(k: any, o: Ball): any
	local r, c = o.r, o.c
	local t = k:notice(true)
	local high = clamp(k:tip("nose").Y * 0.8, 1.6, 2 * r * 0.72)
	local face = c.Z + sqrt(max(0.1, r * r - (high - r) ^ 2))
	local _, z = Bow.stand(k, "nose", V3(c.X, high, face), 0, 0.95)
	z = max(z, c.Z + r * 0.5 + 0.3 - min(0, k.foot.toe))
	local back = room(k, z, 2 + 0.16 * k.h)
	local on = max(t + 0.25, walk(k, t - 0.15, c.X, z + 0.1, 0.9, 0.7) + 0.1)
	k:touch("nose", on - 0.35, on, on + 0.3, on + 0.5, V3(c.X, high, face + 0.05), 0.9) -- толкнул носом: не катится
	o.dent(on + 0.02, V3(0, 0, 1), 0.08)
	k:cue(on, "peck", 0.4)
	k:pose(on + 0.35, on + 0.5, on + 0.75, on + 0.95, { tilt = 0.32 * k.dir, neck = 0.06, ears = 0.5 })
	local ready = walk(k, on + 0.75, 0, back, 1.1, 0.8)
	k:pose(ready - 0.2, ready + 0.05, ready + 0.45, ready + 0.6, { lift = -0.08, neck = -0.12, head = -0.2, slide = 0.08, ears = -0.9, tail = 0.6 })
	k:curve(ready, ready + 0.5, "roll", function(now: number): number
		return 0.07 * sin(6 * pi * (now - ready)) * hill(now, ready, ready + 0.1, ready + 0.35, ready + 0.5)
	end)
	k:wait(ready + 0.5)
	local hit = ready + 0.5 + max(0.26, (back - z) / 21)
	table.insert(k.stops, { hit, c.X, z - 0.35, y = 0, yaw = 0, how = "run" })
	k:cue(hit, "thud", 1)
	k:pose(hit - 0.2, hit - 0.03, hit + 0.12, hit + 0.3, { neck = -0.32, head = -0.4, pitch = -0.08, ears = -0.9, slide = -0.04 })
	k:touch("brow", hit - 0.14, hit, hit + 0.14, hit + 0.3, function(now: number): Vector3
		return V3(c.X, high, face - 0.3 - 0.9 * hill(now, hit, hit + 0.09, hit + 0.1, hit + 0.2))
	end, 0.8)
	-- Мяч вмялся, выгнулся, качается на месте.
	o.dent(hit + 0.03, V3(0, 0, 1), 0.34)
	o.drift = function(now: number): Vector3
		return V3(0, 0, -0.8 * hill(now, hit, hit + 0.1, hit + 0.12, hit + 0.3) - ring(now, hit + 0.26, 0.9, 7, 2.2))
	end
	-- Отбросило: едет назад на всех четырёх, садится.
	local out = hit + 0.16
	k:wait(out)
	local far = room(k, z, 2.2 + 0.18 * k.h)
	local stop = k:skid(out, 0.55, c.X * 0.5, far, 0)
	k:cue(out + 0.05, "skid", 0.7)
	k:snow(out + 0.1, V3(0, 0.1, (z + far) / 2), 1.6, 0.8)
	k:pose(out - 0.04, out + 0.12, stop - 0.05, stop + 0.3, { pitch = 0.22, neck = 0.25, head = 0.1, ears = 0.9, jaw = -0.4, tail = -0.2, lift = -0.05, arms = 0.7, F = { 0, -0.35, 0 }, B = { 0, -0.3, 0 } })
	k:pose(stop + 0.05, stop + 0.25, stop + 0.6, stop + 0.85, { tilt = 0.35 * k.dir, lift = -0.03 })
	k:look(stop, "thing", 0.95)
	k:finish(stop + 0.6)
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Великан и маленький ком: катал одной лапой, нечаянно раздавил в блин, поднял лапу, а он выстрелил и щёлкнул по носу
---------------------------------------------------------------------------
local function squish(k: any, o: Ball): any
	local r, c = o.r, o.c
	local t = k:notice(true)
	local d = k.dir
	local leg = k:front(d)
	local z = c.Z + max(0.3 * k.len, r + 0.5) + (k.foot.front - k.foot.toe) * 0.4 - k.foot.front
	local on = max(t + 0.4, walk(k, t - 0.15, c.X - d * abs(leg.a.X) * 0.75, z, 0.8, 0.9) + 0.45)
	local n = if (k.hurry or 0) > 0.6 then 0 elseif k.long > 6.2 then 2 else 1
	local slam = on + 0.55 * n + 0.35
	table.insert(o.free, { on - 0.1, slam + 1.2 })
	o.drift = function(now: number): Vector3
		return V3(0, 0, -0.7 * sin(2 * pi * (now - on) / 0.55) * hill(now, on, on + 0.12, on + 0.55 * n - 0.1, on + 0.55 * n))
	end
	local function pat(now: number): Vector3
		return V3(c.X, 3.85, o.at(now).Z)
	end
	local up = slam + 0.85
	o.flat = function(now: number): number
		return if now < slam then 0.72 * ease((now - slam + 0.07) / 0.07) elseif now < up + 0.1 then 0.72 else 0.72 * (1 - ease((now - up - 0.1) / 0.1))
	end
	local pancake = V3(c.X, 1.15, c.Z)
	k:paw(leg, on - 0.5, up + 0.55, {
		{ on - 0.05, pat, -0.2 }, { on + 0.55 * n, pat, -0.2 }, { slam - 0.14, V3(c.X, 3.8 + 0.3 * k.len, c.Z + 0.4), -0.6 }, { slam, pancake, 0, hit = true }, { up - 0.02, pancake, 0 }, { up + 0.16, V3(c.X + d * (r + 0.12 * k.len + 0.6), 1.2 + 0.12 * k.len, c.Z + 0.5), -0.4 },
	})
	for i = 0, n - 1 do -- катает всем плечом
		local a = on + 0.55 * i
		k:pose(a, a + 0.14, a + 0.16, a + 0.3, { slide = -0.03, roll = 0.05 * d, chestY = 0.08 * d, neck = -0.06 })
	end
	k:pose(on - 0.3, on, on + 0.55 * n, slam - 0.1, { neck = -0.16, tilt = 0.2 * d, tail = 0.3, lift = -0.02 })
	k:pose(slam - 0.25, slam - 0.1, slam - 0.06, slam, { lift = 0.03, neck = 0.14, pitch = 0.05 })
	k:cue(slam, "thud", 1)
	k:snow(slam, V3(c.X, 0.1, c.Z), 2.4, 1)
	k:pose(slam + 0.02, slam + 0.1, slam + 0.35, slam + 0.55, { neck = 0.2, ears = 0.9, jaw = -0.3, lift = -0.03 }) -- ой
	k:look(slam + 0.12, "owner", 0.8)
	k:look(slam + 0.55, "thing", 0.95)
	local tool = if k:has("trunk") then "trunk" else "nose" -- мамонт носом к земле не достаёт: бивни длиннее
	local nose = k:tip(tool)
	local peep = V3(c.X, clamp(nose.Y * 0.72, 4, 7), min(z + nose.Z + 1, c.Z + 3))
	k:touch(tool, up - 0.4, up, up + 0.24, up + 0.4, peep, 0.85)
	local shot = up + 0.17
	local bonk = o.fly(shot, peep + V3(0, -r * 0.6, -r * 0.8), 0.4, 1)
	k:cue(shot, "toss", 0.8)
	o.dent(bonk, V3(0, 1, 1), 0.2)
	k:cue(bonk, "peck", 1)
	local down = o.fly(bonk, c, 1.6, 1)
	o.home()
	o.dent(down, V3(0, 1, 0), 0.24)
	k:cue(down, "thud", 0.5)
	k:pose(bonk - 0.01, bonk + 0.1, bonk + 0.2, bonk + 0.6, { neck = 0.32, head = 0.2, pitch = 0.09, slide = 0.05, ears = -0.8, shut = 0.9, tail = 0.4 })
	k:finish(max(bonk + 0.45, up + 0.5))
	return Bow.done(k)
end

local function point(k: any): string
	return if k.kind == "tent" then "tentAL" elseif k:has("trunk") then "trunk" else "nose"
end
return {
	snowball = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 3.6, 0), "snow", 6, function(s: number, node: string): (CFrame?, Vector3?) -- снег упал на ком
			return nil, V3(1 + 0.05 * s, 1 - 0.07 * s, 1 + 0.05 * s)
		end, true)
		local o = ball(k, 1.5, "Leg")
		local kind = k.kind
		if k.fan and not k.big then
			return ride(k, o, true)
		elseif k.s == "yeti_king" then
			return keepy(k, o, "brow")
		elseif k.big and not k.air and #k.legs >= 4 or k.s == "void_tarasque" then
			return squish(k, o)
		elseif (kind == "bird" or kind == "hop") and not k.big then
			return ride(k, o)
		elseif kind == "paw" or kind == "low" then
			return bat(k, o)
		end
		return keepy(k, o, point(k))
	end),
	ball = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 6.2, 0), "snow", 5, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега на мяч: спружинил
			return nil, V3(1 + 0.05 * s, 1 - 0.07 * s, 1 + 0.05 * s)
		end, true)
		local o = ball(k, 3.2, if k.kind == "tent" then "Tent" else nil)
		local kind = k.kind
		if k.s == "yeti_king" then
			return pound(k, o)
		elseif k.big or k.air or k.s == "void_tarasque" or k:has("trunk") then
			return keepy(k, o, point(k))
		elseif kind == "heavy" or kind == "hoof" or kind == "hand" then
			return ram(k, o)
		end
		return ride(k, o)
	end),
}
