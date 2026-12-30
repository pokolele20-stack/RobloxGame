--!nonstrict
-- Коробка с бантом: внутри кто-то живёт. Тронули: захлопнулась, повернулась к зверю и смотрит. Полез носом: выскочила. Великана цапнула за нос и висит.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Touch = require(script.Parent.Touch)
local Acts = require(script.Parent.Acts)
local Walk = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Walk"))
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, sqrt = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.sqrt
local ease, hill, ring = Kit.ease, Kit.hill, Kit.ring
local HALF, TOP = 2.74, 3.4 -- половина стороны и верх закрытой крышки
local SHUT = -0.32 -- крышка в покое приоткрыта, досюда закрывается
local HINGE = V3(0, 2.55, 2.35)
local MOUTH = V3(0, 2.9, -2)

type Crate = {
	hops: { any }, lids: { any }, shakes: { any }, press: { any }, c: Vector3, hold: any,
	hop: (number, number, Vector3?, number?) -> number, lid: (number, number, number, number, number) -> (), clap: (number, number?) -> (), state: (number) -> (CFrame, number, number), laugh: (number, number) -> number,
}
-- Коробка живёт по списку дел: прыжки, крышка, дрожь, вмятины. Всё считается от секунды.
local function crate(k: any): Crate
	local c = k:at(0, 0, 0)
	local look = k.thing.LookVector
	local yaw0 = math.atan2(-look.X, -look.Z)
	local o: any = { hops = {}, lids = {}, shakes = {}, press = {}, c = c, yaw = yaw0, turn = Walk.wrap(pi - yaw0) }
	function o.hop(at: number, high: number, to: Vector3?, yaw: number?): number
		local time = sqrt(8 * high / Kit.G)
		local last = o.hops[#o.hops]
		table.insert(o.hops, { a = at, time = time, high = high, from = if last then last.to else Vector3.zero, to = to or (if last then last.to else Vector3.zero), y0 = if last then last.y1 else 0, y1 = yaw or (if last then last.y1 else 0) })
		k:cue(at + time, "thud", min(1, 0.25 + 0.3 * high))
		return at + time
	end
	function o.lid(a: number, b: number, c2: number, d: number, angle: number)
		table.insert(o.lids, { a, b, c2, d, angle })
	end
	function o.clap(at: number, wide: number?) -- разинулась и хлопнула в секунду at
		o.lid(at - 0.16, at - 0.06, at - 0.05, at, wide or 0.45)
		o.lid(at - 0.02, at, at + 0.03, at + 0.16, SHUT)
		table.insert(o.press, { at, 0.05 })
		k:cue(at, "chomp", 0.35)
	end
	function o.laugh(at: number, n: number): number -- подпрыгивает и хлопает крышкой
		for i = 1, n do
			at = o.hop(at, 0.32 + 0.1 * (i % 2)) + 0.07
			o.clap(at - 0.07)
		end
		return at
	end
	-- Где корпус (оси сцены), насколько сжат по высоте и угол крышки.
	function o.state(t: number): (CFrame, number, number)
		local pos, y, yaw, squash, angle = Vector3.zero, 0, 0, 0, 0
		for _, q in o.hops do
			squash += 0.2 * hill(t, q.a - 0.16, q.a - 0.04, q.a - 0.02, q.a + 0.03) - 0.1 * hill(t, q.a, q.a + 0.05, q.a + 0.06, q.a + 0.6 * q.time)
			if t >= q.a then
				local u = min(1, (t - q.a) / q.time)
				pos, yaw = q.from:Lerp(q.to, u), q.y0 + (q.y1 - q.y0) * ease(u)
				y = if u < 1 then 4 * q.high * u * (1 - u) else 0
				local hit = min(0.26, 0.12 + 0.07 * q.high)
				squash += ring(t, q.a + q.time, hit, 24, 9)
				angle += 0.12 * hill(t, q.a + 0.02, q.a + 0.5 * q.time, q.a + 0.7 * q.time, q.a + q.time) + ring(t, q.a + q.time, 0.22, 26, 10)
			end
		end
		for _, q in o.press do
			squash += ring(t, q[1], q[2], 26, 10)
		end
		if o.push then
			squash += o.push(t)
		end
		local tilt, roll = 0, 0
		for _, q in o.shakes do
			tilt += ring(t, q[1], q[2], 30, 6)
			roll += ring(t, q[1], q[3] or 0, 23, 6)
		end
		for _, q in o.lids do
			angle += (q[5] - angle) * hill(t, q[1], q[2], q[3], q[4])
		end
		local at = CF(c + pos + V3(0, y, 0)) * A(0, yaw0 + yaw, 0) * A(tilt, 0, roll)
		if o.hold and t > o.hold.a and t < o.hold.d then
			at = o.hold.at(t, at)
			squash *= 0.3
		end
		return at, clamp(squash, -0.2, 0.45), clamp(angle, SHUT, 1.35)
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local at, s = o.state(t)
		local wide = 1 + 0.45 * s
		-- Размер множит и место: при висящей коробке сжатия почти нет.
		return k.thing:Inverse() * at, V3(wide, 1 - s, wide)
	end)
	k:toy("Lid", function(t: number): (CFrame, Vector3?)
		local at, s, angle = o.state(t)
		if o.hat then
			o.size = V3(1 + 0.45 * s, 1 - s, 1 + 0.45 * s)
			return o.hat(t, k.thing:Inverse() * at * CF(HINGE), A(angle, 0, 0)), nil
		end
		return A(angle, 0, 0), nil
	end)
	k.floor = k.flat
	return o
end

-- Насколько коробка торчит к зверю, пока стоит как поставили и когда повернулась лицом.
local function reach(o: any): number
	local a = o.yaw
	return HALF * (abs(cos(a)) + abs(sin(a)))
end

-- Шагом, но не дольше срока: у длинных путь к щели длинный.
local function walk(k: any, t: number, x: number, z: number, rate: number, most: number): number
	local s = k:last()
	local far = V3(x - s[2], 0, z - s[3]).Magnitude
	return k:go(t, x, z, 0, max(rate, far * 1.25 / (k.body.speed * 0.62 * most)))
end

-- Начало у всех одно: тронул стенку, внутри зашуршало, крышка захлопнулась, коробка подпрыгнула и повернулась к нему. Возвращает, когда она уже смотрит.
local function wake(k: any, o: any, point: string): (number, number)
	local t = k:notice(true)
	local c = o.c
	local high = if k.s == "frost_mammoth" then 3 else clamp(k:tip(point).Y * 0.6, 1.3, 2.3) -- бивни мамонта не в снегу
	local x, z = Bow.stand(k, point, V3(c.X, high, c.Z + reach(o)), 0, 0.95)
	local fit = max(z, c.Z + reach(o) + 0.35 - min(0, k.foot.toe)) -- пальцы не под коробкой
	if point ~= "nose" or k.air then
		fit = z
	end
	local on = max(t + 0.3, walk(k, t - 0.2, c.X, min(fit, 1.2), 1, 0.65) + 0.12)
	k:touch(point, on - 0.38, on, on + 0.05, on + 0.3, function(now: number): Vector3
		return V3(c.X, high, c.Z + reach(o) + 0.12 + 0.05 * k.h * ease(abs(now - on) / 0.2))
	end, 0.95)
	k:pose(on - 0.3, on - 0.08, on, on + 0.12, { lift = -0.04, neck = -0.08, ears = 0.4 })
	table.insert(o.shakes, { on, 0.09, 0.05 * k.dir })
	table.insert(o.press, { on, 0.07 })
	k:cue(on, "peck", 0.6)
	o.lid(on + 0.02, on + 0.1, on + 0.62, on + 0.85, SHUT)
	k:cue(on + 0.1, "chomp", 0.4)
	-- Отдёрнулся и отступил, чтобы ей было где повернуться.
	k:pose(on + 0.08, on + 0.2, on + 0.3, on + 0.6, { neck = 0.16, head = 0.06, slide = 0.03, ears = -0.5 })
	local back = if Kit.free(k.info, 0, 1.1, 0) then 1.1 else 0
	if k.big then
		back = min(back, z + 2.2) -- великану далеко ходить незачем
	end
	k:go(on + 0.1, 0, back, 0, 1.2)
	local turn = on + 0.5
	for i = 0, 2 do
		table.insert(o.shakes, { on + 0.25 + 0.07 * i, 0.05, 0.05 })
	end
	local far = if back > 0 or k.big then 0 else 0.9
	local face = o.hop(turn, 1 + 0.25 * abs(o.turn) / pi, V3(0, 0, -far), o.turn)
	k:look(turn, "thing", 0.95)
	k:pose(face, face + 0.12, face + 0.35, face + 0.6, { tilt = 0.32 * k.dir, ears = 0.6 })
	return face, back
end

-- Полез носом в щель, оттуда «бу», отпрыгнул. Возвращает, когда приземлился, и где стоит.
local function boo(k: any, o: any, from: number, wait: number): (number, number)
	local c = o.c
	local goal = V3(c.X, clamp(k:tip("nose").Y * 0.75, 2.7, 4.6), c.Z + HALF + 0.7)
	local _, z = Bow.stand(k, "nose", goal, 0, 0.93)
	z = max(z, c.Z + HALF + 0.5 - min(0, k.foot.toe))
	local near = max(from + 0.5, walk(k, from + 0.1, c.X, z, 0.7, 0.75))
	local bang = near + wait
	k:touch("nose", from + 0.15, near, bang, bang + 0.18, function(now: number): Vector3 -- нюхает
		return goal + V3(0.25 * sin(5 * now), 0.12 * sin(13 * now), 0.15 * sin(9 * now))
	end, 0.85)
	k:pose(from + 0.2, near, bang - 0.02, bang + 0.1, { lift = -0.06, tail = 0.2, ears = 0.5, slide = -0.03 })
	o.lid(near - 0.2, near, bang - 0.14, bang - 0.08, 0.12)
	for i = 0, 3 do
		table.insert(o.shakes, { bang - 0.4 + 0.1 * i, 0.02 + 0.01 * i, 0.03 })
	end
	-- Бу!
	o.lid(bang - 0.02, bang + 0.07, bang + 0.5, bang + 0.62, 1.15)
	o.hop(bang, 1.5 + 0.05 * k.h)
	k:cue(bang, "toss", 1)
	Touch.burst(k, bang + 0.03, function(): Vector3
		return c + V3(0, 3.6, 0.6)
	end, "spark", 16, 1.2)
	local sink = min(k.body.sink, 0.16)
	local s = k:last()
	local away = 1.6 + 0.2 * k.h
	while away > 0.4 and not Kit.free(k.info, 0, s[3] + away, 0) do
		away -= 0.5
	end
	away = max(0, away)
	local keep = k.body.sink
	k.body.sink = sink
	local up = 0.9 + 0.07 * k.h
	local land = k:leap(bang + 0.05, 0, s[3] + away, 0, up, 0)
	k.body.sink = keep
	local free = land - sqrt(8 * up / Kit.G)
	k:pose(bang + 0.02, bang + 0.1, land - 0.05, land + 0.35, { neck = 0.26, head = 0.12, ears = -0.9, jaw = -0.5, tail = 0.7, spread = 1, beat = 0.7, arms = 0.9, flash = 0.4 })
	k:pose(free, free + 0.12, land - 0.12, land, { pitch = 0.16, F = { 0.25, -0.5, 0.3 }, B = { 0.12, 0.35, -0.2 } })
	k:cue(land, "thud", 0.5)
	k:pose(land + 0.05, land + 0.18, land + 0.3, land + 0.6, { lift = -0.05, neck = -0.1, head = 0.1, slide = 0.02 })
	return land, s[3] + away
end

-- Придавил крышку: лапами, руками или носом. Она под ним ещё толкается.
local function hush(k: any, o: any, from: number, to: number): number
	local c = o.c
	local top = V3(c.X, TOP, c.Z + 1.7)
	local paws = #k.legs >= 4 and k.kind ~= "heavy" and k.kind ~= "hoof" and k.s ~= "prism_mantis"
	local arms = not paws and k:has("armL") and k.kind == "hand"
	local tool = if arms then "armR" else "nose"
	local hold, up = 0, 0
	local shoves = {}
	local function shove(now: number): number
		local s = 0
		for _, a in shoves do
			s += hill(now, a, a + 0.07, a + 0.1, a + 0.26)
		end
		return s
	end
	local function lidTop(now: number): number -- верх крышки: проседает под весом, подскакивает от толчка
		return TOP * (1 - 0.14 * ease((now - hold) / 0.08) * (1 - ease((now - to) / 0.1))) + 0.4 * shove(now)
	end
	if paws then
		local f, r = k:front(1), k:front(-1)
		local far, l = k.foot.back - k.foot.front, k.len
		local rise = math.asin(clamp((TOP + 0.62 * l - l) / far, 0.05, 0.75))
		local z = top.Z - (k.foot.back - far * cos(rise) - 0.35 * l)
		z = max(z, c.Z + HALF + 0.4 - k.foot.toe + 0.0 * l - (k.foot.back - k.foot.front) * (1 - cos(rise)))
		up = 0.7 + 0.05 * k.h
		hold = k:leap(from, c.X, z, 0, up, 0)
		local wide = clamp(k.foot.wide, 0.5, 1.5)
		k:pose(hold - 0.3, hold - 0.05, to, to + 0.35, { pitch = rise, hinge = -1, neck = -0.4 * rise, head = -0.15, ears = 0.4, tail = 0.35 })
		for s, leg in { [1] = f, [-1] = r } do
			local function at(now: number): Vector3
				return V3(c.X + s * wide, lidTop(now), top.Z)
			end
			k:paw(leg, hold - 0.24, to + 0.4, { { hold, at, -0.1 }, { to, at, -0.1 } })
		end
	else
		local _, z = Bow.stand(k, tool, top, 0, 0.9)
		z = max(z, c.Z + HALF + 0.4 - min(0, k.foot.toe))
		hold = max(from + 0.35, walk(k, from, c.X, z, 1.3, 0.5)) + 0.1
		for s, name in if arms then { [1] = "armR", [-1] = "armL" } else { [1] = "nose" } :: any do
			k:touch(name, hold - 0.4, hold, to, to + 0.3, function(now: number): Vector3
				return V3(c.X + (if arms then s * 1.1 else 0), lidTop(now) + 0.1 + 0.9 * (1 - ease((now - hold + 0.12) / 0.12)), top.Z)
			end, 0.95)
		end
		k:pose(hold - 0.35, hold - 0.12, hold - 0.1, hold, { neck = 0.14, lift = 0.02 })
		k:pose(hold - 0.05, hold + 0.05, to - 0.05, to + 0.2, { lift = -0.05, slide = -0.03, ears = 0.3, tail = 0.3 })
	end
	o.lid(hold - 0.06, hold, to + 0.1, to + 0.3, SHUT)
	o.push = function(now: number): number
		return 0.14 * ease((now - hold) / 0.08) * (1 - ease((now - to) / 0.1)) - 0.12 * shove(now)
	end
	k:cue(hold, "thud", 0.7)
	local a = hold + 0.4
	while a < to - 0.25 do
		table.insert(shoves, a)
		k:pose(a, a + 0.08, a + 0.11, a + 0.3, { lift = 0.03, neck = 0.08, ears = 0.5 })
		k:cue(a + 0.02, "peck", 0.5)
		a += 0.4
	end
	return hold
end

local function peek(k: any): any
	local o = crate(k)
	local face = wake(k, o, "nose")
	local slack = max(0, k.long - 6)
	local land = boo(k, o, face, 0.32 + 0.35 * slack)
	local fun = o.laugh(land - 0.1, 2)
	if land > k.long - 2.4 then -- на второй раз времени нет: она смеётся, он опешил
		o.hop(fun + 0.15, 0.6, Vector3.zero, 0)
		k:pose(land + 0.3, land + 0.5, land + 0.8, land + 1.1, { tilt = 0.35 * k.dir, neck = 0.08 })
		k:finish(land + 0.6)
		return Bow.done(k)
	end
	local to = max(land + 1.5, k.long - 0.95)
	hush(k, o, max(land + 0.42, fun - 0.25), to)
	k:look(to, "thing", 0.6)
	-- Ушёл, а она напоследок хлопнула ему вслед.
	o.clap(to + 0.55)
	o.hop(to + 0.3, 0.7, Vector3.zero, 0)
	k:finish(to + 0.15)
	return Bow.done(k)
end

-- Заяц и коробка: передразнивает. Он прыгнул, она следом с опозданием, каждый раз выше; переглянулись, присели и вместе до неба.
local function mirror(k: any): any
	local o = crate(k)
	local face = wake(k, o, "nose")
	local a = face + 0.25
	local s = k:last()
	local x, z = s[2], s[3]
	local LATE = 0.15
	for i, high in if k.hurry then { 0.9, 2.6 } else { 0.7, 1.7, 3 } do
		local land = k:leap(a, x, z, 0, high + 0.04 * k.h, 0)
		local fly = land - sqrt(8 * (high + 0.04 * k.h) / Kit.G)
		local top = (fly + land) / 2
		k:pose(fly, fly + 0.08, land - 0.12, land, { ears = 0.35 + 0.25 * i, tail = 0.3 + 0.15 * i, arms = 0.25 * i, neck = 0.06 * i })
		k:cue(land, "thud", 0.15 + 0.12 * i)
		local back = o.hop(fly + LATE, high)
		o.lid(fly + LATE, top + LATE, back - 0.1, back, 0.15 + 0.3 * i) -- крышка машет, как его уши
		table.insert(o.shakes, { back, 0.02 + 0.03 * i, 0 })
		-- Косится: повторила? Голова набок, каждый раз в другую сторону.
		local d = if i % 2 == 0 then -k.dir else k.dir
		k:pose(land + 0.04, land + 0.16, back + 0.08, back + 0.24, { tilt = 0.3 * d, look = 0.1 * d, ears = if i == 2 then -0.5 else 0.4, neck = 0.08 })
		a = back + 0.12 + 0.03 * i
	end
	-- Оба присели: сейчас будет.
	k:pose(a - 0.05, a + 0.2, a + 0.3, a + 0.42, { lift = -0.11, neck = -0.12, ears = -0.9, tail = -0.3, arms = -0.4 })
	local aim = a + 0.3
	o.press[#o.press + 1] = { aim - 0.1, 0.1 }
	a = aim
	-- Последний раз вместе.
	local land = k:leap(a, x, z, 0, 5.2, 0)
	local fly = land - sqrt(8 * 5.2 / Kit.G)
	o.hop(fly, 5.2)
	o.lid(fly + 0.05, fly + 0.15, land - 0.15, land - 0.03, 1)
	k:pose(fly, fly + 0.1, land - 0.15, land + 0.1, { ears = 1, arms = 1, spread = 1, jaw = -0.4, tail = 0.8, neck = 0.15 })
	Touch.burst(k, land - 0.02, o.c + V3(0, 0.3, HALF), "snow", 10, 1.1)
	k:cue(land, "thud", 0.6)
	local fun = o.laugh(land + 0.1, 2)
	o.hop(max(fun, land + 0.75) + 0.1, 0.6, Vector3.zero, 0)
	k:finish(land + 0.45)
	return Bow.done(k)
end

-- Тук-тук. Клюнул дважды, она дважды хлопнула. Клюнул трижды, трижды. Полез спросить: «бу».
local function knock(k: any): any
	local o = crate(k)
	local face = wake(k, o, "nose")
	local c = o.c
	local goal = V3(c.X + 0.9 * k.dir, clamp(k:tip("nose").Y * 0.55, 1.6, 2.4), c.Z + HALF)
	local _, z = Bow.stand(k, "nose", goal, 0, 0.93)
	z = max(z, c.Z + HALF + 0.3 - min(0, k.foot.toe))
	local on = max(face + 0.42, walk(k, face + 0.08, c.X, z, 1, 0.45) + 0.15)
	local hits = {}
	local a = on
	local rounds = if k.full > 6.5 and not k.hurry then { 2, 3 } else { 2 }
	for _, n in rounds do
		for _ = 1, n do
			table.insert(hits, a)
			table.insert(o.shakes, { a, 0.05, 0.02 })
			k:cue(a, "peck", 0.7)
			a += 0.19
		end
		k:pose(a - 0.02, a + 0.14, a + 0.19 * n + 0.15, a + 0.19 * n + 0.3, { tilt = 0.4 * k.dir, neck = 0.1, ears = 0.6 })
		for i = 1, n do
			a += 0.21
			o.clap(a + 0.12, 0.3)
		end
		a += 0.42
	end
	k:touch("nose", on - 0.3, on, hits[#hits] + 0.03, hits[#hits] + 0.25, function(now: number): Vector3
		local far = 1
		for _, q in hits do
			far = min(far, if now < q then (q - now) / 0.07 else (now - q) / 0.09)
		end
		return goal + V3(0, 0.02 * k.h * far, 0.06 + 0.08 * k.h * ease(far))
	end, 0.95)
	local land = boo(k, o, a - 0.35, 0.12)
	k:pose(land + 0.1, land + 0.2, land + 0.55, land + 0.8, { spread = 0.5, beat = 0.5, ears = 0.8, neck = 0.12 })
	local fun = o.laugh(land - 0.05, 3)
	o.hop(fun + 0.12, 0.6, Vector3.zero, 0)
	k:finish(land + 0.7)
	return Bow.done(k)
end

-- Цапнула за нос и висит. Поднял голову вместе с ней, косится, трясёт, стряхнул: она улетела на своё место.
local function bite(k: any, point: string): any
	local o = crate(k)
	local face = wake(k, o, point)
	local c = o.c
	local tip = k:tip(point)
	local high = clamp(tip.Y * 0.62, 3.2, 6.5)
	local goal = V3(c.X, high, c.Z + 2.9)
	local _, z = Bow.stand(k, point, goal, 0, 0.9)
	if #k.legs > 0 and not k.air then
		z = max(z, c.Z + HALF + 0.6 - min(0, k.foot.toe))
	end
	local near = max(face + 0.45, walk(k, face + 0.1, c.X, z, 0.8, 0.8))
	local wait = 0.25 + 0.3 * max(0, k.long - 6)
	local bang = near + wait
	k:touch(point, face + 0.12, near, bang + 0.02, bang + 0.4, function(now: number): Vector3
		return goal + V3(0.3 * sin(4 * now), 0.15 * sin(11 * now), 0)
	end, 0.85)
	k:pose(face + 0.2, near, bang, bang + 0.1, { tail = 0.2, ears = 0.5, lift = -0.02 })
	for i = 0, 3 do
		table.insert(o.shakes, { bang - 0.42 + 0.1 * i, 0.03, 0.03 })
	end
	-- Прыгнула и цапнула.
	local up = max(0.4, high - MOUTH.Y)
	local jump = bang - sqrt(2 * up / Kit.G) * 1.1
	table.insert(o.press, { jump - 0.14, 0.2 })
	o.lid(jump - 0.05, jump + 0.03, bang - 0.05, bang, 0.95)
	k:cue(bang, "chomp", 1)
	k:cue(jump, "toss", 0.5)
	local off = max(bang + 1.5, min(bang + 2.2, k.long - 1.35))
	local boo2 = off - 0.42 -- кто внутри, высунулся посмотреть, кого поймал
	o.lid(bang - 0.03, bang, bang + 0.3, bang + 0.4, 0.1)
	for i, a in { bang + 0.42, bang + 0.62, bang + 0.8, bang + 0.98, bang + 1.14, bang + 1.3 } do -- болтается и хлопает крышкой
		if a < boo2 - 0.12 then
			o.lid(a - 0.08, a - 0.02, a, a + 0.07, 0.35 + 0.12 * (i % 2))
			o.lid(a + 0.05, a + 0.08, a + 0.09, a + 0.12, -0.05)
			k:cue(a + 0.08, "chomp", 0.3)
		end
	end
	o.lid(boo2, boo2 + 0.08, off + 0.1, off + 0.2, 1.2)
	k:cue(boo2, "yip", 0.6)
	-- Висит на точке, качается сзади за ней.
	local swing, speed, last, was = 0, 0, nil :: number?, nil :: Vector3?
	local side, sideV = 0, 0
	local start: CFrame? = nil
	local gone: CFrame? = nil
	local home = CF(c) * A(0, pi, 0)
	local function hang(t: number): CFrame
		local p = k.rig:node(o.bone) * o.tip
		local own = k.info.pet.act.base * k.info.spot
		local at = own:PointToObjectSpace(p)
		if last and t > last and was then
			local dt = min(0.05, t - last)
			local v = (at - was) / dt
			for _ = 1, 3 do
				speed += (-swing * 70 - speed * 2.4 - v.Z * 2.6 - v.Y * 1.8) * dt / 3 * 1.0
				swing += speed * dt / 3
				sideV += (-side * 60 - sideV * 2.4 + v.X * 3.2) * dt / 3
				side += sideV * dt / 3
			end
			swing, side = clamp(swing, -0.9, 0.9), clamp(side, -1, 1)
		end
		last, was = t, at
		return CF(at) * A(0, pi, 0) * A(0.55 + swing, 0, side) * CF(-MOUTH)
	end
	local P = (require(script.Parent.Points) :: any)[k.s][point]
	o.bone, o.tip = P[1], V3(P[2], P[3], P[4]) * k.rig.scale
	local flight = 0.62
	o.hold = { a = jump, d = off + flight, at = function(t: number, own: CFrame): CFrame
		if t < bang then
			local u = (t - jump) / (bang - jump)
			local to = V3(goal.X, goal.Y, goal.Z) - (A(0, pi, 0) * A(0.3, 0, 0)) * MOUTH
			start = own
			local p = own.Position:Lerp(to, u)
			return CF(p.X, own.Position.Y + (to.Y - own.Position.Y) * (1 - (1 - u) ^ 2), p.Z) * A(0, pi, 0) * A(0.3 * u, 0, 0)
		elseif t < off then
			local at = hang(t)
			gone = at
			local u = ease((t - bang) / 0.12)
			return if u < 1 then (CF(V3(goal.X, goal.Y, goal.Z) - (A(0, pi, 0) * A(0.3, 0, 0)) * MOUTH) * A(0, pi, 0) * A(0.3, 0, 0)):Lerp(at, u) else at
		end
		local from = gone or start or home
		local u = (t - off) / flight
		local y0 = from.Position.Y
		local p = from.Position:Lerp(c, u)
		-- Бросок: своя дуга с тяжестью двора, полный оборот.
		local arc = 0.5 * Kit.G * flight * flight * u * (1 - u)
		return CF(p.X, y0 * (1 - u) + arc, p.Z) * from.Rotation:Lerp(home.Rotation, ease(u)) * A(-2 * pi * ease(u), 0, 0)
	end }
	table.insert(o.hops, { a = off, time = flight, high = 0.01, from = o.hops[#o.hops].to, to = Vector3.zero, y0 = o.hops[#o.hops].y1, y1 = o.hops[#o.hops].y1 })
	-- Опешил, вскинул голову и треплет: вбок, вверх и вниз, всем телом.
	local shake = bang + 0.32
	k:pose(bang, bang + 0.09, bang + 0.14, bang + 0.3, { ears = 0.9, slide = 0.06, neck = 0.24, pitch = 0.1, flash = 0.5 })
	k:pose(bang + 0.12, bang + 0.35, boo2, off + 0.2, { neck = 0.16, pitch = 0.03, slide = 0.02 })
	k:look(bang + 0.05, "", 0)
	local w = 2 * pi * (2.5 - 0.03 * k.h)
	local function force(now: number): number
		return hill(now, shake, shake + 0.12, boo2 - 0.12, boo2 + 0.02)
	end
	if point == "nose" or point == "trunk" then
		for _, q in { { "look", 0.52, 0 }, { "chestY", 0.2, -0.5 }, { "roll", 0.09, -0.9 }, { "shift", 0.02, 0.4 }, { "tilt", 0.3, -0.4 }, { "tail", 0.4, -1.6 } } do
			k:curve(shake, boo2, q[1], function(now: number): number
				return q[2] * sin(w * (now - shake) + q[3]) * force(now) * k.dir
			end)
		end
		k:curve(shake, boo2, "neck", function(now: number): number
			return -0.16 * sin(2 * w * (now - shake) + 0.6) * force(now)
		end)
		k:curve(shake, boo2, "lift", function(now: number): number
			return -0.03 * (1 + sin(2 * w * (now - shake))) * force(now)
		end)
	end
	if point ~= "nose" then
		k:touch(point, bang + 0.03, bang + 0.25, off, off + 0.35, function(now: number): Vector3
			local s = force(now)
			return goal + V3(2.6 * sin(w * (now - shake)) * s, 2 + 1.6 * sin(2 * w * (now - shake) + 0.8) * s, 0.8 + 0.8 * cos(w * (now - shake)) * s)
		end, 1.2)
		k:curve(shake, boo2, "roll", function(now: number): number
			return 0.1 * sin(w * (now - shake) - 0.9) * force(now)
		end)
	end
	-- Из коробки глянули в упор: испугался, бросил.
	k:pose(boo2 + 0.05, boo2 + 0.16, off - 0.06, off + 0.05, { ears = -0.9, neck = 0.1, slide = 0.05, look = 0, lift = 0.02, flash = 0.6 })
	if k.air then
		k:glide(bang + 0.12, c.X, 0, z)
		k:glide(bang + 0.6, 0, 1.6 + 0.08 * k.h, z + 0.4)
		k:glide(off, 0, 1.4 + 0.08 * k.h, z + 0.4)
	end
	k:pose(off - 0.26, off - 0.1, off - 0.07, off, { neck = -0.24, head = -0.1, lift = -0.03 }) -- замах вниз и вверх
	k:pose(off - 0.05, off + 0.05, off + 0.1, off + 0.4, { neck = 0.3, head = 0.2, pitch = 0.14, slide = 0.07, ears = -0.9, jaw = -0.5, spread = 0.8, tail = 0.8 })
	k:cue(off, "toss", 1)
	local land = off + flight
	k:cue(land, "thud", 1)
	table.insert(o.press, { land, 0.24 })
	k:snow(land, c + V3(0, 0.2, 0), 2.6, 1)
	k:look(off, "thing", 1)
	o.clap(land + 0.35)
	o.hop(land + 0.42, 0.5, Vector3.zero, 0)
	if k.air then
		k:glide(off + 0.75, 0, 0, 0)
	end
	k:finish(off + 0.5)
	local scene = Bow.done(k)
	scene.worn = { Body = true, Lid = true, a = jump, b = off + 0.12 }
	return scene
end

-- Пантера и коробка: не влезла, но села. Крутится, крышка падает ей на голову шапкой, и коробка везёт её прыжками.
local function cat(k: any): any
	local o = crate(k)
	local c = o.c
	local face, back = wake(k, o, "nose")
	local inside = 0.4
	local a = face + 0.35
	local out = k.long - 2.65 -- слезть, развернуться и дойти до своего места
	local wind = if k.full < 9.5 then 0.45 else 0.8 -- времени мало: прицеливается короче, зато покатается
	k:pose(a, a + 0.25, a + wind - 0.05, a + wind + 0.15, { lift = -0.12, neck = -0.18, head = 0.14, pitch = -0.07, ears = 0.5, tail = 0.3 })
	k:curve(a, a + wind + 0.15, "roll", function(now: number): number
		return 0.07 * sin(20 * (now - a)) * hill(now, a + 0.1, a + 0.25, a + wind - 0.1, a + wind + 0.05)
	end)
	local on = k:leap(a + wind, c.X, c.Z + k.foot.mid, inside, 3.6, k.dir * pi * 0.995)
	k:tuck(on - 0.4, on - 0.05, out + 0.05, out + 0.3, min(1, 1.5 / max(k.foot.half, k.foot.wide)))
	table.insert(o.press, { on, 0.26 })
	table.insert(o.shakes, { on, 0.08, 0.05 })
	k:cue(on, "thud", 0.8)
	-- Развернулась в прыжке, села мордой наружу и крупом сбила крышку вверх.
	local sit = on + 0.2
	k:pose(on, on + 0.12, out - 0.3, out - 0.1, { lift = -0.12 })
	k:pose(sit - 0.1, sit + 0.35, out - 0.35, out - 0.1, { pitch = 0.2, hinge = -0.6, lift = -0.05, neck = 0.06, tail = 0.3 })
	k:pose(sit + 0.1, sit + 0.3, sit + 0.55, sit + 0.7, { shut = 0.8, neck = 0.1 })
	-- Крышка соскочила с петель и села на голову.
	local fall, land = on - 0.05, on + 0.95
	local gone, home = out - 0.12, out + 0.38
	o.lid(face + 0.35, face + 0.6, out + 0.1, out + 0.2, 1.25)
	local head = Touch.crown(k)
	local from: CFrame? = nil
	local last: CFrame? = nil
	local flip = 99
	o.hat = function(t: number, hinge: CFrame, own: CFrame): CFrame
		if t < fall or t > home then
			return own
		end
		local rest = hinge * own
		local on2 = Touch.bone(k, head[1]) * CF(head[2] - V3(0, 0.6, -0.1)) * A(SHUT, 0, 0) * CF(0, 0, 2.35)
		local at: CFrame
		if t < land then
			from = from or rest
			local u = (t - fall) / (land - fall)
			at = CF(0, 0.5 * Kit.G * (land - fall) ^ 2 * u * (1 - u), 0) * (from :: CFrame):Lerp(on2, u) * A(-2 * pi * u, 0, 0)
		elseif t < gone then
			local y = Touch.pop({ { land, 0.3 }, { flip, 1.5 } }, t) -- лежит на голове; один раз голова её подбросила
			local u = (t - flip) / sqrt(8 * 1.5 / Kit.G)
			at = CF(0, y, 0) * on2 * (if u > 0 and u < 1 then CF(0, 0, -2.35) * A(0, 2 * pi * u, 0) * CF(0, 0, 2.35) else CFrame.identity)
			last = at
		else
			local u = (t - gone) / (home - gone)
			at = CF(0, 10 * u * (1 - u), 0) * (last or on2):Lerp(rest, ease(u))
		end
		local own2 = hinge:Inverse() * at -- корпус сминается и тянет за собой место крышки: вычитаем
		return CF((own2.Position + HINGE) / o.size - HINGE) * own2.Rotation
	end
	k:cue(fall, "toss", 1)
	k:look(fall + 0.2, V3(c.X, 14, c.Z + 3), 0.7)
	k:cue(land, "peck", 0.9)
	k:pose(land - 0.02, land + 0.08, land + 0.15, land + 0.45, { neck = -0.18, lift = -0.04, ears = -0.8, tail = 0.7 })
	k:look(land, "", 0)
	-- Повезла: корпус под ней прыгает, лапы на дне.
	local ride = land + 0.45
	local n = 0
	while ride + 0.45 < gone - 0.6 and n < 8 do
		ride = o.hop(ride, 0.45 + 0.12 * (n % 3)) + 0.2
		k:pose(ride - 0.24, ride - 0.16, ride - 0.12, ride + 0.1, { lift = -0.04, neck = -0.08, ears = 0.4, tail = 0.4 })
		n += 1
	end
	if gone - ride > 0.15 or n > 2 then -- подбросила крышку головой, та крутнулась и села обратно
		flip = min(ride, gone - 0.55)
		k:pose(flip - 0.16, flip - 0.06, flip - 0.04, flip + 0.03, { neck = -0.14, lift = -0.05 })
		k:pose(flip - 0.03, flip + 0.05, flip + 0.2, flip + 0.4, { neck = 0.14, ears = 0.6 })
		k:cue(flip, "toss", 0.5)
		k:cue(flip + sqrt(8 * 1.5 / Kit.G), "peck", 0.7)
	end
	local function high(t: number): number
		if t < on or t > out + 0.05 then
			return 0
		end
		local at = o.state(t)
		return at.Position.Y
	end
	k.floor = function(x: number, z: number): number
		local p = k.into * V3(x, 0, z)
		return if abs(p.X) < 2.3 and abs(p.Z) < 2.4 then inside else 0
	end
	k.dip = function(_: number, _: number, t: number): number
		return -high(t)
	end
	k.over = function(t: number, p: any)
		p.at = CF(0, high(t), 0) * p.at
	end
	local down = k:leap(out, c.X, c.Z + HALF + 0.6 + k.foot.back, 0, 2.2, k:last().yaw)
	k:cue(down, "thud", 0.6)
	k:pose(out, out + 0.1, down - 0.1, down + 0.2, { ears = 0.8, tail = 0.6, neck = 0.15 })
	o.laugh(down + 0.05, 2)
	o.hop(down + 1, 0.6, Vector3.zero, 0)
	k:finish(down + 0.15)
	local scene = Bow.done(k)
	scene.worn = { Lid = true, a = fall, b = home }
	return scene
end

return {
	box = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 5, 0), "spark", 5, function(s: number, node: string): (CFrame?, Vector3?) -- внутри кто-то поскрёбся: крышка подпрыгнула
			return if node == "Lid" then A(0.2 * abs(s), 0, 0) else nil, nil
		end)
		local kind = k.kind
		if k.fan and kind == "paw" and not k.big then
			return cat(k)
		elseif kind == "tent" then
			return bite(k, "tentAL")
		elseif k.big or k.air or k.s == "void_tarasque" or k.s == "yeti_king" then
			return bite(k, if k:has("trunk") then "trunk" elseif k.s == "star_anomalocaris" then "armL" else "nose")
		elseif kind == "hop" then
			return mirror(k)
		elseif kind == "bird" then
			return knock(k)
		end
		return peek(k)
	end),
}
