--!nonstrict
-- Столб-чесун: гнётся от того, кто об него чешется, и отвечает: отпустили, он хлещет назад. Шапка сверху подскакивает.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp
local ease, hill = Kit.ease, Kit.hill
local LONG, R = 7.4, 1.27 -- от оси до шапки и радиус меха
local BASE, PIN = V3(-0.013, 0.494, 0.073), V3(-0.013, 7.008, 0.073)

-- Столб и шапка. lean(t): куда его тянут; hats: подскоки шапки { секунда, высота, оборотов }.
local function post(k: any, skip: string?, lean: ((number) -> Vector3)?): (any, { any })
	local hats: { any } = {}
	local rod = Touch.rod(k, k:at(BASE.X, BASE.Y, BASE.Z), LONG, R, Touch.skin(k, skip), lean)
	local from: { [any]: CFrame } = {}
	k:toy("Post", function(t: number): (CFrame, Vector3?)
		return rod.turn(t), nil
	end)
	local function own(turn: CFrame): CFrame
		return CF(BASE) * turn * CF(PIN - BASE)
	end
	k:toy("Hat", function(t: number): (CFrame, Vector3?)
		local y = Touch.pop(hats, t)
		local now = rod.turn(t)
		local w = k.wear -- шапка на голове: { слетела, села, снял, вернулась }
		rod.long = if w and t > w[1] - 0.1 and t < w[4] - 0.1 then LONG else LONG + 1.7 -- шапку тоже отодвигают
		if w and t > w[1] and t < w[4] then
			local head = Touch.bone(k, w.bone) * CF(w.top) * CFrame.Angles(w.tilt or 0, 0, 0)
			local at: CFrame
			if t < w[2] then
				from[w] = from[w] or own(now)
				at = Touch.arc(from[w], head, w[2] - w[1], (t - w[1]) / (w[2] - w[1]), if w[2] - w[1] > 0.3 then 1 else 0)
			elseif t < w[3] then
				at = head * CF(0, 0.5 * Touch.pop({ { w[2], 0.7 } }, t), 0)
				w.last = at
			else
				at = Touch.arc(w.last or head, own(rod.turn(t, k.lands)), w[4] - w[3], (t - w[3]) / (w[4] - w[3]), 1)
			end
			return Touch.worn(BASE, PIN, now, at), nil
		end
		local q = k.throw -- улетела с хлестнувшего столба: одна дуга, столб подставился и поймал
		if q and t > q.at and t < q.at + q.time then
			from[q] = from[q] or own(now)
			return Touch.worn(BASE, PIN, now, Touch.arc(from[q], own(rod.turn(t, k.lands)), q.time, (t - q.at) / q.time, k.dir)), nil
		end
		local v = k.thing:VectorToObjectSpace(rod.v) * 0.035 -- запаздывает за столбом
		return CF(0, y, 0) * CFrame.Angles(-v.Z, 0, v.X), nil
	end)
	k.floor = function(): number -- на столб не встают
		return 0
	end
	k.post, k.hats, k.lands = rod, hats, V3(0.2 * k.dir, 0, 0.05)
	return rod, hats
end
-- Столб отпустили с силой: шапка улетает, мех сыплется, пружина кивает.
local function let(k: any, at: number, high: number, late: number?) -- late: шапка слетает, когда столб проходит прямо
	if k.joke and not k.wear then -- редкая шутка: шапка села на него самого
		local head = Touch.crown(k)
		k.wear = { at + 0.05, at + 0.75, at + 1.4, at + 1.85, bone = head[1], top = head[2], high = high }
		k:pose(at + 0.72, at + 0.8, at + 0.86, at + 1.05, { neck = -0.18, lift = -0.04, ears = -0.7 })
		k:pose(at + 0.9, at + 1.05, at + 1.15, at + 1.3, { tilt = 0.35 * k.dir })
		k:pose(at + 1.26, at + 1.42, at + 1.46, at + 1.7, { neck = 0.32, ears = 0.8, pitch = 0.05 })
	end
	if k.wear then
		table.insert(k.post.catch, { k.wear[4], k.lands })
		table.insert(k.post.kicks, { k.wear[4], V3(-1.2 * k.dir, 0, 0) })
		table.insert(k.hats, { k.wear[4], 0.5 })
	elseif high > 1.5 then
		local time = 0.62 + 0.05 * high
		at += late or 0
		k.throw = { at = at + 0.04, time = time }
		table.insert(k.post.catch, { at + 0.04 + time, k.lands })
		table.insert(k.post.kicks, { at + 0.05 + time, V3(-1.2 * k.dir, 0, 0) })
		table.insert(k.hats, { at + 0.04 + time, 0.5 })
		k:cue(at + 0.04 + time, "peck", 0.6)
	end
	Touch.burst(k, at, function(): Vector3
		return k.post.spot(4.5, V3(0, 0, R))
	end, "fluff", 14, 0.8 + 0.03 * k.h)
	k:cue(at, "gust", 0.25)
end

-- Мягкие лапы: встал у столба в рост и дерёт его когтями, столб гнётся за лапами.
local function claws(k: any): any
	local c = k:at(BASE.X, 0, BASE.Z)
	local t = k:notice(true)
	local f, r, l = k:front(1), k:front(-1), k.len
	local far = k.foot.back - k.foot.front
	local rise = math.asin(clamp((min(8.6, 0.72 * k.h + 3) - l) / far, 0.4, 0.82))
	local z = c.Z + R - (k.foot.back - far * cos(rise) - 0.62 * l)
	local up = max(t + 0.62, k:go(t + 0.08, 0, z, 0, 0.9) + 0.12) -- лапы ложатся на мех, когда он уже дошёл
	local pulls = {}
	local pace = 0.4 + 0.014 * k.h
	local a = up + 0.12
	local side = k.dir
	while a + pace + 1.9 < k.long and #pulls < 6 do -- каждый рывок тяжелее
		table.insert(pulls, { a, side, 0.8 + 0.25 * #pulls })
		a += pace + 0.04 * #pulls
		side = -side
	end
	local big = a + 0.25 -- последний раз повис на обеих всем весом
	local gone = big + 0.6
	local rod = post(k, "Leg", function(now: number): Vector3
		local z2, x2 = 0, 0
		for _, q in pulls do
			local on = hill(now, q[1] - 0.05, q[1] + 0.2, q[1] + 0.24, q[1] + 0.36)
			z2 += 0.17 * on * q[3]
			x2 += 0.1 * on * q[2]
		end
		z2 += 0.52 * ease((now - big + 0.1) / 0.58) * (if now < gone then 1 else 0) - 0.05 * hill(now, up, up + 0.12, gone - 0.1, gone)
		return V3(x2, 0, z2)
	end)
	k:pose(up - 0.97, up - 0.7, up - 0.62, up - 0.46, { lift = -0.05, pitch = -0.08, neck = -0.1, tail = 0.3, ears = -0.3 })
	k:pose(up - 0.64, up, gone, gone + 0.42, { pitch = rise, hinge = -1, neck = -0.3 * rise, head = -0.12, ears = 0.4, tail = -0.25 })
	local wide = min(0.62, k.foot.wide)
	local top = 6.2
	for s, leg in { [1] = f, [-1] = r } do
		local points: { { any } } = {}
		local function at(high: number): (number) -> Vector3
			return function(_: number): Vector3
				return rod.spot(high, V3(s * wide, 0, R * cos(math.asin(wide / R)) + 0.1))
			end
		end
		table.insert(points, { up, at(if s == k.dir then top - 0.3 else top - 0.9), -0.9 })
		local last = up
		for _, q in pulls do
			if q[2] == s then
				if q[1] - 0.14 > last + 0.02 then
					table.insert(points, { q[1] - 0.16, at(top - 0.4), -0.9 })
				end
				table.insert(points, { q[1] - 0.02, at(top + 0.3), -1.1 })
				table.insert(points, { q[1] + 0.24, at(top - 2.9), -0.6 })
				last = q[1] + 0.24
			end
		end
		table.insert(points, { big - 0.05, at(top + 0.6), -1.1 })
		table.insert(points, { gone, at(top - 3.2), -0.5 })
		k:paw(leg, up - 0.57, gone + 0.4, points)
	end
	for i, q in pulls do
		-- Вытянулся вверх, вцепился и поехал вниз всем телом: таз, спина, загривок, хвост последним.
		local p = q[3]
		k:pose(q[1] - 0.2, q[1] - 0.04, q[1], q[1] + 0.12, { lift = 0.03, pitch = 0.05, neck = 0.14, head = 0.05, chestY = -0.1 * q[2] })
		k:pose(q[1], q[1] + 0.2, q[1] + 0.24, q[1] + 0.42, { lift = -0.085 * p, slide = 0.03 * p, pitch = -0.11 * p, roll = 0.11 * q[2] * p, chestY = 0.2 * q[2] * p, chest = -0.08 * p })
		k:pose(q[1] + 0.05, q[1] + 0.22, q[1] + 0.27, q[1] + 0.45, { look = 0.3 * q[2], tilt = -0.22 * q[2], neck = -0.12 * p, ears = -0.5, jaw = -0.12 * p })
		k:pose(q[1] + 0.12, q[1] + 0.3, q[1] + 0.34, q[1] + 0.55, { tail = 0.45 * p, whip = 0.4 * q[2] })
		k:cue(q[1] + 0.1, "peck", 0.5)
		table.insert(k.hats, { q[1] + 0.3, 0.4 + 0.1 * i })
	end
	k:pose(big - 0.3, big - 0.06, big - 0.02, big + 0.1, { lift = 0.05, neck = 0.16, ears = 0.6 })
	k:pose(big - 0.04, big + 0.4, gone - 0.04, gone + 0.12, { lift = -0.17, slide = 0.08, pitch = -0.1, neck = 0.26, jaw = -0.35, shut = 1, tail = 0.7, ears = -0.8 })
	k:curve(big + 0.1, gone, "roll", function(now: number): number
		return 0.07 * sin(26 * (now - big)) * hill(now, big + 0.1, big + 0.3, gone - 0.1, gone)
	end)
	let(k, gone, 3.6, 0.11)
	k:go(gone + 0.06, 0, 0, 0, 1.1)
	k:cue(gone + 0.42, "thud", 0.6)
	k:pose(gone + 0.36, gone + 0.46, gone + 0.52, gone + 0.85, { lift = -0.05, neck = 0.14, ears = 0.3 })
	k:look(gone + 0.2, "thing", 0.9)
	k:finish(gone + 0.7)
	return Bow.done(k)
end

-- Боком или задом. yaw: как повернулся; tip: какой точкой жмётся. Трётся вверх и вниз, потом наваливается, отходит, и столб шлёпает его вдогонку.
local function rub(k: any, how: string): any?
	local c = k:at(BASE.X, 0, BASE.Z)
	local d = k.dir
	local yaw = if how == "rump" then d * pi else d * pi / 2
	local tip = k:tip(if how == "rump" then "rump" elseif d > 0 then "sideR" else "sideL")
	local out = if how == "rump" then tip.Z else abs(tip.X) -- от хребта до касания
	local z = c.Z + R + out
	local x = if how == "rump" then c.X else c.X - tip.Z * sin(yaw)
	if not Kit.free(k.info, x, z + 0.5, yaw) then
		return nil
	end
	local quick = if k.fan then 1.5 elseif k.kind == "heavy" or k.big then 0.8 else 1
	local t = k:notice(true)
	local on, lean = 0, 0
	local w = 2 * pi * 1.35 * quick
	local function wave(now: number): number
		return hill(now, on - 0.1, on + 0.25, lean - 0.1, lean + 0.15)
	end
	post(k, "Leg", function(now: number): Vector3 -- мех тянется за телом
		return V3(if how == "rump" then 0.1 * cos(w * 0.5 * (now - on)) else -0.2 * d * cos(w * 0.5 * (now - on)), 0, 0) * wave(now)
	end)
	-- Столб внутри круга поворота: сперва отступает, потом прижимается.
	on = k:spin(t - 0.1, x, z + 0.6, yaw)
	on = k:go(on, x, z - 0.5 - 0.02 * k.h, yaw, 0.7)
	local off = max(on + 1.2, k.long - (if how == "rump" then 2.9 else 2.3))
	lean = off - 0.55
	local s = if how == "rump" then 0 else d
	k:curve(on - 0.1, lean + 0.2, "lift", function(now: number): number
		return (0.05 * sin(w * (now - on)) - 0.045) * wave(now)
	end)
	if how == "rump" then
		k:curve(on - 0.1, lean + 0.2, "shift", function(now: number): number
			return 0.07 * cos(w * 0.5 * (now - on)) * wave(now)
		end)
		k:curve(on - 0.1, lean + 0.2, "roll", function(now: number): number
			return 0.07 * cos(w * 0.5 * (now - on) + 0.5) * wave(now)
		end)
	else
		k:curve(on - 0.1, lean + 0.2, "slide", function(now: number): number
			return 0.1 * cos(w * 0.5 * (now - on)) * wave(now)
		end)
		k:curve(on - 0.1, lean + 0.2, "roll", function(now: number): number
			return -s * (0.05 + 0.06 * sin(w * (now - on))) * wave(now)
		end)
	end
	k:curve(on - 0.1, lean + 0.2, "neck", function(now: number): number
		return (0.16 + 0.07 * sin(w * (now - on) - 0.8)) * wave(now)
	end)
	k:pose(on, on + 0.3, off - 0.1, off + 0.1, { shut = 1, ears = -0.3, jaw = -0.15, tail = 0.25 })
	if #k.legs == 4 and how == "side" then -- блаженство: задняя нога сама стучит по снегу
		local from, to = on + 0.6, lean
		local n, step = 0, 0.24
		for a = from, to - step, step do
			n += 1
			k:pose(a, a + step * 0.4, a + step * 0.45, a + step * 0.95, { [if d > 0 then "BL" else "BR"] = { 0.32, -0.15, -0.3 } })
			k:cue(a + step, "thud", 0.18)
		end
	end
	local beats = 0
	for a = on + 0.3, lean, 1 / (1.35 * quick) do
		beats += 1
		table.insert(k.hats, { a, 0.35 + 0.15 * beats })
	end
	-- Наваливается всем весом.
	k:go(lean - 0.15, x, z - 1.6 - 0.05 * k.h, yaw, 0.7)
	k:pose(lean - 0.1, lean + 0.35, off - 0.02, off + 0.14, if how == "rump" then { pitch = 0.1, neck = 0.2, lift = -0.03 } else { roll = -0.16 * s, neck = 0.2, lift = -0.02 })
	-- Отошёл: столб хлещет вслед.
	local gone
	if how == "rump" or k.big then
		k:wait(off)
		gone = off + 0.5
		table.insert(k.stops, { gone, x, z + 0.8 + 0.06 * k.h, y = 0, yaw = yaw })
	else
		gone = k:leap(off, x - sin(yaw) * 0.8, z + 1.3 + 0.03 * k.h, 0, 0.5 + 0.03 * k.h, yaw)
		off = gone - math.sqrt(8 * (0.5 + 0.03 * k.h) / Kit.G)
	end
	let(k, off + 0.06, 3.8, 0.1)
	k:cue(gone, "thud", 0.6)
	k:pose(off, off + 0.12, gone, gone + 0.4, { ears = 0.9, tail = 0.8, neck = 0.16, jaw = -0.4 })
	k:look(gone, "thing", 0.9)
	k:finish(gone + k.body.set * 0.8)
	return Bow.done(k)
end

-- Йети чешется как медведь: спиной с приседаниями, потом повернулся и дотирает бок, навалился, столб хлестнул вслед.
local function bear(k: any): any?
	local c = k:at(BASE.X, 0, BASE.Z)
	local d = k.dir
	local rump, side = k:tip("rump").Z, k:tip(if d > 0 then "sideR" else "sideL")
	local z1 = c.Z + R + rump
	local z2, x2 = c.Z + R + abs(side.X), c.X - side.Z * d
	if not Kit.free(k.info, c.X, z1 + 1, d * pi) then
		return nil
	end
	k.straight = true
	local t = k:notice(true)
	local on1, off1, on2, off2, lean = 0, 0, 0, 0, 0
	local w = 2 * pi * 1.55
	local function one(now: number): number
		return hill(now, on1 - 0.05, on1 + 0.2, off1 - 0.15, off1 + 0.05)
	end
	local function two(now: number): number
		return hill(now, on2 - 0.05, on2 + 0.2, lean, lean + 0.2)
	end
	post(k, "Leg", function(now: number): Vector3 -- мех тянется за тем, что по нему ездит
		return V3(0.16 * sin(w * (now - on1)) * one(now) - 0.2 * d * cos(w * 0.5 * (now - on2)) * two(now), 0, 0)
	end)
	on1 = k:spin(t - 0.1, c.X, z1 + 0.9, d * pi)
	on1 = k:go(on1, c.X, z1 - 0.7, d * pi, 1)
	local short = k.full < 7.7 -- на второй бок времени нет: потёрся спиной, навалился, столб распрямился и шлёпнул
	off1 = on1 + (if short then 0.8 else 1.3)
	k:curve(on1 - 0.05, off1 + 0.05, "lift", function(now: number): number -- вверх и вниз по столбу, приседая
		return (0.075 * cos(w * (now - on1)) - 0.085) * one(now)
	end)
	k:curve(on1 - 0.05, off1 + 0.05, "roll", function(now: number): number
		return 0.12 * sin(w * 0.5 * (now - on1)) * one(now)
	end)
	k:pose(on1 - 0.1, on1 + 0.2, off1 - 0.15, off1 + 0.1, { pitch = 0.12, neck = 0.3, shut = 1, jaw = -0.3, arms = 0.5, ears = -0.3 })
	if short then
		lean, on2, off2 = off1, 1e3, off1 + 0.45
		k:go(off1 - 0.1, c.X, z1 - 1.8, d * pi, 0.8)
		k:pose(off1 - 0.05, off1 + 0.3, off2 - 0.02, off2 + 0.14, { pitch = 0.16, neck = 0.28, lift = -0.05, jaw = -0.45 })
		for i, a in { on1 + 0.3, on1 + 0.7 } do
			table.insert(k.hats, { a, 0.5 + 0.2 * i })
			k:cue(a, "peck", 0.5)
		end
		k:wait(off2)
		local gone = off2 + 0.35
		table.insert(k.stops, { gone, c.X, z1 + 1.2, y = 0, yaw = d * pi })
		let(k, off2 + 0.06, 4.2, 0.1)
		k:cue(gone, "thud", 0.6)
		k:pose(off2, off2 + 0.12, gone, gone + 0.4, { neck = 0.16, jaw = -0.4, arms = 0.3 })
		k:look(gone, "thing", 0.9)
		k:finish(gone + 0.05)
		return Bow.done(k)
	end
	-- Мало: повернулся боком.
	k:wait(off1)
	on2 = k:go(off1, x2, z2 + 0.9, d * pi / 2, 1.3)
	on2 = k:go(on2, x2, z2 - 0.5, d * pi / 2, 1)
	lean = on2 + 1.05
	off2 = lean + 0.5
	k:curve(on2 - 0.05, lean + 0.2, "lift", function(now: number): number
		return (0.05 * cos(w * 1.2 * (now - on2)) - 0.11) * two(now)
	end)
	k:curve(on2 - 0.05, lean + 0.2, "slide", function(now: number): number
		return 0.13 * cos(w * 0.5 * (now - on2)) * two(now)
	end)
	k:pose(on2, on2 + 0.25, lean, lean + 0.2, { roll = -0.12 * d, neck = 0.16, tilt = 0.35 * d, shut = 1, jaw = -0.2 })
	k:go(lean - 0.1, x2, z2 - 1.7, d * pi / 2, 0.8)
	k:pose(lean - 0.05, lean + 0.35, off2 - 0.02, off2 + 0.14, { roll = -0.2 * d, neck = 0.28, lift = -0.05, jaw = -0.45 })
	for i, a in { on1 + 0.35, on1 + 0.85, on2 + 0.35, on2 + 0.8 } do
		table.insert(k.hats, { a, 0.4 + 0.15 * i })
		k:cue(a, "peck", 0.5)
	end
	k:wait(off2)
	local gone = off2 + 0.45
	table.insert(k.stops, { gone, x2 - d * 0.8, z2 + 1.4, y = 0, yaw = d * pi / 2 })
	let(k, off2 + 0.06, 4.2, 0.1)
	k:cue(gone, "thud", 0.6)
	k:pose(off2, off2 + 0.12, gone, gone + 0.4, { neck = 0.16, jaw = -0.4, arms = 0.3 })
	k:look(gone, "thing", 0.9)
	k:finish(gone + 0.3)
	return Bow.done(k)
end

-- Лоб: потёрся, отступил, разбежался, БАМ. Столб уехал, вернулся и дал сдачи.
local function butt(k: any): any?
	local c = k:at(BASE.X, 0, BASE.Z)
	local high = clamp(k:tip("nose").Y * 0.85, 2.6, 5.8)
	local x, z = Bow.stand(k, "nose", V3(c.X, high, c.Z + R), 0, 0.96)
	x = c.X
	local back = z + 1.6 + 0.12 * k.h
	if not Kit.free(k.info, 0, back, 0) then
		return nil
	end
	local rod = post(k, "Leg")
	local t = k:notice(true)
	local on = k:go(t - 0.15, x, z + 0.1, 0, 0.8)
	local off = max(on + 0.9, k.long - 3.3)
	local function wave(now: number): number
		return hill(now, on - 0.05, on + 0.25, off - 0.2, off)
	end
	k:touch("nose", on - 0.3, on + 0.05, off - 0.15, off + 0.1, function(now: number): Vector3
		return rod.spot(high - BASE.Y + 1.1 * sin(6.6 * (now - on)) * wave(now), V3(0.5 * cos(3.3 * (now - on)) * wave(now), 0, R + 0.05))
	end)
	k:curve(on, off, "roll", function(now: number): number
		return 0.06 * cos(3.3 * (now - on)) * wave(now)
	end)
	k:pose(on, on + 0.3, off - 0.2, off, { shut = 1, ears = -0.4, tail = 0.35, slide = -0.03 })
	table.insert(k.hats, { on + 0.5, 0.4 })
	-- Отошёл, прицелился, ударил.
	local ready = k:go(off, 0, back, 0, 1.1)
	k:look(off, "thing", 1)
	k:pose(ready - 0.25, ready + 0.05, ready + 0.2, ready + 0.36, { lift = -0.06, slide = 0.07, neck = 0.2, pitch = 0.05, ears = -0.9, tail = 0.6 })
	k:wait(ready + 0.2)
	local hit = ready + 0.2 + max(0.24, (back - z) / 22)
	table.insert(k.stops, { hit, x, z - 0.5, y = 0, yaw = 0, how = "run" })
	k:pose(ready + 0.22, hit - 0.04, hit + 0.06, hit + 0.4, { neck = -0.35, head = -0.55, pitch = -0.1, lift = -0.05, slide = -0.05, ears = -0.9 })
	k:touch("brow", hit - 0.16, hit, hit + 0.05, hit + 0.3, function(_: number): Vector3
		return rod.spot(high - BASE.Y, V3(0, 0, R - 0.1))
	end)
	table.insert(rod.kicks, { hit, V3(0.6 * k.dir, 0, -9) })
	k:cue(hit, "thud", 1)
	let(k, hit + 0.02, 5)
	-- Отдача: осел, и тут столб вернулся и щёлкнул по лбу.
	local bonk = hit + 0.4
	table.insert(k.stops, { bonk, x, z + 0.4, y = 0, yaw = 0 })
	local far = k:go(bonk, 0, max(0, z) + 0.9, 0, 1.3)
	k:cue(bonk, "peck", 1)
	k:pose(bonk - 0.04, bonk + 0.08, bonk + 0.16, bonk + 0.6, { neck = 0.34, head = 0.2, pitch = 0.12, slide = 0.06, lift = -0.06, ears = 0.8, tail = -0.2, jaw = -0.3 })
	k:finish(max(far, bonk + 0.45))
	return Bow.done(k)
end

-- Клюв: дятел. Три раза примерился, дробь, последний со всей силы, и шапка садится на самого дятла.
local function peck(k: any): any
	local c = k:at(BASE.X, 0, BASE.Z)
	local high = clamp(k:tip("nose").Y * 0.92, 2.6, 6)
	local x, z = Bow.stand(k, "nose", V3(c.X, high, c.Z + R), 0, 0.93)
	if k.big then -- высокая птица клюёт издали: иначе лоб и хохолок нависают над столбом и кладут его
		z += 0.11 * k.h
	end
	local rod = post(k, "Leg")
	local t = k:notice(true)
	local on = max(t + 0.2, k:go(t - 0.15, x, z, 0, 0.9)) + 0.2
	local hits: { { number } } = {}
	local a = on
	a += 0.25
	for i = 1, 3 do
		table.insert(hits, { a, 0.55 + 0.1 * i })
		a += 0.5 - 0.06 * i
	end
	a -= 0.02
	local drum = max(4, math.floor((k.long - 3.3 - a) / 0.13))
	for _ = 1, min(12, drum) do
		table.insert(hits, { a, 0.3 })
		a += 0.13
	end
	local big = a + 0.5
	table.insert(hits, { big, 1.6 })
	k:touch("nose", on - 0.3, on, big + 0.03, big + 0.3, function(now: number): Vector3
		local far, wide = 1, 0
		for i, q in hits do
			far = min(far, if now < q[1] then (q[1] - now) / (if q[2] > 1 then 0.09 else 0.06) else (now - q[1]) / 0.08)
			if i <= 3 then -- замах шеей назад, миг тишины, удар
				wide += hill(now, q[1] - 0.34, q[1] - 0.16, q[1] - 0.07, q[1])
			end
		end
		local wind = if now > big - 0.45 and now < big then 1.5 * hill(now, big - 0.45, big - 0.2, big - 0.12, big) else 0
		return rod.spot(high - BASE.Y, V3(0, 0.02 * k.h * far + 0.12 * k.h * wide + 0.8 * wind, R + 0.09 * k.h * ease(far) + 0.2 * k.h * wide + 0.24 * k.h * wind))
	end, 0.9)
	for i, q in hits do
		table.insert(rod.kicks, { q[1], V3(0, 0, -1.2 - 3.6 * q[2]) })
		k:cue(q[1], "peck", 0.6)
		if q[2] > 0.5 and i < #hits then
			k:pose(q[1] - 0.34, q[1] - 0.15, q[1] - 0.07, q[1] + 0.01, { pitch = 0.2, tail = 0.35, neck = 0.3, slide = 0.05, beat = 0.25, ears = 0.6 })
			k:pose(q[1] - 0.03, q[1] + 0.02, q[1] + 0.05, q[1] + 0.18, { pitch = -0.14, slide = -0.04, tail = -0.3, beat = -0.1 })
			table.insert(k.hats, { q[1] + 0.04, 0.5 })
		end
	end
	k:pose(hits[4][1] - 0.1, hits[4][1], big - 0.5, big - 0.4, { lift = -0.03, pitch = -0.05, ears = -0.5, tail = -0.25, beat = 0.12, shut = 1 })
	k:pose(big - 0.48, big - 0.18, big - 0.1, big, { pitch = 0.2, neck = 0.3, slide = 0.05, beat = 0.7, tail = 0.4 })
	k:pose(big - 0.02, big + 0.04, big + 0.1, big + 0.35, { pitch = -0.1, slide = -0.03, beat = -0.2 })
	Touch.burst(k, big, function(): Vector3
		return rod.spot(4.5, V3(0, 0, R))
	end, "fluff", 14, 0.8 + 0.03 * k.h)
	table.insert(rod.catch, { big + 1.95, k.lands })
	table.insert(k.hats, { big + 1.95, 0.5 })
	-- Шапка на голове: замер, пощупал, стряхнул.
	local sit, shake = big + 0.62, big + 1.35
	local head = Touch.crown(k)
	k.wear = { big + 0.04, sit, shake, shake + 0.6, bone = head[1], top = head[2], high = 3 }
	k:pose(sit - 0.03, sit + 0.07, sit + 0.12, sit + 0.35, { neck = -0.2, lift = -0.05, ears = -0.6, beat = 0.35 })
	k:pose(sit + 0.2, sit + 0.32, sit + 0.4, sit + 0.5, { tilt = 0.4 * k.dir, look = 0.25 * k.dir })
	k:pose(sit + 0.42, sit + 0.54, shake - 0.12, shake, { tilt = -0.4 * k.dir, look = -0.25 * k.dir, neck = -0.15 })
	k:pose(shake - 0.1, shake + 0.05, shake + 0.1, shake + 0.35, { neck = 0.35, pitch = 0.12, beat = 0.8, spread = 1, tail = 0.3 })
	k:look(big, "", 0)
	k:finish(shake + 0.2)
	local scene = Bow.done(k)
	scene.worn = { Hat = true }
	return scene
end

-- Парящий: вьётся вокруг столба снизу вверх боком к нему, наверху поддевает шапку.
local function spiral(k: any): any?
	local c = k:at(BASE.X, 0, BASE.Z)
	local side = abs(k:tip("sideR").X)
	local r = R + side + 0.02 * k.h
	local belly = k:tip("belly").Y
	local d = k.dir
	for i = 0, 7 do -- места на круг хватает?
		local a = i * pi / 4
		if not Kit.free(k.info, c.X + r * sin(a), c.Z + r * cos(a), a - d * pi / 2) then
			return nil
		end
	end
	post(k, "Leg")
	local t = k:notice(true) - 0.1
	k:wait(t)
	local turns = if k.long > 6.2 then 2 else 1
	local top = max(0.5, 7.6 - belly - 0.25 * k.h)
	local from, to = t + 0.45, k.long - 1.7
	local n = turns * 8
	for i = 0, n do
		local u = i / n
		local a = -d * 2 * pi * turns * u -- 0: со своей стороны
		local tight = r * (1 + 0.35 * (1 - ease(u * 5)) + 0.25 * ease(u * 6 - 5))
		k:glide(from + (to - from) * (u ^ 0.85), c.X + tight * sin(a), top * ease(u * 1.05), c.Z + tight * cos(a), d * pi / 2 + a)
	end
	k:pose(from, from + 0.4, to - 0.4, to, { roll = 0.28 * d, curl = 0.3 * d, fold = 0.4, tail = 0.2 })
	k:pose(to - 0.45, to - 0.15, to, to + 0.4, { pitch = 0.3, tail = -0.4, spread = 1, beat = 0.6 })
	for i = 1, n - 1, 2 do
		table.insert(k.hats, { from + (to - from) * (i / n) ^ 0.85, 0.5 })
	end
	let(k, to - 0.1, 4.4)
	local s = k:last()
	k:glide(to + 0.55, 0, 0.3, 0, s.yaw - d * pi / 2)
	k:finish(to + 0.55)
	return Bow.done(k)
end

-- Щупальца: обнял со всех сторон и трясёт, как погремушку.
local function hug(k: any): any
	local c = k:at(BASE.X, 0, BASE.Z)
	local rod
	local t = k:notice(true) + 0.1
	local tip = k:tip("tentAL")
	local z = c.Z + R - tip.Z - 0.12 * k.h
	k:wait(t - 0.3)
	local on = t + 0.45
	local lift = clamp(4.4 - tip.Y, 0, 3)
	k:glide(on, c.X, lift, z)
	local off = k.long - 1.75
	local w = 2 * pi * 2.1
	rod = post(k, "Tent", function(now: number): Vector3
		local s = hill(now, on + 0.35, on + 0.8, off - 0.55, off - 0.45)
		local pull = hill(now, off - 0.45, off - 0.1, off, off + 0.02)
		return V3(0.2 * sin(w * (now - on)) * s * (0.6 + 0.6 * (now - on) / (off - on)), 0, 0.1 * s + 0.5 * pull)
	end)
	for i, name in { "tentAL", "tentAR", "tentBL", "tentBR", "tentCL", "tentCR" } do
		if k:has(name) then
			local side = if i % 2 == 0 then 1 else -1
			local row = (i + 1) // 2
			local late = 0.09 * i
			k:touch(name, t + late, on + late, off, off + 0.4, function(now: number): Vector3
				local round = side * (0.9 + 0.45 * row)
				return rod.spot(5.7 - 1.35 * row, V3(R * sin(round), 0, R * cos(round)))
			end, 1.1)
		end
	end
	k:curve(on + 0.3, off - 0.4, "roll", function(now: number): number
		return 0.12 * sin(w * (now - on) - 0.7) * hill(now, on + 0.35, on + 0.8, off - 0.55, off - 0.45)
	end)
	k:pose(on, on + 0.3, off - 0.2, off, { shut = 1, ears = 0.3 })
	k:pose(off - 0.5, off - 0.15, off - 0.02, off + 0.2, { slide = 0.08, pitch = 0.18 })
	for a = on + 0.9, off - 0.5, 0.24 do
		table.insert(k.hats, { a, 0.55 })
		k:cue(a, "peck", 0.3)
	end
	let(k, off, 4.6, 0.1)
	k:pose(off, off + 0.15, off + 0.25, off + 0.7, { reach = 1, pitch = 0.2, spread = 1 })
	k:glide(off + 0.35, 0, lift * 0.6, max(0.6, z + 0.8))
	k:glide(off + 0.8, 0, 0, 0)
	k:finish(off + 0.8)
	return Bow.done(k)
end

-- Зайчик боксирует: двойка, двойка, с двух ног. Груша возвращается и роняет его на хвост.
local function boxer(k: any): any
	local c = k:at(BASE.X, 0, BASE.Z)
	local rod = post(k, "Leg")
	local t = k:notice(true)
	local high = clamp(k:tip("armR").Y * 1.25, 2.2, 6)
	local x, z = Bow.stand(k, "armR", V3(c.X + 0.4, high, c.Z + R), 0, 0.98)
	z += 0.05 * k.h
	local on = k:go(t - 0.2, c.X, z, 0, 1.2) + 0.25
	local list = {}
	local a, side = on, k.dir
	local kick = max(on + 1, k.long - 2.5)
	local two: number? = if kick - on > 1.6 then kick - 1.02 - 0.03 * k.h else nil
	local fists = (two or kick) - 0.55
	local n = 0
	while a < fists do
		n += 1
		table.insert(list, { a, side })
		a += if n % 3 == 0 then 0.36 else 0.17
		side = -side
	end
	for s, name in { [1] = "armR", [-1] = "armL" } do
		k:touch(name, on - 0.3, on - 0.1, fists + 0.05, fists + 0.3, function(now: number): Vector3
			local far = 1
			for _, q in list do
				if q[2] == s then
					far = min(far, if now < q[1] then (q[1] - now) / 0.1 else (now - q[1]) / 0.12)
				end
			end
			return rod.spot(high - BASE.Y - 0.3 * far, V3(s * 0.35, 0, R + 0.05 + 0.24 * k.h * ease(far)))
		end, 1.4)
	end
	for _, q in list do
		table.insert(rod.kicks, { q[1], V3(-0.5 * q[2], 0, -2.6) })
		k:pose(q[1] - 0.1, q[1], q[1] + 0.03, q[1] + 0.16, { chestY = 0.42 * q[2], roll = 0.08 * q[2], pitch = -0.07, slide = -0.03, tail = 0.15 })
		k:cue(q[1], "peck", 0.4)
	end
	k:pose(on - 0.3, on, fists, fists + 0.2, { lift = -0.03, ears = -0.6, neck = 0.16, slide = 0.05 })
	-- С двух ног: сперва пробует, потом со всей силы.
	local land, mid = 0, 0
	local function hoof2(at: number, up: number, power: number)
		k:pose(at - 0.42, at - 0.2, at - 0.14, at, { ears = -0.9, arms = 0.5, tail = 0.5, pitch = 0.1 })
		land = k:leap(at - k.body.sink, c.X, z + 0.7, 0, up, 0)
		mid = (at + land) / 2 - 0.02
		k:pose(at, mid - 0.06, mid + 0.02, land, { pitch = 0.55, arms = 1, ears = 0.8, F = { 0.5, -0.9, 0.7 }, B = { 0.5, -0.9, 0.7 } })
		table.insert(rod.kicks, { mid, V3(0, 0, -power) })
		k:cue(mid, "thud", 0.07 * power)
		k:cue(land, "thud", 0.3)
	end
	if two then
		hoof2(two, 0.7 + 0.06 * k.h, 5)
		table.insert(k.hats, { mid + 0.04, 1.6 })
	end
	hoof2(kick, 1.3 + 0.1 * k.h, 10)
	let(k, mid, 4.6)
	-- Груша вернулась.
	local bonk = max(land + 0.05, mid + 0.42)
	k:cue(bonk, "peck", 0.9)
	k:pose(bonk - 0.02, bonk + 0.1, bonk + 0.45, bonk + 0.85, { pitch = 0.32, lift = -0.1, ears = 0.9, arms = 0.9, jaw = -0.4, slide = 0.05 })
	k:pose(bonk + 0.15, bonk + 0.25, bonk + 0.5, bonk + 0.8, { tilt = 0.4 * k.dir })
	k:look(kick, "thing", 0.8)
	k:finish(bonk + 0.65)
	return Bow.done(k)
end

-- Хвостом: повернулся и шлёпает наотмашь.
local function slap(k: any): any?
	local c = k:at(BASE.X, 0, BASE.Z)
	local d = k.dir
	local tip = k:tip("tail")
	local reach = V3(tip.X, 0, tip.Z).Magnitude
	local yaw = d * 2.35
	-- Кончик хвоста в покое ложится в полутора шагах сбоку от столба.
	local own = CFrame.Angles(0, yaw, 0) * V3(0, 0, tip.Z)
	local x, z = c.X - own.X - d * (0.35 * reach + 0.6), c.Z + R * 0.5 - own.Z + 0.12 * reach + 0.3
	local high = clamp(0.42 * k.h, 2.4, 5.5)
	for _ = 1, 4 do -- подвинулся так, чтобы хвост на ударе лёг на мех
		local place = CF(x, 0, z) * CFrame.Angles(0, yaw, 0)
		local rest = place:VectorToWorldSpace(Bow.miss(k, "tail", place, V3(c.X - d * (R - 0.75), high, c.Z + 0.4), 0.85))
		x, z = x + 0.8 * rest.X, z + 0.8 * rest.Z
	end
	if not Kit.free(k.info, x, z, yaw) then
		return nil
	end
	local rod = post(k, "Leg")
	local t = k:notice(true)
	local on = k:spin(t - 0.15, x, z, yaw)
	local hits = {}
	local a = on + 0.42
	while a < k.long - 1.9 or #hits < 2 do
		table.insert(hits, a)
		a += 0.62 + 0.012 * k.h
		if #hits == 4 then
			break
		end
	end
	local final = hits[#hits]
	k:touch("tail", on, hits[1], final + 0.05, final + 0.45, function(now: number): Vector3
		local far = 1
		for _, q in hits do
			far = min(far, if now < q then (q - now) / 0.19 else (now - q) / 0.34)
		end
		far = ease(far) * (1 + 0.5 * hill(now, final - 0.5, final - 0.24, final - 0.2, final))
		return rod.spot(high - BASE.Y - 0.8 * far, V3(-d * (R - 0.4 + 0.42 * reach * far), 0, 0.4 + 0.24 * reach * far))
	end, 0.85)
	for i, q in hits do
		local big = i == #hits
		table.insert(rod.kicks, { q, V3(d * (if big then 9 else 5), 0, -1.5) })
		k:pose(q - 0.42, q - 0.16, q - 0.12, q, { roll = 0.05 * d, chestY = -0.22 * d, look = -0.3 * d, lift = -0.03 })
		k:pose(q - 0.08, q + 0.02, q + 0.08, q + 0.4, { chestY = 0.2 * d, roll = -0.06 * d, slide = -0.02 })
		k:cue(q, if big then "thud" else "peck", if big then 0.9 else 0.8)
		if not big then
			table.insert(k.hats, { q + 0.03, 1.1 + 0.3 * i })
		end
	end
	let(k, final + 0.02, 5)
	k:look(on - 0.3, "thing", 0.8)
	k:pose(final + 0.3, final + 0.5, final + 0.8, final + 1.1, { neck = 0.2, jaw = -0.3 })
	k:finish(final + 0.55)
	return Bow.done(k)
end

-- Руками: перебирает по столбу сверху вниз, потом обхватывает и тянет к себе.
local function hands(k: any): any
	local c = k:at(BASE.X, 0, BASE.Z)
	local rod
	local t = k:notice(true)
	local high = clamp(k:tip("armR").Y * 1.3, 4, 6.3)
	local x, z = Bow.stand(k, "armR", V3(c.X, high, c.Z + R), 0, 0.9)
	z = min(z, c.Z + R + 0.8 * k.body.nose)
	local on = k:go(t - 0.2, c.X, z, 0, 0.9) + 0.2
	local list = {}
	local pace = 0.3 + 0.008 * k.h
	local side = k.dir
	local big = max(on + 0.8, k.long - 2.35)
	for a = on, big - 0.5, pace do
		table.insert(list, { a, side })
		side = -side
	end
	local gone = big + 0.4
	rod = post(k, "Leg", function(now: number): Vector3
		local x2, z2 = 0, 0
		for _, q in list do
			local w = hill(now, q[1], q[1] + 0.12, q[1] + 0.2, q[1] + 0.34)
			x2 += 0.12 * q[2] * w
			z2 += 0.08 * w
		end
		return V3(x2, 0, z2 + 0.5 * ease((now - big) / 0.35) * (if now < gone then 1 else 0))
	end)
	for s, name in { [1] = "armR", [-1] = "armL" } do
		k:touch(name, on - 0.45, on - 0.05, gone, gone + 0.35, function(now: number): Vector3
			local y, far = 0.6, 0.35
			for _, q in list do
				if q[2] == s and now > q[1] - 0.22 and now < q[1] + pace * 2 - 0.22 then
					local u = now - q[1]
					far = if u < 0 then ease(-u / 0.12) else ease((u - 0.24) / 0.1)
					y = 0.7 - 2.6 * ease(u / 0.24)
				end
			end
			if now > big - 0.3 then
				y, far = 0.2 - 1.6 * ease((now - big) / 0.4), ease((big - 0.05 - now) / 0.2)
			end
			return rod.spot(high - BASE.Y + y, V3(s * 0.55, 0, R * 0.9 + 0.1 * k.h * far))
		end, 1.2)
	end
	for i, q in list do
		k:pose(q[1] - 0.08, q[1] + 0.05, q[1] + 0.2, q[1] + 0.34, { roll = 0.07 * q[2], chestY = 0.16 * q[2], pitch = -0.05, lift = -0.02 })
		k:cue(q[1] + 0.05, "peck", 0.4)
		table.insert(k.hats, { q[1] + 0.2, 0.5 })
	end
	k:pose(big - 0.35, big - 0.05, big, big + 0.2, { pitch = -0.06, slide = -0.03 })
	k:pose(big, big + 0.35, gone - 0.02, gone + 0.15, { pitch = 0.16, slide = 0.06, neck = 0.2, jaw = -0.4, lift = -0.05 })
	let(k, gone, 4.4, 0.1)
	k:pose(gone + 0.05, gone + 0.2, gone + 0.4, gone + 0.8, { pitch = 0.14, arms = 0.8, neck = 0.15, jaw = -0.3 })
	k:look(gone, "thing", 0.8)
	k:finish(gone + 0.65)
	return Bow.done(k)
end

-- Великан: столб ему по грудь. Нюхает шапку, она прилипает к носу. Косится на неё одним глазом, другим и чихает.
local function sniff(k: any): any
	local c = k:at(BASE.X, 0, BASE.Z)
	local t = k:notice(true)
	local high = clamp(k:tip("nose").Y * 0.8, 6.2, 8.2)
	local _, z0 = Bow.stand(k, "nose", V3(c.X, high, c.Z + R), 0, 0.97)
	local x: number, z: number = c.X, max(z0 or c.Z + R, if k.air then -99 else c.Z + 3 - k.foot.toe)
	-- Издали ловит запах: голова ходит низко из стороны в сторону, ухо, шаг ближе, ещё раз с другой стороны.
	local far = abs(z :: number) / (k.body.speed * 0.5) + 0.35
	local spare = if k.hurry then 0 else clamp(k.full - 4.3 - t - 2 * far, 0, 2.2)
	if spare > 0.45 then
		local n = if spare > 1.3 then 3 elseif spare > 0.8 then 2 else 1
		local pace = spare / n
		for i = 1, n do
			local a, d = t - 0.1 + pace * (i - 1), if i % 2 == 1 then k.dir else -k.dir
			local s0 = k:last()
			-- Переступил вбок и чуть ближе, морда у снега, ведёт носом на вещь.
			k:go(a, 0.06 * k.h * d, s0[3] + (z * 0.45) / n, 0.16 * d, 1)
			local up = i % 2 == 0 -- низ у снега, потом шапка, потом опять низ
			k:pose(a, a + 0.38 * pace, a + 0.62 * pace, a + 1.05 * pace, { neck = if up then 0.34 else -0.62, head = if up then 0.22 else -0.16, look = 0.62 * d, tilt = -0.4 * d, chestY = 0.2 * d, chest = if up then 0.05 else -0.08, lift = if up then 0.01 else -0.045, pitch = if up then 0.03 else -0.05, tail = 0.4, whip = 0.6 * d })
			k:pose(a + 0.25 * pace, a + 0.4 * pace, a + 0.5 * pace, a + 0.8 * pace, { ears = if i % 2 == 1 then 0.9 else -0.7, jaw = -0.08 })
		end
		k:look(t - 0.1, "", 0)
		k:look(t + spare - 0.2, "thing", 0.9)
		k:curve(t, t + spare, "head", function(now: number): number -- втягивает воздух
			return 0.05 * sin(2 * pi * 3 * (now - t)) * hill(now, t, t + 0.2, t + spare - 0.15, t + spare)
		end)
		t += spare
	end
	if k.s == "spirit_stag" then
		z += 0.8
	elseif k.s == "frost_mammoth" then -- бивни обходят столб, лоб его не валит
		z += 0.6
	end
	local on = max(t + 0.35, k:go(t - 0.15, x, z, 0, 0.8) + 0.1)
	local take = clamp(k.long - 2.75, on + 0.8, on + 1)
	if k.s == "spirit_stag" then -- рога закрыли бы столб целиком: кладёт голову набок
		k:pose(on - 0.35, on + 0.05, take - 0.1, take + 0.15, { tilt = -0.95 })
	end
	local once = (k.hurry or 0) > 0.6 -- времени в обрез: мотнул головой один раз
	local sneeze = take + (if once then 1.08 else 1.38)
	local w = 2 * pi * 2.4
	local function breath(now: number): number
		return hill(now, on, on + 0.2, take - 0.25, take - 0.1)
	end
	local rod = post(k, nil, function(now: number): Vector3 -- вдохнул: столб тянется к носу, выдохнул: отъехал
		return V3(0, 0, 0.13 * sin(w * (now - on)) * breath(now) + 0.3 * hill(now, take - 0.3, take - 0.04, take, take + 0.02))
	end)
	k:touch("nose", on - 0.6, on, take, take + 0.3, function(now: number): Vector3
		local up = ease((now - on) / max(0.3, take - on - 0.35)) -- обнюхал снизу доверху
		return rod.spot((if k.s == "frost_mammoth" then high - BASE.Y - 0.6 else max(2.4, 0.42 * high)) * (1 - up) + (high - BASE.Y) * up, V3(0.9 * sin(w * 0.33 * (now - on)) * breath(now), 0, R + 0.1 + 0.02 * k.h * max(0, sin(w * (now - on) + 1.5)) * breath(now)))
	end, 0.9)
	k:curve(on, take, "head", function(now: number): number
		return 0.05 * sin(w * (now - on)) * breath(now)
	end)
	k:pose(on - 0.5, on - 0.1, take - 0.2, take, { lift = -0.04, slide = -0.02, ears = 0.3, tail = 0.3 })
	k:pose(take - 0.3, take - 0.08, take, take + 0.15, { slide = 0.02, chest = 0.05 })
	-- Поднял голову: шапка на носу.
	local tip = k:tip("nose")
	local bone = if k.rig.index.Head then "Head" else "HeadA"
	local home = k.rig.nodes[k.rig.index[bone]].home
	k.wear = { take, take + 0.05, sneeze, sneeze + 0.85, bone = bone, top = tip - home + V3(0, 0, 0.35), tilt = -1.05, high = 4 }
	k:pose(take + 0.02, take + 0.2, sneeze - 0.43, sneeze - 0.33, { neck = 0.2, ears = 0.6, head = -0.1, jaw = -0.12 })
	-- Скосил глаза на нос, мотнул раз, два: сидит.
	k:pose(take + 0.12, take + 0.24, take + 0.34, take + 0.44, { tilt = 0.3 * k.dir, head = -0.14 })
	for i, a in if once then { take + 0.36 } else { take + 0.4, take + 0.68 } do
		local d = if i == 1 then k.dir else -k.dir
		k:pose(a, a + 0.1, a + 0.12, a + 0.24, { look = 0.5 * d, roll = 0.09 * d, chestY = 0.16 * d, tilt = -0.25 * d, shift = 0.02 * d })
		k:pose(a + 0.1, a + 0.21, a + 0.23, a + 0.36, { look = -0.42 * d, roll = -0.08 * d, chestY = -0.14 * d, tilt = 0.25 * d, ears = -0.8, tail = 0.4 })
	end
	k:look(take, "", 0)
	-- Чих: столб сдуло, шапка в небо.
	local j = if k.kind == "hoof" then 0.45 elseif k.kind == "low" or k.kind == "heavy" then 0.55 else 0.8 -- на прямых и на коротких ногах корпусу некуда нырять
	k:move("sneeze", sneeze - 0.62 * 1.1, 1.1, if k.air then 1 else j)
	k:pose(sneeze - 0.4, sneeze - 0.1, sneeze - 0.04, sneeze + 0.03, { slide = 0.07 * j, pitch = 0.12 * j, neck = 0.24, head = 0.14, ears = 0.7, lift = if k.air then 0.02 else -0.02 * j })
	k:pose(sneeze - 0.05, sneeze + 0.07, sneeze + 0.12, sneeze + 0.45, { slide = -0.05 * j, pitch = -0.1 * j, neck = -0.12, tail = 0.7, lift = -0.03 })
	table.insert(rod.catch, { sneeze + 0.85, k.lands })
	table.insert(k.hats, { sneeze + 0.85, 0.5 })
	k:cue(sneeze, "sneeze")
	table.insert(rod.kicks, { sneeze + 0.03, V3(0, 0, -7.5) })
	Touch.burst(k, sneeze, Acts.on(k, "nose"), "snow", 12, 1.5)
	k:look(sneeze + 0.3, "thing", 0.9)
	k:finish(sneeze + 0.5)
	local scene = Bow.done(k)
	scene.worn = { Hat = true }
	return scene
end

return {
	post = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 9.5, 0), "snow", 6, function(s: number, node: string): (CFrame?, Vector3?) -- ком снега на шапку
			return if node == "Hat" then A(0.07 * s, 0, 0.09 * s) else nil, nil
		end, true)
		local kind, s = k.kind, k.s
		local scene
		if s == "void_tarasque" or k.big and (kind == "paw" or kind == "hoof" or kind == "heavy" or kind == "low" or kind == "hand" or kind == "fly") then
			return sniff(k)
		elseif s == "yeti_king" then
			scene = bear(k)
		elseif kind == "paw" then
			scene = claws(k)
		elseif kind == "hop" then
			scene = boxer(k)
		elseif kind == "bird" then
			scene = peck(k)
		elseif kind == "tent" then
			scene = hug(k)
		elseif kind == "hoof" and not k.fan then
			scene = butt(k)
		elseif kind == "fly" then
			scene = if k.body.w < 0.35 * k.h then spiral(k) else butt(k)
		elseif kind == "low" then
			scene = slap(k)
		elseif kind == "hand" then
			scene = hands(k)
		elseif k:tip("tail").Z < k:tip("rump").Z + 0.12 * k.h then
			scene = rub(k, "rump")
		end
		scene = scene or rub(k, "side") or sniff(k)
		if k.wear then
			scene.worn = { Hat = true }
		end
		return scene
	end),
}
